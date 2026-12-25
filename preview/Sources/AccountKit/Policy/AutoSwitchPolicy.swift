import Foundation

/// When to leave the active account and for which one. Pure: the same input gives the same answer.
///
/// - The active account is left when one of its windows reaches its line (5-hour 90 %, weekly 95 % by default): the
///   window closest to its line decides, so a full week holds an account back however empty its 5 hours are. Only the
///   windows an account has count: one without a 5-hour (or weekly) limit is judged by the other, one without either is
///   never at a limit and has all the room there is (fix/v2-accounts-menubar).
/// - A candidate must be in auto-switch, signed in, read within `staleAfter`, under every line, and have at least
///   `minimumGain` more points of room than the account it replaces: two accounts near a line do not hand the work back
///   and forth.
/// - **By priority** (the default) takes the highest account in the list that qualifies; **Most room** the one with the
///   most room left (on a tie, the higher one).
/// - **Back to priority** (by priority, on by default): after an automatic switch, once a higher account has room again
///   (at least `minimumGain` points below its lines, read since it was left), go back to it. A switch by hand holds until
///   the next automatic one, and so does a login made outside Zembil (the active account is not the one auto-switch chose).
/// - The account just left counts only after a reading taken since then shows that it qualifies again.
/// - At most one automatic switch per `cooldown`, unless the active account is at its limit.
/// - A running Claude turn holds nothing back (owner, 2026-12-19): Claude Code reads the login again within ~30 s and goes
///   on with the new account; waiting for the turn let it run into the limit and stop.
/// - When every account is at its limit it stays and says when the first comes back.
/// - An account that could not be switched to is left out until its wait is over (`Input.setAside`), so the next one is
///   chosen (the owner, 2026-12-21: at night auto-switch stayed stuck on an account whose login had run out).
/// - An active account whose login is over (`Input.activeLoginRefused`, or its end is less than `AccountEngine.switchMargin`
///   away) is left at once, whatever its usage: no pause, no minimum gain. When no other account has a fresh reading an older
///   one counts too, then an account that was never read: the switch proves the login first. When nobody is under the lines,
///   the roomiest one that is not at its limit yet: the lines spare an account that works, and this one does not any more.
/// - An account whose own login lasts no longer than that margin is no candidate.
public enum AutoSwitchPolicy {
    /// The default age past which a reading decides nothing (`AutoSwitchRules.staleAfter`).
    public static let maximumAge: TimeInterval = AutoSwitchRules().staleAfter

    public struct Input: Sendable {
        public var accounts: [Account]
        public var activeID: AccountID?
        public var settings: AccountSettings
        public var lastSwitch: SwitchRecord?
        public var swapToolRunning: Bool
        /// Accounts that failed a moment ago and wait for their next try.
        public var setAside: Set<AccountID>
        /// The active login is over: Claude Code gave it up or emptied it, its time is up, or the server refused it twice.
        public var activeLoginRefused: Bool
        public var now: Date

        public init(accounts: [Account], activeID: AccountID?, settings: AccountSettings, lastSwitch: SwitchRecord?,
                    swapToolRunning: Bool, setAside: Set<AccountID> = [], activeLoginRefused: Bool = false, now: Date) {
            self.accounts = accounts
            self.activeID = activeID
            self.settings = settings
            self.lastSwitch = lastSwitch
            self.swapToolRunning = swapToolRunning
            self.setAside = setAside
            self.activeLoginRefused = activeLoginRefused
            self.now = now
        }
    }

    public enum Stay: Equatable, Sendable {
        case off
        case swapToolManages
        case noActiveAccount
        case unknownUsage
        case underLine
        case coolingDown(until: Date)
        case noCandidate
        /// Every account is at a limit; the first one comes back then.
        case allExhausted(until: Date?)
    }

    public enum Decision: Equatable, Sendable {
        case stay(Stay)
        case switchTo(AccountID, SwitchRecord.Trigger)
    }

    /// An account auto-switch could move to now, with its room and its place in the list.
    struct Candidate {
        var account: Account
        var room: Double
        var rank: Int
    }

