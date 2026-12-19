import Foundation

/// Whether this launch is the first of a newer build, so the island can say the update went in (owner, 2026-12-18).
/// Each launch of a copy that updates keeps its build number (`CFBundleVersion`, a UTC stamp). A newer number than the last
/// launch's is an update that was installed. Without a kept number (the builds before this rule) an update counts when the
/// updater ran in this copy before (Sparkle's `SULastCheckTime`); a first install says nothing, and neither does the same
/// build again or an older one put back by hand.
public enum LaunchBuild {
    // Defaults keys. l10n-scan: off
    public static let key = "ZembilLastLaunchedBuild"
    public static let sparkleLastCheck = "SULastCheckTime"
    // l10n-scan: on

    public static func wasUpdated(last: String?, current: String, updaterRanBefore: Bool) -> Bool {
        guard let now = UInt64(current) else { return false }
        guard let last else { return updaterRanBefore }
        guard let before = UInt64(last) else { return false }
        return now > before
    }

    /// Reads and keeps the number in `defaults`; true when this launch is an update's first.
    public static func note(current: String, in defaults: UserDefaults) -> Bool {
        let updated = wasUpdated(last: defaults.string(forKey: key), current: current, updaterRanBefore: defaults.object(forKey: sparkleLastCheck) != nil)
        if UInt64(current) != nil { defaults.set(current, forKey: key) }
        return updated
    }
}
