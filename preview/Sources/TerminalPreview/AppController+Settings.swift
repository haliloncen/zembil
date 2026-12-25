import AgentPanelKit
import AppKit
import EngineKit
import HotKeyKit
import LocaleKit
import LoginItemKit
import NotchKit
import PanelKit
import SettingsKit
import SmartKit
import TourKit

/// The settings window (feat/v2-sw-wire, docs/v2/settingswindow.md), and what each value does. Everything applies while
/// the control moves; it is stored once, at the end. The window is independent of the quake panel: opening it never shows
/// the panel, closing it never hides it.
extension AppController {
    /// The window's content: the same model and controls as the surface had, with the app's context.
    func makeSettingsWindowView() -> SettingsWindowView {
        var context = SettingsContext(
            mascots: Settings.mascots.map { MascotChoice(id: $0.rawValue, name: $0.title, canHang: $0.canHangBelow) },
            mascotView: { id, size in MascotKind(rawValue: id).map { NotchIsland.mascotPreview($0, size: size) } ?? NSView() },
            mascotStageView: { [weak self] id, state, size in
                guard let kind = MascotKind(rawValue: id) else { return NSView() }
                let energy = self.flatMap { MascotEnergy(rawValue: $0.settings.model.mascotEnergy.rawValue) } ?? .playful
                return NotchIsland.mascotPreview(kind, size: size, state: NotchState(rawValue: state.rawValue) ?? .idle, energy: energy)
            },
            suspendHotKey: { [weak self] in self?.keys.unregister() },
            registerHotKey: { [weak self] in self?.takeHotKey($0) },
            resumeHotKey: { [weak self] in self?.registerHotKey() },
            shortcuts: Self.shortcuts)
        // Whether the global key is ours: the shortcut row names the problem and offers its two ways out (AppController+HotKey).
        context.hotKeyStatus = settings.hotKeyStatus
        // The sounds page plays a choice once, through the app's player (a recording one in agent runs).
        context.previewSound = { [weak self] name in self?.sounds.preview(name) }
        // Settings files: the system's panels as sheets on the settings window (FilePanels).
        context.chooseExportFile = { [weak self] name, done in
            guard let self, let window = settingsLink.controller?.window else { return done(nil) }
            FilePanels.save(name: name, sheetOn: window, done: done)
        }
        context.chooseImportFile = { [weak self] done in
            guard let self, let window = settingsLink.controller?.window else { return done(nil) }
            FilePanels.open(sheetOn: window, done: done)
        }
        // About is the window's last section: AboutKit's page, in the window's colours (AppController+About).
        context.aboutPage = { [weak self] width, colors in
            guard let self else { return (NSView(), 0) }
            return aboutSection(width: width, colors: colors)
        }
        // The language picker writes the app's own AppleLanguages; agent runs keep it in memory, as all their settings.
        context.language = LanguagePreference(store: agentRun ? MemoryLanguageStore.mac() : PreferencesLanguageStore.app(),
                                              running: AppLocale.shown)
        context.showTour = { [weak self] in self?.restartTour() }
        // "Open at login": the system's login item, or the one in memory of an agent run (AppController+LoginItem).
        context.loginItem = loginItem
        // Smart links: the editors for ⌘O that this Mac has, through the same door SmartKit opens them with.
        context.smartEditors = EditorCatalog.installed(smart.router.opener)
        // Claude accounts: auto-switch's switch and its prediction are the service's (in memory in agent runs, never on).
        context.accountService = accounts.service
        // Its cards (feat/acct-settings): a sign-in in a terminal tab, the order in the accounts panel.
        wireAccountCards(&context)
        return SettingsWindowView(model: settings.model, context: context)
    }

