import Foundation

/// Where a build looks for its updates; chosen when it is packaged (`scripts/bundle.sh`, `CHANNEL=`), written to its Info.plist.
public enum UpdateChannel: String, Sendable, CaseIterable {
    /// Public releases: the appcast on the website, notarised DMG and zip on GitHub Releases.
    case release
    /// The owner's own builds: `scripts/dev-publish.sh` puts them in a folder on this Mac (docs/v2/updates.md).
    case development
}

/// The Info.plist keys the scripts write. `SU…` are Sparkle's own.
public enum UpdateInfoKey {
    public static let channel = "ZembilUpdateChannel"
    /// The development feed's folder when it is not the default one (tests and a second copy).
    public static let devFeedFolder = "ZembilDevFeedFolder"
    public static let feedURL = "SUFeedURL"
    public static let publicKey = "SUPublicEDKey"
}

/// What a packaged build knows about its updates.
public struct UpdateConfiguration: Equatable, Sendable {
    /// The release channel's appcast (decision 0007: the site on GitHub Pages).
    public static let releaseFeed = URL(string: "https://zembil.halil.works/appcast.xml")!
    /// The EdDSA public key every update must be signed for; its private half is in the owner's keychain (account "zembil").
    // A key. l10n-scan: off
    public static let publicKey = "226ZXy2XK/kIYBk3N3rRtwTaT2QY88sMs/zJ9KjjCJk="
    // l10n-scan: on
    /// The development feed's file name inside its folder.
    public static let devFeedName = "appcast.xml"

    public var channel: UpdateChannel
    /// Release: the feed in the Info.plist (`SUFeedURL`).
    public var releaseFeed: URL?
    /// Development: the folder `dev-publish.sh` writes and the loopback server reads.
    public var devFolder: URL

    public init(channel: UpdateChannel, releaseFeed: URL? = nil, devFolder: URL) {
        self.channel = channel
        self.releaseFeed = releaseFeed
        self.devFolder = devFolder
    }

    /// Read from a packaged build's Info.plist; nil when it names no channel (a `swift run`, a test, an old package).
    public init?(info: [String: Any], home: URL) {
        guard let raw = info[UpdateInfoKey.channel] as? String, let channel = UpdateChannel(rawValue: raw) else { return nil }
        self.channel = channel
        releaseFeed = (info[UpdateInfoKey.feedURL] as? String).flatMap(URL.init(string:))
        if let folder = info[UpdateInfoKey.devFeedFolder] as? String, folder.hasPrefix("/") {
            devFolder = URL(fileURLWithPath: folder, isDirectory: true)
        } else {
            devFolder = Self.defaultDevFolder(home: home)
        }
    }

    /// `~/Library/Application Support/Zembil/DevChannel/`: what `dev-publish.sh` writes by default.
    public static func defaultDevFolder(home: URL) -> URL {
        // A path. l10n-scan: off
        home.appendingPathComponent("Library/Application Support/Zembil/DevChannel", isDirectory: true)
        // l10n-scan: on
    }

    /// Where Sparkle reads the appcast. Release: the website. Development: the loopback server on `port`, which serves the
    /// folder (Sparkle takes only http and https for the archives, so a file URL is not enough; docs/v2/updates.md).
    public func feedURL(devServerPort port: UInt16?) -> URL? {
        switch channel {
        case .release: return releaseFeed ?? Self.releaseFeed
        case .development: return port.map { URL(string: "http://127.0.0.1:\($0)/\(Self.devFeedName)")! }
        }
    }
}

/// The notes page of a development build: `scripts/dev-publish.sh` writes `notes-<build>.html` next to the feed, and the
/// island's Release Notes pill opens it (Sparkle's window shows the feed's own notes; it cannot while an update waits).
public enum DevChannelNotes {
    // A file name. l10n-scan: off
    public static func fileName(build: String) -> String { "notes-\(build).html" }
    // l10n-scan: on

    /// The page of `build` in `folder`, when `dev-publish.sh` wrote one.
    public static func page(build: String, in folder: URL) -> URL? {
        guard !build.isEmpty, build.allSatisfy(\.isASCII), build.allSatisfy(\.isNumber) else { return nil }
        let url = folder.appendingPathComponent(fileName(build: build), isDirectory: false)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}

/// Whether this process runs the updater at all.
public enum UpdateMode: Equatable, Sendable {
    case on(UpdateConfiguration)
    /// Why not, for the log.
    case off(String)

    /// Agent runs (`--no-hotkey`, or a copy that listens to a ctl target) never check, download or open a connection; a
    /// build that names no channel has nothing to check either. `agentRun` is the app's own answer (`AppController.agentRun`);
    /// the arguments are looked at as well, a second guard that does not depend on how the app parsed them.
    public static func resolve(agentRun: Bool, arguments: [String], info: [String: Any]?, home: URL) -> UpdateMode {
        // l10n-scan: off (reasons for the log)
        if agentRun || arguments.contains("--no-hotkey") || arguments.contains("--ctl-target") { return .off("agent run") }
        guard let info else { return .off("no Info.plist") }
        guard let configuration = UpdateConfiguration(info: info, home: home) else { return .off("no update channel in this build") }
        guard (info[UpdateInfoKey.publicKey] as? String)?.isEmpty == false else { return .off("no public key in this build") }
        // l10n-scan: on
        return .on(configuration)
    }

    public var isOn: Bool { if case .on = self { true } else { false } }
}
