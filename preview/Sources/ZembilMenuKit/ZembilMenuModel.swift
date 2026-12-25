import AccountKit
import AccountViewKit
import Foundation
import LocaleKit
import NotchKit
import ToolKit

/// What a choice in Zembil's menu bar panel (or its classic menu) asks the app to do.
public enum ZembilMenuAction: Hashable, Sendable {
    /// Show or hide the terminal panel (the global key does the same).
    case toggle
    case newTab
    case settings
    case agents
    /// Show Zembil on this row: a tab (its id) with the pane to focus, or an island item that is no tab (the accounts'
    /// notice; id and pane are the item's).
    case open(row: String, pane: String?)
    /// The Claude accounts' own panel.
    case accounts
    /// The global key is not wholly Zembil's: "Change Shortcut…", the shortcut settings recording another key (the
    /// problem line's pill in the panel, the problem's line in the classic menu).
    case hotKey
    /// The problem line's other pill: "Use F2", the other plain key at once (only while nobody else is known to hold it).
    case hotKeyUseOther
    /// "Check for Updates…": Sparkle's own window, as a check the user asked for (docs/v2/updates.md).
    case checkForUpdates
    /// The update that waits for the quit, installed now (Restart Now; the app asks about running commands first).
    case restartToUpdate
    /// The update a scheduled check found while automatic installing is off, in Sparkle's window (View Update).
    case viewUpdate
    /// The settings' "Play sounds" turned off or on again (Mute Sounds, Unmute Sounds; docs/v2/sounds.md).
    case toggleSounds
    case about
    case tour
    case quit
}

/// The updater's place in the panel and in the classic menu (docs/v2/updates.md); nil where nothing checks for updates
/// (agent runs, builds without a channel). The words are the updater's own (`UpdateKitStrings`), given by the app.
public struct ZembilMenuUpdate: Equatable, Sendable {
    /// An update that waits: downloaded and installed when Zembil quits, or found while automatic installing is off.
    public struct Notice: Equatable, Sendable {
        public enum Kind: Equatable, Sendable { case ready, available }
        public var kind: Kind
        /// The panel's row: "Zembil 0.3 is ready", "Zembil 0.3 is available".
        public var headline: String
        /// What VoiceOver adds and the tooltip says: "It installs when you quit.", "Install it when you like."
        public var detail: String
        /// The row's pill: "Restart Now", "View Update".
        public var button: String
        /// The classic menu's item: "Restart to Install Zembil 0.3", "Zembil 0.3 is available".
        public var menuTitle: String

        public init(kind: Kind, headline: String, detail: String, button: String, menuTitle: String) {
            self.kind = kind
            self.headline = headline
            self.detail = detail
            self.button = button
            self.menuTitle = menuTitle
        }

        /// What the pill and the classic menu's item do.
        public var action: ZembilMenuAction { kind == .ready ? .restartToUpdate : .viewUpdate }
    }

    /// "Check for Updates…".
    public var check: String
    /// A check may start now: none runs, and no update waits for the quit (Sparkle looks for nothing then).
    public var canCheck: Bool
    public var notice: Notice?

    public init(check: String, canCheck: Bool, notice: Notice? = nil) {
        self.check = check
        self.canCheck = canCheck
        self.notice = notice
    }
}

/// A tab's state as the panel shows it: the tab strip's and the island's.
public enum ZembilMenuTabState: Equatable, Sendable {
    case quiet
    /// 0…1, or nil while nobody knows how long it takes.
    case busy(progress: Double?)
    case waiting, done, failed

    /// The island's word for the same state.
    public init(_ state: NotchState, progress: Double?) {
        switch state {
        case .idle: self = .quiet
        case .busy: self = .busy(progress: progress)
        case .waiting: self = .waiting
        case .done: self = .done
        case .failed: self = .failed
        }
    }