    /// The link to the window, with the app's defaults, activation and panel (agent runs: memory, no activation).
    func makeSettingsLink() -> SettingsWindowLink {
        let link = SettingsWindowLink(host: SettingsWindowLink.Host(
            makeView: { [unowned self] in makeSettingsWindowView() },
            memory: agentRun ? MemorySettingsWindowMemory() : DefaultsSettingsWindowMemory(.standard),
            activator: agentRun ? nil : SystemActivator(),
            panel: QuakePanelSide(panel: panel, onScreen: { [weak self] in self?.isPanelOnScreen ?? false }),
            otherWindowOnScreen: { [weak self] in self?.otherWindowTakesTyping ?? false }))
        link.willOpen = { [weak self] section in
            // Removed or allowed in System Settings meanwhile: the switch shows it.
            self?.loginItem.refresh()
            if section == .about { self?.refreshAboutRows() }
        }
        link.didOpen = { [weak self] _ in self?.tourSaw(.settingsOpened) }
        link.didMakeWindow = { [weak self] controller in
            guard let self else { return }
            // The login item is read again when the app becomes active, and while the window is open when it becomes key
            // or another app comes forward (System Settings' "Open Login Items" may have changed it). Replaces the watch
            // made at launch, which knew no window.
            loginWatch = LoginItemWatch(preference: loginItem, panel: controller.window) { [weak self] in self?.isSettingsOpen ?? false }
            // About's "Checked 3 min. ago" again whenever the user goes to About.
            let titled = controller.view.onSectionShown
            controller.view.onSectionShown = { [weak self] section in
                titled?(section)
                if section == .about { self?.refreshAboutRows() }
            }
        }
        link.didClose = { [weak self] in
            Log.life("settings window closed")
            self?.focusWatch.settingsClosed()
        }
        return link
    }

    /// Opens the settings window on `section` (nil: the section the user chose last), active and in front; brings it
    /// forward when it is open. The panel stays as it is. `byKeyboard`: the sidebar takes the keyboard with its ring.
    public func openSettings(section: SettingsWindowSection?, byKeyboard: Bool) {
        settingsLink.open(section: section, byKeyboard: byKeyboard)
    }

    /// Every door of the app ends here (the gear goes straight to the link, `attachGear`).
    func openSettings(_ door: SettingsDoor) { (settingsDoors ?? settingsLink).open(door) }

    /// The settings window is open.
    var isSettingsOpen: Bool { settingsLink.isOpen }

    /// For ctl: open or not, its section, what it remembers, its frame, level and title, and who has the keyboard.
    var settingsWindowState: String {
        // A line for the ctl log, not for the user. l10n-scan: off
        guard let controller = settingsLink.controller else { return "window=- (not made)" }
        let window = controller.window
        return "window=\(window.isVisible ? "open" : "closed") section=\(controller.view.section.rawValue) remembered=\(controller.remembered?.rawValue ?? "-")"
            + " frame=\(Int(window.frame.minX)),\(Int(window.frame.minY)),\(Int(window.frame.width)),\(Int(window.frame.height)) level=\(window.level.rawValue)"
            + " key=\(window.isKeyWindow) dark=\(controller.view.isDark) title=\"\(window.title)\" panelShown=\(panel.wantShown) active=\(NSApp.isActive)"
        // l10n-scan: on
    }

    /// Another of Zembil's windows that takes typing is on screen (a file panel, an alert, Sparkle's window): closing the
    /// settings keeps the app active for it.
    var otherWindowTakesTyping: Bool {
        let settingsWindow = settingsLink.controller?.window
        return NSApp.windows.contains { $0 !== settingsWindow && $0 !== panel.panel && $0.isVisible && $0.styleMask.contains(.titled) }
    }

