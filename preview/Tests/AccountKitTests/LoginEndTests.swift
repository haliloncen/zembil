import Foundation
import Testing
@testable import AccountKit

/// A login has an end: about 30 days after its sign-in nobody can renew it any more (the owner, 2026-12-24: it ended several
/// times and Zembil stayed on that account). The active one is left for an account whose login still lasts, however it ended,
/// and an ended one is never moved to nor asked with.
@MainActor
@Suite("Accounts: a login that ends")
struct LoginEndTests {
    static let day: TimeInterval = 86400

    /// Home and side last three more weeks.
    func night(auto: Bool = true, _ names: [String] = ["work", "home", "side"]) throws -> Night {
        let n = try Night(names, auto: auto, expiresIn: 8 * 3600)
        for name in names { try n.loginEnds(name, in: 21 * Self.day) }
        return n
    }

    // MARK: the active login ends

    /// Claude Code wrote the login back empty after its end. Whoever is moved to gets the Mac's own MCP sign-ins, and
    /// nothing of the empty login is kept over the saved copy.
    @Test func aLoginWrittenBackEmptyIsLeft() async throws {
        let n = try night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeEmpties("work", endedAgo: 3600)
        n.clock.advance(60)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
        #expect(n.live?.accessToken?.hasPrefix("at-home") == true)
        #expect((n.live?.object?["mcpOAuth"] as? [String: String])?["srv"] == "live")
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work")
        #expect(n.service.state.rescued.isEmpty)
    }

    /// Empty without a date that is over: perhaps read while it was being written. Left at the second look, two minutes later.
    @Test func anEmptyLoginWithoutADateIsLeftAtTheSecondLook() async throws {
        let n = try night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeEmpties("work", endedAgo: nil)
        n.clock.advance(60)
        let wait = await n.service.tick()
        #expect(n.active == "work" && n.switches.isEmpty && wait <= PollSchedule.secondLook)
        n.clock.advance(wait)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
    }

    /// The login came back whole a moment later: nothing was wrong with it.
    @Test func aHalfWrittenLoginCausesNoSwitch() async throws {
        let n = try night()
        defer { n.remove() }
        await n.service.tick()
        let whole = try #require(n.live)
        try n.claudeEmpties("work", endedAgo: nil)
        n.clock.advance(200)
        await n.service.tick()
        try n.f.signIn("work", login: whole)
        n.clock.advance(60)
        await n.service.tick()
        await n.run(for: 1800)
        #expect(n.active == "work" && n.switches.isEmpty && n.account("work").fetch.lastError == nil)
        #expect(!n.account("work").needsSignIn)
    }

