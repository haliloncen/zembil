import AboutKit
import AccountKit
import AccountViewKit
import AgentPanelKit
import AppKit
import CompanionKit
import EngineKit
import HotKeyKit
import LoginItemKit
import NotchKit
import PanelKit
import PtyKit
import ResourceKit
import RestoreKit
import SessionKit
import SettingsKit
import SideChannel
import SmartCardKit
import SmartKit
import SoundKit
import SplitKit
import TourKit
import UpdateKit
import ZembilMenuKit

/// Puts the pieces together: tabs and panes (engine), panel, island, status item, settings and the global key.
/// Tabs and panes: AppController+Tabs. Settings: AppController+Settings.
@MainActor
final class AppController: NSObject, NSApplicationDelegate {
    let agentRun: Bool
    /// Sounds are recorded, never played (an agent run, a ctl target: `SoundSafety.recordsSounds`).
    let recordsSounds: Bool
    let settings: Settings
    var tabs: [Tab] = []
    var selected = 0
    /// Tab ids, the last one used at the end.
    var recent: [String] = []
    /// A tab that is being dragged over the content, and the tab to go back to when nothing comes of it.
    var draggedTab: (id: String, cameFrom: String?)?

    private let ctlTarget: String
    var nextPane = 1, nextTab = 1
    var engineController: EngineKitController!
    /// Made at launch; tests, which do not launch, put in one that nobody sees.
    var panel: BodyPanelController!
    private(set) var island: NotchIsland!
    let statusMenu = StatusMenu()
    let content = TabHostView()
    let hotKey = GlobalHotKey()
    var hotKeyProblem: String? {
        didSet { statusMenu.setNeedsUpdate() }
    }
    /// The settings window (AppController+Settings, SettingsWindowLink): one controller, made the first time it opens.
    lazy var settingsLink = makeSettingsLink()
    /// Where the doors lead instead of the window (tests: a recorder); nil: the window (`settingsLink`).
    var settingsDoors: (any SettingsDoorOpening)?
    /// "About Zembil", the settings window's last section, made the first time it is shown (AppController+About).
    var aboutPage: AboutView?
    /// The agents dashboard, made when first opened (AppController+Agents).
    var agents: AgentDashboardController?
    /// Claude accounts (AppController+Accounts). Agent runs keep their state in memory and never turn the feature on.
    lazy var accounts = AccountsLink(service: AccountService(environment: .live(persist: !agentRun, version: Self.shortVersion)), mayRun: !agentRun)
    /// Another app of the same developer asks for a switch here (docs/v2/accounts.md, "Asked by another app"); open while the
    /// accounts run, so never in an agent run.
    lazy var companionDoor = CompanionDoor(accounts: accounts.service)
    /// The tab where a second account signs in, while it does.
    var signInPane: PaneID?
    /// The island's word about the accounts goes away by itself.
    var accountsNoticeTask: Task<Void, Never>?
    /// "Open at login" (AppController+LoginItem): the system's login item for the user's own Zembil; agent runs, and
    /// anything that is not an app bundle, get one in memory (`LoginItemServices.forLaunch`).
    let loginItem: LoginItemPreference
    /// The note of who had the login item on, for the carry-over to a new bundle id; nil unless the login item is the
    /// system's.
    var loginLedger: LoginItemLedger?
    /// Reads the login item again when the user may have changed it in System Settings.
    var loginWatch: LoginItemWatch?
    /// The system opened Zembil at login: nothing comes on screen by itself (the tour's welcome waits for the panel).
    private(set) var launchedAtLogin = false
    let notice = NoticeView()
    let shelf = PresetShelfView()
    let resourceSampler = ResourceSampler()
    var tour: TourDirector?
    var resourceUses: [String: TabUse] = [:]
    /// For `ctl resources state`.
    var resourcePace = ResourceSampler.Pace.off, resourceLooks = 0
    /// Between `onWillShow` and settling hidden: the panel is on screen or on its way. `NSWindow.isVisible` is not:
    /// it turns true only after `onWillShow`, and a pane that takes the focus in between would stop rendering.
    var isPanelOnScreen = false
    /// The screen asleep or another user at the Mac.
    var resourcesAsleep = false
    /// What somebody tried to close while a command was running in it.
    var closeAsked: (key: String, at: TimeInterval)?
    /// The titles of the tabs are worked out again only when what they depend on has changed.
    var titleCache = TabTitleCache()
    /// Smart paths and links (AppController+Smart): one feature for the app, one card for the panel. The router holds its
    /// presenter weakly, so the link to the card lives here.
    lazy var smart = SmartFeature(settings: settings.smart)
    lazy var card = SmartCardPresenter(theme: cardTheme)
    var cardLink: SmartCardLink?
    /// The card's unsaved edits were settled for this quit; the running commands are asked about next.
    var cardSettledForQuit = false
    /// In-app updates (AppController+Updates); the disabled updater in agent runs.
    var updates: UpdateCoordinator?
    /// The installed build's Release Notes page, for the "Zembil updated" notice's pill.
    var updatedNotesPage: URL?
    /// The notch's sounds (AppController+Sounds): the owner's run plays through the Mac, an agent run only records.
    lazy var sounds = makeSounds()
    /// The side channel's rules as they run for the sounds, and what each pane last showed them.
    var soundPanes = SoundPanes()
    /// Restoring tabs (AppController+Restore): when the session is written and read. The owner's run keeps it in
    /// Application Support; an agent run only where `ZEMBIL_SESSION_DIR` says.
    /// The quit warning ordered in for a picture (ctl `session alert`, agent runs only).
    var pictureAlert: NSAlert?
    lazy var restore = SessionKeeper(store: Self.sessionFolder(agentRun: agentRun).map(SessionStore.init(folder:)), isOn: settings.model.restoreTabs)
    /// "When you switch to another app" (AppController+Focus).
    lazy var focusWatch = FocusWatch(panel: panel)
    private var ctl: ControlChannel?
    private let clock = ContinuousClock()
    private lazy var started = clock.now