    /// The panel's own word beside the title when the tool says nothing of its own.
    public var words: String? {
        switch self {
        case .quiet: nil
        case let .busy(p?): LocaleFormat.percent(p)
        case .busy(nil): ZembilMenuStrings.running
        case .waiting: ZembilMenuStrings.waitingForYou
        case .done: ZembilMenuStrings.finished
        case .failed: ZembilMenuStrings.failed
        }
    }
}

/// What the app knows about one of its tabs (the glue fills it from its tabs and panes).
public struct ZembilMenuTabSource: Equatable, Sendable {
    public var id: String
    /// As the tab strip shows it, already cleaned.
    public var title: String
    /// The agent whose topic the title is; nil: the title says itself what the tab is.
    public var agent: String?
    /// Every shell pane of the tab.
    public var panes: [String]
    /// The most urgent state among its panes, and the pane it is about.
    public var state: ZembilMenuTabState
    public var statePane: String?
    public var unread: Bool
    /// The mark of the tool at work in the pane the row is about.
    public var tool: ToolMark?
    /// The tool's own words for its state ("214 passed", "waiting for you").
    public var words: String?
    public var isCurrent: Bool

    public init(id: String, title: String, agent: String? = nil, panes: [String], state: ZembilMenuTabState = .quiet, statePane: String? = nil, unread: Bool = false,
                tool: ToolMark? = nil, words: String? = nil, isCurrent: Bool = false) {
        self.id = id
        self.title = title
        self.agent = agent
        self.panes = panes
        self.state = state
        self.statePane = statePane
        self.unread = unread
        self.tool = tool
        self.words = words
        self.isCurrent = isCurrent
    }
}

/// One row of the panel's list.
public struct ZembilMenuRow: Equatable, Sendable {
    public var id: String
    public var title: String
    /// The agent whose topic the title is: its mark shows it, VoiceOver says it before the title.
    public var agent: String?
    public var state: ZembilMenuTabState
    public var unread: Bool
    public var tool: ToolMark?
    /// The words on the right: the tool's, else the state's.
    public var words: String?
    public var isCurrent: Bool
    /// Every pane a click on the row reaches (the tab's panes; the item itself for a row that is no tab).
    public var panes: [String]
    /// The pane the row focuses.
    public var pane: String?
    /// False for an island item that belongs to no tab (the accounts' notice) and for a pane's own row.
    public var isTab: Bool
    /// A pane's own row: the tab it belongs to. It sits under the tab's row, indented.
    public var parent: String?
    /// What the island says beyond the words (VoiceOver and the tooltip): "Allow?", "exit 1".
    public var detail: String?

    public var action: ZembilMenuAction { .open(row: id, pane: pane) }

    public init(id: String, title: String, agent: String? = nil, state: ZembilMenuTabState, unread: Bool = false, tool: ToolMark? = nil, words: String?, isCurrent: Bool = false,
                panes: [String], pane: String?, isTab: Bool, parent: String? = nil, detail: String? = nil) {
        self.id = id
        self.title = title
        self.agent = agent
        self.state = state
        self.unread = unread
        self.tool = tool
        self.words = words
        self.isCurrent = isCurrent
        self.panes = panes
        self.pane = pane
        self.isTab = isTab
        self.parent = parent
        self.detail = detail
    }

