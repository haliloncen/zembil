import AppKit
import Carbon.HIToolbox

/// How Zembil holds its global key (docs/v2/hotkey.md).
public enum HotKeyHold: Equatable, Sendable {
    /// Nobody else asked for it.
    case alone
    /// Another app holds it too: Carbon refused to give it to Zembil alone (`eventHotKeyExistsErr`). Zembil registered it
    /// anyway, non-exclusively, as it always did: a press reaches every app that registered it plainly, and none of them
    /// while the other app holds it exclusively.
    case shared
}

/// What takes a global key from the system. The app passes `GlobalHotKey`; tests and agent runs pass a fake
/// (`ScriptedHotKeys`), so that no real key is ever registered there.
@MainActor
public protocol HotKeyRegistering: AnyObject {
    /// Makes `combo` the key, also when another app holds it (`.shared`). Asking for the key that is held already asks again
    /// (the other app may have gone), unless Zembil holds it alone. On failure the old key stays, except a key asked for
    /// again, which is then gone.
    @discardableResult func register(_ combo: HotKeyCombo) throws(GlobalHotKey.Failure) -> HotKeyHold
    /// Lets go of the key (recording a new one).
    func unregister()
}

/// One system-wide key through Carbon's RegisterEventHotKey: no permission needed, and it also works while
/// another app holds Secure Input. Registered non-exclusively. The app in front does not get the press, though, so the key
/// is gone there (F1 is help in some apps, F2 VS Code's rename). Can be changed at runtime.
///
/// **Another app on the same key** (CarbonEvents.h, macOS 27 SDK): a plain registration does not fail when another
/// process holds the key: "it is not an error to register the same hotkey in multiple processes", and every registrant
/// gets the press, so F1 would open Tabby and Zembil together. If the other one registered with `kEventHotKeyExclusive`,
/// ours is "accepted as normal" and gets nothing. Only an exclusive registration is refused, with `eventHotKeyExistsErr`
/// (-9878): the header says so "while another hot key is already registered for that key code and modifiers", and in its
/// result section only for another exclusive one. So before taking a key, `register` asks for it exclusively for a moment
/// (`checksOtherApps`): refused means somebody else has it, and the key is `.shared`. Either way the probe is let go at
/// once and the key is taken as before, non-exclusively: the probe warns, it never keeps Zembil from a key the user wants.
/// Which of the two sentences of the header holds for a non-exclusive holder such as an Electron app was not tried: no
/// agent may register a real key (docs/v2/hotkey.md). The same key twice in one process is refused with the same error, so
/// asking again for the held key lets go of it first.
@MainActor
public final class GlobalHotKey: HotKeyRegistering {
    public struct Failure: Error, Equatable, Sendable {
        public let status: OSStatus

        public init(status: OSStatus) { self.status = status }

        /// Another app holds the key (`eventHotKeyExistsErr`).
        public var isInUse: Bool { status == OSStatus(eventHotKeyExistsErr) }

        /// What the exclusive probe gets for a key another app holds.
        public static let inUse = Failure(status: OSStatus(eventHotKeyExistsErr))
    }

    public var onPress: (() -> Void)?
    public private(set) var combo: HotKeyCombo?
    public private(set) var hold = HotKeyHold.alone
    /// Ask for the key exclusively first, to learn whether another app holds it.
    public var checksOtherApps = true

    private var reference: EventHotKeyRef?
    private var handler: EventHandlerRef?
    static let signature: OSType = 0x4D54_524D // "MTRM"

    public init() {}

    /// Replaces the current key. On failure the old one stays registered (a key asked for again is gone).
    @discardableResult
    public func register(_ new: HotKeyCombo) throws(Failure) -> HotKeyHold {
        if new == combo, hold == .alone { return .alone }
        try installHandler()
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        // Ours would refuse the probe and the registration alike: asking again starts from nothing.
        let again = new == combo
        if again { unregister() }
        var shared = false
        if checksOtherApps {
            var probe: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(new.keyCode), new.carbonModifiers, id, GetApplicationEventTarget(),
                                             OptionBits(kEventHotKeyExclusive), &probe)
            if let probe { UnregisterEventHotKey(probe) }
            shared = status == OSStatus(eventHotKeyExistsErr)
        }
        var fresh: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(new.keyCode), new.carbonModifiers, id, GetApplicationEventTarget(),
                                         OptionBits(kEventHotKeyNoOptions), &fresh)
        guard status == noErr, let fresh else { throw Failure(status: status) }
        unregister()
        reference = fresh
        combo = new
        hold = shared ? .shared : .alone
        return hold
    }

    public func unregister() {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        combo = nil
        hold = .alone
    }

    func installHandler() throws(Failure) {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context, let event else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard id.signature == 0x4D54_524D else { return OSStatus(eventNotHandledErr) }
            let address = UInt(bitPattern: context)
            // Carbon delivers application events on the main thread.
            MainActor.assumeIsolated {
                guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
                Unmanaged<GlobalHotKey>.fromOpaque(pointer).takeUnretainedValue().onPress?()
            }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { throw Failure(status: status) }
    }

    isolated deinit {
        unregister()
        if let handler { RemoveEventHandler(handler) }
    }
}

/// A registrar that never touches the system and answers as `GlobalHotKey` does: a key another app holds (`others`) is
/// taken anyway, `.shared`; a key it is told to refuse is not; the key held alone is not asked for again. Remembers what
/// reached it. For tests and for agent runs (`ctl … hotkey`), where no real key may be registered.
@MainActor
public final class ScriptedHotKeys: HotKeyRegistering {
    /// Keys another app holds.
    public var others: Set<HotKeyCombo>
    /// Keys the system refuses outright, and the failure each one gets.
    public var refusals: [HotKeyCombo: GlobalHotKey.Failure]
    /// What reached the "system", in order.
    public private(set) var asked: [HotKeyCombo] = []
    public private(set) var combo: HotKeyCombo?
    public private(set) var hold = HotKeyHold.alone

    public init(others: Set<HotKeyCombo> = [], refusing refusals: [HotKeyCombo: GlobalHotKey.Failure] = [:]) {
        self.others = others
        self.refusals = refusals
    }

    @discardableResult
    public func register(_ new: HotKeyCombo) throws(GlobalHotKey.Failure) -> HotKeyHold {
        if new == combo, hold == .alone { return .alone }
        asked.append(new)
        if new == combo {
            combo = nil
            hold = .alone
        }
        if let failure = refusals[new] { throw failure }
        combo = new
        hold = others.contains(new) ? .shared : .alone
        return hold
    }

    public func unregister() {
        combo = nil
        hold = .alone
    }
}
