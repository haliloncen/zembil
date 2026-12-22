import AccountKit
import AppKit
import HotKeyKit
import LocaleKit
import LoginItemKit
import PanelKit
import SmartKit
import SoundKit

/// One character for the picker.
public struct MascotChoice: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    /// It can hang under the notch as well as sit beside it.
    public var canHang: Bool

    public init(id: String, name: String, canHang: Bool = false) {
        self.id = id
        self.name = name
        self.canHang = canHang
    }
}

/// What the notch stage shows.
public enum NotchStageState: String, CaseIterable, Sendable {
    case idle, busy, waiting, done, failed

    var label: String {
        switch self {
        case .idle: SettingsKitStrings.idle
        case .busy: SettingsKitStrings.running
        case .waiting: SettingsKitStrings.waiting
        case .done: SettingsKitStrings.done
        case .failed: SettingsKitStrings.failed
        }
    }
}

/// The screen the panel opens on, for the miniature.
public struct SettingsScreen: Equatable, Sendable {
    public var size: CGSize
    public var menuBarHeight: CGFloat
    /// nil: a display without a notch.
    public var notchSize: CGSize?
    /// What a visible Dock takes.
    public var dock: DockRoom

    public init(size: CGSize, menuBarHeight: CGFloat, notchSize: CGSize?, dock: DockRoom = .none) {
        self.size = size
        self.menuBarHeight = menuBarHeight
        self.notchSize = notchSize
        self.dock = dock
    }

    @MainActor public init(_ geometry: ScreenGeometry) {
        self.init(size: geometry.frame.size, menuBarHeight: geometry.menuBarHeight, notchSize: geometry.notchRect?.size, dock: geometry.dock)
    }
}

/// One line of the shortcut list. Each inner array is one combination, key by key: [["⌃", "⇥"], ["⌃", "⇧", "⇥"]].
public struct ShortcutInfo: Equatable, Sendable {
    public var title: String
    public var keys: [[String]]

    public init(_ title: String, _ keys: [[String]]) {
        self.title = title
        self.keys = keys
    }
}

/// What only the app knows. Everything has a default, so the surface also runs alone.
@MainActor
public struct SettingsContext {
    /// Installed monospaced families, in the order they are offered.
    public var fontFamilies: [String]
    public var screen: @MainActor () -> SettingsScreen
    /// The desktop picture for the miniature; nil draws one.
    public var wallpaper: NSImage?
    /// Columns and rows of the real panel. nil: worked out from the font.
    public var grid: (@MainActor () -> (columns: Int, rows: Int)?)?
    /// Contrast of the text over the worst desktop. nil: worked out from the measured materials (`Contrast`).
    public var contrast: (@MainActor (SettingsModel) -> Double)?

    public var mascots: [MascotChoice]
    /// A living preview of one character at this size.
    public var mascotView: (@MainActor (_ id: String, _ size: CGSize) -> NSView)?
    /// The same for the notch stage, where the character reacts to a state. nil: `mascotView` is used. At rest the size is
    /// 37:39 from the top edge of the screen; the notch covers the upper 32/39, the rest hangs out below it.
    public var mascotStageView: (@MainActor (_ id: String, _ state: NotchStageState, _ size: CGSize) -> NSView)?

    /// Recording begins: let go of the global key, so that pressing it can be recorded.
    public var suspendHotKey: @MainActor () -> Void
    /// Try to take this key. Returns a short reason when it cannot be had, nil when it is ours now: alone, or shared with
    /// another app, which the app then says in `hotKeyStatus`.
    public var registerHotKey: @MainActor (HotKeyCombo) -> String?
    /// Recording was cancelled: take the old key back.
    public var resumeHotKey: @MainActor () -> Void
    /// F1, F2 … need the fn key on this Mac.
    public var functionKeysNeedFn: Bool
    /// Whether the key is ours (the app's, live): while it is not wholly, the shortcut row names the problem and offers
    /// "Use F2" (unless F2 is held elsewhere too) and "Change Shortcut…"; `wantsRecording` starts recording when the row
    /// shows. The default knows of no problem.
    public var hotKeyStatus = HotKeyStatus()
    public var shortcuts: [ShortcutInfo]

