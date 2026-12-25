import AppKit
@preconcurrency import Sparkle

/// Sparkle 2 behind `Updater`: its standard window for checks the user asks for, the island for everything that comes
/// by itself (docs/v2/updates.md).
///
/// - Scheduled checks once a day (`SUEnableAutomaticChecks`), downloads in the background and installs on quit
///   (`SUAutomaticallyUpdate`), both from the Info.plist as defaults, the user's choice in Sparkle's own user defaults.
/// - A downloaded update is announced on the island ("Zembil 0.3 is ready"); "Restart Now" uses Sparkle's immediate
///   installation handler, after the app has asked about running commands. While it waits for the quit Sparkle's session
///   stays open and nothing else is checked (`UpdateCoordinator.checkWhenFree` catches up after the restart).
/// - With automatic installing off, a scheduled find is not shown in Sparkle's window either: the island tells it, and
///   "View Update" brings the window, now asked for.
/// - Its windows stand in front of the settings window and the open quake panel (`UpdateWindows`).
/// - Made only when `UpdateMode` is on: agent runs never create it (`made` stays 0).
@MainActor
public final class SparkleUpdater: NSObject, Updater {
    public private(set) var state: UpdateState { didSet { if state != oldValue { onChange?() } } }
    public var onChange: (() -> Void)?
    public var log: ((String) -> Void)?
    /// Opens a release-notes page (the app: NSWorkspace).
    public var openPage: (URL) -> Void = { NSWorkspace.shared.open($0) }
    /// How many were made in this process; agent runs must have none.
    public private(set) static var made = 0

    public let configuration: UpdateConfiguration
    private let bundle: Bundle
    private var updater: SPUUpdater?
    private var driver: SPUStandardUserDriver?
    private var windows: UpdateWindows?
    private var router = UpdateRouter()
    private var installHandler: (() -> Void)?
    /// The development channel's loopback server (nil on the release channel).
    public let server: DevFeedServer?
    /// Where `dev-publish.sh` writes the notes pages of development builds (nil on the release channel).
    private nonisolated let devNotesFolder: URL?
    private var observations: [NSKeyValueObservation] = []
    /// The answer of `probe()`: the newest item the feed offers, or nil with the reason when there is none.
    public var onProbe: ((UpdateItem?, String?) -> Void)?
    private var probing = false
    private var probeAnswer: (UpdateItem?, String?) = (nil, nil)

    public init(configuration: UpdateConfiguration, bundle: Bundle = .main, log: ((String) -> Void)? = nil) {
        self.configuration = configuration
        self.bundle = bundle
        self.log = log
        server = configuration.channel == .development ? DevFeedServer(folder: configuration.devFolder) : nil
        devNotesFolder = configuration.channel == .development ? configuration.devFolder : nil
        state = UpdateState(isEnabled: true, channel: configuration.channel)
        Self.made += 1
        super.init()
    }

    public func start() {
        guard updater == nil else { return }
        if let server {
            server.log = { [weak self] line in Task { @MainActor in self?.log?(line) } }
            server.reservePort()
        }
        let driver = SPUStandardUserDriver(hostBundle: bundle, delegate: self)
        let updater = SPUUpdater(hostBundle: bundle, applicationBundle: bundle, userDriver: driver, delegate: self)
        self.driver = driver
        self.updater = updater
        windows = UpdateWindows()
        do {
            try updater.start()
            log?("updates: \(configuration.channel.rawValue) channel, feed \(updater.feedURL?.absoluteString ?? "-"), automatic=\(updater.automaticallyDownloadsUpdates)")
        } catch {
            // Logged, never an alert: a background app does not stop the user for its own setup.
            log?("updates: Sparkle did not start: \(error.localizedDescription)")
            state.isEnabled = false
        }
        for path in [\SPUUpdater.canCheckForUpdates, \SPUUpdater.sessionInProgress] {
            observations.append(updater.observe(path, options: [.new]) { [weak self] _, _ in
                Task { @MainActor in self?.refresh() }
            })
        }
        refresh()
    }

    private func refresh() {
        guard let updater else { return }
        state.canCheck = state.isEnabled && updater.canCheckForUpdates
        state.sessionInProgress = updater.sessionInProgress
        state.canInstallNow = installHandler != nil
        state.lastCheck = updater.lastUpdateCheckDate
        state.automatic = updater.automaticallyDownloadsUpdates
        state.notice = router.notice
        // While a session runs (Sparkle's window waits for a choice), its download may still come: the feed stays served.
        // A downloaded update that waits for the quit needs nothing more from it, so the socket closes when idle.
        server?.keepOpen = updater.sessionInProgress && installHandler == nil
    }

    public func checkForUpdates() {
        guard let updater, state.isEnabled else { return }
        log?("updates: check (asked)")
        // Sparkle does it only when `NSApp.isActive` is false, and that is true while the quake panel has the keyboard over
        // another app (docs/m0/panel.md): its window would come up without Zembil being the app in front.
        NSApp.activate()
        updater.checkForUpdates()
    }

    public func checkInBackground() {
        guard let updater, state.isEnabled else { return }
        // Sparkle refuses (and only logs) while a session is open; the coordinator waits for it to end.
        guard !updater.sessionInProgress else { return log?("updates: no check in the background, a session is open") ?? () }
        log?("updates: check in the background")
        updater.checkForUpdatesInBackground()
    }