    public static func decide(_ input: Input) -> Decision {
        let s = input.settings, rules = s.rules, now = input.now, lines = rules.lines
        guard s.enabled, s.autoSwitch else { return .stay(.off) }
        guard !input.swapToolRunning else { return .stay(.swapToolManages) }
        guard let active = input.accounts.first(where: { $0.id == input.activeID }) else { return .stay(.noActiveAccount) }
        if input.activeLoginRefused || !active.loginLasts(AccountEngine.switchMargin, from: now) {
            // Nothing runs on it any more: any account with room is better, now.
            guard let next = pick(candidates(input), strategy: rules.strategy)?.account ?? candidates(input, anyAge: true).first?.account
                ?? input.accounts.first(where: { mayBeUsed($0, input) && $0.usage == nil })
                ?? pick(candidates(input, anyAge: true, overLines: true), strategy: .mostRoom)?.account else { return .stay(.noCandidate) }
            return .switchTo(next.id, .loginRefused)
        }
        guard let usage = active.usage, isFresh(usage, rules: rules, now: now) else { return .stay(.unknownUsage) }
        let activeRoom = usage.roomLeft(at: now, lines: lines)
        let candidates = self.candidates(input)

        guard activeRoom <= 0 else {
            // Under its lines: only a return to a higher account can move it.
            guard let back = returnTarget(input, candidates: candidates) else { return .stay(.underLine) }
            if let last = input.lastSwitch, now.timeIntervalSince(last.at) < rules.cooldown {
                return .stay(.coolingDown(until: last.at.addingTimeInterval(rules.cooldown)))
            }
            return .switchTo(back.account.id, .priority)
        }

        let exhausted = usage.isExhausted(at: now)
        let trigger: SwitchRecord.Trigger = exhausted ? .exhausted : (usage.binding(at: now, lines: lines) == .weekly ? .weekly : .fiveHour)
        if !exhausted, let last = input.lastSwitch, now.timeIntervalSince(last.at) < rules.cooldown {
            return .stay(.coolingDown(until: last.at.addingTimeInterval(rules.cooldown)))
        }
        guard let best = pick(candidates.filter { $0.room >= activeRoom + rules.minimumGain }, strategy: rules.strategy) else {
            let others = input.accounts.filter { $0.id != active.id && canServe($0, at: now) }
            if exhausted, others.allSatisfy({ $0.usage?.isExhausted(at: now) ?? false }) {
                let back = ([usage] + others.compactMap(\.usage)).compactMap { $0.usableAgainAt(now) }.min()
                return .stay(.allExhausted(until: back))
            }
            return .stay(.noCandidate)
        }
        return .switchTo(best.account.id, trigger)
    }

    /// A reading young enough to decide.
    static func isFresh(_ usage: UsageReading, rules: AutoSwitchRules, now: Date) -> Bool {
        now.timeIntervalSince(usage.fetchedAt) <= rules.staleAfter
    }

    /// In auto-switch, signed in, and its login lasts long enough to move work to it.
    private static func canServe(_ account: Account, at now: Date) -> Bool {
        account.inRotation && !account.needsSignIn && account.loginLasts(AccountEngine.switchMargin, from: now)
    }

    /// Auto-switch may move to this account now, its usage aside.
    private static func mayBeUsed(_ account: Account, _ input: Input) -> Bool {
        account.id != input.activeID && canServe(account, at: input.now) && !input.setAside.contains(account.id)
    }

    /// Every account auto-switch may move to now, in the list's order. `anyAge`: an old reading counts too, as far as it
    /// goes (usage only grows until its window resets, so one that left no room then leaves none now). `overLines`: also one
    /// that is over a line but not at its limit; its room is negative.
    static func candidates(_ input: Input, anyAge: Bool = false, overLines: Bool = false) -> [Candidate] {
        let rules = input.settings.rules, now = input.now
        return input.accounts.enumerated().compactMap { rank, account -> Candidate? in
            guard mayBeUsed(account, input), let u = account.usage else { return nil }
            // Old readings count only when every window it has has reset since: those are empty now whatever they said. A
            // reading without any window says nothing that resets: it counts only while fresh.
            let resetSince = !u.hasNoLimit && u.kinds.allSatisfy { kind in u.window(kind)?.resetsAt.map { $0 <= now } ?? false }
            guard anyAge || isFresh(u, rules: rules, now: now) || resetSince else { return nil }
            // The account just left: what it said before it was left is not what it says now.
            if !anyAge, let last = input.lastSwitch, last.from == account.id, u.fetchedAt <= last.at, !resetSince { return nil }
            let room = u.roomLeft(at: now, lines: rules.lines)
            guard room > 0 || overLines && !u.isExhausted(at: now) else { return nil }
            return Candidate(account: account, room: room, rank: rank)
        }
    }

