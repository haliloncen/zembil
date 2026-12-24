import AccountKit
import Foundation

/// What the accounts' own menu bar item shows beside its glyph. The raw values are the settings file's: the four of
/// accounts2 keep theirs, `automatic` and `weekly` came with fix/v2-accounts-menubar. Accounts differ: some have no 5-hour
/// limit, some no weekly one. A fixed choice whose window the account lacks shows the window it has, with its caption,
/// never a 0 % or 100 % for a limit that is not there.
public enum MenuBarDisplay: String, CaseIterable, Sendable {
    /// What the active account has: both figures (5 hours over the week) when it has both windows, the one it has with
    /// its caption otherwise, the glyph alone without any limit. The default.
    case automatic
    /// The 5-hour percentage with its caption ("5h 42%"); the week's for an account without a 5-hour limit.
    case fiveHour
    /// The weekly percentage with its caption ("wk 18%"); the 5 hours' for an account without a weekly limit.
    case weekly
    /// Both percentages, 5 hours over the week; the one it has, with its caption, for an account with one window.
    case both
    /// One tiny bar per window the account has, 5 hours over the week; a lone bar carries its caption.
    case bars
    /// The glyph alone; its ring fills with the 5-hour usage (the week's without a 5-hour limit).
    case icon

    public var label: String {
        switch self {
        case .automatic: AccountStrings.displayAutomatic
        case .fiveHour: AccountStrings.displayFiveHour
        case .weekly: AccountStrings.week
        case .both: AccountStrings.displayBoth
        case .bars: AccountStrings.displayBars
        case .icon: AccountStrings.displayIcon
        }
    }

    /// The default: what the active account has.
    public static let standard = MenuBarDisplay.automatic
    /// The default before fix/v2-accounts-menubar. A stored `fiveHour` written while it was the default (no
    /// `accountsMenuBarShowsVersion` beside it) meant "the standard" and becomes `automatic` once.
    public static let formerStandard = MenuBarDisplay.fiveHour

    /// The display a stored value means. `marked`: it was written by a build that knows `automatic`. Unmarked, the old
    /// default `fiveHour` is read as `automatic` (once: the store marks what it reads); every other value keeps its
    /// meaning. nil for nothing stored or a value this build does not know.
    public static func stored(_ raw: String?, marked: Bool) -> MenuBarDisplay? {
        guard let display = raw.flatMap(MenuBarDisplay.init(rawValue:)) else { return nil }
        return !marked && display == formerStandard ? .standard : display
    }
}

/// The menu bar item at one moment, as plain values. The item is drawn again only when this changes: a reading, the active
/// account, the lines, the display or the name.
public struct MenuBarContent: Equatable, Sendable {
    /// Colour only where it warns: at or over the switch line amber, at 100 % red.
    public enum Tone: Int, Comparable, Sendable {
        case normal, warning, full
        public static func < (a: Tone, b: Tone) -> Bool { a.rawValue < b.rawValue }
    }

    /// What is drawn beside the glyph once the display has met the account's windows.
    public enum Shown: Equatable, Sendable {
        /// The glyph alone.
        case glyph
        /// One percentage with its tiny caption.
        case single(UsageWindowKind)
        /// Two percentages, 5 hours over the week.
        case stacked
        /// A tiny bar per window, 5 hours over the week; a lone bar with its caption.
        case bars([UsageWindowKind])
    }

    public var display: MenuBarDisplay
    public var shown: Shown
    /// A saved account is the live one.
    public var hasActive: Bool
    /// The active account's name, cut to fit, when "Show account name" is on; nil otherwise.
    public var name: String?
    /// 0…100, nil without a reading or for a limit the account does not have.
    public var fiveHour: Double?
    public var weekly: Double?
    public var fiveTone: Tone
    public var weekTone: Tone
    /// The window the glyph's ring fills with; nil for an account without any limit (the ring then stays quiet).
    public var ringKind: UsageWindowKind?
    /// The active account's login is over: the ring is the full red one of a window at its limit, whatever the figures say.
    public var loginEnded = false
    /// The figures as they are drawn: one for `.single`, two (5 hours, week) for `.stacked`, none otherwise.
    public var figures: [String]
    public var accessibility: String