    /// Claude Code rests: its access token ran out hours ago and nobody says that the login behind it ended too.
    @Test func aLoginThatEndedWhileClaudeCodeRestsIsLeft() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 3600, expiresIn: 1800)
        await n.service.tick()
        n.clock.advance(2 * 3600)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
    }

    /// Its last ten minutes: a running turn would be cut, so it is left before. Until then it is used.
    @Test func aLoginAboutToEndIsLeftBefore() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 1200)
        await n.service.tick()
        #expect(n.active == "work" && n.switches.isEmpty)
        n.clock.advance(700)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
    }

    /// Zembil starts with a login that ended while it was not running: nothing of it was kept in memory.
    @Test func afterARelaunchAnEndedLoginIsLeft() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        n.clock.advance(2 * 3600)
        let again = n.relaunched()
        await again.tick()
        #expect(again.activeID == AccountID("home"))
    }

    /// Nobody was read lately, home was never read at all: with nothing left to work on, a login that is proven is enough.
    @Test func anAccountNeverReadTakesOverFromAnEndedLogin() async throws {
        let n = try night(["work", "home"])
        defer { n.remove() }
        n.server["home"].usageAlways = .init(status: 500, json: "{}")
        await n.service.tick()
        #expect(n.account("home").usage == nil)
        n.server.kill("work")
        try n.claudeEmpties("work", endedAgo: 60)
        n.clock.advance(60)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
    }

    /// Without a refresh token in either copy nobody renews it: its end is the access token's.
    @Test func aLoginNobodyCanRenewEndsWithItsLastToken() async throws {
        let n = try night()
        defer { n.remove() }
        let last = Fixture.login("work", expiresIn: 1800, from: n.clock.now, refresh: false)
        try n.f.save("work", login: last, id: AccountID("work"))
        try n.f.signIn("work", login: last)
        await n.service.tick()
        #expect(n.active == "work")
        n.clock.advance(2 * 3600)
        await n.service.tick()
        #expect(n.active == "home" && n.switches.map(\.trigger) == ["loginRefused"])
    }

    /// A sign-in waits in its tab, perhaps all night: auto-switch goes on.
    @Test func aSignInLeftOpenHoldsNoSwitchBack() async throws {
        let n = try night()
        defer { n.remove() }
        await n.service.tick()
        _ = try #require(n.service.beginSignIn())
        n.server.kill("work")
        try n.claudeEmpties("work", endedAgo: 60)
        n.clock.advance(60)
        await n.service.tick()
        #expect(n.active == "home" && n.service.activity == .signingIn)
        // It still ends as it should.
        try n.leaveSignIn("work", 7)
        #expect(await n.service.finishSignIn() == AccountID("work"))
        #expect(n.service.activity == .idle && n.active == "home" && !n.account("work").needsSignIn)
    }

    // MARK: whom to move to

    /// Home's login ended; the server would still take its tokens for some hours. It is not asked, nor moved to.
    @Test func anEndedLoginIsNeverMovedTo() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("home", in: 3600)
        await n.service.tick()
        n.clock.advance(2 * 3600)
        let asked = n.server.asked("home")
        n.server["work"].five = 93
        await n.service.tick()
        #expect(n.active == "side" && n.account("home").needsSignIn)
        #expect(n.server.asked("home") == asked)
        #expect(n.failures.isEmpty && n.signInNeeded == ["home"])
        // Nor by hand.
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "side" && n.server.asked("home") == asked)
    }

    /// Five minutes are no login to move work to.
    @Test func aLoginAboutToEndIsNotMovedTo() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("home", in: 600)
        await n.service.tick()
        n.server["work"].five = 93
        n.clock.advance(300)
        await n.service.tick()
        #expect(n.active == "side" && !n.account("home").needsSignIn)
    }

    // MARK: signing in again

    /// The active login still works for two days when the person renews it: Claude Code gets the new one at once. Left in the
    /// vault, the old one would be backed up over it at the next switch.
    @Test func renewingTheActiveLoginBeforeItsEndGivesItToClaudeCode() async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        try n.loginEnds("work", in: 2 * Self.day)
        await n.service.tick()
        try await n.signInAgain("work", 7, endsIn: 30 * Self.day)
        #expect(n.live?.refreshToken == "rt-work-8" && n.service.notice == .refreshed(AccountID("work")))
        #expect(n.active == "work" && n.switches.isEmpty)
        await n.service.requestSwitch(to: AccountID("home"))
        await n.service.requestSwitch(to: AccountID("work"))
        #expect(n.active == "work" && !n.account("work").needsSignIn)
    }

    /// The login Claude Code wrote back empty is replaced by the new one, whoever is active.
    @Test func signingInAgainRevivesAnEmptyLogin() async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeEmpties("work", endedAgo: 60)
        await n.service.tick()
        #expect(n.active == "work" && n.account("work").needsSignIn)
        try await n.signInAgain("work", 7, endsIn: 30 * Self.day)
        #expect(n.live?.refreshToken == "rt-work-8" && n.active == "work" && !n.account("work").needsSignIn)
    }

    // MARK: the backup

    func backup(savedEndsIn: TimeInterval, liveEndsIn: TimeInterval) throws -> (saved: String?, live: String?) {
        let f = Fixture(), now = f.now
        defer { f.remove() }
        let saved = ["work", "home"].map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0)) }
        try f.save("work", login: Fixture.login("work-saved", endsIn: savedEndsIn, from: now), id: AccountID("work"))
        try f.save("home", login: Fixture.login("home", endsIn: 20 * Self.day, from: now), id: AccountID("home"))
        try f.signIn("work", login: Fixture.login("work-live", endsIn: liveEndsIn, from: now))
        _ = try f.switcher.perform(.init(target: AccountID("home"), saved: saved, now: now))
        return (try f.vault.read(AccountID("work"))?.login.refreshToken, f.liveLogin()?.refreshToken)
    }

    @Test func aNewerSignInInTheVaultSurvivesTheBackup() throws {
        let kept = try backup(savedEndsIn: 30 * Self.day, liveEndsIn: 2 * Self.day)
        #expect(kept.saved == "rt-work-saved" && kept.live == "rt-home")
    }

    /// The same sign-in, renewed by Claude Code since it was saved: it keeps the earlier of two dates each time, so its end
    /// is a little sooner. Only the live copy's refresh token still works.
    @Test func aRenewedLoginIsBackedUpThoughItEndsALittleSooner() throws {
        #expect(try backup(savedEndsIn: 20 * Self.day, liveEndsIn: 20 * Self.day - 90).saved == "rt-work-live")
    }

    // MARK: signed out by the person

    /// The login's entry is gone, the config still names the account: a sign-out, whatever the date says. Nobody is moved to,
    /// and nobody's token is spent for it.
    @Test func aSignOutIsRespectedAlsoAfterTheEnd() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        try n.f.claudeKeychain.write(Data(#"{"mcpOAuth":{"srv":"live"}}"#.utf8), service: ClaudeHome.keychainService, account: "tester")
        let renewals = n.server["home"].renewals
        n.clock.advance(2 * 3600)
        await n.run(for: 2 * 3600)
        #expect(n.switches.isEmpty && n.failures.isEmpty && n.live?.hasLogin == false && n.server["home"].renewals == renewals)
    }
}