    init(agentRun: Bool, ctlTarget: String, recordsSounds: Bool) {
        self.agentRun = agentRun
        self.ctlTarget = ctlTarget
        // An agent run always records; the flag adds a run aimed at by a ctl target.
        self.recordsSounds = recordsSounds || agentRun
        settings = Settings(defaults: agentRun ? nil : .standard)
        loginItem = LoginItemPreference(service: agentRun ? MemoryLoginItemService() : LoginItemServices.forLaunch())
        super.init()
        // The engine's symbol map (EngineKit SymbolFallback) for the font and every size the slider reaches, built off the
        // main thread before the first terminal asks for it.
        EngineAppearance.prewarm(font: settings.engineFont, otherSizes: Self.sliderFontSizes)
        Log.toStdout = agentRun
        // Both menu bar panels' clicks, always on: the owner's run writes ~/Library/Logs/Zembil/menubar.log (64 KB, turned
        // over); an agent run nowhere, or where ZEMBIL_MENUBAR_LOG says (docs/v2/zembilpanel.md, "The clicks' trace").
        MenuBarTrace.shared.fileURL = MenuBarTrace.fileURL(agentRun: agentRun)
    }

    /// Every size the font slider reaches (whole points).
    static let sliderFontSizes = stride(from: SettingsLimits.fontSize.lowerBound, through: SettingsLimits.fontSize.upperBound, by: 1).map { Float($0) }

