/// Zembil's bundle identifier and the ones it had before (docs/v2/settings.md, "The move to works.halil.zembil").
///
/// The identifier names the app's preference domain, its login item and the code requirement its keychain items trust. The
/// support folders, the one-copy lock and the keychain service names are named after Zembil, not after the identifier,
/// so they stay where they are when it changes.
public enum ZembilIdentity {
    // Bundle identifiers, not words. l10n-scan: off
    /// The identifier since the first public release, 1.0.0 (`bundle/Info.plist`).
    public static let bundleID = "works.halil.zembil"
    /// Zembil's earlier identifiers, newest first: the development builds before 1.0.0.
    public static let earlierIDs = ["works.halil.terminal.preview"]
    // l10n-scan: on
}
