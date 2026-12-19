import AboutKit
import AppKit
import NotchKit
import SettingsKit
import SoundKit
import UpdateKit
import ZembilMenuKit
import notify

/// In-app updates (docs/v2/updates.md): Sparkle through `UpdateKit`. A scheduled find or a finished download is a calm
/// notice on the island, never a window by itself; "Check for Updates…" (menu, About) uses Sparkle's own window.
/// Agent runs (`--no-hotkey`, `--ctl-target`) get the disabled updater: no check, no connection.
extension AppController {
    /// The island item that carries the update notice; it is no tab's.
    static let updateNoticeTab = "update"
    /// What `scripts/dev-publish.sh` posts (`notifyutil -p`) after it put a build in the development feed.
    static let devPublishedNotification = "works.halil.zembil.devchannel.published"

    /// The island item that says an update went in (the first launch of a newer build).
    static let updatedNoticeTab = "updated"

    func setUpUpdates() {
        let mode = UpdateMode.resolve(agentRun: agentRun, arguments: CommandLine.arguments, info: Bundle.main.infoDictionary,
                                      home: FileManager.default.homeDirectoryForCurrentUser)
        if case let .on(configuration) = mode { noteUpdatedLaunch(configuration) }
        let updater = Updaters.make(mode, log: { Log.life($0) })
        let coordinator = makeUpdateCoordinator(updater)
        coordinator.confirmRestart = { [weak self] running in self?.confirmStoppingCommands(running, restart: true) ?? false }
        updater.start()
        if case let .on(configuration) = mode, configuration.channel == .development {
            listenForDevPublish()
            // The feed is on this Mac: look at once. A build published while Zembil was not running, or while the one
            // before it waited for the quit (Sparkle checks nothing then), comes in now rather than on tomorrow's check.
            coordinator.checkWhenFree("start")
        }
    }

    private func makeUpdateCoordinator(_ updater: any Updater) -> UpdateCoordinator {
        let coordinator = UpdateCoordinator(updater: updater)
        coordinator.log = { Log.life($0) }
        coordinator.runningCommands = { [weak self] in self?.runningCount ?? 0 }
        coordinator.showNotice = { [weak self] words in self?.showUpdateNotice(words) }
        coordinator.clearNotice = { [weak self] in self?.island.clear(tab: Self.updateNoticeTab) }
        coordinator.onChange = { [weak self] in self?.updatesChanged() }
        updates = coordinator
        return coordinator
    }

    /// Agent runs only (`ctl updates fake ready|available|busy|none [version]`): a stand-in updater (`FakeUpdater`, never
    /// Sparkle, never the network) that says what Sparkle would have, so the panel's row, the classic menu's items, About
    /// and the island's notice can be drawn and pressed. Restart Now never asks (no alert in an agent run) and installs
    /// nothing: the stand-in records it.
    func fakeUpdates(_ words: [String]) -> String {
        // l10n-scan: off (ctl answers and made-up versions)
        guard agentRun else { return "updates fake: agent runs only" }
        let fake: FakeUpdater
        if let existing = updates?.updater as? FakeUpdater {
            fake = existing
        } else {
            fake = FakeUpdater()
            makeUpdateCoordinator(fake).confirmRestart = { _ in false }
        }
        let item = UpdateItem(version: words.dropFirst().first ?? "0.3", build: "202612181430")
        switch words.first {
        case "ready":
            fake.session(true, canInstallNow: true)
            fake.announce(UpdateNotice(.readyOnQuit, item))
        case "available":
            fake.session(false)
            fake.announce(UpdateNotice(.available, item))
        case "busy":
            fake.announce(nil)
            fake.session(true)
        default:
            fake.announce(nil)
            fake.session(false)
        }
        updatesChanged()
        return "updates fake \(words.first ?? "none"): calls=\(fake.calls)"
        // l10n-scan: on
    }

