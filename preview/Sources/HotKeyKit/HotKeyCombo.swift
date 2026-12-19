import AppKit
import Carbon.HIToolbox

/// A key plus modifiers, as the user records it and as it is stored in UserDefaults.
public struct HotKeyCombo: Hashable, Sendable {
    public struct Modifiers: OptionSet, Sendable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let command = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let control = Modifiers(rawValue: 4)
        public static let shift = Modifiers(rawValue: 8)
    }

    public enum Problem: Error, Equatable, Sendable {
        /// A plain or shifted typing key: it could no longer be typed anywhere.
        case needsModifier
        /// Escape cancels the recorder, and a bare modifier is not a key.
        case notAKey
    }

    public var keyCode: Int
    public var modifiers: Modifiers

    public init(keyCode: Int, modifiers: Modifiers = []) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    /// Zembil's default since 2026-12-18: the key the owner used with Tabby, which Zembil replaces (docs/v2/hotkey.md).
    public static let f1 = HotKeyCombo(keyCode: kVK_F1)
    /// The default before that, and the way out when another app holds F1. A stored plain F2 counts as the old default once
    /// (`HotKeyLaunch`): a deliberate plain F2 cannot be told apart from it.
    public static let f2 = HotKeyCombo(keyCode: kVK_F2)
    /// The key a fresh Zembil uses, and the one "Use F1" in the settings goes back to.
    public static let standard = f1

    private static let functionKeys: [Int: String] = [
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
        kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13",
        kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]
    private static let namedKeys: [Int: String] = [
        kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟", kVK_ANSI_KeypadEnter: "⌤", kVK_Escape: "⎋",
    ]
    private static let modifierKeys: Set<Int> = [
        kVK_Command, kVK_RightCommand, kVK_Option, kVK_RightOption, kVK_Control, kVK_RightControl,
        kVK_Shift, kVK_RightShift, kVK_CapsLock, kVK_Function,
    ]

    public var isFunctionKey: Bool { Self.functionKeys[keyCode] != nil }

    /// Function keys are fine bare; anything else needs ⌘, ⌥ or ⌃ (⇧ alone still types).
    public var problem: Problem? {
        if Self.modifierKeys.contains(keyCode) || (keyCode == kVK_Escape && modifiers.isEmpty) { return .notAKey }
        if isFunctionKey || !modifiers.isDisjoint(with: [.command, .option, .control]) { return nil }
        return .needsModifier
    }

    var carbonModifiers: UInt32 {
        var out = 0
        if modifiers.contains(.command) { out |= cmdKey }
        if modifiers.contains(.option) { out |= optionKey }
        if modifiers.contains(.control) { out |= controlKey }
        if modifiers.contains(.shift) { out |= shiftKey }
        return UInt32(out)
    }

    public static func symbols(for modifiers: Modifiers) -> String {
        (modifiers.contains(.control) ? "⌃" : "") + (modifiers.contains(.option) ? "⌥" : "")
            + (modifiers.contains(.shift) ? "⇧" : "") + (modifiers.contains(.command) ? "⌘" : "")
    }

    /// For menus and key caps: "F1", "⌃⌥Space", "⌘Ğ" (letters follow the current keyboard layout; the space bar has its name in the app's language).
    @MainActor public var label: String {
        let key = Self.functionKeys[keyCode] ?? Self.namedKeys[keyCode] ?? (keyCode == kVK_Space ? HotKeyKitStrings.space : nil) ?? Self.character(for: keyCode) ?? "#\(keyCode)"
        return Self.symbols(for: modifiers) + key
    }

    @MainActor private static func character(for keyCode: Int) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        var dead: UInt32 = 0
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { bytes -> OSStatus in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return -1 }
            return UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                  OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, buffer.count, &length, &buffer)
        }
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: buffer, count: length).uppercased(with: Locale(identifier: "tr_TR"))
    }

    public init?(event: NSEvent) {
        guard event.type == .keyDown else { return nil }
        self.init(keyCode: Int(event.keyCode), modifiers: Modifiers(event.modifierFlags))
    }

    // MARK: UserDefaults form

    public init?(stored: Any?) {
        guard let values = stored as? [String: Int], let keyCode = values["keyCode"], (0 ... 0x7F).contains(keyCode) else { return nil }
        self.init(keyCode: keyCode, modifiers: Modifiers(rawValue: (values["modifiers"] ?? 0) & 0xF))
        if problem != nil { return nil }
    }

    public var stored: [String: Int] { ["keyCode": keyCode, "modifiers": modifiers.rawValue] }
}

public extension HotKeyCombo.Modifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.command) { insert(.command) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.shift) { insert(.shift) }
    }
}
