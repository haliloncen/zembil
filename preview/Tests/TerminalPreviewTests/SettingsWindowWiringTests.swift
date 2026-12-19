@testable import AboutKit
import AccountKit
import AccountViewKit
import AppKit
import LocaleKit
import Testing
@testable import PanelKit
@testable import SettingsKit
@testable import TerminalPreview

/// feat/v2-sw-wire: the app's glue to the settings window (docs/v2/settingswindow.md, phase 1 and the app's side of phase
/// 3). Every door lands on its section, an opening by the app is shown but not remembered, the window is activated through
/// the app's activator, the keyboard goes back by the rule when it closes, the panel is never shown or hidden by it, the
/// gear never opens a surface in the panel, About follows the system's appearance (not the terminal theme), ⌘1–9 go by
/// key position and a double click on the title strip does what the user chose.
///
/// Fakes only: no AppController is launched, nothing is activated (a recording activator), no window comes on screen (the
/// controller's `orderFront` records instead; views live in windows that are never ordered in).
@MainActor @Suite(.serialized) struct SettingsWindowWiringTests {
    /// The quake panel as the window sees it, recording what it is asked.
    final class Panel: SettingsPanelSide {
        var isOut: Bool
        var frame = CGRect(x: 0, y: 700, width: 1200, height: 400)
        var keyboard = 0
        init(out: Bool) { isOut = out }
        func takeKeyboard() { keyboard += 1 }
    }

    /// Records instead of activating; `grants` false: macOS declines the request (macOS 14 on).
    final class Activator: SettingsWindowActivator {
        var isActive = false
        var grants = true
        var log: [String] = []
        func activate() {
            log.append("activate")
            if grants { isActive = true }
        }

        func deactivate() {
            log.append("deactivate")
            isActive = false
        }
    }

    /// One screen far from every real display, so that placing computes but nothing could ever be seen.
    static let screen = SettingsScreenArea(frame: CGRect(x: -40000, y: -40000, width: 1728, height: 1117),
                                           visible: CGRect(x: -40000, y: -40000, width: 1728, height: 1084))

    @MainActor final class Rig {
        let memory = MemorySettingsWindowMemory()
        let panel: Panel
        let activator = Activator()
        let model = SettingsModel()
        let about = AboutView(theme: .dark)
        var other = false
        /// Each `orderFront`: false key and in front, true in front regardless.
        var fronts: [Bool] = []
        var aboutColors: [SettingsPageColors] = []
        var closed = 0
        /// The controller's checks for a declined activation, run when the test says so (the app runs them 250 ms on).
        var activationChecks: [@MainActor () -> Void] = []

        init(remembered: SettingsWindowSection? = nil, panelOut: Bool = false) {
            memory.section = remembered?.rawValue
            panel = Panel(out: panelOut)
            model.mascotID = "bat"
        }

        lazy var link: SettingsWindowLink = {
            let link = SettingsWindowLink(host: SettingsWindowLink.Host(
                makeView: { [unowned self] in makeView() }, memory: memory, activator: activator, panel: panel,
                otherWindowOnScreen: { [unowned self] in other }))
            link.didMakeWindow = { [unowned self] controller in
                controller.orderFront = { [unowned self] _, regardless in fronts.append(regardless) }
                controller.afterActivation = { [unowned self] check in activationChecks.append(check) }
                controller.screens = { [SettingsWindowWiringTests.screen] }
                controller.pointer = { CGPoint(x: -39000, y: -39500) }
                controller.window.appearance = NSAppearance(named: .darkAqua)
            }
            link.didClose = { [unowned self] in closed += 1 }
            return link
        }()

        var controller: SettingsWindowController { link.window }
        var view: SettingsWindowView { link.window.view }

