import AccountKit
import Foundation

/// One account as the panel shows it: its place in the priority order, the card's values, a state in a word, and when it
/// was read. Plain values, so the panel can be tested and drawn without a service.
public struct PanelRow: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case active, standby, switching, nearLimit, atLimit, needsSignIn
        case error(FetchError)
    }

    public var card: AccountCardModel
    /// 1 for the account auto-switch wants first.
    public var priority: Int
    public var state: State
    public var stateText: String
    /// "read 3 min ago", or "No reading yet".
    public var lastRead: String
    /// A window at its line or over it (amber), or at its limit (coral): the state chip takes that tone.
    public var warns: Bool
    /// What an open card says of each window it has (feat/v2-compact-cards): used and left, and when it resets.
    public var details: [WindowDetail] = []
    /// The reading is older than the rules' `staleAfter`: the one-line card dims its figures and VoiceOver says how old.
    public var isStale = false

    public var id: AccountID { card.id }

    /// One window in an open card: "42 % used · 58 % left" and "resets in 2 h 50 min · 14:30" ("back in 1 h 10 min ·
    /// 12:50" at the limit); both empty for a window the account does not have or that was not read yet.
    public struct WindowDetail: Equatable, Sendable {
        public var kind: UsageWindowKind
        public var amount: String
        public var reset: String
    }

    /// The state is worth a mark on the one-line card: something happens to the account or keeps it from being used.
    /// Active and standby are said by the card itself (its edge and number), never by a mark.
    public var marksState: Bool {
        switch state {
        case .active, .standby: false
        default: true
        }
    }

    @MainActor
    public static func make(_ account: Account, priority: Int, service: AccountService, now: Date) -> PanelRow {
        let card = AccountCardModel.make(account, activeID: service.activeID, activity: service.activity, canSwitch: service.canSwitch,
                                         settings: service.settings, swapToolRunning: service.swapToolRunning, login: service.loginTime(of: account.id, now: now), now: now)
        let state = state(of: account, card: card, settings: service.settings, now: now)
        let lastRead = lastRead(account, now: now)
        let warns: Bool = switch state {
        case .nearLimit, .atLimit, .needsSignIn, .error: true
        default: false
        }
        let details = card.windows.map { w -> WindowDetail in
            guard w.hasLimit, let percent = w.percent else { return WindowDetail(kind: w.kind, amount: "", reset: "") }
            var reset = ""
            if let at = account.usage?.window(w.kind)?.resetsAt, at > now {
                let left = AccountFormat.duration(at.timeIntervalSince(now))
                reset = (percent >= 100 ? AccountStrings.backIn(left) : AccountStrings.resetsIn(left)) + " · " + AccountFormat.time(at, now: now)
            }
            return WindowDetail(kind: w.kind, amount: AccountStrings.usedAndLeft(AccountFormat.percent(percent), AccountFormat.percent(max(0, 100 - percent))),
                                reset: reset)
        }
        let stale = account.usage.map { now.timeIntervalSince($0.fetchedAt) > service.settings.rules.staleAfter } ?? false
        return PanelRow(card: card, priority: priority, state: state, stateText: text(state), lastRead: lastRead, warns: warns, details: details,
                        isStale: stale)
    }

    /// "read 10 s ago", to the second under an hour; "No reading yet".
    public static func lastRead(_ account: Account, now: Date) -> String {
        guard let at = account.usage?.fetchedAt else { return AccountStrings.usageUnknown }
        return AccountStrings.updatedAgo(AccountFormat.age(now.timeIntervalSince(at)))
    }

    /// The most telling state: what happens to it now, then what keeps it from being used, then how close to a line it is.
    static func state(of account: Account, card: AccountCardModel, settings: AccountSettings, now: Date) -> State {
        switch card.phase {
        case .switching: return .switching
        case .needsSignIn: return .needsSignIn
        case .idle: break
        }
        let usage = account.usage
        let fresh = usage.map { now.timeIntervalSince($0.fetchedAt) <= settings.rules.staleAfter } ?? false
        if let error = account.fetch.lastError, !fresh { return .error(error) }
        if usage?.isExhausted(at: now) == true { return .atLimit }
        if let room = usage?.room(at: now, lines: settings.lines), room <= PollSchedule.nearLine { return .nearLimit }
        return card.isActive ? .active : .standby
    }

    static func text(_ state: State) -> String {
        switch state {
        case .active: AccountStrings.active
        case .standby: AccountStrings.stateStandby
        case .switching: AccountStrings.switching
        case .nearLimit: AccountStrings.stateNearLimit
        case .atLimit: AccountStrings.stateAtLimit
        case .needsSignIn: AccountStrings.stateNeedsSignIn
        case let .error(error):
            switch error {
            case .rateLimited: AccountStrings.errorRateLimited
            case .network: AccountStrings.errorOffline
            case .server: AccountStrings.errorServer
            case .unauthorized, .noToken: AccountStrings.errorPaused
            case .keychain: AccountStrings.errorKeychain
            case .badResponse: AccountStrings.errorAnswer
            case .needsSignIn: AccountStrings.stateNeedsSignIn
            }
        }
    }
}