    /// The first launch of a newer build: "Zembil updated" with the version on the island (owner, 2026-12-18), and Release
    /// Notes when the development feed has the build's page. Only a copy that updates (never an agent run) keeps the number.
    private func noteUpdatedLaunch(_ configuration: UpdateConfiguration) {
        let info = Bundle.main.infoDictionary
        guard let build = info?["CFBundleVersion"] as? String, LaunchBuild.note(current: build, in: .standard) else { return }
        let item = UpdateItem(version: info?["CFBundleShortVersionString"] as? String ?? "", build: build)
        let notes = configuration.channel == .development ? DevChannelNotes.page(build: build, in: configuration.devFolder) : nil
        updatedNotesPage = notes
        Log.life("updates: updated to \(item.label(configuration.channel))")
        // A moment after the launch, when the island is up.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self else { return }
            self.island.show(.done, tab: Self.updatedNoticeTab, name: item.label(configuration.channel), text: "", headline: UpdateKitStrings.updated,
                             actions: notes == nil ? [] : [NotchAction(id: UpdateActionID.notes.rawValue, title: UpdateKitStrings.releaseNotes)])
        }
    }

    /// A pill of the "Zembil updated" notice: Release Notes opens the build's page.
    func updatedNoticeAction(_ id: String) {
        island.clear(tab: Self.updatedNoticeTab)
        if id == UpdateActionID.notes.rawValue, let page = updatedNotesPage { NSWorkspace.shared.open(page) }
    }

    /// The island's notice: a result with two pills, the line under the headline in the name's place.
    /// It plays the update's sound (owner, 2026-12-19), under the sounds' own rules (the switch, the mute, launch quiet).
    private func showUpdateNotice(_ words: UpdateIslandWords) {
        island.show(.done, tab: Self.updateNoticeTab, name: words.line, text: "", headline: words.headline,
                    actions: words.actions.map { NotchAction(id: $0.id.rawValue, title: $0.title) })
        sounds.receive(SoundOccurrence(.updateReady, source: SoundOccurrence.updates))
    }

    /// A pill of the notice.
    func updateAction(_ id: String) {
        guard let action = UpdateActionID(rawValue: id) else { return }
        updates?.perform(action)
    }

    /// A click on the notice itself (or its line in the menu): the settings window's About, where the update waits with
    /// its button.
    func openUpdateNotice() {
        island?.clear(tab: Self.updateNoticeTab)
        showAbout()
    }

    func updatesChanged() {
        // The menu bar panel's row and "Check for Updates…" follow at once while it is open.
        statusMenu.setNeedsUpdate()
        // About's rows; the pane asks the page's height again when they come or go (`onLayoutChange`).
        aboutPage?.update = aboutUpdate
    }

    /// What About shows; nil (no rows) when nothing checks for updates in this copy.
    var aboutUpdate: AboutUpdate? {
        guard let state = updates?.state, state.isEnabled else { return nil }
        let ready = state.notice.flatMap { $0.kind == .readyOnQuit ? $0.item.label(state.channel) : nil }
        return AboutUpdate(lastCheck: state.lastCheck, checking: !state.canCheck && ready == nil, automatic: state.automatic, ready: ready)
    }

    func aboutUpdateAction(_ action: AboutUpdateAction) {
        switch action {
        case .check: updates?.updater.checkForUpdates()
        case .restart: updates?.restartNow()
        case let .automatic(on): updates?.updater.setAutomatic(on)
        }
    }

    /// For the menu bar panel and the classic menu: nil hides the update's row and items. The words are the island's
    /// (the panel's row: "Zembil 0.3 is ready" with Restart Now) and the menu's own ("Restart to Install Zembil 0.3").
    var menuUpdate: ZembilMenuUpdate? {
        guard let state = updates?.state, state.isEnabled else { return nil }
        let notice = state.notice.map { notice -> ZembilMenuUpdate.Notice in
            let name = notice.item.label(state.channel)
            switch notice.kind {
            case .readyOnQuit:
                return ZembilMenuUpdate.Notice(kind: .ready, headline: UpdateKitStrings.ready(name),
                                               detail: updates?.newerFollows == true ? UpdateKitStrings.newerFollows : UpdateKitStrings.installsOnQuit,
                                               button: UpdateKitStrings.restartNow, menuTitle: UpdateKitStrings.restartToInstall(name))
            case .available:
                // The island's own words; the item brings Sparkle's window with the update (View Update).
                return ZembilMenuUpdate.Notice(kind: .available, headline: UpdateKitStrings.available(name), detail: UpdateKitStrings.installWhenYouLike,
                                               button: UpdateKitStrings.viewUpdate, menuTitle: UpdateKitStrings.available(name))
            }
        }
        return ZembilMenuUpdate(check: UpdateKitStrings.checkForUpdates, canCheck: state.canCheck, notice: notice)
    }

    /// The quit question, also before Restart Now: a relaunch ends the shells too.
    func confirmStoppingCommands(_ running: Int, restart: Bool) -> Bool {
        let alert = stoppingCommandsAlert(running, restart: restart)
        NSApp.activate()
        return answer(alert.runModal(), to: alert)
    }

    /// The question itself, made but not shown: its words, Cancel first, the destructive button second, and under them
    /// the box "Bring back tabs when Zembil opens": the setting itself, in the setting's own words (docs/v2/tabs.md,
    /// "Restoring tabs").
    func stoppingCommandsAlert(_ running: Int, restart: Bool) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = TerminalPreviewStrings.stillRunning(running)
        alert.informativeText = restart ? UpdateKitStrings.restartStopsThem : TerminalPreviewStrings.quitStopsThem
        alert.addButton(withTitle: TerminalPreviewStrings.cancel)
        alert.addButton(withTitle: restart ? UpdateKitStrings.restartAnyway : TerminalPreviewStrings.quitAnyway).hasDestructiveAction = true
        alert.showsSuppressionButton = true
        if let box = alert.suppressionButton {
            box.title = SettingsKitStrings.restoreTabs
            box.state = settings.model.restoreTabs ? .on : .off
        }
        return alert
    }

    /// Whether to quit (or restart). The box counts only then: Cancel leaves the setting, and the session, as they were.
    func answer(_ response: NSApplication.ModalResponse, to alert: NSAlert) -> Bool {
        let quits = response == .alertSecondButtonReturn
        if quits { takeBringBackChoice(of: alert) }
        return quits
    }

    /// The box as the user left it becomes the setting.
    func takeBringBackChoice(of alert: NSAlert) {
        guard let box = alert.suppressionButton else { return }
        let on = box.state == .on
        if settings.model.restoreTabs != on { settings.model.restoreTabs = on }
    }

    /// Development builds: `dev-publish.sh` says when a new build is in the feed, and Zembil looks at once, in the
    /// background (it downloads, and the island says when it is ready). A Darwin notification carries no data. While a
    /// downloaded build waits for the quit Sparkle cannot look: the island says so, and the copy looks after the restart.
    private func listenForDevPublish() {
        var token: Int32 = 0
        let status = notify_register_dispatch(Self.devPublishedNotification, &token, .main) { [weak self] _ in
            MainActor.assumeIsolated {
                Log.life("updates: dev-publish said there is a new build")
                self?.updates?.devPublished()
            }
        }
        Log.life("updates: listening for dev-publish (\(status == NOTIFY_STATUS_OK ? "ok" : "status \(status)"))")
    }

    /// For `ctl preview updates`: the state, without the network.
    var updatesState: String {
        guard let state = updates?.state else { return "updates: -" }
        let notice = state.notice.map { "\($0.kind == .readyOnQuit ? "ready" : "available") \($0.item.version) (\($0.item.build))" } ?? "-"
        return "updates: enabled=\(state.isEnabled) channel=\(state.channel?.rawValue ?? "-") canCheck=\(state.canCheck) session=\(state.sessionInProgress)"
            + " canInstallNow=\(state.canInstallNow) owesCheck=\(updates?.owesCheck == true) automatic=\(state.automatic)"
            + " lastCheck=\(state.lastCheck.map { ISO8601DateFormatter().string(from: $0) } ?? "-") notice=\(notice)"
            + " updater=\(updates.map { String(describing: type(of: $0.updater)) } ?? "-")"
    }
}
