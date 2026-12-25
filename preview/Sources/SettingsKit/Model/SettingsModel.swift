import AccountKit
import AccountViewKit
import CoreGraphics
import Foundation
import HotKeyKit
import Observation
import PanelKit
import SmartKit
import SoundKit

/// How the terminal background is made.
public enum SettingsBackdrop: String, CaseIterable, Sendable {
    case glass, blur, opaque

    public var label: String {
        switch self {
        case .glass: SettingsKitStrings.glass
        case .blur: SettingsKitStrings.blurred
        case .opaque: SettingsKitStrings.opaque
        }
    }
}

/// How lively the mascot is. The raw values are those of NotchKit's `MascotEnergy`.
public enum SettingsMascotEnergy: String, CaseIterable, Sendable {
    case calm, normal, playful

    public var label: String {
        switch self {
        case .calm: SettingsKitStrings.calm
        case .normal: SettingsKitStrings.normal
        case .playful: SettingsKitStrings.playful
        }
    }
}

/// Where a mascot that can hang stays. The raw values are those of NotchKit's `MascotPerch`.
public enum SettingsMascotPlace: String, CaseIterable, Sendable {
    case below, beside

    public var label: String {
        switch self {
        case .below: SettingsKitStrings.below
        case .beside: SettingsKitStrings.beside
        }
    }
}

/// What is written on a tab. The raw values are those of SessionKit's `TabTitleStyle`.
public enum SettingsTabTitle: String, CaseIterable, Sendable {
    case automatic, folder, path, program

    public var label: String {
        switch self {
        case .automatic: SettingsKitStrings.automatic
        case .folder: SettingsKitStrings.folder
        case .path: SettingsKitStrings.path
        case .program: SettingsKitStrings.program
        }
    }
}

/// What the panel does when another app gets the keyboard: `hideOnFocusLoss` and `edgeOnFocusLoss` as the one answer the
/// Panel section asks for.
public enum SettingsFocusLoss: CaseIterable, Sendable {
    case stay, edge, hide

    public var label: String {
        switch self {
        case .stay: SettingsKitStrings.stayOpen
        case .edge: SettingsKitStrings.leaveAnEdge
        case .hide: SettingsKitStrings.hideOnSwitch
        }
    }
}

/// The agents dashboard's tab chosen last (feat/v2-agent-tabs). The raw values are those of AgentPanelKit's `DashboardTab`:
/// "summary", or the agent's own name as AgentKit's `AgentKind` has it.
public enum SettingsAgentsTab: String, CaseIterable, Sendable {
    case summary, claude, codex, opencode, gemini, cursor

    public var label: String {
        switch self {
        case .summary: SettingsKitStrings.agentsSummary
        // Product names stay in every language. l10n-scan: off
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .opencode: "OpenCode"
        case .gemini: "Gemini CLI"
        case .cursor: "Cursor"
        // l10n-scan: on
        }
    }
}

/// The panel's size and place, as PanelKit takes them.
public typealias SettingsSize = PanelSize

/// Everything a slider can reach.
public enum SettingsLimits {
    public static let fontSize: ClosedRange<Double> = 11 ... 20
    public static let lineHeight: ClosedRange<Double> = 1.1 ... 1.8
    public static let opacity: ClosedRange<Double> = 0.5 ... 1
    public static let size: ClosedRange<Double> = 28 ... 100
    public static let cornerRadius: ClosedRange<Double> = 14 ... 34
    public static let minimumSeconds: ClosedRange<Double> = 0 ... 60
    public static let cardSeconds: ClosedRange<Double> = 0 ... 15
    /// Claude accounts' auto-switch (AccountKit's `AutoSwitchRules`): lines in percent, the gain in points, the pause and the
    /// age of a reading in minutes.
    public static let accountsLine: ClosedRange<Double> = AutoSwitchRules.lineRange
    public static let accountsGain: ClosedRange<Double> = AutoSwitchRules.gainRange
    public static let accountsPauseMinutes: ClosedRange<Double> = (AutoSwitchRules.cooldownRange.lowerBound / 60) ... (AutoSwitchRules.cooldownRange.upperBound / 60)
    public static let accountsStaleMinutes: ClosedRange<Double> = (AutoSwitchRules.staleRange.lowerBound / 60) ... (AutoSwitchRules.staleRange.upperBound / 60)
    /// Sounds (feat/v2-sounds): a fraction of the Mac's own volume.
    public static let soundVolume: ClosedRange<Double> = 0 ... 1
}