    /// The tone of the glyph's ring and of a single figure. Where the other window has no figure or bar of its own
    /// (`.glyph`, `.single`) it is the worse of the two windows: an account at its weekly limit cannot work, however calm
    /// its 5 hours are, and the item must not look calm then.
    public var ringTone: Tone {
        if loginEnded { return .full }
        return switch shown {
        case .glyph, .single: max(fiveTone, weekTone)
        case .stacked, .bars: ringKind == .weekly ? weekTone : fiveTone
        }
    }

    /// Every part in the menu bar's own colour: the system tints it for light and dark bars and for the selected state.
    public var isTemplate: Bool { fiveTone == .normal && weekTone == .normal && !loginEnded }

    public static func tone(_ percent: Double?, line: Double) -> Tone {
        guard let percent else { return .normal }
        if percent >= 100 { return .full }
        return percent >= line ? .warning : .normal
    }

    /// What a display shows for an account with these windows (`nil`: not read yet, so both are assumed, drawn as "–").
    public static func shown(_ display: MenuBarDisplay, has: [UsageWindowKind]?) -> Shown {
        let kinds = has ?? UsageWindowKind.allCases
        let both = kinds.count == 2
        switch display {
        case .icon: return .glyph
        case .automatic, .both:
            guard let first = kinds.first else { return .glyph }
            return both ? .stacked : .single(first)
        case .fiveHour, .weekly:
            let wanted: UsageWindowKind = display == .fiveHour ? .fiveHour : .weekly
            if kinds.contains(wanted) { return .single(wanted) }
            return kinds.first.map { .single($0) } ?? .glyph
        case .bars:
            return kinds.isEmpty ? .glyph : .bars(kinds)
        }
    }

    /// The name the item shows: the account's name in Zembil as it is, cut to fit. The user switched the name on, so a
    /// name never given (the e-mail's part before "@", `Account.defaultName`) shows as it is too; it used to show as its
    /// initials, which left a one-word name as a lone letter (owner, 2026-12-18).
    @MainActor
    static func barName(_ account: Account) -> String? {
        let name = account.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : MenuBarArt.fit(name: name)
    }

    @MainActor
    public static func make(_ service: AccountService, display: MenuBarDisplay, showsName: Bool = false, now: Date) -> MenuBarContent {
        let account = service.settings.enabled && !service.swapToolRunning ? service.activeAccount : nil
        let lines = service.settings.lines
        let usage = account?.usage
        func value(_ kind: UsageWindowKind) -> Double? {
            usage?.window(kind)?.percent(at: now).map { min(100, max(0, $0)) }
        }
        let five = value(.fiveHour), week = value(.weekly)
        let has = usage?.kinds
        let shown = account == nil ? .glyph : shown(display, has: has)
        func text(_ kind: UsageWindowKind) -> String { AccountFormat.percent(kind == .fiveHour ? five : week) }
        let figures: [String] = switch shown {
        case .glyph, .bars: []
        case let .single(kind): [text(kind)]
        case .stacked: [text(.fiveHour), text(.weekly)]
        }
        let ringKind: UsageWindowKind? = switch shown {
        case let .single(kind): kind
        default: (has ?? UsageWindowKind.allCases).first
        }
        // VoiceOver: the name, then each window by what it is: a figure, not read yet, or no such limit.
        func said(_ kind: UsageWindowKind) -> String {
            guard let has else { return AccountStrings.unknownShort }
            return has.contains(kind) ? text(kind) : AccountStrings.noLimitShort
        }
        var spoken = account.map { AccountStrings.itemLabel($0.name, said(.fiveHour), said(.weekly)) } ?? AccountStrings.itemLabelNoAccount
        // A window at 100 % is said in words too, whichever display hides its figure.
        if account != nil, (five ?? 0) >= 100 || (week ?? 0) >= 100 { spoken += ", " + AccountStrings.stateAtLimit }
        let ended = account.map { LoginLine(service.loginTime(of: $0.id, now: now), now: now).tone == .ended } ?? false
        if ended { spoken += ", " + AccountStrings.loginEnded }
        return MenuBarContent(display: display, shown: shown, hasActive: account != nil, name: showsName ? account.flatMap(barName) : nil,
                              fiveHour: five, weekly: week, fiveTone: tone(five, line: lines.fiveHour), weekTone: tone(week, line: lines.weekly),
                              ringKind: account == nil ? .fiveHour : ringKind, loginEnded: ended, figures: figures, accessibility: spoken)
    }
}
