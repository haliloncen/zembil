import Foundation
import Testing
@testable import AccountKit

/// The rules of auto-switch (accounts2): two lines, a strategy (by priority or by room), the return to a higher account,
/// the minimum gain, the pause between switches and the age past which a reading decides nothing. Every rule alone, and
/// the gates that hold whatever the rules say (claude-swap, accounts left out); a running turn holds nothing.
@Suite("Accounts: auto-switch rules")
struct RulesTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// A reading `age` seconds old; the 5-hour window resets in an hour, the week in three days (or `fiveReset` from now).
    func account(_ name: String, five: Double?, week: Double? = 10, age: TimeInterval = 60, rotation: Bool = true, signedOut: Bool = false,
                 fiveReset: TimeInterval = 3600) -> Account {
        var a = Account(id: AccountID(name), name: name, identity: Fixture.identity(name))
        a.inRotation = rotation
        a.needsSignIn = signedOut
        a.usage = UsageReading(fiveHour: five.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(fiveReset)) },
                               weekly: week.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(86400 * 3)) },
                               fetchedAt: now.addingTimeInterval(-age))
        return a
    }

    func input(_ accounts: [Account], active: String = "work", swap: Bool = false, last: SwitchRecord? = nil,
               rules: (inout AutoSwitchRules) -> Void = { _ in }) -> AutoSwitchPolicy.Input {
        var s = AccountSettings()
        s.enabled = true
        s.autoSwitch = true
        rules(&s.rules)
        return .init(accounts: accounts, activeID: AccountID(active), settings: s, lastSwitch: last, swapToolRunning: swap, now: now)
    }

    func decide(_ input: AutoSwitchPolicy.Input) -> AutoSwitchPolicy.Decision { AutoSwitchPolicy.decide(input) }

    /// An automatic switch from `from` to `to`, `ago` seconds back.
    func auto(_ from: String, _ to: String, ago: TimeInterval = 1800, trigger: SwitchRecord.Trigger = .fiveHour) -> SwitchRecord {
        SwitchRecord(from: AccountID(from), to: AccountID(to), at: now.addingTimeInterval(-ago), trigger: trigger)
    }

    // MARK: defaults

    @Test func theDefaults() {
        let r = AutoSwitchRules()
        #expect(r.fiveHourLine == 90 && r.weeklyLine == 95)
        #expect(r.strategy == .priority && r.returnToPriority)
        #expect(r.minimumGain == 10 && r.cooldown == 300 && r.staleAfter == 1200)
        #expect(AccountSettings().rules == r)
        #expect(AutoSwitchPolicy.maximumAge == 1200)
    }

    @Test func rulesStayInTheirRanges() {
        let r = AutoSwitchRules(fiveHourLine: 20, weeklyLine: 120, minimumGain: -5, cooldown: 99999, staleAfter: 10).clamped
        #expect(r.fiveHourLine == 50 && r.weeklyLine == 99 && r.minimumGain == 0 && r.cooldown == 1800 && r.staleAfter == 300)
        let nan = AutoSwitchRules(fiveHourLine: .nan, weeklyLine: .infinity, minimumGain: .nan, cooldown: .nan, staleAfter: .nan).clamped
        #expect(nan == AutoSwitchRules())
    }

    // MARK: by priority

    @Test func byPriorityTakesTheHighestAccountWithRoom() {
        // home is higher in the list than side; side has more room.
        #expect(decide(input([account("work", five: 91), account("home", five: 40), account("side", five: 5)])) == .switchTo(AccountID("home"), .fiveHour))
        // The list's order decides, not the names: side first now.
        #expect(decide(input([account("work", five: 91), account("side", five: 5), account("home", five: 40)])) == .switchTo(AccountID("side"), .fiveHour))
        // The active account's own place does not matter for leaving it: an account above it is chosen too.
        #expect(decide(input([account("home", five: 40), account("work", five: 91), account("side", five: 5)])) == .switchTo(AccountID("home"), .fiveHour))
    }

    @Test func byPrioritySkipsAHigherAccountWithoutEnoughRoom() {
        // home: room 5 against −1 is a gain of 6, below 10; side is next.
        #expect(decide(input([account("work", five: 91), account("home", five: 85), account("side", five: 30)])) == .switchTo(AccountID("side"), .fiveHour))
    }

    @Test func mostRoomTakesTheRoomiestAndTheHigherOnATie() {
        let rules: (inout AutoSwitchRules) -> Void = { $0.strategy = .mostRoom }
        #expect(decide(input([account("work", five: 91), account("home", five: 40), account("side", five: 5)], rules: rules)) == .switchTo(AccountID("side"), .fiveHour))
        #expect(decide(input([account("work", five: 91), account("home", five: 20), account("side", five: 20)], rules: rules)) == .switchTo(AccountID("home"), .fiveHour))
        // Room is the nearest line's: side's week leaves it less room than home.
        #expect(decide(input([account("work", five: 91), account("home", five: 30, week: 10), account("side", five: 0, week: 80)], rules: rules))
            == .switchTo(AccountID("home"), .fiveHour))
    }

    // MARK: back to priority

    @Test func goesBackToAHigherAccountOnceItHasRoomAgain() {
        // work was left for home half an hour ago; its 5 hours reset since and a new reading says 3 %.
        let accounts = [account("work", five: 3, age: 60), account("home", five: 40)]
        #expect(decide(input(accounts, active: "home", last: auto("work", "home"))) == .switchTo(AccountID("work"), .priority))
        // After a return the next return works the same way (the record is automatic).
        #expect(decide(input([account("work", five: 3), account("side", five: 40), account("home", five: 10)], active: "home",
                             last: auto("side", "home", trigger: .priority))) == .switchTo(AccountID("work"), .priority))
    }

    @Test func doesNotGoBackWhenTheRuleIsOffOrTheStrategyIsRoom() {
        let accounts = [account("work", five: 3), account("home", five: 40)]
        #expect(decide(input(accounts, active: "home", last: auto("work", "home")) { $0.returnToPriority = false }) == .stay(.underLine))
        #expect(decide(input(accounts, active: "home", last: auto("work", "home")) { $0.strategy = .mostRoom }) == .stay(.underLine))
    }

    @Test func aChoiceByHandHoldsUntilTheNextAutomaticSwitch() {
        let accounts = [account("work", five: 3), account("home", five: 40)]
        let byHand = SwitchRecord(from: AccountID("work"), to: AccountID("home"), at: now.addingTimeInterval(-3600), trigger: .manual)
        #expect(decide(input(accounts, active: "home", last: byHand)) == .stay(.underLine))
        // Without any record (Claude Code was signed in so before Zembil) it stays too.
        #expect(decide(input(accounts, active: "home")) == .stay(.underLine))
    }

    @Test func goesBackOnlyWithANewReadingAndEnoughRoom() {
        // work's reading is young, but from before it was left (read 12 min ago, left 10 min ago).
        #expect(decide(input([account("work", five: 3, age: 700), account("home", five: 40)], active: "home", last: auto("work", "home", ago: 600))) == .stay(.underLine))
        #expect(decide(input([account("work", five: 3, age: 500), account("home", five: 40)], active: "home", last: auto("work", "home", ago: 600)))
            == .switchTo(AccountID("work"), .priority))
        // Room 5 under its line is less than the minimum gain of 10.
        #expect(decide(input([account("work", five: 85), account("home", five: 40)], active: "home", last: auto("work", "home"))) == .stay(.underLine))
        #expect(decide(input([account("work", five: 85), account("home", five: 40)], active: "home", last: auto("work", "home")) { $0.minimumGain = 5 })
            == .switchTo(AccountID("work"), .priority))
        // Only accounts above the active one: a lower one with room is no reason to move.
        #expect(decide(input([account("home", five: 40), account("work", five: 3)], active: "home", last: auto("work", "home"))) == .stay(.underLine))
    }

    /// After an automatic switch the user signed Claude Code in as another saved account outside Zembil (its own `/login`):
    /// that is their choice, and going back to priority does not pull them back.
    @Test func aLoginMadeOutsideZembilHolds() {
        let accounts = [account("work", five: 20), account("home", five: 40), account("side", five: 50)]
        let last = auto("side", "work", ago: 6 * 3600)
        #expect(decide(input(accounts, active: "home", last: last)) == .stay(.underLine))
        // The same record with work still active is the ordinary case: nothing above it.
        #expect(decide(input(accounts, active: "work", last: last)) == .stay(.underLine))
        // Auto-switch moved to home later: the return to work is its own again.
        #expect(decide(input(accounts, active: "home", last: auto("work", "home"))) == .switchTo(AccountID("work"), .priority))
        // At its line the out-of-band account is still left as any other.
        #expect(decide(input([account("work", five: 20), account("home", five: 95)], active: "home", last: last)) == .switchTo(AccountID("work"), .fiveHour))
    }

    @Test func goesBackOnlyToAccountsInAutoSwitch() {
        let last = auto("work", "home")
        #expect(decide(input([account("work", five: 3, rotation: false), account("home", five: 40)], active: "home", last: last)) == .stay(.underLine))
        #expect(decide(input([account("work", five: 3, signedOut: true), account("home", five: 40)], active: "home", last: last)) == .stay(.underLine))
    }

    @Test func theReturnWaitsForThePause() {
        let last = auto("work", "home", ago: 120)
        #expect(decide(input([account("work", five: 3), account("home", five: 40)], active: "home", last: last))
            == .stay(.coolingDown(until: now.addingTimeInterval(180))))
    }

    // MARK: the lines

    @Test func eachLineIsItsOwnSetting() {
        let set80: (inout AutoSwitchRules) -> Void = { $0.fiveHourLine = 80 }
        #expect(decide(input([account("work", five: 79), account("home", five: 0)], rules: set80)) == .stay(.underLine))
        #expect(decide(input([account("work", five: 80), account("home", five: 0)], rules: set80)) == .switchTo(AccountID("home"), .fiveHour))
        let week90: (inout AutoSwitchRules) -> Void = { $0.weeklyLine = 90 }
        #expect(decide(input([account("work", five: 5, week: 89), account("home", five: 0)], rules: week90)) == .stay(.underLine))
        #expect(decide(input([account("work", five: 5, week: 90), account("home", five: 0)], rules: week90)) == .switchTo(AccountID("home"), .weekly))
        // A candidate is judged by the same lines: home's 5 hours at 75 leave it 5 points under a line of 80.
        #expect(decide(input([account("work", five: 81), account("home", five: 75)], rules: set80)) == .stay(.noCandidate))
    }

    @Test func theWeekHoldsAnAccountBackHoweverEmptyItsFiveHours() {
        // The active account is under its 5-hour line but over the weekly one: it is left, for the week.
        #expect(decide(input([account("work", five: 10, week: 96), account("home", five: 0, week: 20)])) == .switchTo(AccountID("home"), .weekly))
        // A candidate with empty 5 hours but a full week does not qualify.
        #expect(decide(input([account("work", five: 92), account("home", five: 0, week: 96), account("side", five: 50, week: 10)]))
            == .switchTo(AccountID("side"), .fiveHour))
        // The window further over its line names the reason: 5 hours 91 (1 over) against week 97 (2 over).
        #expect(decide(input([account("work", five: 91, week: 97), account("home", five: 0, week: 0)])) == .switchTo(AccountID("home"), .weekly))
        #expect(decide(input([account("work", five: 93, week: 96), account("home", five: 0, week: 0)])) == .switchTo(AccountID("home"), .fiveHour))
    }

    // MARK: pause, gain, age

    @Test func thePauseBetweenSwitches() {
        let last = auto("side", "work", ago: 60)
        #expect(decide(input([account("work", five: 95), account("home", five: 0)], last: last)) == .stay(.coolingDown(until: now.addingTimeInterval(240))))
        #expect(decide(input([account("work", five: 95), account("home", five: 0)], last: last) { $0.cooldown = 0 }) == .switchTo(AccountID("home"), .fiveHour))
        #expect(decide(input([account("work", five: 95), account("home", five: 0)], last: auto("side", "work", ago: 1000)) { $0.cooldown = 1800 })
            == .stay(.coolingDown(until: now.addingTimeInterval(800))))
        // At the limit the pause does not hold it.
        #expect(decide(input([account("work", five: 100), account("home", five: 0)], last: last) { $0.cooldown = 1800 }) == .switchTo(AccountID("home"), .exhausted))
    }

    @Test func theMinimumGain() {
        // work 91 (room −1); home 89 (room 1): a gain of 2.
        let accounts = [account("work", five: 91), account("home", five: 89)]
        #expect(decide(input(accounts)) == .stay(.noCandidate))
        #expect(decide(input(accounts) { $0.minimumGain = 2 }) == .switchTo(AccountID("home"), .fiveHour))
        #expect(decide(input(accounts) { $0.minimumGain = 0 }) == .switchTo(AccountID("home"), .fiveHour))
        // A candidate still needs room under its own lines, whatever the gain.
        #expect(decide(input([account("work", five: 100), account("home", five: 90)]) { $0.minimumGain = 0 }) == .stay(.noCandidate))
        #expect(decide(input([account("work", five: 92), account("home", five: 70)]) { $0.minimumGain = 30 }) == .stay(.noCandidate))
    }

    @Test func readingsOlderThanTheAgeAreUnknown() {
        let tenMinutes: (inout AutoSwitchRules) -> Void = { $0.staleAfter = 600 }
        #expect(decide(input([account("work", five: 99, age: 601), account("home", five: 0)], rules: tenMinutes)) == .stay(.unknownUsage))
        #expect(decide(input([account("work", five: 99, age: 599), account("home", five: 0)], rules: tenMinutes)) == .switchTo(AccountID("home"), .fiveHour))
        #expect(decide(input([account("work", five: 99), account("home", five: 0, age: 601)], rules: tenMinutes)) == .stay(.noCandidate))
        // With the default 20 minutes the same reading still counts.
        #expect(decide(input([account("work", five: 99), account("home", five: 0, age: 601)])) == .switchTo(AccountID("home"), .fiveHour))
        // An old reading whose every window has reset since is empty now, whatever it said.
        var reset = account("home", five: 95, week: nil, age: 7200, fiveReset: -60)
        reset.usage?.weekly = nil
        #expect(decide(input([account("work", five: 99), reset], rules: tenMinutes)) == .switchTo(AccountID("home"), .fiveHour))
    }

    // MARK: who may be chosen

    @Test func accountsLeftOutOrSignedOutAreNeverChosen() {
        #expect(decide(input([account("work", five: 95), account("home", five: 0, rotation: false), account("side", five: 30)])) == .switchTo(AccountID("side"), .fiveHour))
        #expect(decide(input([account("work", five: 95), account("home", five: 0, signedOut: true), account("side", five: 30)])) == .switchTo(AccountID("side"), .fiveHour))
        var unread = account("home", five: nil)
        unread.usage = nil
        #expect(decide(input([account("work", five: 95), unread])) == .stay(.noCandidate))
        // An active account left out of auto-switch is still left at its line (by hand it was chosen; the limit is real).
        #expect(decide(input([account("work", five: 95, rotation: false), account("home", five: 0)])) == .switchTo(AccountID("home"), .fiveHour))
    }

    @Test func everyAccountFullStaysAndSaysWhenTheFirstComesBack() {
        let d = decide(input([account("work", five: 100), account("home", five: 100, fiveReset: 1800), account("side", five: 100, fiveReset: 7200)]))
        #expect(d == .stay(.allExhausted(until: now.addingTimeInterval(1800))))
        // An account left out does not count against "every": the others are full.
        #expect(decide(input([account("work", five: 100), account("home", five: 100), account("side", five: 0, rotation: false)]))
            == .stay(.allExhausted(until: now.addingTimeInterval(3600))))
        // Over the line but not at 100: no candidate, not "all full".
        #expect(decide(input([account("work", five: 95), account("home", five: 100)])) == .stay(.noCandidate))
    }

    /// claude-swap holds every switch, whatever the rules; a running turn holds none (owner, 2026-12-19).
    @Test func claudeSwapHoldsWhateverTheRules() {
        for strategy in SwitchStrategy.allCases {
            #expect(decide(input([account("work", five: 100), account("home", five: 0)], swap: true) { $0.strategy = strategy }) == .stay(.swapToolManages))
            #expect(decide(input([account("work", five: 95), account("home", five: 0)]) { $0.strategy = strategy }) == .switchTo(AccountID("home"), .fiveHour))
        }
        #expect(decide(input([account("work", five: 3), account("home", five: 40)], active: "home", swap: true, last: auto("work", "home"))) == .stay(.swapToolManages))
    }

    // MARK: what it would do

    @Test func theForecast() {
        let f = { (i: AutoSwitchPolicy.Input) in AutoSwitchPolicy.forecast(i) }
        // Under the line: where it would go at the line of the window closest to it.
        #expect(f(input([account("work", five: 40), account("home", five: 20), account("side", five: 0)])) == .wouldMove(to: AccountID("home"), window: .fiveHour, line: 90))
        #expect(f(input([account("work", five: 40), account("home", five: 20), account("side", five: 0)]) { $0.strategy = .mostRoom })
            == .wouldMove(to: AccountID("side"), window: .fiveHour, line: 90))
        #expect(f(input([account("work", five: 10, week: 90), account("home", five: 0)])) == .wouldMove(to: AccountID("home"), window: .weekly, line: 95))
        // Nobody with the minimum gain of room.
        #expect(f(input([account("work", five: 40), account("home", five: 85)])) == .wouldStay(window: .fiveHour, line: 90))
        // No other account may be used at all (none, left out, signed out): it says so, not that nobody has room.
        #expect(f(input([account("work", five: 40)])) == .noOtherAccount)
        #expect(f(input([account("work", five: 40), account("home", five: 0, rotation: false), account("side", five: 0, signedOut: true)])) == .noOtherAccount)
        #expect(f(input([account("work", five: 95), account("home", five: 0, rotation: false)])) == .noOtherAccount)
        // Now.
        #expect(f(input([account("work", five: 95), account("home", five: 0)])) == .moving(to: AccountID("home"), trigger: .fiveHour))
        #expect(f(input([account("work", five: 3), account("home", five: 40)], active: "home", last: auto("work", "home"))) == .moving(to: AccountID("work"), trigger: .priority))
        // The rest as the policy says.
        var off = input([account("work", five: 95)])
        off.settings.autoSwitch = false
        #expect(f(off) == .off)
        #expect(f(input([account("work", five: 95, age: 9999)])) == .unknownUsage)
        #expect(f(input([account("work", five: 95), account("home", five: 0)], swap: true)) == .swapToolManages)
        #expect(f(input([account("work", five: 95)], active: "nobody")) == .noActiveAccount)
        #expect(f(input([account("work", five: 95), account("home", five: 90)])) == .noCandidate)
        #expect(f(input([account("work", five: 100), account("home", five: 100)])) == .allExhausted(until: now.addingTimeInterval(3600)))
        #expect(f(input([account("work", five: 95), account("home", five: 0)], last: auto("side", "work", ago: 60))) == .coolingDown(until: now.addingTimeInterval(240)))
    }

    // MARK: reading on time

    @Test func savedAccountsAreReadBeforeTheirReadingGoesStale() {
        func next(rotation: Bool = true, auto: Bool = true, stale: TimeInterval) -> TimeInterval? {
            var a = Account(name: "a", identity: Fixture.identity("a"))
            a.inRotation = rotation
            a.usage = UsageReading(fiveHour: UsageWindow(percent: 20, resetsAt: now.addingTimeInterval(4 * 3600)), weekly: nil, fetchedAt: now)
            a.fetch.lastAttemptAt = now
            var s = AccountSettings()
            s.enabled = true
            s.autoSwitch = auto
            s.rules.staleAfter = stale
            return PollSchedule.nextFetch(for: a, isActive: false, settings: s, swapToolRunning: false, now: now, jitter: 0)?.timeIntervalSince(now)
        }
        #expect(next(stale: 1200) == PollSchedule.saved)
        #expect(next(stale: 600) == 450)
        #expect(next(stale: 300) == 225)
        #expect(next(rotation: false, stale: 600) == PollSchedule.saved)
        #expect(next(auto: false, stale: 600) == PollSchedule.saved)
        // The active account too: at the shortest age it is read before its reading goes stale (accounts2 check).
        for stale in stride(from: 300.0, through: 3600, by: 300) {
            var a = Account(name: "a", identity: Fixture.identity("a"))
            a.usage = UsageReading(fiveHour: UsageWindow(percent: 20, resetsAt: now.addingTimeInterval(4 * 3600)), weekly: nil, fetchedAt: now)
            a.fetch.lastAttemptAt = now
            var s = AccountSettings()
            s.rules.staleAfter = stale
            let at = PollSchedule.nextFetch(for: a, isActive: true, settings: s, swapToolRunning: false, now: now, jitter: 0.1)
            let interval = at?.timeIntervalSince(now) ?? .infinity
            #expect(interval < stale, "active \(stale)")
            #expect(interval <= PollSchedule.active * 1.1 + 0.001, "never more often than before at long ages \(stale)")
            #expect(interval >= PollSchedule.floor, "\(stale)")
        }
        // Even with +10 % jitter the next reading comes before the age is reached.
        for stale in stride(from: 300.0, through: 3600, by: 300) {
            var a = Account(name: "a", identity: Fixture.identity("a"))
            a.fetch.lastAttemptAt = now
            var s = AccountSettings()
            s.autoSwitch = true
            s.rules.staleAfter = stale
            let at = PollSchedule.nextFetch(for: a, isActive: false, settings: s, swapToolRunning: false, now: now, jitter: 0.1)
            #expect((at?.timeIntervalSince(now) ?? .infinity) < stale, "\(stale)")
        }
    }
}