    public func setAutomatic(_ on: Bool) {
        guard let updater else { return }
        updater.automaticallyDownloadsUpdates = on
        log?("updates: automatic=\(updater.automaticallyDownloadsUpdates)")
        refresh()
    }

    public func installNow() -> Bool {
        guard let installHandler else {
            log?("updates: install now, but no installer waits")
            return false
        }
        log?("updates: installing now, Zembil opens again")
        installHandler()
        return true
    }

    /// Looks at the feed without any window, download or install: what it would offer (tests).
    public func probe() {
        // Probe reasons are for tests and logs. l10n-scan: off
        guard let updater, state.isEnabled else { return onProbe?(nil, "not started") ?? () }
        // l10n-scan: on
        probing = true
        probeAnswer = (nil, nil)
        updater.checkForUpdateInformation()
    }

    public func showReleaseNotes() {
        if let page = router.notice?.item.notesPage {
            openPage(page)
        } else if let updater, updater.canCheckForUpdates, updater.sessionInProgress {
            // Sparkle's scheduled session holds the update it found: its window comes forward with the notes.
            checkForUpdates()
        } else {
            log?("updates: no release notes to show")
        }
    }

    /// The release's https page; on the development channel the notes page `dev-publish.sh` wrote next to the feed.
    nonisolated static func item(_ appcast: SUAppcastItem, devNotesFolder: URL? = nil) -> UpdateItem {
        var page = [appcast.fullReleaseNotesURL, appcast.infoURL].compactMap { $0 }.first { $0.scheme?.lowercased() == "https" }
        if page == nil, let devNotesFolder { page = DevChannelNotes.page(build: appcast.versionString, in: devNotesFolder) }
        return UpdateItem(version: appcast.displayVersionString, build: appcast.versionString, notesPage: page)
    }
}

extension SparkleUpdater: SPUUpdaterDelegate {
    /// Release builds read `SUFeedURL`; development builds name the loopback server's port (reserved at start, so the
    /// address stays the same from check to check).
    public func feedURLString(for updater: SPUUpdater) -> String? {
        guard let server, let port = server.port else { return nil }
        return configuration.feedURL(devServerPort: port)?.absoluteString
    }

    public func updater(_ updater: SPUUpdater, mayPerform updateCheck: SPUUpdateCheck) throws {
        // The development feed is served only from now until the check (and a download) are done.
        if let server, server.listen() == nil {
            // Development builds only: the owner reads it in Sparkle's window. l10n-scan: off
            throw NSError(domain: SUSparkleErrorDomain, code: Int(SUError.invalidFeedURLError.rawValue),
                          userInfo: [NSLocalizedDescriptionKey: "The development feed could not be served on 127.0.0.1."])
            // l10n-scan: on
        }
    }

    public func updater(_ updater: SPUUpdater, willDownloadUpdate item: SUAppcastItem, with request: NSMutableURLRequest) {
        guard let server, let url = request.url, url.host == "127.0.0.1", let port = server.listen(),
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        // The socket may have been closed and opened on another port while Sparkle's window waited.
        parts.port = Int(port)
        request.url = parts.url
    }

    public func updaterShouldPromptForPermissionToCheck(forUpdates updater: SPUUpdater) -> Bool { false }

    public func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        log?("updates: found \(item.displayVersionString) (\(item.versionString))")
        if probing { probeAnswer = (Self.item(item, devNotesFolder: devNotesFolder), nil) }
    }

    public func updaterDidNotFindUpdate(_ updater: SPUUpdater) {
        log?("updates: none newer")
        // Probe reasons are for tests and logs. l10n-scan: off
        if probing { probeAnswer = (nil, "none newer") }
        // l10n-scan: on
    }

    public func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem, immediateInstallationBlock: @escaping () -> Void) -> Bool {
        log?("updates: \(item.displayVersionString) (\(item.versionString)) downloaded, installs on quit")
        installHandler = immediateInstallationBlock
        router.readyOnQuit(Self.item(item, devNotesFolder: devNotesFolder))
        refresh()
        // Ours to remind: the island and the menu say it, "Restart Now" runs the handler.
        return true
    }

    public func updater(_ updater: SPUUpdater, didAbortWithError error: any Error) {
        log?("updates: stopped: \(error.localizedDescription)")
    }

    public func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        // The session that held the immediate-installation block is over: the block would do nothing now.
        installHandler = nil
        // The answer comes at the end of the cycle, when Sparkle has written down the check.
        if probing {
            probing = false
            let (item, reason) = probeAnswer
            // Probe reasons are for tests and logs. l10n-scan: off
            onProbe?(item, item == nil ? reason ?? error?.localizedDescription ?? "no answer" : nil)
            // l10n-scan: on
        }
        refresh()
    }

    public func updaterWillRelaunchApplication(_ updater: SPUUpdater) {
        log?("updates: relaunching")
    }
}

extension SparkleUpdater: SPUStandardUserDriverDelegate {
    public nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    public nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        UpdateRouter.windowShowsScheduledUpdates
    }

    public nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        // Only an update Sparkle's installer already holds is installed by a quit; a downloaded one waits for Install.
        let item = Self.item(update, devNotesFolder: devNotesFolder), installing = state.stage == .installing
        MainActor.assumeIsolated {
            router.willShow(item, handledByWindow: handleShowingUpdate, installing: installing)
            refresh()
        }
    }

    public nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        MainActor.assumeIsolated {
            router.settled()
            refresh()
        }
    }

    public nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated {
            router.settled()
            refresh()
        }
    }
}