        private func makeView() -> SettingsWindowView {
            var context = SettingsContext(fontFamilies: ["Menlo", "SF Mono"],
                                          mascots: [MascotChoice(id: "bat", name: "Yarasa", canHang: true), MascotChoice(id: "cat", name: "Tekir"),
                                                    MascotChoice(id: "flame", name: "Alev"), MascotChoice(id: "zembil", name: "Zembil", canHang: true)])
            context.showTour = {}
            context.screen = { SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32)) }
            // The app's own page maker (AppController.aboutSection), with a page of the test's.
            context.aboutPage = { [unowned self] width, colors in
                aboutColors.append(colors)
                return AppController.aboutSection(about, width: width, colors: colors)
            }
            let view = SettingsWindowView(model: model, context: context)
            view.reduceMotionOverride = true
            return view
        }

        /// The window went away (✕, ⌘W, Esc all end here), and the run loop's next turn, where the keyboard is handed on.
        func close() {
            controller.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: controller.window))
            settle()
        }

        func settle() {
            for _ in 0 ..< 4 {
                view.layoutSubtreeIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.04))
            }
        }

        func key(_ characters: String, _ code: UInt16, _ modifiers: NSEvent.ModifierFlags = .command) -> Bool {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0, context: nil,
                                         characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!
            return view.performKeyEquivalent(with: event)
        }
    }

    init() { _ = NSApplication.shared }

    // MARK: doors

    /// Gear, ⌘, and the menus' "Settings…" open on the section chosen last; the accounts' "Settings" on Claude accounts;
    /// the global key's notice and "Change Shortcut…" on Shortcuts; the update's notice and "About Zembil" on About.
    @Test(arguments: [
        (SettingsDoor.gear, SettingsWindowSection.sounds), (.commaKey, .sounds), (.menu, .sounds),
        (.accounts, .accounts), (.shortcut, .shortcuts), (.about, .about), (.section(.notch), .notch),
    ])
    func everyDoorLandsOnItsSection(door: SettingsDoor, lands: SettingsWindowSection) {
        let rig = Rig(remembered: .sounds)
        rig.link.open(door)
        #expect(rig.view.section == lands)
        #expect(rig.controller.window.title == SettingsWindowController.title(for: lands))
        #expect(rig.activator.log == ["activate"], "opening activates through the app's activator")
        #expect(rig.fronts == [false], "key and in front")
        #expect(rig.memory.section == SettingsWindowSection.sounds.rawValue, "an opening by the app is not the user's choice")
        #expect(door.byKeyboard == (door == .commaKey))
    }

    /// Records the doors instead of opening the window.
    final class DoorRecorder: SettingsDoorOpening {
        var doors: [SettingsDoor] = []
        func open(_ door: SettingsDoor) { doors.append(door) }
    }

    /// Every door of the app, driven through the app's own code rather than the link: the menus' "Settings…", "About
    /// Zembil" and the key's problem line (`perform`), the update's and the global key's notices on the island (`open(pane:)`),
    /// ⌘, in the panel (`handleShortcut`), the accounts panel's "Rules ›" and "Settings" (`wireAccountsPanel`, as the app
    /// wires them), and every way to the account cards, which live in the settings window's Claude accounts since
    /// feat/acct-settings (they were in the agents dashboard): the accounts menu's "Show accounts…" (the island's line), the
    /// island's word about the accounts (`open(pane:)` and `openAccountsNotice`). Each lands on its door; none goes through
    /// the panel's surface, which the app no longer calls at all, and none opens the dashboard. The app is made, not
    /// launched: no panel, no island, no window, nothing activated.
    @Test func theAppsDoorsLandOnTheirSections() throws {
        let app = AppController(agentRun: true, ctlTarget: "settings-doors-test", recordsSounds: false)
        let recorder = DoorRecorder()
        app.settingsDoors = recorder
        app.perform(.settings)
        app.perform(.about)
        app.perform(.hotKey)
        app.open(pane: AppController.updateNoticeTab)
        app.open(pane: AppController.hotKeyNoticeTab)
        let comma = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: 0, context: nil,
                                                  characters: ",", charactersIgnoringModifiers: ",", isARepeat: false, keyCode: 43))
        #expect(app.handleShortcut(comma))
        #expect(recorder.doors == [.menu, .about, .shortcut, .about, .shortcut, .commaKey])
        // The accounts: their panel's "Rules ›" and "Settings".
        let service = Self.accountService()
        defer { service.stop() }
        let view = AccountsPanelView(service: service, theme: .dark)
        let panel = AccountsPanelController(view: view)
        app.wireAccountsPanel(view, panel: panel)
        recorder.doors = []
        view.onOpenRules?()
        view.onOpenSettings?()
        #expect(recorder.doors == [.accounts, .accounts])
        // The cards' ways in: "Show accounts…" in the accounts menu (with the feature on), the island's word about them.
        app.accounts = AccountsLink(service: service, mayRun: false)
        recorder.doors = []
        let menu = app.accountsMenu()
        let show = try #require(menu.items.firstIndex { $0.title == AccountStrings.showInPanel + "…" })
        menu.performActionForItem(at: show)
        app.open(pane: AppController.accountsNoticeTab)
        app.openAccountsNotice()
        #expect(recorder.doors == [.accounts, .accounts, .accounts])
        #expect(app.agents == nil, "no way to the accounts makes the dashboard")
        // The cards in the window hand the sign-in and the order to the app.
        var context = SettingsContext(fontFamilies: [])
        #expect(context.signInAccount == nil && context.openAccountsPanel == nil)
        app.wireAccountCards(&context)
        #expect(context.signInAccount != nil && context.openAccountsPanel != nil)
        // No door shows the panel's surface: the app has no call of it left.
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/TerminalPreview")
        let files = try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swift" }
        #expect(files.count > 10)
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            #expect(!text.contains("presentSurface("), "\(file.lastPathComponent) opens a surface in the panel")
        }
    }

    /// An accounts service in memory: no keychain, no network, no file.
    static func accountService() -> AccountService {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("settings-doors-\(UUID().uuidString)")
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.doors", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"), clock: { Date() })
        let service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        service.setStateForTesting(state)
        return service
    }

    /// The doors as the app names them: only ⌘, puts the ring on the sidebar; the three that open on the last section
    /// name none.
    @Test func theDoorsMap() {
        #expect([SettingsDoor.gear, .commaKey, .menu].allSatisfy { $0.section == nil })
        #expect(SettingsDoor.accounts.section == .accounts)
        #expect(SettingsDoor.shortcut.section == .shortcuts)
        #expect(SettingsDoor.about.section == .about)
    }

    /// ⌘, from the keyboard puts the keyboard on the sidebar with its ring; the gear does not move it there.
    @Test func commaFocusesTheSidebar() {
        let rig = Rig(remembered: .panel)
        rig.link.open(.gear)
        rig.settle()
        let byClick = rig.controller.window.firstResponder
        rig.link.open(.commaKey)
        rig.settle()
        let byKey = rig.controller.window.firstResponder as? NSView
        #expect(byKey != nil && byKey !== byClick as? NSView, "\(String(describing: byKey))")
        #expect(byKey.map { $0 === rig.view || $0.isDescendant(of: rig.view) } == true)
        // The very first opening by ⌘, (the page is drawn on the next turn): the ring comes all the same.
        let first = Rig(remembered: .panel)
        first.link.open(.commaKey)
        first.settle()
        let ringed = first.controller.window.firstResponder as? NSView
        #expect(ringed.map { $0.isDescendant(of: first.view) } == true, "\(String(describing: ringed))")
    }

    // MARK: remembering

    /// The section the user chooses (⌘1–9 here, or the sidebar) is remembered for the next opening; a notice, a menu or
    /// ctl that opens the window on a section shows it and leaves that choice alone.
    @Test func programmaticOpensKeepTheRememberedSection() {
        let rig = Rig(remembered: .appearance)
        rig.link.open(.about)
        #expect(rig.view.section == .about)
        rig.close()
        rig.link.open(.gear)
        #expect(rig.view.section == .appearance, "back to the user's own choice")
        #expect(rig.key("3", 20))
        #expect(rig.view.section == SettingsWindowSection(number: 3))
        #expect(rig.memory.section == SettingsWindowSection(number: 3)?.rawValue, "the user's choice is remembered")
        for door in [SettingsDoor.shortcut, .accounts, .about, .section(.general)] {
            rig.link.open(door)
            #expect(rig.memory.section == SettingsWindowSection(number: 3)?.rawValue, "\(door) leaves the choice alone")
        }
        rig.close()
        rig.link.open(.menu)
        #expect(rig.view.section == SettingsWindowSection(number: 3))
        #expect(rig.controller.remembered == SettingsWindowSection(number: 3))
    }

    // MARK: activation and the keyboard's way back

    /// macOS may decline the activation: still not active a moment later, the window comes forward all the same. A
    /// granted activation arrives some turns after the request: then nothing more is done, and nothing when the window
    /// was closed meanwhile.
    @Test func aDeclinedActivationStillBringsTheWindowForward() {
        let rig = Rig()
        rig.activator.grants = false
        rig.link.open(.gear)
        #expect(rig.fronts == [false], "not at once: a granted activation is not there yet either")
        #expect(rig.activationChecks.count == 1)
        rig.activationChecks.forEach { $0() }
        #expect(rig.fronts == [false, true])
        #expect(rig.controller.window.level == .normal, "not floating while another app is in front")
        // Granted late: the window was in front and key already.
        rig.activationChecks = []
        rig.link.open(.gear)
        rig.activator.isActive = true
        rig.activationChecks.forEach { $0() }
        #expect(rig.fronts == [false, true, false])
        // Closed before the check: nothing comes forward.
        rig.activator.isActive = false
        rig.activationChecks = []
        rig.link.open(.gear)
        rig.close()
        rig.activationChecks.forEach { $0() }
        #expect(rig.fronts == [false, true, false, false])
        rig.activator.grants = true
        rig.link.open(.gear)
        #expect(rig.controller.window.level == .floating, "with the quake panel while Zembil is active")
    }

    /// Closing hands the keyboard on, on the next turn: to the panel while it is out (typing goes on in its pane); with
    /// another of Zembil's windows on screen the app stays active; else back to the app that was in front.
    @Test(arguments: [(true, false), (true, true), (false, true), (false, false)])
    func closingGivesTheKeyboardBack(panelOut: Bool, otherWindow: Bool) {
        let rig = Rig(panelOut: panelOut)
        rig.other = otherWindow
        rig.link.open(.gear)
        rig.activator.log = []
        rig.close()
        #expect(rig.closed == 1)
        #expect(rig.panel.keyboard == (panelOut ? 1 : 0))
        #expect(rig.activator.log == (panelOut || otherWindow ? [] : ["deactivate"]))
    }

    /// Closed by its ✕ while another app is in front (that click does not activate Zembil): the keyboard stays with the
    /// app the user is typing in; the panel that is out is not made key over it.
    @Test func closingWhileAnotherAppIsInFrontTakesNothing() {
        let rig = Rig(panelOut: true)
        rig.link.open(.gear)
        rig.activator.isActive = false
        rig.activator.log = []
        rig.close()
        #expect(rig.closed == 1)
        #expect(rig.panel.keyboard == 0)
        #expect(rig.activator.log.isEmpty)
    }

    // MARK: the panel stays as it is

    /// The window never shows or hides the panel: opening from every door and closing leave the app's real quake panel
    /// (`QuakePanelSide` over a `BodyPanelController`) as it was. It is hidden here, so that nothing comes on screen; a
    /// panel that is out only gets the keyboard back (`closingGivesTheKeyboardBack`).
    @Test func thePanelsShowingRulesAreUnchanged() {
        let quake = BodyPanelController(content: NSView(), theme: PanelTheme(background: 0x24_24_24, isDark: true))
        defer { quake.panel.close() }
        var onScreen = false
        let side = QuakePanelSide(panel: quake, onScreen: { onScreen })
        let activator = Activator()
        let link = SettingsWindowLink(host: SettingsWindowLink.Host(
            makeView: { SettingsWindowView(model: SettingsModel(), context: SettingsContext(fontFamilies: ["Menlo"])) },
            memory: MemorySettingsWindowMemory(), activator: activator, panel: side, otherWindowOnScreen: { false }))
        link.didMakeWindow = { controller in
            controller.orderFront = { _, _ in }
            controller.screens = { [SettingsWindowWiringTests.screen] }
        }
        for door in [SettingsDoor.gear, .commaKey, .menu, .accounts, .shortcut, .about] {
            link.open(door)
            #expect(!quake.wantShown && !quake.isVisible, "\(door): the panel is not shown")
        }
        // Said to be on screen while it is not wanted (on its way away): still not out, and not brought back.
        onScreen = true
        #expect(!side.isOut)
        link.window.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: link.window.window))
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        #expect(!quake.wantShown && !quake.isVisible, "closing does not bring a hidden panel")
        #expect(activator.log.last == "deactivate", "nothing of Zembil left: the keyboard goes back to the app before")
    }

    /// The gear opens the window and never a surface in the panel; pressed again it brings the window forward.
    @Test func theGearOpensTheWindowNotASurface() throws {
        let rig = Rig(remembered: .notch)
        let holder = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        holder.isReleasedWhenClosed = false
        defer { holder.close() }
        let chrome = ChromeView(dark: true)
        chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
        holder.contentView?.addSubview(chrome)
        chrome.layoutSubtreeIfNeeded()
        rig.link.attachGear(chrome)
        let gear = try #require(Self.first(GearButton.self, in: chrome))
        _ = gear.accessibilityPerformPress()
        #expect(rig.link.controller != nil)
        #expect(rig.view.section == .notch)
        #expect(!chrome.isSurfaceOpen && chrome.surfaceFrame == nil, "nothing over the terminal")
        _ = gear.accessibilityPerformPress()
        #expect(rig.fronts == [false, false])
        #expect(!chrome.isSurfaceOpen && chrome.surfaceFrame == nil)
    }

    private static func first<T: NSView>(_: T.Type, in view: NSView) -> T? {
        if let found = view as? T { return found }
        for sub in view.subviews { if let found = first(T.self, in: sub) { return found } }
        return nil
    }

    // MARK: About

    /// About is drawn in the window's colours: light in a light system, dark in a dark one, whatever the terminal theme
    /// is; a lighter or darker theme only changes its accent. Browsing themes never flips the window.
    @Test func aboutFollowsTheSystemsAppearance() {
        let rig = Rig()
        rig.link.open(.about)
        rig.settle()
        #expect(rig.view.isDark)
        #expect(rig.about.theme.isDark && rig.about.appearance?.name == .darkAqua)
        rig.controller.window.appearance = NSAppearance(named: .aqua)
        rig.settle()
        #expect(!rig.view.isDark)
        #expect(rig.aboutColors.last?.isDark == false)
        #expect(!rig.about.theme.isDark && rig.about.appearance?.name == .aqua, "light system: light About")
        // A light terminal theme in a dark system: the window and About stay dark.
        rig.controller.window.appearance = NSAppearance(named: .darkAqua)
        rig.settle()
        let darkAccent = rig.about.theme.accent
        rig.model.themeID = "gun"
        rig.settle()
        #expect(rig.model.theme.isDark == false)
        #expect(rig.view.isDark && rig.about.theme.isDark, "browsing a light theme does not flip the window")
        #expect(rig.about.theme.background == rig.aboutColors.first?.background, "the house background, not the theme's")
        #expect(rig.about.theme.background != rig.model.theme.background)
        // The accent is still the theme's blue (lifted to read on the house background).
        #expect(ThemeCatalog.palette(ThemeCatalog.defaultID).ansi[4] != rig.model.theme.ansi[4])
        #expect(rig.about.theme.accent != darkAccent, "the accent follows the theme")
    }

    /// About is one page in the pane's scrolling page (review round 2): no scroll view of its own, and the thanks' list
    /// grows the page as it opens (the pane asks its height again, as the app wires it) and shrinks it as it closes,
    /// instead of scrolling in a box inside the pane. Its light fades before the page's edges.
    @Test func aboutScrollsWithThePane() {
        let rig = Rig()
        rig.about.onLayoutChange = { [weak view = rig.view] in view?.pageChanged() }
        rig.link.open(.about)
        rig.settle()
        #expect(rig.about.hostedInPage && rig.about.hero.fadesEdges)
        #expect(!rig.about.scrollsItself)
        func scrollers(_ view: NSView) -> Int { view.subviews.reduce(view is NSScrollView ? 1 : 0) { $0 + scrollers($1) } }
        #expect(scrollers(rig.about) == 0, "no scroll view inside About")
        let closed = rig.about.frame.height
        #expect(closed > 300)
        rig.about.setThanks(open: true)
        rig.settle()
        #expect(rig.about.frame.height > closed + 40, "the open list makes the page taller: \(closed) → \(rig.about.frame.height)")
        #expect(scrollers(rig.about) == 0)
        rig.about.setThanks(open: false)
        rig.settle()
        #expect(abs(rig.about.frame.height - closed) < 1)
    }

    // MARK: keys

    /// ⌘1–9 go by the key's place on the number row, so they work on AZERTY (⌘& is ⌘1) and on every other layout; the
    /// panel's tabs use the same row (`NumberRow`).
    @Test func digitsGoByKeyPosition() {
        #expect(NumberRow.keyCodes == [18, 19, 20, 21, 23, 22, 26, 28, 25])
        #expect(NumberRow.digit(keyCode: 25) == 9 && NumberRow.digit(keyCode: 29) == nil, "the 0 key is no section")
        let rig = Rig(remembered: .about)
        rig.link.open(.gear)
        for (characters, code, number) in [("&", UInt16(18), 1), ("é", 19, 2), ("(", 23, 5), ("ç", 25, 9), ("1", 18, 1)] {
            #expect(rig.key(characters, code), "⌘\(characters)")
            #expect(rig.view.section == SettingsWindowSection(number: number), "⌘\(characters) (key \(code)) is section \(number)")
        }
        #expect(rig.memory.section == SettingsWindowSection.appearance.rawValue, "a choice by key is the user's")
    }

    /// ⌘, inside the window brings it forward with the ring on the sidebar and never closes it; ⌘W closes it.
    @Test func commaInTheWindowDoesNotClose() {
        let rig = Rig(remembered: .sounds)
        rig.link.open(.gear)
        #expect(rig.key(",", 43))
        #expect(rig.fronts.count == 2 && rig.closed == 0)
        #expect(rig.view.section == .sounds)
        var closes = 0
        rig.view.onClose = { closes += 1 }
        #expect(rig.key("w", 13))
        #expect(closes == 1)
    }

    // MARK: the window

    /// The window's title names the section, in the language shown ("Settings — Appearance"), and follows it.
    @Test func theTitleNamesTheSection() {
        let rig = Rig(remembered: .appearance)
        rig.link.open(.gear)
        #expect(rig.controller.window.title == SettingsKitStrings.settings + " — " + SettingsWindowSection.appearance.title)
        #expect(rig.key("4", 21))
        #expect(rig.controller.window.title == SettingsWindowController.title(for: .notch))
        rig.link.open(.about)
        #expect(rig.controller.window.title.hasSuffix(SettingsWindowSection.about.title))
        LanguageScope.$code.withValue("en") {
            #expect(SettingsWindowController.title(for: .appearance) == "Settings — Appearance")
        }
    }

    /// A double click on the title strip does what the user chose in System Settings (Zoom, Minimise or nothing), read
    /// at each double click.
    @Test func theDoubleClickPreferenceIsHonoured() throws {
        #expect(TitleBarDoubleClick.from(action: "Minimize", legacyMinimize: false) == .minimize)
        #expect(TitleBarDoubleClick.from(action: "None", legacyMinimize: true) == TitleBarDoubleClick.none)
        for zoom in ["Maximize", "Fill", "Zoom"] { #expect(TitleBarDoubleClick.from(action: zoom, legacyMinimize: true) == .zoom) }
        #expect(TitleBarDoubleClick.from(action: nil, legacyMinimize: false) == .zoom)
        #expect(TitleBarDoubleClick.from(action: nil, legacyMinimize: true) == .minimize, "the older switch")
        let suite = "works.halil.terminal.tests.doubleclick.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("Minimize", forKey: "AppleActionOnDoubleClick")
        #expect(TitleBarDoubleClick.current(defaults) == .minimize)
        defaults.set("None", forKey: "AppleActionOnDoubleClick")
        #expect(TitleBarDoubleClick.current(defaults) == TitleBarDoubleClick.none)

        let rig = Rig()
        rig.link.open(.gear)
        let strip = rig.view.titleStrip
        var done: [TitleBarDoubleClick] = []
        strip.perform = { done.append($0) }
        for choice in [TitleBarDoubleClick.minimize, .zoom, .none] {
            strip.doubleClick = { choice }
            let event = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: CGPoint(x: 400, y: rig.controller.window.frame.height - 10),
                                                        modifierFlags: [], timestamp: 0, windowNumber: rig.controller.window.windowNumber,
                                                        context: nil, eventNumber: 0, clickCount: 2, pressure: 1))
            strip.mouseDown(with: event)
        }
        #expect(done == [.minimize, .zoom, TitleBarDoubleClick.none])
    }

    /// VoiceOver names the sidebar "Sections".
    @Test func theSidebarIsCalledSections() {
        LanguageScope.$code.withValue("en") { #expect(SettingsKitStrings.sidebarSections == "Sections") }
        LanguageScope.$code.withValue("tr") { #expect(SettingsKitStrings.sidebarSections == "Bölümler") }
    }
}