    var now: TimeInterval { (clock.now - started) / .seconds(1) }
    var chrome: ChromeView { panel.sheet.chrome }
    var strip: TabStripView { panel.sheet.chrome.tabStrip }

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_: Notification) {
        // The launch's 'oapp' Apple event is the one being handled now; later it is gone.
        launchedAtLogin = !agentRun && LoginLaunch.current()
        _ = started
        engineController = EngineAppearance.makeController(theme: settings.engineTheme, font: settings.engineFont)
        setUpPanel()
        setUpIsland()
        setUpMenu()
        setUpUpdates()
        setUpResources()
        setUpAccounts()
        setUpSmart()
        setUpLoginItem()
        _ = sounds
        setUpFocus()
        settings.model.onChange = { [weak self] in self?.settingChanged($0) }
        if agentRun {
            Log.life("agent run pid=\(getpid()): no global key, settings in memory")
        } else {
            statusMenu.showStatusItem(true)
            startHotKey() // F1 by default; the old default F2 moves once (AppController+HotKey)
        }
        // Any process can post to the control channel: in the owner's run an agent's `closetab` or `quit`, meant for
        // its own copy, would end the owner's shells.
        if agentRun { ctl = ControlChannel(app: self, target: ctlTarget) }
        // The tabs of the last session when they are to come back (AppController+Restore), else one fresh shell.
        if !restoreSession() { newTab() }
        setUpTour()
        Log.life("ready")
    }

    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        panel.show() // opened again from Finder or `open`
        return false
    }

    func applicationShouldTerminate(_: NSApplication) -> NSApplication.TerminateReply {
        // Edits in the card come first: its note asks Save, Discard or Cancel, then the running commands are asked about.
        if !cardSettledForQuit, card.isShowingUnsaved { return settleCardBeforeQuit() }
        let running = runningCount
        // Restart Now has asked already (AppController+Updates); the installer quits Zembil and opens it again.
        guard !agentRun, updates?.quitAsks(running: running) ?? (running > 0) else { return .terminateNow }
        if confirmStoppingCommands(running, restart: false) { return .terminateNow }
        updates?.quitCancelled()
        return .terminateCancel
    }

    func applicationWillTerminate(_: Notification) {
        // The accounts history is written off the main thread: the last entry reaches the disk before Zembil ends.
        accounts.service.flushHistory()
        hotKey.unregister()
        // Before the shells close: what they show is part of what comes back.
        saveSessionAtQuit()
        tabs.flatMap(\.ordered).forEach { $0.engine.close() }
        island?.invalidate()
    }

    // MARK: - Panel

    private func setUpPanel() {
        let model = settings.model
        panel = BodyPanelController(content: content, theme: settings.panelTheme, sizes: model.sizes, preset: model.position)
        panel.log = { Log.life($0) }
        panel.sheet.requestedMode = model.backdrop.mode
        panel.sheet.opacity = model.opacity
        panel.cornerRadius = model.cornerRadius
        chrome.sheetCornerRadius = model.cornerRadius
        chrome.apply(dark: model.theme.isDark)
        // The settings are a window of their own now: the panel's keyboard is always its focused pane's.
        panel.focusView = { [weak self] in self?.current?.focused?.engine.view }
        panel.onPresetChange = { [weak self] preset in
            guard let self else { return }
            settings.model.setSilently { $0.position = preset }
            settings.store(.position)
        }
        panel.onSizeChange = { [weak self] preset, size, finished in
            guard let self else { return }
            settings.model.setSilently { $0.sizes[preset] = size }
            if finished { settings.store(.size) }
        }
        panel.onWillShow = { [weak self] in
            guard let self else { return }
            isPanelOnScreen = true
            island.isPanelOpen = true
            updates?.isPanelOpen = true
            applySurfaceVisibility(panelOnScreen: true)
            markVisibleSeen()
        }
        panel.onSettled = { [weak self] shown in
            guard let self, !shown else { return }
            isPanelOnScreen = false
            strip.endRename(keep: true)
            applySurfaceVisibility(panelOnScreen: false)
            island.isPanelOpen = false
            updates?.isPanelOpen = false
        }
        panel.panel.onShortcut = { [weak self] in self?.handleShortcut($0) ?? false }

        chrome.shortcuts.newTab = "⌘T"
        chrome.onNewTab = { [weak self] in self?.newTab() }
        chrome.onSplit = { [weak self] in self?.split($0 == .right ? .right : .bottom) }
        // The gear opens the settings window (or brings it forward) on the section chosen last; the panel stays as it is.
        settingsLink.attachGear(chrome)
        strip.onSelect = { [weak self] in self?.select($0) }
        strip.onClose = { [weak self] in self?.askToCloseTab(at: $0) }
        strip.onMove = { [weak self] in self?.moveTab(from: $0, to: $1) }
        strip.onDragOut = { [weak self] in self?.tabDragged($0) }
        strip.menuForTab = { [weak self] in self?.tabMenu(for: $0) }
        setUpNames()
        setUpAgents()
    }

    // MARK: - Keys

    /// Letters go by what the key types; digits, brackets and "=" by position, because on Turkish Q those characters
    /// are elsewhere or need ⌥. ⌘] and ⌘[ are therefore the keys Ü and Ğ there, and the settings say so.
    func handleShortcut(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        let arrows: [UInt16: PaneEdge] = [123: .left, 124: .right, 125: .bottom, 126: .top]
        let next: UInt16 = 30, previous: UInt16 = 33, equals: UInt16 = 24, returnKey: UInt16 = 36
        switch (event.keyCode, flags) {
        case (48, .control): return stepTab(1)
        case (48, [.control, .shift]): return stepTab(-1)
        case (next, [.command, .shift]): return stepTab(1)
        case (previous, [.command, .shift]): return stepTab(-1)
        case (next, .command): return stepPane(1)
        case (previous, .command): return stepPane(-1)
        case (equals, [.command, .control]): return editTree { $0.equalize() }
        case (returnKey, [.command, .shift]): return editTree { $0.zoom($0.zoomed == nil ? $0.focused : nil) }
        case (_, [.command, .option]):
            if let edge = arrows[event.keyCode] { return focusPane(toward: edge) }
        case (_, [.command, .control]):
            if let edge = arrows[event.keyCode] { return editTree { $0.nudge($0.focused, toward: edge) } }
        default: break
        }
        let numberRow = NumberRow.keyCodes
        if flags == .command, let digit = numberRow.firstIndex(of: event.keyCode) {
            select(digit)
            return true
        }
        if flags == [.command, .option], let digit = numberRow.firstIndex(of: event.keyCode), SplitPreset.allCases.indices.contains(digit) {
            once(event) { arrange(SplitPreset.allCases[digit]) }
            return true
        }
        switch (ShortcutKey.character(event), flags) {
        case ("t", .command): once(event) { newTab() }
        case ("w", .command): once(event) { closePane() }
        case ("w", [.command, .option]): once(event) { closeTabs(.others, how: .sameKeys) }
        case ("w", [.command, .control]): once(event) { closeTabs(.right, how: .sameKeys) }
        case ("w", [.command, .control, .option]): once(event) { closeTabs(.left, how: .sameKeys) }
        case ("w", [.command, .shift]): once(event) { closeTabs(.all, how: .sameKeys) }
        case ("d", .command): once(event) { split(.right) }
        case ("d", [.command, .shift]): once(event) { split(.bottom) }
        case ("a", [.command, .shift]): once(event) { toggleAgents() }
        // The settings window, on the section chosen last, with the ring on its sidebar; ⌘, again brings it forward.
        case (",", .command):
            guard !event.isARepeat else { return true }
            openSettings(.commaKey)
        default: return false
        }
        return true
    }

    /// Not again while the key is held. With a name being edited, ⌘W ends the editing and nothing else; the others end it
    /// first.
    private func once(_ event: NSEvent, _ action: () -> Void) {
        guard !event.isARepeat else { return }
        if strip.isRenaming {
            strip.endRename(keep: true)
            if ShortcutKey.character(event) == "w" { return }
        }
        action()
    }

    // MARK: - Island and menu

    private func setUpIsland() {
        island = NotchIsland()
        island.statusItemPolicy = .off // our own item shows the same state
        island.keyLabel = settings.model.hotKey.label
        applyNotchSettings()
        island.onLog = { Log.life("island: \($0)") }
        // A pointer at work in the panel is no pointer about to use the menu bar (the mascot's strolls).
        island.panelFrame = { [weak self] in self?.panel?.panel.frame }
        island.onEvent = { [weak self] event in
            guard let self else { return }
            Log.life("island event: \(event.line)")
            switch event {
            case .open(nil): togglePanel()
            case let .open(pane?): open(pane: pane)
            // Not offered while `answersEnabled` is off: which keys answer the prompt has not been verified.
            case let .answer(pane, _): open(pane: pane)
            // The pills of the app's own notices: the global key's "Use F2" and "Change Shortcut…", the update's Restart Now,
            // Release Notes, View Update and Later.
            case let .action(tab, id):
                if tab == Self.hotKeyNoticeTab { hotKeyNoticeAction(id) }
                if tab == Self.updateNoticeTab { updateAction(id) }
                if tab == Self.updatedNoticeTab { updatedNoticeAction(id) }
            }
        }
        island.onChange = { [weak self] in
            guard let self else { return }
            statusMenu.setNeedsUpdate()
        }
    }

    private func setUpMenu() {
        statusMenu.state = { [unowned self] in
            // The notices about the global key and the update are not listed: their own lines say them (`hotKeyProblem`,
            // the update's items) and do what their pills do.
            StatusMenu.State(items: island.model.active.filter { !Self.ownLineNotices.contains($0.tab) }, panelOpen: panel.wantShown,
                             hotKeyLabel: settings.hotKeyStatus.shownLabel(for: settings.model.hotKey), hotKeyProblem: hotKeyProblem,
                             update: menuUpdate, soundsOn: settings.model.soundsEnabled)
        }
        statusMenu.panelState = { [unowned self] in zembilMenuState() }
        statusMenu.onAction = { [weak self] in self?.perform($0) }
        // Show or Hide follows the terminal panel while the menu bar panel is open.
        let willShow = panel.onWillShow, willHide = panel.onWillHide
        panel.onWillShow = { [weak self] in
            willShow?()
            self?.statusMenu.setNeedsUpdate()
        }
        panel.onWillHide = { [weak self] in
            willHide?()
            self?.statusMenu.setNeedsUpdate()
        }
    }

    /// A choice in the menu bar panel or the classic menu.
    func perform(_ action: ZembilMenuAction) {
        switch action {
        case .toggle: togglePanel()
        case .newTab:
            newTab()
            if !panel.wantShown { panel.show() }
        case let .open(_, pane?): open(pane: pane)
        case let .open(row, nil):
            // A quiet tab: shown as it was left.
            if let index = tabs.firstIndex(where: { $0.id == row }) { select(index) }
            panel.show()
        // Always opens (the row is a choice, not the accounts' own button): `openPanel` toggles since fix/v2-accounts-menubar.
        case .accounts: accounts.showPanel(below: statusMenu.item.buttonFrame)
        // ⌘, or Return in the menu bar panel opens it as ⌘, does (the ring on the sidebar); a click as the menu's item.
        case .settings: openSettings(statusMenu.controller.view.choosingKey != nil ? .commaKey : .menu)
        case .about: showAbout()
        case .agents: showAgents()
        case .tour: restartTour()
        case .hotKey: changeShortcut() // the menu's line about a key that is not ours: record another one
        // The panel's "Use F2": as the island's pill (its notice goes too).
        case .hotKeyUseOther: hotKeyNoticeAction(HotKeyNoticeAction.useOther.rawValue)
        // The updater's items (docs/v2/updates.md): Sparkle's window for a check the user asked for; Restart Now asks about
        // running commands first; View Update brings Sparkle's window with the update a scheduled check found.
        case .checkForUpdates: updates?.updater.checkForUpdates()
        case .restartToUpdate: updates?.restartNow()
        case .viewUpdate: updates?.perform(.view)
        // The settings' "Play sounds", stored and shown there as any change of it.
        case .toggleSounds: settings.model.soundsEnabled.toggle()
        case .quit: NSApp.terminate(nil)
        }
    }

    /// Opens the panel on this pane.
    func open(pane id: String?) {
        // The island's word about the accounts opens them: their cards in the settings window's Claude accounts.
        if id == Self.accountsNoticeTab { return openAccountsNotice() }
        // The island's word about the global key opens the shortcut settings; the update's, About.
        if id == Self.hotKeyNoticeTab { return openHotKeyNotice() }
        if id == Self.updateNoticeTab { return openUpdateNotice() }
        if id == Self.updatedNoticeTab { return island.clear(tab: Self.updatedNoticeTab) }
        if let id, let index = tabs.firstIndex(where: { $0.panes[PaneID(id)] != nil }) {
            tabs[index].tree.focus(PaneID(id))
            tabs[index].show(animated: false)
            select(index)
        }
        panel.show()
    }
}