/// Which value changed, and whether the control is still being dragged. A drag ends with one last change whose
/// `isDragging` is false, so the app can apply cheaply on the way and store once.
public struct SettingsChange: Equatable, Sendable {
    public enum Setting: String, CaseIterable, Sendable {
        case theme, fontFamily, fontSize, lineHeight, tabTitle
        case backdrop, opacity, position, size, cornerRadius
        case hotKey
        case mascot, mascotPlace, mascotEnergy, notchStatus, notchHoverDetails, notchMinimumSeconds, notchCardSeconds, capsuleWithoutNotch
        case claudeAccounts
        case accountsMenuBar, accountsMenuBarShows, accountsMenuBarName
        case accountsFiveHourLine, accountsWeeklyLine, accountsStrategy, accountsReturnToPriority, accountsMinimumGain, accountsPauseMinutes, accountsStaleMinutes
        case smartLinks, smartEditor, smartHints, smartFolderAction
        case agentsTab
        // feat/v2-sounds: the switch, the volume, the looking rule and one choice per `SoundEvent`.
        case sounds, soundVolume, soundsWhenLooking
        case soundNeedsYou, soundAgentFinished, soundCommandFinished, soundCommandFailed, soundBell, soundAccountSwitched
        // 2026-12-19: the update notice's sound.
        case soundUpdateReady
        // 2026-12-19 (feat/session-restore): the tabs come back at the next launch.
        case restoreTabs
        // 2026-12-24: the panel goes when another app gets the keyboard.
        case hideOnFocusLoss
        // 2026-12-25: going that way, it leaves an edge on screen.
        case edgeOnFocusLoss
    }

    public var setting: Setting
    public var isDragging: Bool

    public init(setting: Setting, isDragging: Bool) {
        self.setting = setting
        self.isDragging = isDragging
    }
}

/// The values behind the settings surface. No storage in here: the app fills it, and hears about changes in `onChange`.
@MainActor
@Observable
public final class SettingsModel {
    // MARK: Görünüm
    public var themeID = ThemeCatalog.defaultID { didSet { changed(\.themeID, .theme, themeID != oldValue) } }
    // A font's name. l10n-scan: off
    public var fontFamily = "Fira Code" { didSet { changed(\.fontFamily, .fontFamily, fontFamily != oldValue) } }
    // l10n-scan: on
    /// Points.
    public var fontSize = 14.0 { didSet { keep(\.fontSize, in: SettingsLimits.fontSize, old: oldValue, .fontSize) } }
    /// Row height as a multiple of the font size.
    public var lineHeight = 1.4 { didSet { keep(\.lineHeight, in: SettingsLimits.lineHeight, old: oldValue, .lineHeight) } }
    public var tabTitle = SettingsTabTitle.automatic { didSet { changed(\.tabTitle, .tabTitle, tabTitle != oldValue) } }

    // MARK: Panel
    public var backdrop = SettingsBackdrop.blur { didSet { changed(\.backdrop, .backdrop, backdrop != oldValue) } }
    /// 0.5 … 1, the theme background over the blur. Not used while `backdrop` is opaque.
    public var opacity = 0.8 { didSet { keep(\.opacity, in: SettingsLimits.opacity, old: oldValue, .opacity) } }
    public var position = PanelPreset.ust { didSet { changed(\.position, .position, position != oldValue) } }
    /// One size for each arrangement, and the free panel's with its place once there was one. `width` and `height` are the
    /// current one's.
    public var sizes: [PanelPreset: SettingsSize] = SettingsModel.defaultSizes { didSet { changed(\.sizes, .size, sizes != oldValue) } }
    /// Points, the sheet's outer radius.
    public var cornerRadius = 26.0 { didSet { keep(\.cornerRadius, in: SettingsLimits.cornerRadius, old: oldValue, .cornerRadius) } }

