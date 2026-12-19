import AppKit
import Carbon.HIToolbox
import HotKeyKit
import NotchKit
import SettingsKit

/// Agent runs never take a real key: their registrar is a script that takes everything, shares what `ctl … hotkey others`
/// names and refuses what `… fail` names (docs/v2/hotkey.md). One app per process, so one script.
@MainActor private let agentKeys = ScriptedHotKeys()
/// The key's press, another app quitting and the panel's coming down are hooked once.
@MainActor private var hotKeyHooked = false
/// Every notice on the island gets a number: the timer of an older one leaves a newer one alone.
@MainActor private var hotKeyNoticeNumber = 0
/// How long the island keeps its notice about the key (`ctl … hotkey seconds` shortens it in agent runs).
@MainActor private var noticeSeconds = AppController.hotKeyNoticeSeconds

/// The global key (docs/v2/hotkey.md): the one-time move to F1 at launch, registering, and what Zembil says when the key
/// is not wholly its own. Once a launch on the island, a notice with "Use F2" and "Change Shortcut…" that goes after a while;
/// in the settings' shortcut row and the menu bar item's menu for as long as it lasts; in the panel when the island cannot
/// show it. Another app quitting asks for the key again. Everything that shows the key reads the live setting.
extension AppController {
    /// The island's notice about the key: a tab id no pane has.
    static let hotKeyNoticeTab = "hotkey"
    /// The island's notice goes after this long: it peeks with its buttons, then waits as a dot, never so long that the
    /// tabs' own states stay hidden behind it. The menu's line and the settings' row go on saying it.
    static let hotKeyNoticeSeconds = 30.0
    /// The panel's line, when the island could not show the notice.
    static let hotKeyPanelSeconds = 6.0

    /// The system's registrar in the owner's run, the script in agent runs.
    var keys: any HotKeyRegistering { agentRun ? agentKeys : hotKey }

    /// At launch, in the owner's run (agent runs take no key at launch; `ctl … hotkey launch` plays it with the script).
    func startHotKey() {
        hookHotKey()
        applyHotKeyLaunch(HotKeyLaunch.start(stored: settings.storedHotKey, migrated: settings.hotKeyMovedToF1, registrar: keys))
    }