    /// The tabs in their order, each followed by its other active panes (the island lists every pane that needs a look, and
    /// a split can hold a failed build beside a waiting agent), then what the island shows that is no tab's (the accounts'
    /// word after a switch). So every item the classic menu lists is one click away here too, at the same pane.
    public static func rows(tabs: [ZembilMenuTabSource], island: [NotchItem]) -> [ZembilMenuRow] {
        let active = island.filter { $0.state != .idle }
        var rows: [ZembilMenuRow] = []
        for tab in tabs {
            let pane = tab.statePane ?? (tab.state == .quiet ? nil : tab.panes.first)
            rows.append(ZembilMenuRow(id: tab.id, title: tab.title, agent: tab.agent, state: tab.state, unread: tab.unread, tool: tab.tool, words: tab.words ?? tab.state.words,
                                      isCurrent: tab.isCurrent, panes: tab.panes, pane: pane, isTab: true,
                                      detail: active.first { $0.tab == pane }.flatMap(detail)))
            for item in active where item.tab != pane && tab.panes.contains(item.tab) {
                let state = ZembilMenuTabState(item.state, progress: item.progress)
                let said = detail(item)
                rows.append(ZembilMenuRow(id: "\(tab.id)/\(item.tab)", title: StatusText.sanitize(item.name, limit: 60), state: state, tool: item.mark,
                                          words: item.status.map { StatusText.sanitize($0, limit: 60) } ?? said ?? state.words,
                                          panes: [item.tab], pane: item.tab, isTab: false, parent: tab.id, detail: said))
            }
        }
        let panes = Set(tabs.flatMap(\.panes))
        for item in active where !panes.contains(item.tab) {
            let state = ZembilMenuTabState(item.state, progress: item.progress)
            rows.append(ZembilMenuRow(id: item.tab, title: StatusText.sanitize(item.name, limit: 60), state: state, tool: item.mark,
                                      words: StatusText.sanitize(item.headline ?? item.status ?? state.words, limit: 60),
                                      panes: [item.tab], pane: item.tab, isTab: false, detail: detail(item)))
        }
        return rows
    }

    /// The island's detail of an item, cleaned, as the classic menu shows it after the name; nil when it says nothing.
    private static func detail(_ item: NotchItem) -> String? {
        let text = StatusText.sanitize(item.text, limit: 60)
        return text.isEmpty ? nil : text
    }
}

/// The accounts row: the active account and its usage, coloured as the accounts' own menu bar item colours it.
public struct ZembilMenuAccounts: Equatable, Sendable {
    /// The active account, nil without one.
    public var name: String?
    /// 0…100, nil without a reading or for a window the reading does not have.
    public var fiveHour: Double?
    public var weekly: Double?
    public var fiveTone: MenuBarContent.Tone
    public var weekTone: MenuBarContent.Tone
    /// The window the glyph's ring fills with, as on the accounts' item (`MenuBarContent.ringKind`): the 5 hours, the
    /// week for an account with only that limit, none for an account without any.
    public var ringKind: UsageWindowKind?
    /// The active account's login is over: the glyph's whole ring is red, as on the accounts' item.
    public var loginEnded = false
    /// The second line: both windows, or why there are none.
    public var usage: String
    /// What VoiceOver says.
    public var spoken: String

    public init(name: String?, fiveHour: Double?, weekly: Double?, fiveTone: MenuBarContent.Tone = .normal, weekTone: MenuBarContent.Tone = .normal,
                ringKind: UsageWindowKind? = .fiveHour, usage: String, spoken: String) {
        self.name = name
        self.fiveHour = fiveHour
        self.weekly = weekly
        self.fiveTone = fiveTone
        self.weekTone = weekTone
        self.ringKind = ringKind
        self.usage = usage
        self.spoken = spoken
    }

    /// The ring's tone: the worse of the two windows (a full week is never calm), as on the accounts' item.
    public var ringTone: MenuBarContent.Tone { loginEnded ? .full : max(fiveTone, weekTone) }

    /// 0…1 the glyph's ring fills to: the window of `ringKind` (the 5 hours, or the week for an account that has only that
    /// window); nil (a quiet ring) without a figure or without any limit.
    public var ring: Double? {
        if loginEnded { return 1 }
        return ringKind.flatMap { $0 == .fiveHour ? fiveHour : weekly }.map { $0 / 100 }
    }