    /// The panel goes when another app gets the keyboard (docs/v2/body.md, "Leaving with the keyboard"). Off by default: it
    /// stays until it is hidden.
    public var hideOnFocusLoss = false { didSet { changed(\.hideOnFocusLoss, .hideOnFocusLoss, hideOnFocusLoss != oldValue) } }
    /// Going that way, the panel leaves an edge at the side of its display. Says nothing while `hideOnFocusLoss` is off. On by
    /// default, so that a Mac that had the panel hide before there was an edge has one.
    public var edgeOnFocusLoss = true { didSet { changed(\.edgeOnFocusLoss, .edgeOnFocusLoss, edgeOnFocusLoss != oldValue) } }

    // MARK: Kısayol
    /// F1 since 2026-12-18 (`HotKeyCombo.standard`); the app moves a stored plain F2 to it once (`HotKeyLaunch`).
    public var hotKey = HotKeyCombo.standard { didSet { changed(\.hotKey, .hotKey, hotKey != oldValue) } }

    // MARK: Çentik
    /// nil: no mascot.
    public var mascotID: String? { didSet { changed(\.mascotID, .mascot, mascotID != oldValue) } }
    public var mascotPlace = SettingsMascotPlace.below { didSet { changed(\.mascotPlace, .mascotPlace, mascotPlace != oldValue) } }
    public var mascotEnergy = SettingsMascotEnergy.normal { didSet { changed(\.mascotEnergy, .mascotEnergy, mascotEnergy != oldValue) } }
    /// Show what the tabs are doing while the panel is hidden.
    public var notchStatus = true { didSet { changed(\.notchStatus, .notchStatus, notchStatus != oldValue) } }
    public var notchHoverDetails = true { didSet { changed(\.notchHoverDetails, .notchHoverDetails, notchHoverDetails != oldValue) } }
    /// Commands shorter than this never reach the notch.
    public var notchMinimumSeconds = 10.0 { didSet { keep(\.notchMinimumSeconds, in: SettingsLimits.minimumSeconds, old: oldValue, .notchMinimumSeconds) } }
    /// How long a card stays open. 0: cards stay closed, only the small state shows.
    public var notchCardSeconds = 5.0 { didSet { keep(\.notchCardSeconds, in: SettingsLimits.cardSeconds, old: oldValue, .notchCardSeconds) } }
    /// A capsule in the menu bar on displays without a notch.
    public var capsuleWithoutNotch = true { didSet { changed(\.capsuleWithoutNotch, .capsuleWithoutNotch, capsuleWithoutNotch != oldValue) } }

