import Foundation

/// Sparkle's callbacks decided without Sparkle (pure and tested): who shows a found update, and what the notice is.
public struct UpdateRouter: Equatable, Sendable {
    public private(set) var notice: UpdateNotice?

    public init() {}

    /// Does Sparkle's own window show an update that a scheduled check found? Never: Zembil lives in the background and a
    /// window that comes up by itself would take the keys from whatever is being typed. The island says it instead
    /// (Sparkle's "gentle scheduled update reminders"). A check the user asked for always uses the window.
    public static let windowShowsScheduledUpdates = false

    /// Sparkle is about to show `item`; `handledByWindow` false means it is ours to show. `installing`: Sparkle's installer
    /// already holds it and installs it when Zembil quits (`SPUUserUpdateStageInstalling`). An update that is only
    /// downloaded (`…StageDownloaded`) is not installed by a quit: it is "available", and Sparkle's window installs it.
    public mutating func willShow(_ item: UpdateItem, handledByWindow: Bool, installing: Bool) {
        guard !handledByWindow else { return }
        if let notice, notice.kind == .readyOnQuit, notice.item == item { return }
        notice = UpdateNotice(installing ? .readyOnQuit : .available, item)
    }

    /// Downloaded in the background and set to be installed when Zembil quits.
    public mutating func readyOnQuit(_ item: UpdateItem) {
        notice = UpdateNotice(.readyOnQuit, item)
    }

    /// The user looked at Sparkle's window, put the notice away, or the session ended. A notice of an update that waits
    /// for the quit stays: it is still true.
    public mutating func settled() {
        if notice?.kind == .available { notice = nil }
    }
}

/// A pill of the island's notice.
public enum UpdateActionID: String, Sendable, CaseIterable {
    case restart, notes, view, later
}

/// The words of the island's notice. The island caps the headline at 48 characters and the line at 32.
public struct UpdateIslandWords: Equatable, Sendable {
    public var headline: String
    public var line: String
    public var actions: [(id: UpdateActionID, title: String)]

    public static func == (a: Self, b: Self) -> Bool {
        a.headline == b.headline && a.line == b.line && a.actions.map(\.id) == b.actions.map(\.id) && a.actions.map(\.title) == b.actions.map(\.title)
    }

    /// - Parameters:
    ///   - newerFollows: the development feed has a newer build than the one that waits for the quit; it comes after the
    ///     restart (Sparkle checks nothing while one waits).
    public init(_ notice: UpdateNotice, channel: UpdateChannel? = nil, newerFollows: Bool = false) {
        let name = notice.item.label(channel)
        switch notice.kind {
        case .readyOnQuit:
            headline = UpdateKitStrings.ready(name)
            line = newerFollows ? UpdateKitStrings.newerFollows : UpdateKitStrings.installsOnQuit
            // Release Notes only when there is a page: while an update waits for the quit Sparkle's window cannot show it.
            actions = [(.restart, UpdateKitStrings.restartNow),
                       notice.item.notesPage == nil ? (.later, UpdateKitStrings.later) : (.notes, UpdateKitStrings.releaseNotes)]
        case .available:
            headline = UpdateKitStrings.available(name)
            line = UpdateKitStrings.installWhenYouLike
            actions = [(.view, UpdateKitStrings.viewUpdate), (.later, UpdateKitStrings.later)]
        }
    }
}

/// Between the updater and the rest of the app: the island's notice and its pills, Restart Now and the question before it.
/// The app gives it closures; tests give it fakes.
@MainActor
public final class UpdateCoordinator {
    public let updater: any Updater
    /// How many commands run in Zembil's tabs now.
    public var runningCommands: () -> Int = { 0 }
    /// The question before a restart that ends running commands (the app's quit question, with "Restart Anyway"). True: go on.
    public var confirmRestart: (Int) -> Bool = { _ in true }
    /// The island shows the notice (headline, line, pills) / puts it away.
    public var showNotice: ((UpdateIslandWords) -> Void)?
    public var clearNotice: (() -> Void)?
    /// The state changed: the menu and About read it again.
    public var onChange: (() -> Void)?
    /// How long the notice stays on the island; it lives on in the menu and in About.
    public var islandSeconds: Double = 60
    /// While the panel is open the island is hidden: a notice waits for it to close.
    public var isPanelOpen = false { didSet { if !isPanelOpen, oldValue { showPending() } } }