    /// A window's figure as the accounts' menus write it: "–" for a window not read yet, "no limit" for a window the
    /// account does not have (`read`: the account has a reading, so a window without a figure is a limit it lacks), as
    /// `AccountMenu` writes its rows.
    public static func figure(_ percent: Double?, read: Bool = false) -> String {
        if let percent { return LocaleFormat.percent(percent / 100) }
        if read { return AccountStrings.noLimitShort }
        // l10n-scan: off (a dash, as AccountFormat.percent writes a missing figure)
        return "–"
        // l10n-scan: on
    }

    /// nil while the feature is off: the row is not there. The figures, their tones, the ring's window and what VoiceOver
    /// says are the accounts' own item's on its Automatic display (`MenuBarContent`: what the account has, both windows
    /// when it has both); the line is the accounts' menu's ("5 h 64 % · week 41 %", "5 h no limit · week 41 %"), whatever
    /// the item shows in the menu bar, since the panel has room for both.
    @MainActor
    public static func make(_ service: AccountService, now: Date) -> ZembilMenuAccounts? {
        guard service.settings.enabled else { return nil }
        if service.swapToolRunning {
            return ZembilMenuAccounts(name: nil, fiveHour: nil, weekly: nil, usage: AccountStrings.swapToolTitle, spoken: AccountStrings.swapToolTitle)
        }
        guard let account = service.activeAccount else {
            // Seen: the accounts panel's words; heard: the accounts' item's.
            return ZembilMenuAccounts(name: nil, fiveHour: nil, weekly: nil, usage: AccountStrings.noActiveAccount, spoken: AccountStrings.itemLabelNoAccount)
        }
        let content = MenuBarContent.make(service, display: .automatic, now: now)
        let five = content.fiveHour, week = content.weekly
        // Not read yet: no figure at all. Read: every window it lacks is a limit it does not have (fix/v2-accounts-menubar).
        let read = account.usage != nil
        // A login that is over is what matters: its figures say nothing of what the account can do.
        let usage = content.loginEnded ? AccountStrings.loginEnded
            : read ? AccountStrings.menuUsage(figure(five, read: true), figure(week, read: true)) : AccountStrings.usageUnknown
        var accounts = ZembilMenuAccounts(name: account.name, fiveHour: five, weekly: week, fiveTone: content.fiveTone, weekTone: content.weekTone,
                                          ringKind: content.ringKind, usage: usage, spoken: content.accessibility)
        accounts.loginEnded = content.loginEnded
        return accounts
    }
}

/// Everything the panel shows, as plain values. The app makes it only while the panel is open.
public struct ZembilMenuState: Equatable, Sendable {
    /// `CFBundleShortVersionString`.
    public var version: String?
    /// The global key as the settings name it (F1, ⌃⌥Space), as the app shows it: empty while the key is not wholly
    /// Zembil's (`HotKeyStatus.shownLabel(for:)`), so the hint never offers a key that may do nothing.
    public var hotKeyLabel: String
    /// Said in place of the hint while the global key is not wholly Zembil's ("F1 is in use by another app"), with its
    /// ways out under it: "Use F2" (`hotKeyAlternative`) and "Change Shortcut…".
    public var hotKeyProblem: String?
    /// The other plain key "Use …" offers (F2), nil when that way is not offered (F2 is held elsewhere too, or the problem
    /// is the move to F1 that met another app).
    public var hotKeyAlternative: String?
    /// The terminal panel shows (or is on its way).
    public var panelShown: Bool
    public var rows: [ZembilMenuRow]
    /// nil while the Claude accounts feature is off.
    public var accounts: ZembilMenuAccounts?
    /// nil where nothing checks for updates: no row, no "Check for Updates…".
    public var update: ZembilMenuUpdate?
    /// The notch's sounds play (the settings' "Play sounds"): the header's speaker mutes them, or brings them back. nil: no
    /// speaker (a copy without sounds).
    public var soundsOn: Bool?

