import CoreFoundation
import Foundation
import IdentityKit

/// Where the ledger keeps its two notes: Zembil's own defaults in the app, a dictionary in tests.
public protocol LoginItemNotes: AnyObject {
    func string(forKey key: String) -> String?
    func bool(forKey key: String) -> Bool
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: LoginItemNotes {}

/// The one-time carry-over of the login item when Zembil's bundle identifier changes.
///
/// The system's login item belongs to a bundle identifier (with the app's location and signing team; docs/v2/settings.md).
/// When Zembil moves from `works.halil.terminal.preview` to `works.halil.zembil`, the new identifier is not a login item,
/// though the user had turned it on. So every reading of the status is noted in Zembil's own defaults: the identifier that
/// had it on (`loginItem.registeredBy`), or nothing while it is off. On the first launch under a new identifier, if an
/// earlier identifier's defaults say it was on and this one is off, Zembil registers once (`loginItem.carriedOver` keeps
/// it to once, whatever comes of it). "Off" is any status but on: a main app that was never registered reads `notFound`
/// (measured), one that was turned off or removed reads `notRegistered`. A user who turned it off, here or in System
/// Settings, has no note, and nothing is registered for them. Machine state: never in a settings file.
///
/// In the app the note usually arrives with the settings: `SettingsMove` (IdentityKit) copies the earlier domain into the
/// new one at launch, before this runs, so the new domain's own note names the earlier identifier. Reading the earlier
/// domain is the fallback for a new domain that kept settings of its own.
@MainActor
public final class LoginItemLedger {
    // Defaults keys, not words. l10n-scan: off
    public enum Key {
        public static let registeredBy = "loginItem.registeredBy"
        public static let carriedOver = "loginItem.carriedOver"
    }
    // l10n-scan: on

    /// Zembil's earlier bundle identifiers, newest first (`ZembilIdentity`).
    public static let earlierIDs = ZembilIdentity.earlierIDs

    private let notes: any LoginItemNotes
    private let bundleID: String
    private let earlier: [String]
    private let readEarlier: (_ bundleID: String) -> String?

    /// `readEarlier` reads `registeredBy` from an earlier identifier's defaults (read only); the default asks
    /// CFPreferences for that application's domain.
    public init(notes: any LoginItemNotes, bundleID: String, earlierIDs: [String] = LoginItemLedger.earlierIDs,
                readEarlier: @escaping (String) -> String? = LoginItemLedger.registeredBy(inDomain:)) {
        self.notes = notes
        self.bundleID = bundleID
        earlier = earlierIDs.filter { $0 != bundleID }
        self.readEarlier = readEarlier
    }

    /// The app's ledger, in Zembil's own defaults: only beside the system's login item. One in memory (an agent run, also
    /// one started with `--ctl-target` alone) reads "off" for itself and would write that into the app's real defaults,
    /// deleting the very note a later carry-over needs.
    public static func forApp(_ service: any LoginItemService, bundleID: String?,
                              notes: any LoginItemNotes = UserDefaults.standard) -> LoginItemLedger? {
        guard service.isSystem, let bundleID else { return nil }
        return LoginItemLedger(notes: notes, bundleID: bundleID)
    }

    /// After every reading or turn: who has it on now.
    public func note(_ status: LoginItemStatus) {
        let now = status.isOn ? bundleID : nil
        if notes.string(forKey: Key.registeredBy) != now { notes.set(now, forKey: Key.registeredBy) }
    }

    /// The earlier identifier whose login item this launch should carry over, or nil. Asks nothing of the system.
    /// `status` is this identifier's: anything but on (a new identifier reads `notFound`) may be carried over to.
    public func carryOverFrom(status: LoginItemStatus) -> String? {
        guard !status.isOn, !notes.bool(forKey: Key.carriedOver) else { return nil }
        let own = notes.string(forKey: Key.registeredBy)
        // Defaults copied over from the earlier identifier bring its note along.
        if let own, earlier.contains(own) { return own }
        // This identifier had it on and is off now: the user removed it in System Settings. Nothing is registered.
        guard own == nil else { return nil }
        return earlier.first { readEarlier($0) == $0 }
    }

    /// At launch, before the first `note`: registers once when an earlier identifier had the login item on. Returns the
    /// identifier it came from, nil when there was nothing to carry over.
    @discardableResult
    public func carryOver(_ preference: LoginItemPreference) -> String? {
        guard let from = carryOverFrom(status: preference.status) else { return nil }
        notes.set(true, forKey: Key.carriedOver)
        preference.turn(true)
        return from
    }

    /// `registeredBy` in another application's defaults, without writing anything there.
    public nonisolated static func registeredBy(inDomain id: String) -> String? {
        CFPreferencesCopyAppValue(Key.registeredBy as CFString, id as CFString) as? String
    }
}