/// The rules and the priority order on disk: the order is the list's own, the rules sit with the other settings, and a
/// file written before them (or by a later build) never loses the accounts.
@Suite("Accounts: rules and order on disk")
struct RulesStorageTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func decode(_ json: String) throws -> AccountsState {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(AccountsState.self, from: Data(json.utf8))
    }

    static let account = #"{"id": "a1", "name": "Work", "identity": {"email": "w@example.com"}, "fetch": {"failures": 0, "rateLimitStreak": 0}, "inRotation": false, "needsSignIn": false, "addedAt": 1799990000}"#

    @Test func aFileFromBeforeTheRulesKeepsItsLinesAndAccounts() throws {
        let state = try decode(#"{"version": 1, "accounts": [\#(Self.account)], "settings": {"enabled": true, "autoSwitch": true, "fiveHourLine": 80, "weeklyLine": 97, "margin": 15, "cooldown": 600}, "rescued": []}"#)
        #expect(state.accounts.map(\.name) == ["Work"])
        #expect(state.accounts.first?.inRotation == false)
        #expect(state.settings.enabled && state.settings.autoSwitch)
        let r = state.settings.rules
        #expect(r.fiveHourLine == 80 && r.weeklyLine == 97 && r.minimumGain == 15 && r.cooldown == 600)
        // What the file does not say takes the defaults.
        #expect(r.strategy == .priority && r.returnToPriority && r.staleAfter == 1200)
    }

    @Test func whatThisBuildCannotReadIsLeftOutAloneNotWithTheRest() throws {
        let state = try decode(#"{"version": 1, "accounts": [\#(Self.account), {"id": 7}], "settings": {"enabled": true, "strategy": "dice", "fiveHourLine": "x"}, "lastSwitch": {"to": 3}}"#)
        #expect(state.accounts.count == 1)
        #expect(state.settings.enabled && state.settings.rules.strategy == .priority && state.settings.rules.fiveHourLine == 90)
        #expect(state.lastSwitch == nil && state.rescued.isEmpty)
    }

    @Test func aReturnIsStoredSoThatOlderBuildsStillReadTheFile() throws {
        let record = SwitchRecord(from: AccountID("b"), to: AccountID("a"), at: Date(timeIntervalSince1970: 1_800_000_000), trigger: .priority)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        let data = try encoder.encode(record)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["trigger"] as? String == "fiveHour")
        #expect(object["kind"] as? String == "priority")
        // An older build knew only these four.
        struct Old: Decodable {
            enum Trigger: String, Decodable { case manual, fiveHour, weekly, exhausted }
            var trigger: Trigger
        }
        #expect(try JSONDecoder().decode(Old.self, from: data).trigger == .fiveHour)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        #expect(try decoder.decode(SwitchRecord.self, from: data) == record)
    }

    @Test func rulesRoundTripWithTheState() throws {
        let f = Fixture()
        defer { f.remove() }
        let file = AccountStateFile(url: f.root.appendingPathComponent("s/accounts.json"))
        var state = AccountsState()
        state.accounts = [Account(id: AccountID("b"), name: "B", identity: Fixture.identity("b"), addedAt: now),
                          Account(id: AccountID("a"), name: "A", identity: Fixture.identity("a"), inRotation: false, addedAt: now)]
        state.settings.enabled = true
        state.settings.rules = AutoSwitchRules(fiveHourLine: 70, weeklyLine: 90, strategy: .mostRoom, returnToPriority: false, minimumGain: 5, cooldown: 900, staleAfter: 600)
        state.lastSwitch = SwitchRecord(from: AccountID("a"), to: AccountID("b"), at: now, trigger: .priority)
        try file.save(state)
        let back = file.load()
        #expect(back == state)
        #expect(back.priority(of: AccountID("b")) == 1 && back.priority(of: AccountID("a")) == 2)
    }
}

