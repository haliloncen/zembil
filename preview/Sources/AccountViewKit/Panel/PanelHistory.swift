import AccountKit
import Foundation
import LocaleKit

/// The history page's content as plain values (feat/acct-history): the service's entries under day headers (Today,
/// Yesterday, then the date with its weekday), newest first; each with its time, a glyph by kind, the main line ("Personal
/// → Work"), why it happened ("Automatic · 5-hour limit at 95 %"), for a switch the target's figures at that moment ("Work:
/// 5 h 12 % · week 30 %"; the left account's too when the reason line does not say them, by hand or back to priority; with
/// the reading's age when it was older than a reading auto-switch trusts), and the one sentence VoiceOver reads. Drawn and
/// tested without a service.
public struct PanelHistory: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case manual, automatic, failed, outside, added, removed, signInNeeded, allExhausted, rescued

        /// The row's glyph (SF Symbols).
        public var symbol: String {
            // l10n-scan: off (SF Symbol names, not UI)
            switch self {
            case .manual: "hand.tap"
            case .automatic: "arrow.triangle.2.circlepath"
            case .failed: "exclamationmark.triangle"
            case .outside: "person.crop.circle"
            case .added: "plus.circle"
            case .removed: "minus.circle"
            case .signInNeeded: "key"
            case .allExhausted: "hourglass"
            case .rescued: "tray.and.arrow.down"
            }
            // l10n-scan: on
        }

        /// Something went wrong or keeps an account from being used: the glyph takes the panel's warning tone.
        public var warns: Bool { [.failed, .signInNeeded, .allExhausted].contains(self) }
    }

    /// An account as a row names it: its name now when it still exists, else the name it had then. No id: a login that
    /// was not saved ("Another login") or none ("No login").
    public struct Name: Equatable, Sendable {
        public var id: AccountID?
        public var text: String
    }

    public struct Row: Equatable, Sendable, Identifiable {
        public var id: String
        public var at: Date
        /// The time of day, in the shown language's short form ("02:13", "2:13 AM").
        public var time: String
        public var kind: Kind
        /// A switch's two accounts ("Personal → Work"); `from` nil for the other kinds.
        public var from: Name?
        /// The switch's target, or the one account an entry is about.
        public var to: Name?
        /// The main line as text: the two names with an arrow, a name, or what happened.
        public var title: String
        /// Why, or what happened: "Automatic · 5-hour limit at 95 %".
        public var reason: String
        /// A switch's target and its usage at that moment: "Work: 5 h 12 % · week 30 %"; by hand and back to priority the
        /// left account's on a line before it.
        public var figures: String?
        /// What VoiceOver reads for the row: the day, the time and the rest in one sentence.
        public var spoken: String
    }

    public struct Day: Equatable, Sendable {
        public var start: Date
        public var title: String
        public var rows: [Row]
    }

    public var days: [Day]
    /// Entries shown (the page shows the newest `limit`, "Show older" adds more) and kept.
    public var shown: Int
    public var total: Int

    public init(days: [Day] = [], shown: Int = 0, total: Int = 0) {
        self.days = days
        self.shown = shown
        self.total = total
    }

    public var isEmpty: Bool { total == 0 }
    public var hasOlder: Bool { shown < total }
    public var rows: [Row] { days.flatMap(\.rows) }

    /// The arrow between two names in a row's main line; the same in every language (no right-to-left one is shipped).
    // l10n-scan: off (a glyph between two names, not words)
    static let arrow = " → "
    static let dot = " · "
    // l10n-scan: on

    /// `entries` newest first, as the service keeps them; `name` gives an account's name now (nil when it is gone);
    /// `calendar` decides the days and the time zone the times are written in.
    public static func make(_ entries: [AccountHistoryEntry], name: (AccountID) -> String?, now: Date, calendar: Calendar = .current,
                            limit: Int = .max) -> PanelHistory {
        let shown = Array(entries.prefix(max(0, limit)))
        var days: [Day] = []
        for entry in shown {
            let start = calendar.startOfDay(for: entry.at)
            let title = dayTitle(entry.at, now: now, calendar: calendar)
            let row = self.row(entry, day: title, name: name, calendar: calendar)
            if let last = days.indices.last, days[last].start == start {
                days[last].rows.append(row)
            } else {
                days.append(Day(start: start, title: title, rows: [row]))
            }
        }
        return PanelHistory(days: days, shown: shown.count, total: entries.count)
    }

    /// "Today", "Yesterday", or the date with its weekday ("Thursday, 17 December"; the year too when it is not this one's).
    static func dayTitle(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return AccountStrings.today }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) { return AccountStrings.yesterday }
        var style = Date.FormatStyle(locale: AppLocale.current, calendar: calendar, timeZone: calendar.timeZone).weekday(.wide).day().month(.wide)
        if calendar.component(.year, from: date) != calendar.component(.year, from: now) { style = style.year() }
        return date.formatted(style)
    }

    /// The time of day in the short form of the shown language and the user's region.
    static func time(_ date: Date, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLocale.current, calendar: calendar, timeZone: calendar.timeZone))
    }

    /// A time after an entry's: the time alone on the same day, the weekday with it within a week, the date beyond.
    static func later(_ date: Date, after at: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: at) { return time(date, calendar: calendar) }
        let base = Date.FormatStyle(locale: AppLocale.current, calendar: calendar, timeZone: calendar.timeZone)
        if date.timeIntervalSince(at) < 6 * 86400 { return date.formatted(base.weekday(.abbreviated).hour().minute()) }
        return date.formatted(base.day().month(.abbreviated).hour().minute())
    }

    /// A reading older than this when the entry was written says how old it was: older than auto-switch trusts one.
    static let staleReading = AutoSwitchPolicy.maximumAge

    static func row(_ entry: AccountHistoryEntry, day: String, name lookup: (AccountID) -> String?, calendar: Calendar) -> Row {
        func name(_ ref: AccountRef) -> Name { Name(id: ref.id, text: lookup(ref.id) ?? ref.label) }
        func name(_ login: AccountHistoryEntry.Login) -> Name {
            switch login {
            case let .account(ref): name(ref)
            case .unsaved: Name(id: nil, text: AccountStrings.historyOtherLogin)
            case .signedOut: Name(id: nil, text: AccountStrings.historyNoLogin)
            }
        }
        /// "From Work to Spare"; "Another login, then Work" when a side is no saved account (a name of no account's form
        /// fits no grammar of "from").
        func spokenNames(_ a: Name, _ b: Name) -> String {
            a.id != nil && b.id != nil ? AccountStrings.historyFromTo(a.text, b.text) : AccountStrings.historyThen(a.text, b.text)
        }
        func percent(_ value: Double?) -> String { AccountFormat.percent(value) }
        /// An account's figures in a reading: shown and spoken, with the reading's age when it was old then.
        func figures(_ who: Name, _ usage: UsageSnapshot) -> (shown: String, spoken: String) {
            // A limit the account does not have is said so, never 0 %.
            func said(_ value: Double?) -> String { value.map { percent($0) } ?? AccountStrings.noLimitShort }
            var shown = AccountStrings.historyFigures(who.text, AccountStrings.menuUsage(said(usage.fiveHour), said(usage.weekly)))
            var spoken = AccountStrings.historyFiguresSpoken(who.text, said(usage.fiveHour), said(usage.weekly))
            let age = entry.at.timeIntervalSince(usage.readAt)
            if age > staleReading {
                let read = AccountStrings.historyReadBefore(AccountFormat.duration(age))
                shown += dot + read
                spoken += ", " + read
            }
            return (shown, spoken)
        }
        let time = time(entry.at, calendar: calendar)
        var row = Row(id: entry.id, at: entry.at, time: time, kind: .manual, from: nil, to: nil, title: "", reason: "", figures: nil, spoken: "")
        // What the reason line says, part by part: shown with " · ", spoken with commas.
        var reasons: [String] = []
        var spokenTitle: String?
        var spokenFigures: [String] = []
        switch entry.event {
        case let .switched(from, to, trigger, fromUsage, toUsage):
            let a = name(from), b = name(to)
            row.kind = trigger == .manual ? .manual : .automatic
            row.from = a
            row.to = b
            row.title = a.text + arrow + b.text
            spokenTitle = spokenNames(a, b)
            switch trigger {
            case .manual: reasons = [AccountStrings.historyManual]
            case .fiveHour: reasons = [AccountStrings.historyAutomatic, AccountStrings.historyFiveHourAt(percent(fromUsage?.fiveHour))]
            case .weekly: reasons = [AccountStrings.historyAutomatic, AccountStrings.historyWeeklyAt(percent(fromUsage?.weekly))]
            case .exhausted: reasons = [AccountStrings.historyAutomatic, AccountStrings.historyLimitReached]
            case .priority: reasons = [AccountStrings.historyAutomatic, AccountStrings.historyBackToPriority]
            case .loginRefused: reasons = [AccountStrings.historyAutomatic, AccountStrings.historyLoginRefused]
            // A reason a newer build wrote: what is known of it.
            case nil: reasons = [AccountStrings.historyAutomatic]
            }
            var lines: [(shown: String, spoken: String)] = []
            // The left account's figures when the reason line does not say them: by hand, back to priority, a refused login.
            if trigger == .manual || trigger == .priority || trigger == .loginRefused, from.account != nil, let usage = fromUsage { lines.append(figures(a, usage)) }
            if let usage = toUsage { lines.append(figures(b, usage)) }
            if !lines.isEmpty {
                row.figures = lines.map(\.shown).joined(separator: "\n")
                spokenFigures = lines.map(\.spoken)
            }
        case let .switchFailed(from, to, trigger, reason):
            let a = name(from), b = name(to)
            row.kind = .failed
            row.from = a
            row.to = b
            row.title = a.text + arrow + b.text
            spokenTitle = spokenNames(a, b)
            reasons = [trigger == .manual ? AccountStrings.historyManual : AccountStrings.historyAutomatic, AccountStrings.historyFailed(reason)]
        case let .loginChanged(from, to):
            let a = name(from), b = name(to)
            row.kind = .outside
            row.from = a
            row.to = b
            row.title = a.text + arrow + b.text
            spokenTitle = spokenNames(a, b)
            reasons = [AccountStrings.historyOutside]
        case let .allExhausted(until):
            row.kind = .allExhausted
            row.title = AccountStrings.historyAllExhausted
            reasons = [until.map { AccountStrings.historyBackAt(later($0, after: entry.at, calendar: calendar)) } ?? AccountStrings.historyNoResetKnown]
        case let .added(ref):
            row.kind = .added
            row.to = name(ref)
            row.title = row.to?.text ?? ""
            reasons = [AccountStrings.historyAdded]
        case let .removed(ref):
            row.kind = .removed
            row.to = name(ref)
            row.title = row.to?.text ?? ""
            reasons = [AccountStrings.historyRemoved]
        case let .signInNeeded(ref):
            row.kind = .signInNeeded
            row.to = name(ref)
            row.title = row.to?.text ?? ""
            reasons = [AccountStrings.historySignInNeeded]
        case .rescuedLogin:
            row.kind = .rescued
            row.title = AccountStrings.historyRescued
            reasons = [AccountStrings.rescued]
        }
        row.reason = reasons.joined(separator: dot)
        row.spoken = ([day, time, spokenTitle ?? row.title] + reasons + spokenFigures).joined(separator: ", ")
        return row
    }
}
