import Foundation

/// An update Sparkle found, in plain values (tests make them without Sparkle).
public struct UpdateItem: Equatable, Sendable {
    /// `CFBundleShortVersionString` of the update ("0.3").
    public var version: String
    /// `CFBundleVersion` of the update ("202612181430").
    public var build: String
    /// A page with its notes: the release's page when the appcast has one over https; on the development channel the
    /// notes file `dev-publish.sh` writes next to the feed (`DevChannelNotes`). nil: no page, the notice offers none.
    public var notesPage: URL?

    public init(version: String, build: String, notesPage: URL? = nil) {
        self.version = version
        self.build = build
        self.notesPage = notesPage
    }

    /// How the notice names it: the version, and on the development channel the build too (its builds share a version).
    public func label(_ channel: UpdateChannel?) -> String {
        channel == .development ? "\(version) (\(build))" : version
    }
}

/// What Zembil says about an update by itself (the island, the menu, About), never in a window of its own.
public struct UpdateNotice: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// Downloaded in the background; it is installed when Zembil quits (the default).
        case readyOnQuit
        /// Found by a scheduled check while automatic installing is off: Sparkle's window waits for the user.
        case available
    }

    public var kind: Kind
    public var item: UpdateItem

    public init(_ kind: Kind, _ item: UpdateItem) {
        self.kind = kind
        self.item = item
    }
}

/// The updater as the app sees it.
public struct UpdateState: Equatable, Sendable {
    /// False in agent runs and in builds without a channel: nothing checks, nothing is shown.
    public var isEnabled: Bool
    public var channel: UpdateChannel?
    /// "Check for Updates…" may be chosen now: no check runs, or Sparkle holds a found update its window can bring forward.
    public var canCheck: Bool
    /// Sparkle has a session open (a check, a download, a found update waiting for a choice, or a downloaded update
    /// waiting for the quit). A check in the background can start only without one.
    public var sessionInProgress: Bool
    /// Sparkle's immediate-installation block is held: Restart Now installs the waiting update at once.
    public var canInstallNow: Bool
    public var lastCheck: Date?
    /// "Download and install automatically": Sparkle's own `SUAutomaticallyUpdate`.
    public var automatic: Bool
    public var notice: UpdateNotice?

    public init(isEnabled: Bool, channel: UpdateChannel? = nil, canCheck: Bool = false, sessionInProgress: Bool = false, canInstallNow: Bool = false,
                lastCheck: Date? = nil, automatic: Bool = true, notice: UpdateNotice? = nil) {
        self.isEnabled = isEnabled
        self.channel = channel
        self.canCheck = canCheck
        self.sessionInProgress = sessionInProgress
        self.canInstallNow = canInstallNow
        self.lastCheck = lastCheck
        self.automatic = automatic
        self.notice = notice
    }

    public static let disabled = UpdateState(isEnabled: false)
}

/// The updater behind a protocol, so that tests and agent runs use one that never touches Sparkle or the network.
@MainActor
public protocol Updater: AnyObject {
    var state: UpdateState { get }
    /// Any part of `state` changed.
    var onChange: (() -> Void)? { get set }
    /// Starts the schedule (Sparkle's daily check). Nothing before this.
    func start()
    /// "Check for Updates…": the user asked, so Sparkle's own window shows what it finds.
    func checkForUpdates()
    /// A check without a window, e.g. right after `dev-publish.sh` put a new build in the development feed. Sparkle starts
    /// none while a session is open (`state.sessionInProgress`): `UpdateCoordinator.checkWhenFree` waits for it.
    func checkInBackground()
    func setAutomatic(_ on: Bool)
    /// Installs the update that waits for the quit, now, and opens Zembil again. The app has asked about running commands.
    /// False: nothing was started (no immediate-installation block is held; `state.canInstallNow` said so).
    @discardableResult func installNow() -> Bool
    /// The notes of the update on show: its page, or Sparkle's window when it holds the update. Nothing otherwise (the
    /// notice then offers no Release Notes pill).
    func showReleaseNotes()
}

/// The updater of agent runs and of builds without a channel: no Sparkle object, no check, no connection.
@MainActor
public final class DisabledUpdater: Updater {
    public let reason: String
    public let state = UpdateState.disabled
    public var onChange: (() -> Void)?
    public var log: ((String) -> Void)?

    public init(reason: String, log: ((String) -> Void)? = nil) {
        self.reason = reason
        self.log = log
    }

    // l10n-scan: off (log lines)
    public func start() { log?("updates: off (\(reason))") }
    public func checkForUpdates() { log?("updates: off (\(reason)), no check") }
    public func checkInBackground() {}
    public func setAutomatic(_ on: Bool) { log?("updates: off (\(reason)), automatic=\(on) not stored") }
    public func installNow() -> Bool { false }
    public func showReleaseNotes() {}
    // l10n-scan: on
}

/// A stand-in for tests and pictures: records what it was asked and lets the test say what Sparkle would have found.
@MainActor
public final class FakeUpdater: Updater {
    public private(set) var state: UpdateState { didSet { if state != oldValue { onChange?() } } }
    public var onChange: (() -> Void)?
    public private(set) var calls: [String] = []

    public init(state: UpdateState = UpdateState(isEnabled: true, channel: .release, canCheck: true)) {
        self.state = state
    }

    public func start() { calls.append("start") }
    public func checkForUpdates() { calls.append("check") }
    public func checkInBackground() { calls.append("checkInBackground") }
    public func setAutomatic(_ on: Bool) {
        calls.append("automatic \(on)")
        state.automatic = on
    }
    /// False: the immediate-installation block did not start the installer (a test of the coordinator's answer to it).
    public var installStarts = true

    /// Installs only when the immediate-installation block would be held, as Sparkle's adapter does.
    public func installNow() -> Bool {
        // A test record. l10n-scan: off
        calls.append(state.canInstallNow ? "installNow" : "installNow (nothing held)")
        // l10n-scan: on
        return state.canInstallNow && installStarts
    }
    public func showReleaseNotes() { calls.append("notes") }

    /// What the Sparkle adapter does when it learns about an update (or forgets it).
    public func announce(_ notice: UpdateNotice?) { state.notice = notice }
    public func checked(at date: Date) { state.lastCheck = date }
    /// Sparkle's session opens or closes; `canInstallNow` with it (a downloaded update that waits for the quit holds both).
    public func session(_ open: Bool, canInstallNow: Bool = false) {
        state.sessionInProgress = open
        state.canCheck = !open
        state.canInstallNow = canInstallNow
    }
}

public enum Updaters {
    /// The updater for this process: Sparkle's only when `mode` is on.
    @MainActor
    public static func make(_ mode: UpdateMode, bundle: Bundle = .main, log: ((String) -> Void)? = nil) -> any Updater {
        switch mode {
        case let .off(reason): return DisabledUpdater(reason: reason, log: log)
        case let .on(configuration): return SparkleUpdater(configuration: configuration, bundle: bundle, log: log)
        }
    }
}