/// The order and the rules through the service: stored at once, read back by the next launch, never through the network.
@MainActor
@Suite("Accounts: priority and rules in the service")
struct PriorityServiceTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func scene(_ f: Fixture, clock: TestClock, names: [String] = ["work", "home", "side"]) -> AccountService {
        let s = AccountService(environment: f.environment(clock: clock.closure))
        var state = AccountsState()
        state.settings.enabled = true
        state.accounts = names.map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0), addedAt: start) }
        s.setStateForTesting(state)
        return s
    }

    @Test func aNewOrderIsStoredAndReadBack() throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = scene(f, clock: clock)
        s.move(AccountID("side"), to: 0)
        #expect(s.accounts.map(\.name) == ["side", "work", "home"])
        #expect(s.priority(of: AccountID("side")) == 1 && s.priority(of: AccountID("home")) == 3)
        // The next launch reads the same order.
        #expect(AccountService(environment: f.environment(clock: clock.closure)).accounts.map(\.name) == ["side", "work", "home"])
        s.move(AccountID("side"), to: 99)
        #expect(s.accounts.map(\.name) == ["work", "home", "side"])
        s.reorder([AccountID("home"), AccountID("nobody"), AccountID("home"), AccountID("side")])
        #expect(s.accounts.map(\.name) == ["home", "side", "work"])
        #expect(AccountService(environment: f.environment(clock: clock.closure)).accounts.map(\.name) == ["home", "side", "work"])
        // Eligibility goes with the account, by its id, and survives a move.
        s.setInRotation(AccountID("side"), false)
        s.move(AccountID("side"), to: 2)
        let again = AccountService(environment: f.environment(clock: clock.closure))
        #expect(again.accounts.map(\.name) == ["home", "work", "side"])
        #expect(again.state.account(AccountID("side"))?.inRotation == false)
        #expect(f.transport.sent.isEmpty)
    }

    @Test func rulesAreKeptAndWrittenOnlyWhileTheFeatureIsOn() throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let path = f.root.appendingPathComponent("state/accounts.json").path
        let off = AccountService(environment: f.environment(clock: clock.closure))
        off.setRules(AutoSwitchRules(fiveHourLine: 70))
        #expect(off.settings.rules.fiveHourLine == 70)
        #expect(!FileManager.default.fileExists(atPath: path))
        let s = scene(f, clock: clock)
        s.setRules(AutoSwitchRules(fiveHourLine: 10, strategy: .mostRoom))
        #expect(s.settings.rules.fiveHourLine == 50 && s.settings.rules.strategy == .mostRoom)
        #expect(AccountService(environment: f.environment(clock: clock.closure)).settings.rules.strategy == .mostRoom)
    }

    @Test func refreshRespectsTheRateBudget() throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = scene(f, clock: clock, names: ["work", "home"])
        var state = s.state
        state.accounts[0].fetch.lastAttemptAt = start.addingTimeInterval(-60)
        state.accounts[1].fetch.lastAttemptAt = start.addingTimeInterval(-100)
        s.setStateForTesting(state)
        // Both were asked within the last 3 minutes: the next read is allowed when the older one is 3 minutes old.
        #expect(s.refreshAllowedAt() == start.addingTimeInterval(80))
        #expect(!s.refreshNow())
        clock.advance(80)
        #expect(s.refreshAllowedAt() == clock.now)
        #expect(s.refreshNow())
        #expect(s.state.account(AccountID("home"))?.fetch.nextAt == clock.now)
        #expect(s.state.account(AccountID("work"))?.fetch.nextAt != clock.now)
        // A 429's wait holds longer than the floor.
        state = s.state
        state.accounts[1].fetch.lastError = .rateLimited
        state.accounts[1].fetch.nextAt = clock.now.addingTimeInterval(600)
        state.accounts[1].fetch.lastAttemptAt = clock.now
        state.accounts[0].needsSignIn = true
        s.setStateForTesting(state)
        #expect(s.refreshAllowedAt() == clock.now.addingTimeInterval(600))
        // Off: nothing to read.
        s.setEnabled(false)
        #expect(s.refreshAllowedAt() == nil && !s.refreshNow())
    }

    /// A shorter interval lets Refresh read sooner, and the next pass follows it at once.
    @Test func refreshFollowsTheChosenInterval() throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = scene(f, clock: clock, names: ["work"])
        var state = s.state
        state.accounts[0].fetch.lastAttemptAt = start.addingTimeInterval(-20)
        s.setStateForTesting(state)
        #expect(s.refreshAllowedAt() == start.addingTimeInterval(160))
        s.setReadEvery(600)
        #expect(s.state.settings.readEvery == 600)
        #expect(s.refreshAllowedAt() == start.addingTimeInterval(580))
        s.setReadEvery(180)
        #expect(s.refreshAllowedAt() == start.addingTimeInterval(160))
        clock.advance(160)
        #expect(s.refreshNow())
        // Under 3 minutes is not offered: 30 s, 1 minute or 1 s all mean 3 minutes.
        for v: TimeInterval in [1, 30, 60] {
            s.setReadEvery(v)
            #expect(s.state.settings.readEvery == 180)
        }
    }

    /// A new interval plans the next reading again from the last one: choosing 3 minutes after 15 reads within 3
    /// minutes, not when the old 15 are over (owner, 2026-12-18: "it does not seem to update at the interval").
    @Test func aNewIntervalPlansTheNextReadingAgain() throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = scene(f, clock: clock, names: ["work", "home"])
        s.stop()
        s.setActiveForTesting(AccountID("work"))
        var state = s.state
        for i in state.accounts.indices {
            state.accounts[i].fetch.lastAttemptAt = start.addingTimeInterval(-20)
            state.accounts[i].fetch.nextAt = start.addingTimeInterval(880)
        }
        // A saved account waiting out a 429 keeps its wait.
        state.accounts[1].fetch.lastError = .rateLimited
        state.accounts[1].fetch.rateLimitStreak = 1
        state.accounts[1].fetch.nextAt = start.addingTimeInterval(1500)
        state.settings.readEvery = 900
        s.setStateForTesting(state)
        s.setReadEvery(180)
        let work = try #require(s.state.account(AccountID("work"))?.fetch.nextAt)
        #expect(work >= start.addingTimeInterval(160) && work <= start.addingTimeInterval(178))
        #expect(s.state.account(AccountID("home"))?.fetch.nextAt == start.addingTimeInterval(1500))
        // A longer one waits longer.
        s.setReadEvery(600)
        let later = try #require(s.state.account(AccountID("work"))?.fetch.nextAt)
        #expect(later >= start.addingTimeInterval(520) && later <= start.addingTimeInterval(640))
    }

    @Test func everyAccountFullIsSaidOnce() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = scene(f, clock: clock, names: ["work", "home"])
        var state = s.state
        state.settings.autoSwitch = true
        s.setStateForTesting(state)
        s.stop()
        for id in ["work", "home"] {
            s.setUsageForTesting(AccountID(id), UsageReading(fiveHour: UsageWindow(percent: 100, resetsAt: start.addingTimeInterval(3600)), weekly: nil, fetchedAt: start))
        }
        s.setActiveForTesting(AccountID("work"))
        var events: [AccountService.Event] = []
        s.onEvent = { events.append($0) }
        // The live login cannot be read in this scene: the pass keeps the active account set by hand.
        try f.signIn("work", login: Fixture.login("work", from: start))
        s.setUsageForTesting(AccountID("work"), UsageReading(fiveHour: UsageWindow(percent: 100, resetsAt: start.addingTimeInterval(3600)), weekly: nil, fetchedAt: start))
        f.transport.answer { _ in .init(status: 500, json: "{}") }
        await s.tick()
        await s.tick()
        #expect(events.filter { if case .allExhausted = $0 { true } else { false } } == [.allExhausted(until: start.addingTimeInterval(3600))])
        #expect(s.lastDecision == .stay(.allExhausted(until: start.addingTimeInterval(3600))))
    }
}