    // MARK: Genel
    /// Several Claude Code logins kept by Zembil, switched by hand or before a limit (AccountKit). Off until somebody turns it on.
    public var claudeAccounts = false { didSet { changed(\.claudeAccounts, .claudeAccounts, claudeAccounts != oldValue) } }
    /// The accounts' own menu bar item, while the feature is on. On by default.
    public var accountsMenuBar = true { didSet { changed(\.accountsMenuBar, .accountsMenuBar, accountsMenuBar != oldValue) } }
    /// What that item shows beside its glyph.
    public var accountsMenuBarShows = MenuBarDisplay.standard { didSet { changed(\.accountsMenuBarShows, .accountsMenuBarShows, accountsMenuBarShows != oldValue) } }
    /// That item shows the active account's name before its figures. Off by default (fix/v2-accounts-menubar).
    public var accountsMenuBarName = false { didSet { changed(\.accountsMenuBarName, .accountsMenuBarName, accountsMenuBarName != oldValue) } }
    /// Auto-switch leaves an account when its 5-hour usage reaches this percentage (`AutoSwitchRules`).
    public var accountsFiveHourLine = AutoSwitchRules().fiveHourLine {
        didSet { keep(\.accountsFiveHourLine, in: SettingsLimits.accountsLine, old: oldValue, .accountsFiveHourLine) }
    }
    public var accountsWeeklyLine = AutoSwitchRules().weeklyLine {
        didSet { keep(\.accountsWeeklyLine, in: SettingsLimits.accountsLine, old: oldValue, .accountsWeeklyLine) }
    }
    public var accountsStrategy = AutoSwitchRules().strategy { didSet { changed(\.accountsStrategy, .accountsStrategy, accountsStrategy != oldValue) } }
    public var accountsReturnToPriority = AutoSwitchRules().returnToPriority {
        didSet { changed(\.accountsReturnToPriority, .accountsReturnToPriority, accountsReturnToPriority != oldValue) }
    }
    /// Points of room the next account needs over the one it replaces.
    public var accountsMinimumGain = AutoSwitchRules().minimumGain {
        didSet { keep(\.accountsMinimumGain, in: SettingsLimits.accountsGain, old: oldValue, .accountsMinimumGain) }
    }
    /// Minutes between two automatic switches.
    public var accountsPauseMinutes = AutoSwitchRules().cooldown / 60 {
        didSet { keep(\.accountsPauseMinutes, in: SettingsLimits.accountsPauseMinutes, old: oldValue, .accountsPauseMinutes) }
    }
    /// Minutes after which a usage reading counts as unknown.
    public var accountsStaleMinutes = AutoSwitchRules().staleAfter / 60 {
        didSet { keep(\.accountsStaleMinutes, in: SettingsLimits.accountsStaleMinutes, old: oldValue, .accountsStaleMinutes) }
    }
    /// Smart paths and links (SmartKit): ⌘ marks a file or link under the pointer, ⌘-click opens it. On by default.
    public var smartLinks = SmartSettings().enabled { didSet { changed(\.smartLinks, .smartLinks, smartLinks != oldValue) } }
    /// Bundle id of the editor for ⌘O; one that is not installed works as the first installed one (`EditorCatalog.effective`).
    public var smartEditor = EditorCatalog.defaultID { didSet { changed(\.smartEditor, .smartEditor, smartEditor != oldValue) } }
    /// What shows when the pointer rests on a file, folder or link without ⌘: nothing, a dashed underline, or the underline
    /// and the first few times a tip (the default, SmartKit's own).
    public var smartHints = SmartSettings().hints { didSet { changed(\.smartHints, .smartHints, smartHints != oldValue) } }
    /// What ⌘-click does with a folder of this Mac: open it in Finder (the default, SmartKit's own) or show the card.
    public var smartFolderAction = SmartSettings().folderAction {
        didSet { changed(\.smartFolderAction, .smartFolderAction, smartFolderAction != oldValue) }
    }

    /// The tabs, their splits, folders, names and what the panes showed come back when Zembil opens again (docs/v2/tabs.md,
    /// "Restoring tabs"). On by default; the quit warning has the same switch.
    public var restoreTabs = true { didSet { changed(\.restoreTabs, .restoreTabs, restoreTabs != oldValue) } }

