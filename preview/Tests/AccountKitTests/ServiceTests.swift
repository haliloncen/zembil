import Foundation
import Testing
@testable import AccountKit

@MainActor
@Suite("Accounts: the service")
struct ServiceTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Usage answers by token: "at-work…" gets `work`, "at-home…" gets `home`.
    func answer(_ f: Fixture, work: Double, home: Double, tokenAnswer: FakeTransport.Reply? = nil) {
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
            case "/v1/oauth/token":
                return tokenAnswer ?? .init(json: #"{"access_token": "at-home-2", "refresh_token": "rt-home-2", "expires_in": 28800}"#)
            default: return nil
            }
        }
    }

    func service(_ f: Fixture, clock: TestClock, swapTool: Bool = false) -> AccountService {
        let s = AccountService(environment: f.environment(swapTool: swapTool, clock: clock.closure))
        s.setEnabled(true)
        s.stop() // the tests drive it with tick()
        return s
    }

    /// Two saved accounts, Claude Code signed in as work.
    func twoAccounts(_ s: AccountService, _ f: Fixture, clock: TestClock) async throws -> (work: AccountID, home: AccountID) {
        try f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: clock.now))
        let home = try #require(await s.addCurrentLogin())
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        let work = try #require(await s.addCurrentLogin())
        return (work, home)
    }

    @Test func addsTheCurrentLoginOnceAndNamesIt() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 10, home: 10)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        #expect(s.accounts.map(\.name) == ["home", "work"])
        #expect(s.activeID == ids.work)
        // The plan came from the profile endpoint.
        #expect(s.activeAccount?.plan?.kind == .max20x)
        // Adding the same login again refreshes it.
        #expect(await s.addCurrentLogin() == ids.work)
        #expect(s.accounts.count == 2)
        #expect(s.notice == .refreshed(ids.work))
        // Nothing secret on disk.
        let text = try String(contentsOf: f.root.appendingPathComponent("state/accounts.json"), encoding: .utf8)
        #expect(!text.contains("at-work") && !text.contains("rt-"))
    }

    @Test func readsUsageAndRenewsASavedAccountsTokenOnce() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 42, home: 7)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        await s.tick()
        #expect(s.state.account(ids.work)?.usage?.fiveHour?.percent == 42)
        #expect(s.state.account(ids.home)?.usage?.fiveHour?.percent == 7)
        #expect(!f.transport.sent.contains { $0.path == "/v1/oauth/token" })

        // Nine hours later home's stored token has expired: it is renewed, and the successor is in the vault.
        clock.advance(9 * 3600)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        await s.tick()
        #expect(f.transport.sent.filter { $0.path == "/v1/oauth/token" }.count == 1)
        let stored = try #require(try f.vault.read(ids.home))
        #expect(stored.login.refreshToken == "rt-home-2")
        #expect(stored.login.accessToken == "at-home-2")
    }

    @Test func aRefusedRefreshTokenMeansSignInAgain() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 10, home: 10, tokenAnswer: .init(status: 400, json: #"{"error": "invalid_grant"}"#))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        clock.advance(9 * 3600)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        await s.tick()
        #expect(s.state.account(ids.home)?.needsSignIn == true)
        #expect(s.notice == .needsSignIn(ids.home))
        // Not asked again until it is signed in.
        let before = f.transport.sent.count
        clock.advance(3600)
        await s.tick()
        #expect(!f.transport.sent.dropFirst(before).contains { $0.path == "/v1/oauth/token" })
    }

    @Test func aManualSwitch() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 30, home: 10)
        let s = service(f, clock: clock)
        var events: [AccountService.Event] = []
        s.onEvent = { events.append($0) }
        let ids = try await twoAccounts(s, f, clock: clock)
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.home)
        // Its token was renewed first: the proof that the login works.
        #expect(f.liveLogin()?.accessToken == "at-home-2")
        #expect(s.state.lastSwitch?.trigger == .manual && s.state.lastSwitch?.from == ids.work)
        #expect(events.contains(.switched(from: ids.work, to: ids.home, trigger: .manual)))
        #expect(s.activity == .idle)
    }

    /// A switch by hand happens at once, a Claude turn running in a Zembil tab or elsewhere (owner, 2026-12-19).
    @Test func aManualSwitchDoesNotWaitForTheTurn() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 30, home: 10)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        try f.claudeTurnRuns()
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.home && s.activity == .idle)
        #expect(f.liveLogin()?.accessToken == "at-home-2")
    }

    @Test func autoSwitchLeavesAnAccountAtItsLine() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 93, home: 10)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        s.setAutoSwitch(true)
        // A running turn does not hold it back (owner, 2026-12-19).
        try f.claudeTurnRuns()
        await s.tick()
        #expect(s.activeID == ids.home && s.activity == .idle)
        #expect(s.state.lastSwitch?.trigger == .fiveHour)
    }

    @Test func claudeSwapRunningMeansNoSwitching() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 99, home: 0)
        let s = service(f, clock: clock, swapTool: true)
        let ids = try await twoAccounts(s, f, clock: clock)
        s.setAutoSwitch(true)
        await s.tick()
        #expect(s.swapToolRunning)
        #expect(!s.canSwitch)
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.work)
        #expect(f.liveLogin()?.accessToken == "at-work")
        // Only the active account is read while claude-swap runs.
        #expect(s.state.account(ids.home)?.usage == nil)
    }

    @Test func offByDefault() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = AccountService(environment: f.environment(clock: clock.closure))
        #expect(!s.settings.enabled && !s.settings.autoSwitch)
        #expect(!s.canSwitch)
        #expect(await s.tick() == 300)
        #expect(f.transport.sent.isEmpty)
    }

    @Test func aRateLimitIsRespected() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        f.transport.answer { _ in .init(status: 429, json: "{}", headers: ["Retry-After": "900"]) }
        let s = service(f, clock: clock)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        let id = try #require(await s.addCurrentLogin())
        await s.tick()
        let account = try #require(s.state.account(id))
        #expect(account.fetch.lastError == .rateLimited)
        #expect((account.fetch.nextAt ?? .distantPast) >= clock.now.addingTimeInterval(900))
        let asked = f.transport.sent.filter { $0.path == "/api/oauth/usage" }.count
        clock.advance(600)
        await s.tick()
        #expect(f.transport.sent.filter { $0.path == "/api/oauth/usage" }.count == asked)
    }

    @Test func anUnsavedLoginIsNoticed() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 10, home: 10)
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        try f.signIn("stranger", login: Fixture.login("stranger", from: clock.now))
        await s.tick()
        #expect(s.activeID == nil)
        #expect(s.unsavedLogin?.email == "stranger@example.com")
    }

    @Test func renameRotationRemove() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 10, home: 10)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        s.rename(ids.work, to: "  Work\n ")
        #expect(s.state.account(ids.work)?.name == "Work")
        s.setInRotation(ids.home, false)
        #expect(s.state.account(ids.home)?.inRotation == false)
        await s.remove(ids.home)
        #expect(s.accounts.map(\.id) == [ids.work])
        #expect(try f.vault.read(ids.home) == nil)
        // State survives a restart.
        let again = AccountService(environment: f.environment(clock: clock.closure))
        #expect(again.accounts.map(\.name) == ["Work"])
        #expect(again.settings.enabled)
    }

    @Test func signInAnotherAccountThroughAScratchProfile() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: 10, home: 10)
        let s = service(f, clock: clock)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        _ = await s.addCurrentLogin()
        let launch = try #require(s.beginSignIn())
        #expect(launch.command == ["claude", "auth", "login"])
        #expect(s.activity == .signingIn)
        let dir = launch.directory
        try f.claudeKeychain.write(Fixture.login("home", from: clock.now).data, service: ClaudeHome.keychainService(forConfigDirectory: dir.path), account: "tester")
        try Fixture.config(oauthAccount: Fixture.oauthAccount("home")).write(to: dir.appendingPathComponent(".claude.json"))
        let id = try #require(await s.finishSignIn())
        #expect(s.state.account(id)?.identity.email == "home@example.com")
        #expect(try f.vault.read(id)?.login.accessToken == "at-home")
        #expect(s.activity == .idle)
        // The live login stayed as it was.
        #expect(f.liveLogin()?.accessToken == "at-work")
        #expect(!FileManager.default.fileExists(atPath: dir.path))
    }
}
