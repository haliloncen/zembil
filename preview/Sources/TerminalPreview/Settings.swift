import AccountKit
import AccountViewKit
import EngineKit
import Foundation
import HotKeyKit
import NotchKit
import PanelKit
import SettingsKit
import SmartKit
import SoundKit

/// Fills the settings model from UserDefaults and writes changes back. Agent runs pass no defaults and leave the owner's
/// settings alone. Only values somebody changed are stored, so that better defaults still reach everyone else.
@MainActor
final class Settings {
    let model = SettingsModel()
    /// Whether the global key is ours; the settings' shortcut row and the app's notices read it (AppController+HotKey).
    let hotKeyStatus = HotKeyStatus()
    private let defaults: UserDefaults?

    /// The characters the picker offers, the main one first.
    static let mascots = MascotKind.offered
    private static let noMascot = "yok"
    /// Beside "accountsMenuBarShows": 2 once the value is read with the automatic display (fix/v2-accounts-menubar).
    static let menuBarShowsVersionKey = "accountsMenuBarShowsVersion"
    static let menuBarShowsVersion = 2

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        model.mascotID = MascotKind.standard.rawValue
        guard let defaults else { return }
        func number(_ key: String) -> Double? { (defaults.object(forKey: key) as? NSNumber)?.doubleValue }
        func flag(_ key: String) -> Bool? { (defaults.object(forKey: key) as? NSNumber)?.boolValue }
        model.setSilently { m in
            if let theme = defaults.string(forKey: "theme").flatMap(ThemeCatalog.find) { m.themeID = theme.id }
            if let family = defaults.string(forKey: "fontFamily") { m.fontFamily = family }
            if let v = number("fontSize") { m.fontSize = v }
            if let v = number("lineHeight") { m.lineHeight = v }
            // The first preview stored the panel's own names for these.
            if let v = defaults.string(forKey: "backdrop").flatMap(BackdropMode.init(rawValue:)) { m.backdrop = v.setting }
            if let v = number("opacity"), v > 0 { m.opacity = v }
            if let v = defaults.string(forKey: "preset").flatMap(PanelPreset.init(rawValue:)) { m.position = v }
            for preset in PanelPreset.arrangements {
                if let size = defaults.array(forKey: "size.\(preset.rawValue)") as? [Double], size.count == 2 {
                    m.sizes[preset] = preset.placed(SettingsSize(width: size[0], height: size[1]))
                }
            }
            if let free = defaults.array(forKey: "size.free") as? [Double], free.count == 4 {
                m.sizes[.free] = SettingsSize(width: free[0], height: free[1], place: free[2], drop: free[3])
            }
            if let v = number("cornerRadius") { m.cornerRadius = v }
            if let v = defaults.string(forKey: "tabTitle").flatMap(SettingsTabTitle.init(rawValue:)) { m.tabTitle = v }
            if let v = HotKeyCombo(stored: defaults.dictionary(forKey: "hotKey")) { m.hotKey = v }
            if let id = defaults.string(forKey: "mascot") {
                // Somebody that is no longer offered gives way to the main one.
                m.mascotID = id == Self.noMascot ? nil : Self.mascots.contains { $0.rawValue == id } ? id : m.mascotID
            }
            if let v = defaults.string(forKey: "mascotPlace").flatMap(SettingsMascotPlace.init(rawValue:)) { m.mascotPlace = v }
            if let v = defaults.string(forKey: "mascotEnergy").flatMap(SettingsMascotEnergy.init(rawValue:)) { m.mascotEnergy = v }
            if let v = flag("notchStatus") { m.notchStatus = v }
            if let v = flag("notchHoverDetails") { m.notchHoverDetails = v }
            if let v = number("notchMinimumSeconds") { m.notchMinimumSeconds = v }
            if let v = number("notchCardSeconds") { m.notchCardSeconds = v }
            if let v = flag("capsuleWithoutNotch") { m.capsuleWithoutNotch = v }
            if let v = flag("claudeAccounts") { m.claudeAccounts = v }
            if let v = flag("accountsMenuBar") { m.accountsMenuBar = v }
            // The old default "fiveHour" becomes the automatic display once (fix/v2-accounts-menubar); the mark says it happened.
            let marked = defaults.integer(forKey: Self.menuBarShowsVersionKey) >= Self.menuBarShowsVersion
            let shows = defaults.string(forKey: "accountsMenuBarShows")
            if let v = MenuBarDisplay.stored(shows, marked: marked) { m.accountsMenuBarShows = v }
            if !marked {
                if shows != nil { defaults.set(m.accountsMenuBarShows.rawValue, forKey: "accountsMenuBarShows") }
                defaults.set(Self.menuBarShowsVersion, forKey: Self.menuBarShowsVersionKey)
            }
            if let v = flag("accountsMenuBarName") { m.accountsMenuBarName = v }
            if let v = number("accountsFiveHourLine") { m.accountsFiveHourLine = v }
            if let v = number("accountsWeeklyLine") { m.accountsWeeklyLine = v }
            if let v = defaults.string(forKey: "accountsStrategy").flatMap(SwitchStrategy.init(rawValue:)) { m.accountsStrategy = v }
            if let v = flag("accountsReturnToPriority") { m.accountsReturnToPriority = v }
            if let v = number("accountsMinimumGain") { m.accountsMinimumGain = v }
            if let v = number("accountsPauseMinutes") { m.accountsPauseMinutes = v }
            if let v = number("accountsStaleMinutes") { m.accountsStaleMinutes = v }
            if let v = flag("smartLinks") { m.smartLinks = v }
            if let v = defaults.string(forKey: "smartEditor"), !v.isEmpty { m.smartEditor = v }
            if let v = defaults.string(forKey: "smartHints").flatMap(SmartHoverHints.init(rawValue:)) { m.smartHints = v }
            if let v = defaults.string(forKey: "smartFolderAction").flatMap(SmartFolderAction.init(rawValue:)) { m.smartFolderAction = v }
            if let v = defaults.string(forKey: "agentsTab").flatMap(SettingsAgentsTab.init(rawValue:)) { m.agentsTab = v }
            // feat/v2-sounds: the names a settings file uses.
            if let v = flag("sounds") { m.soundsEnabled = v }
            if let v = number("soundVolume") { m.soundVolume = v }
            if let v = flag("soundsWhenLooking") { m.soundsWhenLooking = v }
            if let v = flag("restoreTabs") { m.restoreTabs = v }
            if let v = flag("hideOnFocusLoss") { m.hideOnFocusLoss = v }
            if let v = flag("edgeOnFocusLoss") { m.edgeOnFocusLoss = v }
            for event in SoundEvent.allCases {
                guard let stored = defaults.dictionary(forKey: SettingsTransfer.soundName(event)) else { continue }
                m[sound: event] = EventSound(stored: stored, fallback: event.defaultChoice)
            }
        }
    }

    func store(_ setting: SettingsChange.Setting) {
        guard let defaults else { return }
        let m = model
        switch setting {
        case .theme: defaults.set(m.themeID, forKey: "theme")
        case .fontFamily: defaults.set(m.fontFamily, forKey: "fontFamily")
        case .fontSize: defaults.set(m.fontSize, forKey: "fontSize")
        case .lineHeight: defaults.set(m.lineHeight, forKey: "lineHeight")
        case .backdrop: defaults.set(m.backdrop.mode.rawValue, forKey: "backdrop")
        case .opacity: defaults.set(m.opacity, forKey: "opacity")
        case .position: defaults.set(m.position.rawValue, forKey: "preset")
        case .size:
            for (preset, size) in m.sizes {
                // An arrangement stands where it stands; the free panel's place is stored with it.
                defaults.set([size.width, size.height] + (preset == .free ? [size.place, size.drop] : []), forKey: "size.\(preset.rawValue)")
            }
            if m.sizes[.free] == nil { defaults.removeObject(forKey: "size.free") }
        case .cornerRadius: defaults.set(m.cornerRadius, forKey: "cornerRadius")
        case .tabTitle: defaults.set(m.tabTitle.rawValue, forKey: "tabTitle")
        case .hotKey: defaults.set(m.hotKey.stored, forKey: "hotKey")
        case .mascot: defaults.set(m.mascotID ?? Self.noMascot, forKey: "mascot")
        case .mascotPlace: defaults.set(m.mascotPlace.rawValue, forKey: "mascotPlace")
        case .mascotEnergy: defaults.set(m.mascotEnergy.rawValue, forKey: "mascotEnergy")
        case .notchStatus: defaults.set(m.notchStatus, forKey: "notchStatus")
        case .notchHoverDetails: defaults.set(m.notchHoverDetails, forKey: "notchHoverDetails")
        case .notchMinimumSeconds: defaults.set(m.notchMinimumSeconds, forKey: "notchMinimumSeconds")
        case .notchCardSeconds: defaults.set(m.notchCardSeconds, forKey: "notchCardSeconds")
        case .capsuleWithoutNotch: defaults.set(m.capsuleWithoutNotch, forKey: "capsuleWithoutNotch")
        case .claudeAccounts: defaults.set(m.claudeAccounts, forKey: "claudeAccounts")
        // The same names as in a settings file (accounts2).
        case .accountsMenuBar: defaults.set(m.accountsMenuBar, forKey: "accountsMenuBar")
        case .accountsMenuBarShows:
            defaults.set(m.accountsMenuBarShows.rawValue, forKey: "accountsMenuBarShows")
            defaults.set(Self.menuBarShowsVersion, forKey: Self.menuBarShowsVersionKey)
        case .accountsMenuBarName: defaults.set(m.accountsMenuBarName, forKey: "accountsMenuBarName")
        case .accountsFiveHourLine: defaults.set(m.accountsFiveHourLine, forKey: "accountsFiveHourLine")
        case .accountsWeeklyLine: defaults.set(m.accountsWeeklyLine, forKey: "accountsWeeklyLine")
        case .accountsStrategy: defaults.set(m.accountsStrategy.rawValue, forKey: "accountsStrategy")
        case .accountsReturnToPriority: defaults.set(m.accountsReturnToPriority, forKey: "accountsReturnToPriority")
        case .accountsMinimumGain: defaults.set(m.accountsMinimumGain, forKey: "accountsMinimumGain")
        case .accountsPauseMinutes: defaults.set(m.accountsPauseMinutes, forKey: "accountsPauseMinutes")
        case .accountsStaleMinutes: defaults.set(m.accountsStaleMinutes, forKey: "accountsStaleMinutes")
        case .smartLinks: defaults.set(m.smartLinks, forKey: "smartLinks")
        case .smartEditor: defaults.set(m.smartEditor, forKey: "smartEditor")
        case .smartHints: defaults.set(m.smartHints.rawValue, forKey: "smartHints")
        case .smartFolderAction: defaults.set(m.smartFolderAction.rawValue, forKey: "smartFolderAction")
        case .agentsTab: defaults.set(m.agentsTab.rawValue, forKey: "agentsTab")
        case .sounds: defaults.set(m.soundsEnabled, forKey: "sounds")
        case .soundVolume: defaults.set(m.soundVolume, forKey: "soundVolume")
        case .soundsWhenLooking: defaults.set(m.soundsWhenLooking, forKey: "soundsWhenLooking")
        case .soundNeedsYou, .soundAgentFinished, .soundCommandFinished, .soundCommandFailed, .soundBell, .soundAccountSwitched, .soundUpdateReady:
            for event in SoundEvent.allCases where SettingsModel.soundSetting(event) == setting {
                defaults.set(m[sound: event].stored, forKey: SettingsTransfer.soundName(event))
            }
        case .restoreTabs: defaults.set(m.restoreTabs, forKey: "restoreTabs")
        case .hideOnFocusLoss: defaults.set(m.hideOnFocusLoss, forKey: "hideOnFocusLoss")
        case .edgeOnFocusLoss: defaults.set(m.edgeOnFocusLoss, forKey: "edgeOnFocusLoss")
        }
    }

    // MARK: the global key at launch (docs/v2/hotkey.md)

    /// The key as stored, nil when nothing readable is: the one-time move to F1 (`HotKeyLaunch`) looks at it.
    var storedHotKey: HotKeyCombo? { HotKeyCombo(stored: defaults?.dictionary(forKey: "hotKey")) }

    /// The move from the old default F2 to F1 has run on this Mac (2026-12-18). Not a setting: it never travels in a
    /// settings file, so another Mac makes the move on its own.
    var hotKeyMovedToF1: Bool { defaults?.bool(forKey: "hotKeyMovedToF1") ?? false }

    /// What the launch decided: the model holds its key (quietly: nothing changed for the user to hear about), the stored
    /// key is written or forgotten, and the move is marked as done.
    func apply(_ outcome: HotKeyLaunch.Outcome) {
        model.setSilently { $0.hotKey = outcome.combo }
        hotKeyStatus.problem = outcome.problem
        guard let defaults else { return }
        switch outcome.store {
        case .keep: break
        case let .write(combo): defaults.set(combo.stored, forKey: "hotKey")
        case .remove: defaults.removeObject(forKey: "hotKey")
        }
        defaults.set(true, forKey: "hotKeyMovedToF1")
    }

    /// SmartKit's settings as the feature takes them.
    var smart: SmartSettings {
        SmartSettings(enabled: model.smartLinks, editorID: model.smartEditor, hints: model.smartHints, folderAction: model.smartFolderAction)
    }
    var panelTheme: PanelTheme { PanelTheme(background: model.theme.background, isDark: model.theme.isDark) }
    var engineTheme: EngineTheme { EngineTheme(model.theme) }
    var engineFont: EngineFont { EngineFont(family: model.fontFamily, size: Float(model.fontSize), lineHeight: model.lineHeight) }
}

extension BackdropMode {
    var setting: SettingsBackdrop {
        switch self {
        case .glass, .glassSibling, .clear: .glass
        case .vev: .blur
        case .opaque: .opaque
        }
    }
}

extension SettingsBackdrop {
    var mode: BackdropMode {
        switch self {
        case .glass: .glass
        case .blur: .vev
        case .opaque: .opaque
        }
    }
}

extension EngineTheme {
    init(_ palette: TerminalPalette) {
        func hex(_ rgb: UInt32) -> String { String(format: "%06x", rgb) }
        self.init(name: palette.name, background: hex(palette.background), foreground: hex(palette.foreground), cursor: hex(palette.cursor),
                  palette: palette.readable.map { "#" + hex($0) })
    }
}
