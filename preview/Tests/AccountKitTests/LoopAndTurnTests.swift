import Foundation
import Testing
@testable import AccountKit

/// The background loop when the feature is turned off and on quickly, and switches while Claude works.
@MainActor
@Suite("Accounts: loop and turns", .serialized)
struct LoopAndTurnTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func answer(_ f: Fixture, work: Double = 30, home: Double = 10) {
        f.transport.answer { request in
            let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
            switch request.url?.path {
            case "/api/oauth/usage":
                if auth.hasPrefix("Bearer at-work") { return .init(json: Fixture.usageJSON(five: work, week: 20)) }
                if auth.hasPrefix("Bearer at-home") { return .init(json: Fixture.usageJSON(five: home, week: 5)) }
                return .init(status: 401, json: "{}")
            case "/api/oauth/profile":
                let who = auth.hasPrefix("Bearer at-work") ? "work" : "home"
                return .init(json: #"{"account": {"uuid": "uuid-\#(who)"}, "organization": {"uuid": "org-\#(who)", "rate_limit_tier": "default_claude_max_20x"}}"#)
            default: return nil
            }
        }
    }

    /// Two saved accounts, Claude Code signed in as work; the loop is not running.
    func scene(_ f: Fixture, clock: TestClock) async throws -> (AccountService, work: AccountID, home: AccountID) {
        let s = AccountService(environment: f.environment(clock: clock.closure))
        s.setEnabled(true)
        s.stop()
        try f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: clock.now))
        let home = try #require(await s.addCurrentLogin())
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        let work = try #require(await s.addCurrentLogin())
        return (s, work, home)
    }

    func until(_ seconds: Double = 5, _ condition: () -> Bool) async throws {
        let end = Date().addingTimeInterval(seconds)
        while !condition(), Date() < end { try await Task.sleep(for: .milliseconds(20)) }
    }

    func usageRequests(_ f: Fixture) -> Int { f.transport.sent.filter { $0.path == "/api/oauth/usage" }.count }

    /// Off and on again while a request is on its way: the stopped loop's cancelled request is not an error, the
    /// stopped loop does not take the new loop's sleep, and the new loop still answers a poke.
    @Test func offAndOnWhileAskingLeavesOneLoopAndNoFalseError() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f)
        let (s, work, home) = try await scene(f, clock: clock)
        f.transport.setDelay(.milliseconds(300))
        let before = usageRequests(f)
        s.start()
        try await until { usageRequests(f) > before }
        #expect(usageRequests(f) > before)
        s.setEnabled(false)
        s.setEnabled(true)
        try await until { s.sleepingLoopsForTesting == 1 && s.state.account(home)?.usage != nil }
        #expect(s.sleepingLoopsForTesting == 1)
        for id in [work, home] {
            #expect(s.state.account(id)?.fetch.lastError == nil)
            #expect(s.state.account(id)?.fetch.failures == 0)
        }
        #expect(s.state.account(work)?.usage?.fiveHour?.percent == 30)
        // The loop that runs now is the one a poke reaches.
        clock.advance(400)
        let asked = usageRequests(f)
        s.poke()
        try await until { usageRequests(f) > asked }
        #expect(usageRequests(f) > asked)
        s.stop()
        #expect(s.sleepingLoopsForTesting == 0)
    }

    /// A running Claude turn holds no switch, automatic or by hand (owner, 2026-12-19: the account at 98 % waited for the
    /// turn, the turn ran into 100 % and stopped, and nothing switched; claude-swap switched mid-turn without a cut).
    /// Zembil does not look at turns at all: Claude Code's session file says busy, and the switches go through.
    @Test func aRunningTurnHoldsNoSwitch() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 98, home: 10)
        let (s, work, home) = try await scene(f, clock: clock)
        try f.claudeTurnRuns()
        s.setAutoSwitch(true)
        await s.tick()
        #expect(s.activeID == home && s.activity == .idle)
        #expect(f.liveLogin()?.accessToken == "at-home")
        #expect(s.state.lastSwitch?.trigger == .fiveHour)
        // By hand, back to work, while the turns still run.
        s.setAutoSwitch(false)
        await s.requestSwitch(to: work)
        #expect(s.activeID == work && s.activity == .idle)
        #expect(f.liveLogin()?.accessToken == "at-work")
        #expect(s.state.lastSwitch?.trigger == .manual)
    }
}
