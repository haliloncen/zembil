import Foundation
import Testing
@testable import AccountKit

/// Accounts without a 5-hour limit, without a weekly one, or without either (fix/v2-accounts-menubar, the owner 2026-12-18:
/// "some accounts have no 5-hour limit and some may have no weekly limit"). An absent window is no limit: never 0 %, never
/// at its limit, never what holds an account back; "most room" compares the windows that exist; an account without any
/// limit has all the room there is.
@Suite("Accounts: missing windows")
struct MissingWindowTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Which windows an account has.
    enum Has: String, CaseIterable, CustomStringConvertible {
        case five, week, both, neither
        var description: String { rawValue }
        var hasFive: Bool { self == .five || self == .both }
        var hasWeek: Bool { self == .week || self == .both }
    }

    func reading(_ has: Has, five: Double = 30, week: Double = 30, age: TimeInterval = 60, fiveReset: TimeInterval = 3600,
                 weekReset: TimeInterval = 3 * 86400) -> UsageReading {
        UsageReading(fiveHour: has.hasFive ? UsageWindow(percent: five, resetsAt: now.addingTimeInterval(fiveReset)) : nil,
                     weekly: has.hasWeek ? UsageWindow(percent: week, resetsAt: now.addingTimeInterval(weekReset)) : nil,
                     fetchedAt: now.addingTimeInterval(-age))
    }

    func account(_ name: String, _ usage: UsageReading?, rotation: Bool = true) -> Account {
        var a = Account(id: AccountID(name), name: name, identity: Fixture.identity(name))
        a.inRotation = rotation
        a.usage = usage
        return a
    }

    func input(_ accounts: [Account], active: String = "work", last: SwitchRecord? = nil,
               rules: (inout AutoSwitchRules) -> Void = { _ in }) -> AutoSwitchPolicy.Input {
        var s = AccountSettings()
        s.enabled = true
        s.autoSwitch = true
        rules(&s.rules)
        return .init(accounts: accounts, activeID: AccountID(active), settings: s, lastSwitch: last, swapToolRunning: false, now: now)
    }

    // MARK: reading the endpoint

    /// A missing key, a null object and a null utilization are all "no such limit"; 0 % is a window at 0 %.
    @Test func absentNullAndNullUtilizationAreNoLimit() throws {
        func parse(_ json: String) throws -> UsageReading { try AnthropicAPI.parseUsage(Data(json.utf8), at: now) }
        let missing = try parse(#"{"seven_day": {"utilization": 12, "resets_at": "2027-01-20T08:00:00Z"}}"#)
        #expect(missing.fiveHour == nil && missing.weekly?.percent == 12 && missing.kinds == [.weekly])
        let null = try parse(#"{"five_hour": null, "seven_day": {"utilization": 3}}"#)
        #expect(null.fiveHour == nil && null.kinds == [.weekly])
        let nullFigure = try parse(#"{"five_hour": {"utilization": null, "resets_at": "2027-01-15T12:00:00Z"}, "seven_day": {"utilization": 0, "resets_at": null}}"#)
        #expect(nullFigure.fiveHour == nil, "a null utilization is no limit, not 0 %")
        #expect(nullFigure.weekly?.percent == 0, "0 % is a window at 0 %")
        let neither = try parse(#"{"five_hour": null, "seven_day": {"utilization": null}, "extra_usage": {"is_enabled": false}}"#)
        #expect(neither.hasNoLimit && neither.kinds.isEmpty)
        #expect(try parse("{}").hasNoLimit)
    }

    /// A state file from an older build kept a null figure as a window without a percent: it reads as no limit, and a
    /// reading never holds such a window, however it is made.
    @Test func olderStateFilesAndMadeReadingsAgree() throws {
        let old = #"{"fiveHour": {}, "weekly": {"percent": 41, "resetsAt": 1800086400}, "fetchedAt": 1799999940}"#
        let decoded = try JSONDecoder().decode(UsageReading.self, from: Data(old.utf8))
        #expect(decoded.fiveHour == nil && decoded.weekly?.percent == 41)
        var made = UsageReading(fiveHour: UsageWindow(percent: nil, resetsAt: now), weekly: UsageWindow(percent: 5), fetchedAt: now)
        #expect(made.fiveHour == nil && made.kinds == [.weekly])
        made.weekly = UsageWindow(percent: nil)
        #expect(made.hasNoLimit)
        let roundTrip = try JSONDecoder().decode(UsageReading.self, from: JSONEncoder().encode(reading(.both)))
        #expect(roundTrip == reading(.both))
    }

    // MARK: what a reading says

    @Test(arguments: Has.allCases) func anAbsentWindowIsNeverAtItsLimit(has: Has) {
        let lines = Lines(fiveHour: 90, weekly: 95)
        let full = reading(has, five: 100, week: 100)
        #expect(full.isExhausted(at: now) == (has != .neither))
        let calm = reading(has, five: 30, week: 20)
        #expect(!calm.isExhausted(at: now))
        switch has {
        case .five: #expect(calm.roomLeft(at: now, lines: lines) == 60 && calm.binding(at: now, lines: lines) == .fiveHour)
        case .week: #expect(calm.roomLeft(at: now, lines: lines) == 75 && calm.binding(at: now, lines: lines) == .weekly)
        case .both: #expect(calm.roomLeft(at: now, lines: lines) == 60 && calm.binding(at: now, lines: lines) == .fiveHour)
        case .neither: #expect(calm.roomLeft(at: now, lines: lines) == .infinity && calm.binding(at: now, lines: lines) == nil)
        }
    }

    // MARK: the active account

    /// The active account is left only when a window it has reaches its line; the trigger names that window. Without any
    /// limit it stays, and the forecast says so instead of naming a line it does not have.
    @Test(arguments: Has.allCases) func theActiveAccountIsJudgedByTheWindowsItHas(has: Has) {
        let spare = account("spare", reading(.both, five: 5, week: 5))
        let atFive = account("work", reading(has, five: 92, week: 20))
        let atWeek = account("work", reading(has, five: 20, week: 96))
        let d1 = AutoSwitchPolicy.decide(input([atFive, spare]))
        let d2 = AutoSwitchPolicy.decide(input([atWeek, spare]))
        switch has {
        case .five:
            #expect(d1 == .switchTo(AccountID("spare"), .fiveHour))
            #expect(d2 == .stay(.underLine), "a weekly figure it does not have cannot hold it back")
        case .week:
            #expect(d1 == .stay(.underLine), "a 5-hour figure it does not have cannot hold it back")
            #expect(d2 == .switchTo(AccountID("spare"), .weekly))
        case .both:
            #expect(d1 == .switchTo(AccountID("spare"), .fiveHour))
            #expect(d2 == .switchTo(AccountID("spare"), .weekly))
        case .neither:
            #expect(d1 == .stay(.underLine) && d2 == .stay(.underLine))
            #expect(AutoSwitchPolicy.forecast(input([atFive, spare])) == .noLimit)
            #expect(AutoSwitchPolicy.forecast(input([atFive])) == .noLimit, "no other account: still nothing to switch away from")
        }
        // The forecast names the window it has.
        if has == .week {
            #expect(AutoSwitchPolicy.forecast(input([account("work", reading(.week, week: 40)), spare])) == .wouldMove(to: AccountID("spare"), window: .weekly, line: 95))
        }
        if has == .five {
            #expect(AutoSwitchPolicy.forecast(input([account("work", reading(.five, five: 40)), spare])) == .wouldMove(to: AccountID("spare"), window: .fiveHour, line: 90))
        }
    }

    /// At its limit with only weekly or only 5-hour accounts elsewhere: every candidate is measured on the windows it has.
    @Test(arguments: Has.allCases, Has.allCases) func candidatesAreMeasuredOnTheWindowsTheyHave(active: Has, candidate: Has) {
        // The active account is over a line in whatever it has (or, without any limit, never).
        let work = account("work", reading(active, five: 95, week: 97))
        let other = account("other", reading(candidate, five: 40, week: 50))
        let d = AutoSwitchPolicy.decide(input([work, other]))
        if active == .neither {
            #expect(d == .stay(.underLine))
        } else {
            // Room of the candidate: 5 h 90 - 40 = 50, week 95 - 50 = 45, both 45, neither unlimited; always more than the
            // active's (negative) room plus the gain.
            #expect(d == .switchTo(AccountID("other"), active == .week ? .weekly : .fiveHour), "\(active) → \(candidate)")
        }
        // A candidate at its limit in a window it has is no candidate; a window it lacks never makes it one.
        let full = account("other", reading(candidate, five: 100, week: 100))
        let d2 = AutoSwitchPolicy.decide(input([work, full]))
        if active != .neither {
            let expected: AutoSwitchPolicy.Decision = candidate == .neither ? .switchTo(AccountID("other"), active == .week ? .weekly : .fiveHour) : .stay(.noCandidate)
            #expect(d2 == expected, "\(active) → full \(candidate)")
        }
    }

    /// Most room compares the windows that exist: an account without any limit has the most; among the others the nearest
    /// line of what each has decides; ties go to the higher one.
    @Test func mostRoomComparesTheWindowsThatExist() {
        let work = account("work", reading(.both, five: 95, week: 20))
        let weekOnly = account("week", reading(.week, week: 10))        // 85
        let fiveOnly = account("five", reading(.five, five: 10))        // 80
        let both = account("both", reading(.both, five: 0, week: 60))   // 35
        let free = account("free", reading(.neither))                   // unlimited
        func pick(_ list: [Account]) -> AutoSwitchPolicy.Decision { AutoSwitchPolicy.decide(input(list) { $0.strategy = .mostRoom }) }
        #expect(pick([work, both, fiveOnly, weekOnly]) == .switchTo(AccountID("week"), .fiveHour))
        #expect(pick([work, both, fiveOnly, weekOnly, free]) == .switchTo(AccountID("free"), .fiveHour))
        let free2 = account("free2", reading(.neither))
        #expect(pick([work, free2, free]) == .switchTo(AccountID("free2"), .fiveHour), "a tie goes to the higher one")
        // By priority the order decides, whatever windows they have.
        #expect(AutoSwitchPolicy.decide(input([work, both, free, weekOnly])) == .switchTo(AccountID("both"), .fiveHour))
    }

    /// Back to priority after an automatic switch: a higher account that has room again in the windows it has, or no limit
    /// at all, takes the work back; one still over a line it has does not.
    @Test(arguments: Has.allCases) func backToPriorityWorksWhateverTheWindows(has: Has) {
        let last = SwitchRecord(from: AccountID("work"), to: AccountID("spare"), at: now.addingTimeInterval(-1800), trigger: .fiveHour)
        let spare = account("spare", reading(.both, five: 50, week: 50))
        let back = account("work", reading(has, five: 10, week: 10, age: 60))
        #expect(AutoSwitchPolicy.decide(input([back, spare], active: "spare", last: last)) == .switchTo(AccountID("work"), .priority), "\(has)")
        if has != .neither {
            let stillFull = account("work", reading(has, five: 95, week: 97, age: 60))
            #expect(AutoSwitchPolicy.decide(input([stillFull, spare], active: "spare", last: last)) == .stay(.underLine), "\(has)")
        }
    }

    /// A reading too old counts only when every window it has has reset since; a reading without any window says nothing
    /// that resets, so an old one does not count.
    @Test func anOldReadingCountsOnlyWhenWhatItHasHasReset() {
        let work = account("work", reading(.both, five: 95, week: 20))
        let reset = account("five", reading(.five, five: 99, age: 3600, fiveReset: -60))
        #expect(AutoSwitchPolicy.decide(input([work, reset])) == .switchTo(AccountID("five"), .fiveHour))
        let weekNotReset = account("week", reading(.week, week: 99, age: 3600))
        #expect(AutoSwitchPolicy.decide(input([work, weekNotReset])) == .stay(.noCandidate))
        let oldFree = account("free", reading(.neither, age: 3600))
        #expect(AutoSwitchPolicy.decide(input([work, oldFree])) == .stay(.noCandidate))
        let freshFree = account("free", reading(.neither, age: 60))
        #expect(AutoSwitchPolicy.decide(input([work, freshFree])) == .switchTo(AccountID("free"), .fiveHour))
    }

    /// Every account at a limit it has, and one without any limit: auto-switch moves there rather than saying every account
    /// is full.
    @Test func anAccountWithoutLimitsIsNeverFull() {
        let work = account("work", reading(.both, five: 100, week: 40))
        let weekFull = account("week", reading(.week, week: 100))
        #expect({ if case .stay(.allExhausted) = AutoSwitchPolicy.decide(input([work, weekFull])) { true } else { false } }())
        let free = account("free", reading(.neither))
        #expect(AutoSwitchPolicy.decide(input([work, weekFull, free])) == .switchTo(AccountID("free"), .exhausted))
    }
}