    /// Written into exported settings files.
    public var appVersion = SettingsContext.bundleVersion()
    /// The About page as a section of the settings window (feat/v2-settings-window): the app's own view (AboutKit), made
    /// once and kept, in the window's colours (asked again whenever they change: the system's appearance, the theme's
    /// accent), and its height at the pane's width. nil: the section says only the version.
    public var aboutPage: (@MainActor (_ width: CGFloat, _ colors: SettingsPageColors) -> (view: NSView, height: CGFloat))?
    /// The tour's door at the foot, beside "Hakkında": what it opens; nil leaves it out. Its word is the settings' own
    /// (`SettingsKitStrings.tour`), in the surface's language like the foot's other three (pack9: a title handed in from
    /// outside stayed English where the surface was drawn in another language).
    public var showTour: (@MainActor () -> Void)?
    /// Ask where to save a settings file; answer nil when cancelled. nil: the plain system panel.
    public var chooseExportFile: (@MainActor (_ suggestedName: String, _ done: @escaping @MainActor (URL?) -> Void) -> Void)?
    /// Ask for a settings file to read. nil: the plain system panel.
    public var chooseImportFile: (@MainActor (_ done: @escaping @MainActor (URL?) -> Void) -> Void)?
    /// The language picker in Genel. The default keeps the choice in memory; the app passes
    /// `PreferencesLanguageStore.app()` when its settings are stored (never in agent runs).
    public var language = LanguagePreference(store: MemoryLanguageStore.mac(), running: AppLocale.shown)
    /// "Open at login" in Genel. The default is a login item in memory, never the system's: only the app passes
    /// `LoginItemServices.forLaunch()`, which is the system's for the user's own Zembil alone (never in agent runs).
    public var loginItem = LoginItemPreference(service: MemoryLoginItemService())
    /// The editors for ⌘O in Genel, with their apps (`EditorCatalog.installed`). Empty: the row says none was found.
    public var smartEditors: [(Editor, URL)] = []
    /// Claude accounts' service, for the settings window's Claude accounts section (feat/v2-sw-sections-b): its rules card
    /// shows auto-switch's switch (the service's own setting, as in the accounts panel) and what it would do next. The rules
    /// themselves are the model's (`SettingsModel.accountRules`), which the app hands to the service, as the panel's editor
    /// did. nil: the card shows the rules alone. Demos and tests pass a service in memory, never the app's.
    public var accountService: AccountService?
    /// The account cards in that section (feat/acct-settings: they left the agents dashboard): "Sign in another account" and
    /// a card's "Sign in again" hand the sign-in to the app, which runs it in a new terminal tab and shows the panel with it;
    /// nil: those buttons do nothing (demos and tests).
    public var signInAccount: (@MainActor (AccountService.SignInLaunch) -> Void)?
    /// "Change order…" under the cards: the app opens the accounts panel (where the priority order is dragged) below this
    /// rectangle on the screen, or under its menu bar item; nil: the button does not show.
    public var openAccountsPanel: (@MainActor (NSRect) -> Void)?
    /// The sounds the sounds page offers (feat/v2-sounds): the Mac's own and the user's, by name. The default lists this
    /// Mac's folders (names only).
    public var sounds = SoundCatalog.scan()
    /// Plays a sound once, at the chosen volume, when it is chosen or its play mark is pressed. nil: nothing plays (demos and
    /// tests pass a recording player's preview, never a real one).
    public var previewSound: (@MainActor (_ name: String) -> Void)?

    public init(fontFamilies: [String] = Self.installedMonospacedFamilies(),
                screen: @escaping @MainActor () -> SettingsScreen = Self.currentScreen,
                wallpaper: NSImage? = nil,
                grid: (@MainActor () -> (columns: Int, rows: Int)?)? = nil,
                contrast: (@MainActor (SettingsModel) -> Double)? = nil,
                mascots: [MascotChoice] = [],
                mascotView: (@MainActor (String, CGSize) -> NSView)? = nil,
                mascotStageView: (@MainActor (String, NotchStageState, CGSize) -> NSView)? = nil,
                suspendHotKey: @escaping @MainActor () -> Void = {},
                registerHotKey: @escaping @MainActor (HotKeyCombo) -> String? = { _ in nil },
                resumeHotKey: @escaping @MainActor () -> Void = {},
                functionKeysNeedFn: Bool = Self.systemFunctionKeysNeedFn(),
                shortcuts: [ShortcutInfo] = Self.defaultShortcuts) {
        self.fontFamilies = fontFamilies
        self.screen = screen
        self.wallpaper = wallpaper
        self.grid = grid
        self.contrast = contrast
        self.mascots = mascots
        self.mascotView = mascotView
        self.mascotStageView = mascotStageView
        self.suspendHotKey = suspendHotKey
        self.registerHotKey = registerHotKey
        self.resumeHotKey = resumeHotKey
        self.functionKeysNeedFn = functionKeysNeedFn
        self.shortcuts = shortcuts
    }

    public static func bundleVersion() -> String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// In the language shown now: worked out each time, never kept.
    public static var defaultShortcuts: [ShortcutInfo] {
        [
            ShortcutInfo(SettingsKitStrings.newTab, [["⌘", "T"]]),
            ShortcutInfo(SettingsKitStrings.closeTab, [["⌘", "W"]]),
            ShortcutInfo(SettingsKitStrings.goToTab, [["⌘", "1 – 9"]]),
            ShortcutInfo(SettingsKitStrings.nextPreviousTab, [["⌃", "⇥"], ["⌃", "⇧", "⇥"]]),
            ShortcutInfo(SettingsKitStrings.splitRightDown, [["⌘", "D"], ["⇧", "⌘", "D"]]),
            ShortcutInfo(SettingsKitStrings.movePanes, [["⌘", "]"]]),
            ShortcutInfo(SettingsKitStrings.settings, [["⌘", ","]]),
        ]
    }

    public static func currentScreen() -> SettingsScreen {
        guard let screen = screenForPointer() else {
            return SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32))
        }
        return SettingsScreen(ScreenGeometry(screen: screen))
    }

    /// "F1, F2 … standart işlev tuşu" in System Settings is off when the value is missing or 0.
    public static func systemFunctionKeysNeedFn() -> Bool { !UserDefaults.standard.bool(forKey: "com.apple.keyboard.fnState") }

    /// Families with a fixed pitch that can write Turkish, known favourites first.
    public static func installedMonospacedFamilies() -> [String] {
        // Font names stay as they are. l10n-scan: off
        let favourites = ["Fira Code", "JetBrains Mono", "SF Mono", "Cascadia Code", "Hack", "IBM Plex Mono", "Source Code Pro", "Iosevka", "Menlo", "Monaco"]
        let manager = NSFontManager.shared
        var families = Set<String>()
        for name in manager.availableFontNames(with: .fixedPitchFontMask) ?? [] {
            guard let font = NSFont(name: name, size: 12), let family = font.familyName, !family.hasPrefix(".") else { continue }
            let needed = CharacterSet(charactersIn: "ağışİçöü{}=>")
            // l10n-scan: on
            if font.coveredCharacterSet.isSuperset(of: needed) { families.insert(family) }
        }
        let known = favourites.filter(families.contains)
        return known + families.subtracting(known).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
