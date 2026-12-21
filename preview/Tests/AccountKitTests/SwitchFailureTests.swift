import Foundation
import Testing
@testable import AccountKit

/// Whom each failure is about, and the policy without the accounts that wait.
@MainActor
@Suite("Accounts: what a failed switch means")
struct SwitchFailureTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Every case, its scope and whether it is worth a second try after 2 s.
    static let cases: [(AccountEngine.Failure, SwitchFailureScope, Bool)] = [
        (.needsSignIn, .account, false), (.noLogin, .account, false), (.unsupportedStorage, .account, false),
        (.api(.invalidGrant), .account, false),
        (.api(.network), .passing, true), (.api(.server(500)), .passing, true), (.api(.unauthorized), .passing, true),
        (.api(.badResponse), .passing, true), (.api(.http(400)), .passing, true),
        (.api(.rateLimited(retryAfter: nil)), .passing, true), (.api(.rateLimited(retryAfter: 1)), .passing, true),
        (.api(.rateLimited(retryAfter: 60)), .passing, false),
        (.keychain(.failed(-1)), .passing, true),
        (.api(.invalidClient), .mac, false),
        (.live(.file(1)), .mac, false), (.liveExpired, .mac, false), (.liveRefused("x"), .mac, false), (.notSignedIn, .mac, false), (.apiKeyLogin, .mac, false),
        (.switchFailed(.targetMissing), .account, false), (.switchFailed(.targetHasNoLogin), .account, false),
        (.switchFailed(.busy(".claude.lock")), .mac, true),
        (.switchFailed(.liveUnreadable(.file(1))), .mac, false), (.switchFailed(.liveEmpty), .mac, false),
        (.switchFailed(.liveChanged), .mac, false),
        (.switchFailed(.configUnreadable(.file(1))), .mac, false), (.switchFailed(.vault(.denied)), .mac, false),
        (.switchFailed(.rolledBack(nil)), .mac, false), (.switchFailed(.rollbackFailed), .mac, false), (.switchFailed(.unsupportedStorage), .mac, false),
    ]

    @Test func everyFailureIsSorted() {
        for (failure, scope, again) in Self.cases {
            #expect(failure.scope == scope && failure.deservesSecondTry(after: 2) == again, "\(failure)")
        }
        #expect(AccountEngine.Failure.api(.rateLimited(retryAfter: 60)).retryAfter == 60 && AccountEngine.Failure.noLogin.retryAfter == nil)
    }

    // MARK: the policy

    func account(_ name: String, five: Double?, age: TimeInterval = 60, reset: TimeInterval = 3600) -> Account {
        var a = Account(id: AccountID(name), name: name, identity: Fixture.identity(name))
        a.usage = UsageReading(fiveHour: five.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(reset)) },
                               weekly: UsageWindow(percent: 10, resetsAt: now.addingTimeInterval(86400 * 3)), fetchedAt: now.addingTimeInterval(-age))
        return a
    }

    func input(_ accounts: [Account], aside: [String] = [], refused: Bool = false, last: SwitchRecord? = nil) -> AutoSwitchPolicy.Input {
        var s = AccountSettings()
        s.enabled = true
        s.autoSwitch = true
        return .init(accounts: accounts, activeID: AccountID("work"), settings: s, lastSwitch: last, swapToolRunning: false,
                     setAside: Set(aside.map { AccountID($0) }), activeLoginRefused: refused, now: now)
    }

    @Test func anAccountSetAsideIsLeftOut() {
        let all = [account("home", five: 0), account("work", five: 95), account("side", five: 0)]
        #expect(AutoSwitchPolicy.decide(input(all)) == .switchTo(AccountID("home"), .fiveHour))
        #expect(AutoSwitchPolicy.decide(input(all, aside: ["home"])) == .switchTo(AccountID("side"), .fiveHour))
        #expect(AutoSwitchPolicy.decide(input(all, aside: ["home", "side"])) == .stay(.noCandidate))
        // Nothing moves before the first wait is over, and the forecast does not say that it does.
        #expect(AutoSwitchPolicy.forecast(input(all, aside: ["home"])) == .moving(to: AccountID("side"), trigger: .fiveHour))
        #expect(AutoSwitchPolicy.forecast(input(all, aside: ["home", "side"])) == .noneUsable)
        #expect(AutoSwitchPolicy.forecast(input(all, aside: ["home", "side"], refused: true)) == .noneUsable)
        // Somebody waits, but nobody would have room anyway.
        #expect(AutoSwitchPolicy.forecast(input([account("work", five: 95), account("home", five: 95)], aside: ["home"])) == .noCandidate)
        // Far from its line: they are back long before it matters.
        let far = [account("work", five: 20), account("home", five: 0)]
        #expect(AutoSwitchPolicy.forecast(input(far, aside: ["home"])) == .wouldMove(to: AccountID("home"), window: .fiveHour, line: 90))
        // Nor is it gone back to.
        let calm = [account("home", five: 0), account("work", five: 20), account("side", five: 0)]
        let last = SwitchRecord(from: AccountID("home"), to: AccountID("work"), at: now.addingTimeInterval(-4000), trigger: .fiveHour)
        #expect(AutoSwitchPolicy.decide(input(calm, last: last)) == .switchTo(AccountID("home"), .priority))
        #expect(AutoSwitchPolicy.decide(input(calm, aside: ["home"], last: last)) == .stay(.underLine))
    }

    @Test func aRefusedActiveLoginIsLeftWhateverItsUsage() {
        // Under its lines, inside the pause, no gain and no reading of its own: none of it holds it.
        let last = SwitchRecord(from: AccountID("side"), to: AccountID("work"), at: now.addingTimeInterval(-10), trigger: .fiveHour)
        let gain = [account("work", five: 60), account("home", five: 80)]
        #expect(AutoSwitchPolicy.decide(input(gain, last: last)) == .stay(.underLine))
        #expect(AutoSwitchPolicy.decide(input(gain, refused: true, last: last)) == .switchTo(AccountID("home"), .loginRefused))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 60, age: 9000), account("home", five: 0)], refused: true)) == .switchTo(AccountID("home"), .loginRefused))
        // Not to one at its own line, nor to nobody.
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 60), account("home", five: 95)], refused: true)) == .stay(.noCandidate))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 60)], refused: true)) != .stay(.underLine))
    }

    @Test func aFreshReadingGoesBeforeAnOlderOne() {
        let work = account("work", five: 60)
        let old = [work, account("home", five: 5, age: 4000, reset: 9000), account("side", five: 30)]
        #expect(AutoSwitchPolicy.decide(input(old, refused: true)) == .switchTo(AccountID("side"), .loginRefused))
        // Nobody fresh: the list's order, and never one that had no room when it was read.
        let older = [work, account("full", five: 99, age: 4000, reset: 9000), account("home", five: 50, age: 4000, reset: 9000), account("side", five: 5, age: 4000, reset: 9000)]
        #expect(AutoSwitchPolicy.decide(input(older, refused: true)) == .switchTo(AccountID("home"), .loginRefused))
        #expect(AutoSwitchPolicy.decide(input(older, aside: ["home"], refused: true)) == .switchTo(AccountID("side"), .loginRefused))
        // Only a refused login makes an older reading count.
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 95)] + older.dropFirst())) == .stay(.noCandidate))
    }

    // MARK: older builds

    /// What a build before `priority` and `loginRefused` reads: four triggers in the state, no `kind`.
    private struct OldRecord: Codable {
        enum Trigger: String, Codable { case manual, fiveHour, weekly, exhausted }
        var from: AccountID?, to: AccountID, at: Date, trigger: Trigger
    }
    /// 1.0.0: five triggers, and the real one in `kind`.
    private struct ReleasedRecord: Codable {
        enum Trigger: String, Codable { case manual, fiveHour, weekly, exhausted, priority }
        var trigger: Trigger
        var kind: String?
    }

    @Test func anOlderBuildReadsTheStateWrittenWithTheNewTrigger() throws {
        let record = SwitchRecord(from: AccountID("work"), to: AccountID("home"), at: now, trigger: .loginRefused)
        let data = try JSONEncoder().encode(record)
        #expect(try JSONDecoder().decode(SwitchRecord.self, from: data) == record)
        #expect(try JSONDecoder().decode(OldRecord.self, from: data).trigger == .fiveHour)
        let released = try JSONDecoder().decode(ReleasedRecord.self, from: data)
        #expect(released.trigger == .fiveHour && released.kind == "loginRefused")
        // And this build a kind of a later one.
        let later = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "loginRefused", with: "sunrise")
        #expect(try JSONDecoder().decode(SwitchRecord.self, from: Data(later.utf8)).trigger == .fiveHour)
    }

    /// The history keeps the trigger's own name: a build that does not know it shows the switch without a reason and writes
    /// it back as it was (`HistoryTests`, "sunrise").
    @Test func theHistoryKeepsTheNewTriggersName() throws {
        let entry = AccountHistoryEntry(at: now, event: .switched(from: .account(AccountRef(id: AccountID("work"), label: "Work")), to: AccountRef(id: AccountID("home"), label: "Home"),
                                                                  trigger: .loginRefused, fromUsage: nil, toUsage: nil))
        let data = try JSONEncoder().encode(entry)
        #expect(String(decoding: data, as: UTF8.self).contains(#""trigger":"loginRefused""#))
        #expect(try JSONDecoder().decode(AccountHistoryEntry.self, from: data) == entry)
    }
}
