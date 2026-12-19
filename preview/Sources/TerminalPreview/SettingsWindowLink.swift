import AppKit
import PanelKit
import SettingsKit

/// Every way into the settings window and where each one lands (docs/v2/settingswindow.md, "What goes and what moves").
/// A section named here is shown, not remembered: only the user's own choice in the window is (the sidebar, ⌘1–9).
enum SettingsDoor: Equatable, Sendable {
    /// The panel's gear: the section chosen last, without a ring.
    case gear
    /// ⌘, (the panel, the window itself, the menu bar panel by its key): the section chosen last, the ring on the sidebar.
    case commaKey
    /// "Settings…" in Zembil's menu bar panel and in the classic menu.
    case menu
    /// The accounts' "Settings" (their menu, their panel), their menu's "Show accounts" and the island's word about them
    /// (their cards are in this section), and the accounts panel's "Rules…".
    case accounts
    /// The global key's notice on the island (a click on it, its "Change Shortcut…") and the menus' line about the key.
    case shortcut
    /// "About Zembil" (both menus), the update's notice and its line in the menus.
    case about
    /// ctl: a section by name or number (agent runs).
    case section(SettingsWindowSection)

    /// nil: the section chosen last (or the one shown while the window is open).
    var section: SettingsWindowSection? {
        switch self {
        case .gear, .commaKey, .menu: nil
        case .accounts: .accounts
        case .shortcut: .shortcuts
        case .about: .about
        case let .section(section): section
        }
    }

    /// Opened from the keyboard: the sidebar takes the keyboard with its ring.
    var byKeyboard: Bool { self == .commaKey }
}

/// Where the app's doors lead: the settings window's link in the app; tests record the door instead, so that every way
/// in (the menus, the notices, the accounts, ⌘, in the panel) is driven through the app's own code without a window.
@MainActor
protocol SettingsDoorOpening: AnyObject {
    func open(_ door: SettingsDoor)
}

extension SettingsWindowLink: SettingsDoorOpening {}

/// The quake panel as the settings window sees it: where it is and, when the window closes, the keyboard back. The window
/// never shows or hides it.
@MainActor
protocol SettingsPanelSide: AnyObject {
    /// Out (shown, or on its way in) and on screen.
    var isOut: Bool { get }
    var frame: CGRect { get }
    /// Makes the panel key again with its focused pane first (it is non-activating: the app stays as it is).
    func takeKeyboard()
}

/// The app's quake panel for the settings window: out while it is wanted and on screen; given the keyboard back through
/// `show(makeKey:)`, which for a panel at rest only makes it key with its focused pane first.
@MainActor
final class QuakePanelSide: SettingsPanelSide {
    let panel: BodyPanelController
    private let onScreen: @MainActor () -> Bool

    init(panel: BodyPanelController, onScreen: @escaping @MainActor () -> Bool) {
        self.panel = panel
        self.onScreen = onScreen
    }

    var isOut: Bool { onScreen() && panel.wantShown }
    var frame: CGRect { panel.panel.frame }
    func takeKeyboard() { panel.show(makeKey: true) }
}

/// The app's side of the settings window (feat/v2-sw-wire): the one controller, made the first time the window opens;
/// the doors; the activation on open and the keyboard's way back on close. The window is independent of the quake panel:
/// nothing here shows, hides or keeps the panel (it only reads where the panel is and, on close, hands it the keyboard).
@MainActor
final class SettingsWindowLink {
    /// What the link needs of the app; tests give fakes.
    struct Host {
        /// The window's content: the settings with the app's context (made once, with the window).
        var makeView: @MainActor () -> SettingsWindowView
        /// The app's defaults; demos, tests and agent runs: in memory.
        var memory: any SettingsWindowMemory
        /// The app's own activation (`SystemActivator`); nil in agent runs: nothing takes the focus from the owner's app.
        var activator: (any SettingsWindowActivator)?
        /// The quake panel: read for where the window opens and who gets the keyboard back; never shown or hidden.
        var panel: any SettingsPanelSide
        /// Another of Zembil's windows that takes typing is on screen.
        var otherWindowOnScreen: @MainActor () -> Bool
    }

    private let host: Host
    private(set) var controller: SettingsWindowController?
    /// Before each opening, with the section asked for (nil: the last one): the login item read again, About's rows.
    var willOpen: ((SettingsWindowSection?) -> Void)?
    /// After each opening, with the section shown: the tour.
    var didOpen: ((SettingsWindowSection) -> Void)?
    /// The window went away (✕, ⌘W, Esc).
    var didClose: (() -> Void)?
    /// The window was made (the first opening, or ctl's first use).
    var didMakeWindow: ((SettingsWindowController) -> Void)?

    init(host: Host) { self.host = host }

    /// The window, made on first use (ctl's settings files need it without opening it).
    var window: SettingsWindowController {
        if let controller { return controller }
        let made = SettingsWindowController(view: host.makeView(), memory: host.memory)
        made.activator = host.activator
        let panel = host.panel
        made.panelFrame = { panel.isOut ? panel.frame : nil }
        // Closed while the panel is out: typing goes on in its focused pane. A hidden panel stays hidden.
        made.focusPanel = { if panel.isOut { panel.takeKeyboard() } }
        made.otherWindowOnScreen = host.otherWindowOnScreen
        made.onClose = { [weak self] in self?.didClose?() }
        // ⌘, inside the window brings it forward with the ring on the sidebar; it never closes it.
        made.view.onComma = { [weak self] in self?.open(.commaKey) }
        controller = made
        didMakeWindow?(made)
        return made
    }

    var isOpen: Bool { controller?.isOpen ?? false }

    func open(_ door: SettingsDoor) { open(section: door.section, byKeyboard: door.byKeyboard) }

    /// Opens on `section` (nil: the last one chosen), on the screen in use, active and in front; brings it forward when it
    /// is open already (a window behind other apps has no Dock icon or ⌘-Tab entry to come back by).
    func open(section: SettingsWindowSection?, byKeyboard: Bool) {
        willOpen?(section)
        let window = self.window
        window.show(section, byKeyboard: byKeyboard)
        didOpen?(window.view.section)
    }

    func close() { controller?.close() }

    /// The panel's gear opens the window (or brings it forward) on the section chosen last. It never shows a surface in
    /// the panel: the panel stays as it is.
    func attachGear(_ chrome: ChromeView) {
        chrome.onSettings = { [weak self] _ in self?.open(.gear) }
    }
}