    // MARK: Not on the surface
    /// The agents dashboard opens on the tab chosen last; chosen in the dashboard, kept here so it is stored and travels.
    public var agentsTab = SettingsAgentsTab.summary { didSet { changed(\.agentsTab, .agentsTab, agentsTab != oldValue) } }
    // MARK: Sounds (feat/v2-sounds)
    /// "Play sounds"; "Mute Sounds" in the status menu turns it off. On by default.
    public var soundsEnabled = true { didSet { changed(\.soundsEnabled, .sounds, soundsEnabled != oldValue) } }
    /// 0 … 1 of the Mac's own volume.
    public var soundVolume = SoundSettings.defaultVolume { didSet { keep(\.soundVolume, in: SettingsLimits.soundVolume, old: oldValue, .soundVolume) } }
    /// Also for the tab the user is looking at. Off by default.
    public var soundsWhenLooking = false { didSet { changed(\.soundsWhenLooking, .soundsWhenLooking, soundsWhenLooking != oldValue) } }
    public var soundNeedsYou = SoundEvent.needsYou.defaultChoice { didSet { changed(\.soundNeedsYou, .soundNeedsYou, soundNeedsYou != oldValue) } }
    public var soundAgentFinished = SoundEvent.agentFinished.defaultChoice {
        didSet { changed(\.soundAgentFinished, .soundAgentFinished, soundAgentFinished != oldValue) }
    }
    public var soundCommandFinished = SoundEvent.commandFinished.defaultChoice {
        didSet { changed(\.soundCommandFinished, .soundCommandFinished, soundCommandFinished != oldValue) }
    }
    public var soundCommandFailed = SoundEvent.commandFailed.defaultChoice {
        didSet { changed(\.soundCommandFailed, .soundCommandFailed, soundCommandFailed != oldValue) }
    }
    public var soundBell = SoundEvent.bell.defaultChoice { didSet { changed(\.soundBell, .soundBell, soundBell != oldValue) } }
    public var soundAccountSwitched = SoundEvent.accountSwitched.defaultChoice {
        didSet { changed(\.soundAccountSwitched, .soundAccountSwitched, soundAccountSwitched != oldValue) }
    }
    public var soundUpdateReady = SoundEvent.updateReady.defaultChoice {
        didSet { changed(\.soundUpdateReady, .soundUpdateReady, soundUpdateReady != oldValue) }
    }

    @ObservationIgnored public var onChange: ((SettingsChange) -> Void)?
    @ObservationIgnored private var dragging = false
    @ObservationIgnored private var silent = false

    public init() {}

    nonisolated public static let defaultSizes: [PanelPreset: SettingsSize] = Dictionary(uniqueKeysWithValues: PanelPreset.arrangements.map { ($0, $0.defaultSize) })

    public var theme: TerminalPalette { ThemeCatalog.palette(themeID) }

    /// The auto-switch rules as AccountKit takes them.
    public var accountRules: AutoSwitchRules {
        get {
            AutoSwitchRules(fiveHourLine: accountsFiveHourLine, weeklyLine: accountsWeeklyLine, strategy: accountsStrategy, returnToPriority: accountsReturnToPriority,
                            minimumGain: accountsMinimumGain, cooldown: accountsPauseMinutes * 60, staleAfter: accountsStaleMinutes * 60)
        }
        set {
            // Each field once, and only what differs: the app hears exactly what changed (the panel moves one slider at a time).
            if newValue.fiveHourLine != accountsFiveHourLine { accountsFiveHourLine = newValue.fiveHourLine }
            if newValue.weeklyLine != accountsWeeklyLine { accountsWeeklyLine = newValue.weeklyLine }
            if newValue.strategy != accountsStrategy { accountsStrategy = newValue.strategy }
            if newValue.returnToPriority != accountsReturnToPriority { accountsReturnToPriority = newValue.returnToPriority }
            if newValue.minimumGain != accountsMinimumGain { accountsMinimumGain = newValue.minimumGain }
            if newValue.cooldown / 60 != accountsPauseMinutes { accountsPauseMinutes = newValue.cooldown / 60 }
            if newValue.staleAfter / 60 != accountsStaleMinutes { accountsStaleMinutes = newValue.staleAfter / 60 }
        }
    }

    /// `hideOnFocusLoss` and `edgeOnFocusLoss` as one answer. The edge is written first, so that the app never hears of a panel
    /// that hides with the edge of the answer before. "Stay open" leaves the edge as it was.
    public var onFocusLoss: SettingsFocusLoss {
        get { !hideOnFocusLoss ? .stay : edgeOnFocusLoss ? .edge : .hide }
        set {
            if newValue != .stay { edgeOnFocusLoss = newValue == .edge }
            hideOnFocusLoss = newValue != .stay
        }
    }

    /// One event's choice, by its event.
    public subscript(sound event: SoundEvent) -> EventSound {
        get { self[keyPath: Self.soundPath(event)] }
        set { self[keyPath: Self.soundPath(event)] = newValue }
    }