    /// Once: the key's press toggles the panel; another app quitting may leave the key to Zembil alone (owner's run); the
    /// panel coming down says what the island could not.
    private func hookHotKey() {
        guard !hotKeyHooked else { return }
        hotKeyHooked = true
        hotKey.onPress = { [weak self] in self?.panel.toggle() }
        if !agentRun {
            _ = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.otherAppQuit() }
            }
        }
        let willShow = panel.onWillShow
        panel.onWillShow = { [weak self] in
            willShow?()
            self?.tellHotKeyInPanel()
        }
    }

    /// The model takes the launch's key, the store its answer, and the notice is said once.
    func applyHotKeyLaunch(_ outcome: HotKeyLaunch.Outcome) {
        hookHotKey()
        settings.apply(outcome)
        settings.hotKeyStatus.told = nil
        clearHotKeyNotice()
        hotKeyStatusChanged()
        if let notice = outcome.notice { showHotKeyNotice(notice) }
        Log.life("global key: \(outcome.summary)")
    }

    /// Recording was cancelled, or another app quit: the key the settings hold, asked for again. What it finds is shown in
    /// the shortcut row and the menu; nothing new is said on the island.
    func registerHotKey() {
        hookHotKey()
        let combo = settings.model.hotKey
        settings.hotKeyStatus.askAgain(for: combo, with: keys)
        // Words for the log. l10n-scan: off
        Log.life("global key asked again: \(combo.label) " + (settings.hotKeyStatus.problem.map { "\($0.isInUse ? "shared" : "refused") \($0.status)" } ?? "ours"))
        // l10n-scan: on
        hotKeyStatusChanged()
    }

    /// Another app quit: if the key was not wholly ours, it may be now.
    func otherAppQuit() {
        guard settings.hotKeyStatus.problem(for: settings.model.hotKey) != nil else { return }
        registerHotKey()
    }

    /// The settings recorded a key, a settings file brought one, or "Use F2" was chosen. Returns a reason when the system
    /// refuses it; nil when it is ours, also when another app holds it too (the status then says so). The caller puts it in
    /// the model, which stores it.
    func takeHotKey(_ combo: HotKeyCombo) -> String? {
        hookHotKey()
        if let refused = settings.hotKeyStatus.take(combo, with: keys) {
            Log.life("global key refused: \(combo.label) \(refused.status)")
            return TerminalPreviewStrings.hotKeyTaken(combo.label, error: refused.status)
        }
        hotKeyStatusChanged()
        Log.life("global key set: \(combo.label)" + (settings.hotKeyStatus.problem(for: combo) == nil ? "" : " (shared)"))
        return nil
    }

    /// Whether the key is ours changed, or the key did: the cards' key cap (none for a key that is not wholly ours), the
    /// tour's words, the menu's line, and a notice that is no longer true goes. The settings' row reads the status itself.
    func hotKeyStatusChanged() {
        let combo = settings.model.hotKey, status = settings.hotKeyStatus
        island.keyLabel = status.shownLabel(for: combo)
        if let told = status.told, !status.holds(told, for: combo) {
            status.told = nil
            status.waitsForPanel = false
            clearHotKeyNotice()
        }
        hotKeyProblem = hotKeyMenuLine
        tour?.refresh() // the toggle task names the key, or the menu while the key is not ours
    }

    /// The menu bar item's line, which records another key: the problem while it lasts; for this launch, the word that the
    /// move to F1 met another app, while Zembil keeps the key it took instead.
    var hotKeyMenuLine: String? {
        let status = settings.hotKeyStatus
        if let problem = status.problem(for: settings.model.hotKey) {
            return problem.isInUse ? TerminalPreviewStrings.hotKeyMenuLine(problem.message)
                : TerminalPreviewStrings.hotKeyMenuProblem(problem.combo.label, error: problem.status)
        }
        if let told = status.told, case .stayed = told { return TerminalPreviewStrings.hotKeyMenuLine(told.sentence) }
        return nil
    }

    /// Whether the island can show a notice now: its status is on, and there is a notch or a capsule to show it in.
    var islandShowsNotices: Bool { island.showsStatus && !island.presenterInfo.isEmpty }

    /// Said once: on the island while the panel is away (it peeks with its buttons by itself and goes after
    /// `hotKeyNoticeSeconds`), to VoiceOver, and, when the island cannot show it, in the panel the next time it comes down.
    func showHotKeyNotice(_ notice: HotKeyNotice) {
        let status = settings.hotKeyStatus
        status.told = notice
        hotKeyProblem = hotKeyMenuLine
        let state: NotchState = if case .problem = notice { .failed } else { .done }
        island.show(state, tab: Self.hotKeyNoticeTab, name: notice.detail, text: "", headline: notice.headline,
                    actions: notice.actions.map { NotchAction(id: $0.rawValue, title: notice.title($0)) })
        hotKeyNoticeNumber += 1
        let number = hotKeyNoticeNumber, seconds = noticeSeconds
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, number == hotKeyNoticeNumber else { return }
            island.clear(tab: Self.hotKeyNoticeTab)
            Log.life("global key: the island's notice went")
        }
        status.waitsForPanel = !islandShowsNotices
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: notice.sentence, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    /// The island's notice goes (it was acted on, or is no longer true); the menu's line stays while it is.
    private func clearHotKeyNotice() {
        hotKeyNoticeNumber += 1
        if let island, island.model.items[Self.hotKeyNoticeTab] != nil { island.clear(tab: Self.hotKeyNoticeTab) }
    }

    /// The panel comes down: a notice the island could not show is said there, once, at the top of the terminal.
    func tellHotKeyInPanel() {
        let status = settings.hotKeyStatus
        guard status.waitsForPanel, let told = status.told else { return }
        status.waitsForPanel = false
        let text = TerminalPreviewStrings.hotKeyPanelNotice(told.sentence)
        notice.show(text, seconds: Self.hotKeyPanelSeconds, in: panel, dark: settings.model.theme.isDark)
        Log.life("global key: said in the panel: \(text)")
    }

    /// A pill of the island's notice: "Use F2" or "Change Shortcut…".
    func hotKeyNoticeAction(_ id: String) {
        guard let action = HotKeyNoticeAction(rawValue: id) else { return }
        clearHotKeyNotice()
        switch action {
        case .useOther: useOtherHotKey()
        case .change: changeShortcut()
        }
    }

    /// A click on the notice itself: the settings window's Shortcuts. Its word has then been read.
    func openHotKeyNotice() {
        clearHotKeyNotice()
        openSettings(.shortcut)
    }

    /// "Use F2": the other plain key, taken and stored at once. Refused, the settings open to record another one.
    func useOtherHotKey() {
        guard let other = settings.hotKeyStatus.problem(for: settings.model.hotKey)?.alternative else { return }
        if takeHotKey(other) == nil {
            settings.model.hotKey = other // heard by settingChanged: stored, the cards' cap
        } else {
            changeShortcut()
        }
    }

    /// "Change Shortcut…": the settings window opens on Shortcuts, and its key records at once.
    func changeShortcut() {
        settings.hotKeyStatus.wantsRecording = true
        openSettings(.shortcut)
    }

    // MARK: - ctl (agent runs)

    /// `hotkey [state]` | `hotkey launch stored=f2|none|f5|space moved=0|1 others=f1,f2 fail=f1` | `hotkey others f1,f2|none` |
    /// `hotkey fail f1|none` | `hotkey quit` (the other app quit: its keys are free) | `hotkey take f1|f2|f5|space` (as the
    /// settings take a recorded key) | `hotkey answer use|change` |
    /// `hotkey press hotkey.useOther|hotkey.change` (the island's pill) | `hotkey notch on|off` | `hotkey seconds N` |
    /// `hotkey panel` (as if the panel came down). The keys are the script's: nothing reaches the system.
    func hotKeyCommand(_ arg: String) {
        // Words for the ctl log, not for the user. l10n-scan: off
        guard agentRun else { return }
        let words = arg.split(separator: " ").map(String.init)
        func combo(_ name: String) -> HotKeyCombo? {
            switch name {
            case "f1": .f1
            case "f2": .f2
            case "f5": HotKeyCombo(keyCode: kVK_F5)
            case "space": HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option])
            default: nil
            }
        }
        func combos(_ list: String?) -> Set<HotKeyCombo> { Set((list ?? "").split(separator: ",").compactMap { combo(String($0)) }) }
        func failing(_ list: String?) -> [HotKeyCombo: GlobalHotKey.Failure] {
            Dictionary(uniqueKeysWithValues: combos(list).map { ($0, GlobalHotKey.Failure(status: -50)) })
        }
        let rest = words.dropFirst().first
        switch words.first ?? "state" {
        case "launch":
            var options: [String: String] = [:]
            for word in words.dropFirst() {
                let pair = word.split(separator: "=", maxSplits: 1).map(String.init)
                if pair.count == 2 { options[pair[0]] = pair[1] }
            }
            agentKeys.unregister()
            agentKeys.others = combos(options["others"])
            agentKeys.refusals = failing(options["fail"])
            let stored = options["stored"].flatMap(combo)
            applyHotKeyLaunch(HotKeyLaunch.start(stored: stored, migrated: options["moved"] == "1", registrar: keys))
        case "others": agentKeys.others = combos(rest)
        case "fail": agentKeys.refusals = failing(rest)
        case "quit":
            agentKeys.others = []
            agentKeys.refusals = [:]
            otherAppQuit()
        case "take":
            // As the settings do with a recorded key.
            if let new = rest.flatMap(combo), takeHotKey(new) == nil { settings.model.hotKey = new }
        case "answer": hotKeyNoticeAction((rest == "use" ? HotKeyNoticeAction.useOther : .change).rawValue)
        case "press": Log.life("hotkey press \(rest ?? "-"): \(island.pressForTesting(rest ?? "") ? "pressed" : "no such button")")
        case "notch": settings.model.notchStatus = rest != "off"
        case "seconds": noticeSeconds = rest.flatMap(Double.init) ?? Self.hotKeyNoticeSeconds
        case "panel": tellHotKeyInPanel()
        default: break
        }
        let status = settings.hotKeyStatus
        let item = island.model.items[Self.hotKeyNoticeTab]
        let notice = item.map { "\($0.state.rawValue) \"\($0.title)\" \"\($0.name)\"" + ($0.actions.isEmpty ? "" : " [\($0.actions.map(\.title).joined(separator: " | "))]") } ?? "none"
        let problem = status.problem.map { "\($0.combo.label) \($0.status)\($0.alternative == nil ? " only-change" : "")" } ?? "none"
        let told = status.told.map { if case .problem = $0 { "problem" } else { "stayed" } } ?? "-"
        Log.life("hotkey key=\(settings.model.hotKey.label) problem=\(problem) cap=\"\(island.keyLabel)\" menu=\"\(hotKeyProblem ?? "-")\" "
            + "notice=\(notice) told=\(told) panel=\(status.waitsForPanel ? "waits" : "-") island=\(islandShowsNotices ? "shows" : "cannot") "
            + "held=\(agentKeys.combo.map { "\($0.label) \(agentKeys.hold == .shared ? "shared" : "alone")" } ?? "-") asked=\(agentKeys.asked.map(\.label).joined(separator: ","))")
        // l10n-scan: on
    }
}