    /// The keys as they are on the current keyboard layout.
    private static var shortcuts: [ShortcutInfo] {
        func key(_ code: Int) -> String { HotKeyCombo(keyCode: code, modifiers: []).label }
        let next = key(30), previous = key(33)
        return [
            ShortcutInfo(TerminalPreviewStrings.shortcutNewTab, [["⌘", "T"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutClose, [["⌘", "W"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutGoToTab, [["⌘", "1 – 9"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutNextTab, [["⌃", "⇥"], ["⌃", "⇧", "⇥"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutSplit, [["⌘", "D"], ["⇧", "⌘", "D"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutNextPane, [["⌘", next], ["⌘", previous]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutPaneBeside, [["⌥", "⌘", "← ↑ ↓ →"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutResize, [["⌃", "⌘", "← ↑ ↓ →"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutZoom, [["⇧", "⌘", "↩"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutEqualize, [["⌃", "⌘", key(24)]]),
            ShortcutInfo(AgentPanelKitStrings.title, [["⇧", "⌘", "A"]]),
            ShortcutInfo(TerminalPreviewStrings.shortcutSettings, [["⌘", ","]]),
        ]
    }

    func settingChanged(_ change: SettingsChange) {
        let model = settings.model
        switch change.setting {
        case .theme:
            EngineAppearance.apply(theme: settings.engineTheme, to: engineController)
            panel.setTheme(settings.panelTheme)
            chrome.apply(dark: model.theme.isDark)
            tabs.forEach { $0.host.style = splitStyle }
            // About takes the window's colours when the window draws it again (the accent is the theme's).
            agentsThemeChanged()
            applySmartTheme()
        case .fontFamily, .fontSize, .lineHeight:
            EngineAppearance.apply(font: settings.engineFont, to: engineController)
            // A new family: its other sizes' symbol maps off the main thread (nothing to do when they are cached).
            EngineAppearance.prewarm(font: settings.engineFont, otherSizes: Self.sliderFontSizes)
            card.theme = cardTheme
        case .backdrop: panel.sheet.requestedMode = model.backdrop.mode
        case .opacity: panel.sheet.opacity = model.opacity
        case .position: panel.preset = model.position
        case .size: panel.sizes = model.sizes
        case .cornerRadius:
            panel.cornerRadius = model.cornerRadius
            chrome.sheetCornerRadius = model.cornerRadius
        case .tabTitle:
            strip.crossfadeTitles()
            refreshStrip()
        case .hotKey:
            hotKeyStatusChanged() // the cards' key cap, the menu's line, the island's word about the key
            statusMenu.setNeedsUpdate()
        case .mascot, .mascotPlace, .mascotEnergy, .notchStatus, .notchHoverDetails, .notchMinimumSeconds, .notchCardSeconds, .capsuleWithoutNotch: applyNotchSettings()
        case .claudeAccounts: claudeAccountsChanged()
        case .accountsMenuBar, .accountsMenuBarShows, .accountsMenuBarName: accountsMenuBarChanged()
        case .accountsFiveHourLine, .accountsWeeklyLine, .accountsStrategy, .accountsReturnToPriority, .accountsMinimumGain, .accountsPauseMinutes,
             .accountsStaleMinutes: accountsRulesChanged()
        case .smartLinks, .smartEditor, .smartHints, .smartFolderAction: smartSettingsChanged()
        case .agentsTab: agentsTabChanged()
        case .sounds, .soundVolume, .soundsWhenLooking, .soundNeedsYou, .soundAgentFinished, .soundCommandFinished, .soundCommandFailed, .soundBell,
             .soundAccountSwitched, .soundUpdateReady: soundSettingsChanged()
        case .restoreTabs: restoreSettingChanged()
        case .hideOnFocusLoss, .edgeOnFocusLoss: focusSettingChanged()
        }
        if !change.isDragging { settings.store(change.setting) }
    }

    func applyNotchSettings() {
        let model = settings.model
        island.mascotPlace = MascotPerch(rawValue: model.mascotPlace.rawValue) ?? .below
        island.mascotEnergy = MascotEnergy(rawValue: model.mascotEnergy.rawValue) ?? .normal
        island.mascot = model.mascotID.flatMap(MascotKind.init(rawValue:))
        island.showsStatus = model.notchStatus
        island.hoverDetails = model.notchHoverDetails
        island.minimumSeconds = model.notchMinimumSeconds
        island.cardSeconds = model.notchCardSeconds
        island.capsuleWithoutNotch = model.capsuleWithoutNotch
        tabs.flatMap(\.ordered).forEach { $0.activity.minimumCommandSeconds = model.notchMinimumSeconds }
    }
}