    /// Restart Now was answered and Sparkle's installer started: the quit that the install starts does not ask a second
    /// time. It holds for a minute only, and a cancelled quit (unsaved edits in the card, the quit question) ends it, so
    /// that a later quit is asked again (`quitAsks`).
    public var relaunchConfirmed: Bool { confirmedAt.map { now().timeIntervalSince($0) < 60 } ?? false }
    private var confirmedAt: Date?
    /// Log lines (the app's life log).
    public var log: ((String) -> Void)?
    /// A check in the background is owed (`checkWhenFree`) and waits for Sparkle's session to close.
    public private(set) var owesCheck = false
    /// The development feed has a build newer than the one that waits for the quit (`devPublished`).
    public private(set) var newerFollows = false
    /// The clock of `relaunchConfirmed`; tests move it.
    public var now: () -> Date = Date.init
    /// The notice the island was given last (a new notice of the same update is not shown again).
    public private(set) var shown: UpdateNotice?
    private var pending: UpdateNotice?
    private var clearTask: Task<Void, Never>?

    public init(updater: any Updater) {
        self.updater = updater
        updater.onChange = { [weak self] in self?.updaterChanged() }
    }

    public var state: UpdateState { updater.state }

    private func updaterChanged() {
        let notice = updater.state.notice
        if notice != shown {
            newerFollows = false
            if let notice {
                show(notice)
            } else {
                pending = nil
                shown = nil
                clearTask?.cancel()
                clearNotice?()
            }
        }
        runOwedCheck()
        onChange?()
    }

    private func show(_ notice: UpdateNotice) {
        if isPanelOpen { pending = notice } else { present(notice) }
    }

    private func showPending() {
        guard let pending, pending == updater.state.notice else { return }
        self.pending = nil
        present(pending)
    }

    private func present(_ notice: UpdateNotice) {
        shown = notice
        showNotice?(UpdateIslandWords(notice, channel: updater.state.channel, newerFollows: newerFollows))
        clearTask?.cancel()
        let seconds = islandSeconds
        clearTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.clearNotice?()
        }
    }

    /// A pill of the island's notice, or the same choice from the menu or About.
    public func perform(_ action: UpdateActionID) {
        switch action {
        case .restart: restartNow()
        case .notes: updater.showReleaseNotes()
        case .view: putNoticeAway(); updater.checkForUpdates()
        case .later: putNoticeAway()
        }
    }

    /// Installs the waiting update now. A relaunch ends the shells, so with commands running it asks first.
    /// Without Sparkle's immediate-installation block (the update came through Sparkle's scheduled session) Sparkle's
    /// window shows it with its own Install button, and the quit that follows asks as any quit does.
    public func restartNow() {
        guard updater.state.canInstallNow else {
            putNoticeAway()
            // l10n-scan: off (a log line)
            log?("updates: Restart Now without an installer that waits; Sparkle's window shows the update")
            // l10n-scan: on
            updater.checkForUpdates()
            return
        }
        let running = runningCommands()
        if running > 0, !confirmRestart(running) { return }
        putNoticeAway()
        confirmedAt = now()
        if !updater.installNow() { confirmedAt = nil }
    }

    private func putNoticeAway() {
        clearTask?.cancel()
        clearNotice?()
    }

    /// Does a quit with `running` commands ask first? Not when Restart Now has asked and its installer quits Zembil.
    public func quitAsks(running: Int) -> Bool { running > 0 && !relaunchConfirmed }

    /// The quit was cancelled after all (unsaved edits in the card, the quit question): the next quit asks again.
    public func quitCancelled() { confirmedAt = nil }

    // MARK: checks in the background (the development channel)

    /// Checks in the background as soon as Sparkle can: now, or when its open session ends. Development copies call it at
    /// start (a build published while Zembil waited for the quit, or was not running, comes in then) and after every
    /// `dev-publish.sh` ping. Sparkle starts no check while a session is open: one that holds a downloaded update stays
    /// open until the quit, so the owed check runs after the restart, by the start's own call.
    public func checkWhenFree(_ why: String) {
        guard updater.state.isEnabled else { return }
        owesCheck = true
        // l10n-scan: off (log lines)
        if updater.state.sessionInProgress { log?("updates: \(why): Sparkle is busy, it looks when its session ends") }
        // l10n-scan: on
        runOwedCheck()
    }

    private func runOwedCheck() {
        guard owesCheck, updater.state.isEnabled, !updater.state.sessionInProgress else { return }
        owesCheck = false
        updater.checkInBackground()
    }

    /// `dev-publish.sh` put a new build in the development feed. While a downloaded one waits for the quit Sparkle cannot
    /// look; the island says it again, with the newer build coming after the restart.
    public func devPublished() {
        if let notice = updater.state.notice, notice.kind == .readyOnQuit, updater.state.sessionInProgress {
            newerFollows = true
            // l10n-scan: off (a log line)
            log?("updates: dev-publish: \(notice.item.label(.development)) waits for the quit; the newer build comes after the restart")
            // l10n-scan: on
            show(notice)
        }
        checkWhenFree("dev-publish")
    }
}