    public static func soundPath(_ event: SoundEvent) -> ReferenceWritableKeyPath<SettingsModel, EventSound> {
        switch event {
        case .needsYou: \.soundNeedsYou
        case .agentFinished: \.soundAgentFinished
        case .commandFinished: \.soundCommandFinished
        case .commandFailed: \.soundCommandFailed
        case .bell: \.soundBell
        case .accountSwitched: \.soundAccountSwitched
        case .updateReady: \.soundUpdateReady
        }
    }

    /// The setting each event's choice is stored and carried as.
    public static func soundSetting(_ event: SoundEvent) -> SettingsChange.Setting {
        switch event {
        case .needsYou: .soundNeedsYou
        case .agentFinished: .soundAgentFinished
        case .commandFinished: .soundCommandFinished
        case .commandFailed: .soundCommandFailed
        case .bell: .soundBell
        case .accountSwitched: .soundAccountSwitched
        case .updateReady: .soundUpdateReady
        }
    }

    /// Everything the sounds depend on, as SoundKit's router takes it.
    public var sounds: SoundSettings {
        SoundSettings(enabled: soundsEnabled, volume: soundVolume, alsoWhenLooking: soundsWhenLooking,
                      events: Dictionary(uniqueKeysWithValues: SoundEvent.allCases.map { ($0, self[sound: $0]) }))
    }

    /// The sounds as they come: every event's own sound and switch, the volume, "Also when I'm looking" off. "Play sounds"
    /// stays as it is (the menu's mute is not a choice of sounds). Each change reports itself, as a control's would.
    public func resetSounds() {
        soundVolume = SoundSettings.defaultVolume
        soundsWhenLooking = false
        for event in SoundEvent.allCases { self[sound: event] = event.defaultChoice }
    }

    /// The sounds are as they come (`resetSounds` would change nothing).
    public var soundsAreDefault: Bool {
        soundVolume == SoundSettings.defaultVolume && !soundsWhenLooking && SoundEvent.allCases.allSatisfy { self[sound: $0] == $0.defaultChoice }
    }

    public var size: SettingsSize {
        get { sizes[position] ?? position.defaultSize }
        set { sizes[position] = newValue.clamped }
    }

    /// Percent, for the current position.
    public var width: Double {
        get { size.width }
        set { size.width = newValue }
    }

    public var height: Double {
        get { size.height }
        set { size.height = newValue }
    }

    /// For values that come from the app itself (stored settings, the panel resized by its own edges):
    /// the controls follow, `onChange` stays quiet.
    public func setSilently(_ body: (SettingsModel) -> Void) {
        let before = silent
        silent = true
        body(self)
        silent = before
    }

    /// A control writes through this while it is held.
    func drag(_ body: (SettingsModel) -> Void) {
        dragging = true
        body(self)
        dragging = false
    }

    /// The control was let go: the last value once more, as final.
    func endDrag(_ setting: SettingsChange.Setting) {
        if !silent { onChange?(SettingsChange(setting: setting, isDragging: false)) }
    }

    private func changed(_ path: KeyPath<SettingsModel, some Any>, _ setting: SettingsChange.Setting, _ different: Bool) {
        guard different else { return }
        // Observation speaks before the value is stored. With an older change still waiting, SwiftUI updates right
        // there, reads the old value and would keep it. Whoever looked too early is told again, now that it is stored.
        _$observationRegistrar.withMutation(of: self, keyPath: path) {}
        if !silent { onChange?(SettingsChange(setting: setting, isDragging: dragging)) }
    }

    private func keep(_ path: ReferenceWritableKeyPath<SettingsModel, Double>, in range: ClosedRange<Double>, old: Double, _ setting: SettingsChange.Setting) {
        let value = self[keyPath: path]
        guard value.isFinite else {
            setSilently { $0[keyPath: path] = old }
            return
        }
        let clamped = range.clamp(value)
        if clamped != value {
            // Runs this observer again with the clamped value, so nothing is reported here.
            self[keyPath: path] = clamped
        } else {
            changed(path, setting, value != old)
        }
    }
}

extension ClosedRange where Bound == Double {
    func clamp(_ value: Double) -> Double { Swift.min(upperBound, Swift.max(lowerBound, value)) }
}