    /// By priority the first, by room the roomiest (on a tie the higher one).
    static func pick(_ candidates: [Candidate], strategy: SwitchStrategy) -> Candidate? {
        switch strategy {
        case .priority: candidates.min { $0.rank < $1.rank }
        case .mostRoom: candidates.min { $0.room != $1.room ? $0.room > $1.room : $0.rank < $1.rank }
        }
    }

    /// By priority with the return on, after an automatic switch: the highest account above the active one that has room
    /// again. Only while the active account is the one that switch chose: a login made since (Claude Code's own `/login`,
    /// another tool) is the user's choice and holds, as a switch by hand does.
    static func returnTarget(_ input: Input, candidates: [Candidate]) -> Candidate? {
        let rules = input.settings.rules
        guard rules.strategy == .priority, rules.returnToPriority, let last = input.lastSwitch, last.trigger != .manual,
              last.to == input.activeID,
              let activeRank = input.accounts.firstIndex(where: { $0.id == input.activeID }) else { return nil }
        return candidates.filter { $0.rank < activeRank && $0.room >= rules.minimumGain }.min { $0.rank < $1.rank }
    }

    // MARK: - What it would do

    /// The policy's next step in words for the panel: what happens now, or where it would go when the active account
    /// reaches its line.
    public enum Forecast: Equatable, Sendable {
        case off
        case swapToolManages
        case noActiveAccount
        /// The active account has no reading young enough.
        case unknownUsage
        /// It switches now.
        case moving(to: AccountID, trigger: SwitchRecord.Trigger)
        /// At `line` of `window` it would move to this account.
        case wouldMove(to: AccountID, window: UsageWindowKind, line: Double)
        /// At its line no other account would have room: it would stay.
        case wouldStay(window: UsageWindowKind, line: Double)
        /// The active account has no usage limit at all: nothing to switch away from.
        case noLimit
        /// No other account could be used at all: none is signed in and in auto-switch. Room does not come into it.
        case noOtherAccount
        /// Over its line, but the last switch was a moment ago.
        case coolingDown(until: Date)
        /// Over its line and no other account has room.
        case noCandidate
        /// Over its line (or its login was refused), and every account it could move to failed a moment ago.
        case noneUsable
        case allExhausted(until: Date?)
    }

    public static func forecast(_ input: Input) -> Forecast {
        let forecast = next(input)
        guard !input.setAside.isEmpty else { return forecast }
        var all = input
        all.setAside = []
        switch forecast {
        // Accounts set aside are back within minutes, long before the active one is at its line: said as if they were.
        case .wouldStay: return next(all)
        // It would move now, but nothing moves until the first wait is over: said as it is, as the notice says it.
        case .noCandidate: if case .moving = next(all) { return .noneUsable } else { return forecast }
        default: return forecast
        }
    }

    private static func next(_ input: Input) -> Forecast {
        let decision = decide(input)
        // Nowhere to go because no other account may be used (left out, signed out), rather than because none has room.
        let usable = input.accounts.contains { $0.id != input.activeID && canServe($0, at: input.now) }
        let activeHasNoLimit = input.accounts.first { $0.id == input.activeID }?.usage?.hasNoLimit == true
        switch decision {
        case .stay(.noCandidate), .stay(.underLine):
            if !usable, !activeHasNoLimit { return .noOtherAccount }
        default: break
        }
        switch decision {
        case let .switchTo(id, trigger): return .moving(to: id, trigger: trigger)
        case .stay(.off): return .off
        case .stay(.swapToolManages): return .swapToolManages
        case .stay(.noActiveAccount): return .noActiveAccount
        case .stay(.unknownUsage): return .unknownUsage
        case let .stay(.coolingDown(until)): return .coolingDown(until: until)
        case .stay(.noCandidate): return .noCandidate
        case let .stay(.allExhausted(until)): return .allExhausted(until: until)
        case .stay(.underLine):
            // As if the active account stood at its line now: room 0 at the window closest to it.
            let rules = input.settings.rules
            let active = input.accounts.first { $0.id == input.activeID }
            if active?.usage?.hasNoLimit == true { return .noLimit }
            let kind = active?.usage?.binding(at: input.now, lines: rules.lines) ?? .fiveHour
            let line = rules.lines.line(for: kind)
            guard let next = pick(candidates(input).filter { $0.room >= rules.minimumGain }, strategy: rules.strategy) else {
                return .wouldStay(window: kind, line: line)
            }
            return .wouldMove(to: next.account.id, window: kind, line: line)
        }
    }
}