/// The active account, large: both windows with their reset as a countdown.
public struct PanelHero: Equatable, Sendable {
    public struct Meter: Equatable, Sendable {
        public var kind: UsageWindowKind
        /// False for a limit the account does not have: `label` says so and nothing else is drawn.
        public var hasLimit = true
        public var label: String
        public var percent: Double?
        public var percentText: String
        /// "resets in 2 h 50 min", "back in 1 h" at the limit, or empty.
        public var caption: String
        /// The auto-switch line, 0…1.
        public var line: Double
    }

    public var row: PanelRow
    public var meters: [Meter]

    @MainActor
    public static func make(_ service: AccountService, now: Date) -> PanelHero? {
        guard let account = service.activeAccount, let priority = service.priority(of: account.id) else { return nil }
        let row = PanelRow.make(account, priority: priority, service: service, now: now)
        let meters = row.card.windows.map { w -> Meter in
            var caption = ""
            if let reset = account.usage?.window(w.kind)?.resetsAt, reset > now {
                let left = AccountFormat.duration(reset.timeIntervalSince(now))
                caption = (w.percent ?? 0) >= 100 ? AccountStrings.backIn(left) : AccountStrings.resetsIn(left)
            }
            return Meter(kind: w.kind, hasLimit: w.hasLimit, label: w.label, percent: w.percent, percentText: w.percentText, caption: caption, line: w.line)
        }
        return PanelHero(row: row, meters: meters)
    }
}

/// The auto-switch block's two lines: the rules in one line, and what it would do next.
public struct PanelForecast: Equatable, Sendable {
    public var summary: String
    public var prediction: String
    /// The prediction warns (nowhere to go, every account full).
    public var warns: Bool

    @MainActor
    public static func make(_ service: AccountService, now: Date) -> PanelForecast {
        let rules = service.settings.rules
        var parts = [rules.strategy == .priority ? AccountStrings.byPriority : AccountStrings.mostRoom,
                     AccountStrings.menuUsage(AccountFormat.percent(rules.fiveHourLine), AccountFormat.percent(rules.weeklyLine))]
        if rules.strategy == .priority, rules.returnToPriority { parts.append(AccountStrings.goesBack) }
        let (text, warns) = prediction(service.forecast, service: service, now: now)
        return PanelForecast(summary: parts.joined(separator: " · "), prediction: text, warns: warns)
    }

    @MainActor
    static func prediction(_ forecast: AutoSwitchPolicy.Forecast, service: AccountService, now: Date) -> (String, Bool) {
        func name(_ id: AccountID) -> String { service.state.account(id)?.name ?? "" }
        switch forecast {
        case .off: return (AccountStrings.autoSwitchOff, false)
        case .swapToolManages: return (AccountStrings.swapToolTitle, false)
        case .noActiveAccount: return (AccountStrings.noActiveAccount, false)
        case .unknownUsage: return (AccountStrings.waitingForReading, false)
        case .noLimit: return (AccountStrings.forecastNoLimit, false)
        case let .moving(id, trigger):
            return (trigger == .priority ? AccountStrings.goingBack(name(id)) : AccountStrings.movingTo(name(id)), false)
        case let .wouldMove(id, window, line):
            return (AccountStrings.wouldMove(name(id), AccountFormat.percent(line), weekly: window == .weekly), false)
        case let .wouldStay(window, line):
            return (AccountStrings.wouldStay(AccountFormat.percent(line), weekly: window == .weekly), true)
        case let .coolingDown(until): return (AccountStrings.pausedUntil(AccountFormat.time(until, now: now)), false)
        case .noCandidate: return (AccountStrings.noRoom, true)
        case .noneUsable: return (AccountStrings.noneUsable, true)
        case .noOtherAccount: return (AccountStrings.noOtherAccount, true)
        case let .allExhausted(until):
            return (until.map { AccountStrings.allExhausted(AccountFormat.duration($0.timeIntervalSince(now))) } ?? AccountStrings.allExhaustedNoTime, true)
        }
    }
}

/// What Refresh can do now: read at once, or not before a time the rate budget allows.
public enum PanelRefresh: Equatable, Sendable {
    case now
    case reading
    case at(Date)
    case unavailable

    @MainActor
    public static func make(_ service: AccountService, reading: Bool, now: Date) -> PanelRefresh {
        if reading { return .reading }
        guard let at = service.refreshAllowedAt(now: now) else { return .unavailable }
        return at <= now ? .now : .at(at)
    }

    public func text(now: Date) -> String {
        switch self {
        case .now, .unavailable: AccountStrings.refresh
        case .reading: AccountStrings.reading
        case let .at(date): AccountStrings.nextRead(AccountFormat.preciseTime(date, now: now))
        }
    }
}