    public init(version: String?, hotKeyLabel: String, hotKeyProblem: String? = nil, hotKeyAlternative: String? = nil, panelShown: Bool,
                rows: [ZembilMenuRow], accounts: ZembilMenuAccounts? = nil, update: ZembilMenuUpdate? = nil, soundsOn: Bool? = nil) {
        self.version = version
        self.hotKeyLabel = hotKeyLabel
        self.hotKeyProblem = hotKeyProblem
        self.hotKeyAlternative = hotKeyAlternative
        self.panelShown = panelShown
        self.rows = rows
        self.accounts = accounts
        self.update = update
        self.soundsOn = soundsOn
    }

    /// The panel's items, top to bottom, each line left to right: what the arrows walk through.
    public var lines: [[ZembilMenuAction]] {
        var lines: [[ZembilMenuAction]] = []
        // The header's speaker, top right: the first item in reading order.
        if soundsOn != nil { lines.append([.toggleSounds]) }
        if hotKeyProblem != nil { lines.append(hotKeyAlternative == nil ? [.hotKey] : [.hotKeyUseOther, .hotKey]) }
        if let notice = update?.notice { lines.append([notice.action]) }
        lines.append([.toggle])
        lines.append([.newTab, .settings, .agents])
        lines += rows.map { [$0.action] }
        if accounts != nil { lines.append([.accounts]) }
        // "Check for Updates…" under the hairline while a check may start; never beside an update that waits for the quit
        // (its row says what to do, and Sparkle looks for nothing then).
        if let update, update.notice?.kind != .ready, update.canCheck { lines.append([.checkForUpdates]) }
        lines.append([.about, .tour, .quit])
        return lines
    }

    /// Every action the panel offers.
    public var actions: [ZembilMenuAction] { lines.flatMap { $0 } }
}

/// The keyboard's place in the panel: one item at a time, as in a menu. ↑ ↓ go from line to line and keep the column as
/// near as the line has one, ← → go along a line, Tab and ⇧Tab through every item and around. Nothing is chosen until a
/// key or the pointer picks something.
public struct ZembilMenuFocus: Equatable, Sendable {
    public enum Move: Sendable { case up, down, left, right, next, previous }

    public private(set) var lines: [[ZembilMenuAction]]
    public private(set) var current: ZembilMenuAction?

    public init(lines: [[ZembilMenuAction]], current: ZembilMenuAction? = nil) {
        self.lines = lines
        self.current = current
    }

    private func place(of action: ZembilMenuAction?) -> (line: Int, column: Int)? {
        guard let action else { return nil }
        for (l, line) in lines.enumerated() { if let c = line.firstIndex(of: action) { return (l, c) } }
        return nil
    }

    /// New lines (the tabs changed): the chosen item stays if it is still there.
    public mutating func update(lines new: [[ZembilMenuAction]]) {
        lines = new
        if place(of: current) == nil { current = nil }
    }

    public mutating func choose(_ action: ZembilMenuAction?) {
        current = action.flatMap { place(of: $0) != nil ? $0 : nil }
    }

    public mutating func move(_ move: Move) {
        let flat = lines.flatMap { $0 }
        guard !flat.isEmpty else { return }
        guard let at = place(of: current) else {
            // The first key chooses the first item (↓ → Tab) or the last one (↑ ← ⇧Tab).
            switch move {
            case .down, .right, .next: current = flat.first
            case .up, .left, .previous: current = flat.last
            }
            return
        }
        switch move {
        case .up, .down:
            let to = at.line + (move == .down ? 1 : -1)
            guard lines.indices.contains(to) else { return }
            current = lines[to][min(at.column, lines[to].count - 1)]
        case .left, .right:
            let to = at.column + (move == .right ? 1 : -1)
            guard lines[at.line].indices.contains(to) else { return }
            current = lines[at.line][to]
        case .next, .previous:
            guard let i = flat.firstIndex(of: lines[at.line][at.column]) else { return }
            current = flat[(i + (move == .next ? 1 : flat.count - 1)) % flat.count]
        }
    }
}
