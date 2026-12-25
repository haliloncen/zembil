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

    /// The only other account is over its line, of the 5 hours or of the week, but not at its limit: it works, so it is moved to
    /// and stayed on. The island does not say that nobody can take over.
    @Test(arguments: [(92, 40), (30, 96)] as [(Double, Double)])
    func anAccountOverItsLineTakesOverFromAnEndedLogin(five: Double, week: Double) async throws {
        let n = try night(["work", "home"])
        defer { n.remove() }
        n.server["home"].five = five
        n.server["home"].week = week
        n.server["home"].fiveReset = n.clock.now.addingTimeInterval(4 * Self.day)
        n.server["home"].weekReset = n.clock.now.addingTimeInterval(4 * Self.day)
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        #expect(n.active == "work")
        var events: [AccountService.Event] = []
        n.service.onEvent = { events.append($0) }
        n.clock.advance(3700)
        await n.run(for: Self.day)
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
        #expect(events.count == 1)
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

    /// Claude Code holds its lock while `body` runs.
    func whileClaudeCodeIsBusy(_ n: Night, _ body: () async throws -> Void) async throws {
        try FileManager.default.createDirectory(at: n.f.home.legacyLock, withIntermediateDirectories: false)
        try await body()
        try FileManager.default.removeItem(at: n.f.home.legacyLock)
    }

    /// Claude Code could not be given the new sign-in, and the account is left before the next try: by hand or by auto-switch,
    /// its old login refused before its date, or one that does not say when it ends. The person does not sign in twice.
    @Test(arguments: [(28, true, false), (28, true, true), (nil, true, true), (nil, false, false)] as [(Double?, Bool, Bool)])
    func aNewSignInThatWaitsIsNotReplacedByTheOldLogin(days: Double?, refused: Bool, auto: Bool) async throws {
        let n = try Night(["work", "home"], auto: auto, expiresIn: 20 * 3600)
        defer { n.remove() }
        let work = AccountID("work"), home = AccountID("home")
        if let days { try n.loginEnds("work", in: days * Self.day, expiresIn: 20 * 3600) }
        n.service.setInRotation(home, false)
        await n.service.tick()
        if refused {
            n.server.kill("work")
            await n.run(for: 900)
        }
        try await whileClaudeCodeIsBusy(n) { try await n.signInAgain("work", 7, endsIn: 30 * Self.day) }
        let end = n.clock.now.addingTimeInterval(30 * Self.day)
        if !refused { n.server["work"].access.insert("at-work") }
        #expect(n.active == "work" && n.live?.refreshToken == "rt-work")
        if auto {
            n.service.setInRotation(home, true)
            await n.service.tick()
        } else {
            await n.service.requestSwitch(to: home)
        }
        #expect(n.active == "home")
        #expect(try n.f.vault.read(work)?.login.refreshToken?.hasPrefix("rt-work-") == true)
        await n.run(for: 1200)
        #expect(n.service.loginTime(of: work) == .fine(until: end) && !n.account("work").needsSignIn && n.signInNeeded.isEmpty)
    }

    /// The account Claude Code is signed in as was not saved yet, and the person signs in to it in Zembil: Claude Code goes on
    /// with that login too, and what is said is that the account was added.
    @Test func aFirstSignInOfTheAccountInUseReachesClaudeCode() async throws {
        let n = try Night(["work", "home"], auto: false)
        defer { n.remove() }
        await n.service.remove(AccountID("work"))
        await n.service.tick()
        #expect(n.active == nil && n.service.unsavedLogin != nil)
        _ = try #require(n.service.beginSignIn())
        try n.leaveSignIn("work", 7, endsIn: 30 * Self.day)
        let added = try #require(await n.service.finishSignIn())
        await n.service.tick()
        #expect(n.service.activeID == added && n.live?.refreshToken == "rt-work-8" && n.service.notice == .added(added))
        #expect(n.service.state.rescued.isEmpty && n.switches.isEmpty)
    }

    /// Nor does "Save current login" put the old login over it.
    @Test func savingTheCurrentLoginKeepsTheNewSignIn() async throws {
        let n = try Night(["work", "home"], auto: false)
        defer { n.remove() }
        await n.service.tick()
        try await whileClaudeCodeIsBusy(n) { try await n.signInAgain("work", 7, endsIn: 30 * Self.day) }
        await n.service.addCurrentLogin()
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken?.hasPrefix("rt-work-") == true)
    }

    /// Zembil quits before it could hand the new sign-in over: Claude Code gets it at the next start, not when the old login,
    /// which does not say when that is, has ended. What is kept for it on disk is no token.
    @Test func aNewSignInThatWaitsIsHandedOverAfterARelaunch() async throws {
        let n = try Night(["work", "home"], auto: false)
        defer { n.remove() }
        await n.service.tick()
        try await whileClaudeCodeIsBusy(n) { try await n.signInAgain("work", 7, endsIn: 30 * Self.day) }
        #expect(n.live?.refreshToken == "rt-work")
        let kept = try String(contentsOf: n.f.root.appendingPathComponent("state/accounts.json"), encoding: .utf8)
        #expect(kept.contains("newSignIn") && !kept.contains("rt-") && !kept.contains("at-work"))
        let again = n.relaunched()
        await again.tick()
        #expect(n.live?.refreshToken?.hasPrefix("rt-work-") == true && again.activeID == AccountID("work"))
    }

    /// Before it was handed over the person signed in once more, with Claude Code's own `/login`: that one is the newest.
    @Test func aLaterLoginInClaudeCodeTakesThePlaceOfTheNewSignIn() async throws {
        let n = try night(auto: false, ["work", "home"])
        defer { n.remove() }
        try n.loginEnds("work", in: 2 * Self.day)
        await n.service.tick()
        try await whileClaudeCodeIsBusy(n) { try await n.signInAgain("work", 7, endsIn: 30 * Self.day) }
        n.clock.advance(600)
        n.server["work"].access = ["at-work-9"]
        n.server["work"].refresh = ["rt-work-9"]
        try n.f.signIn("work", login: Fixture.login("work-9", expiresIn: 8 * 3600, endsIn: 30 * Self.day, from: n.clock.now))
        await n.service.tick()
        #expect(n.live?.refreshToken == "rt-work-9")
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work-9")
    }

    /// The login in use ended; the person signed in again while Claude Code was busy, and then Claude Code went on as another
    /// account. The new sign-in is good all the same, also when Zembil starts again meanwhile.
    @Test(arguments: [false, true])
    func aNewSignInCountsThoughClaudeCodeWentOnElsewhere(relaunch: Bool) async throws {
        let n = try night(auto: false, ["work", "home"])
        defer { n.remove() }
        let work = AccountID("work")
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        n.clock.advance(3700)
        await n.service.tick()
        let end = n.clock.now.addingTimeInterval(30 * Self.day)
        try await whileClaudeCodeIsBusy(n) {
            try await n.signInAgain("work", 7, endsIn: 30 * Self.day)
            await n.service.tick()
            try n.claudeSignsIn("home", 9)
        }
        let service = relaunch ? n.relaunched() : n.service
        n.clock.advance(60)
        await service.tick()
        #expect(service.activeID == AccountID("home"))
        #expect(service.state.account(work)?.needsSignIn == false && service.loginTime(of: work) == .fine(until: end))
        await service.requestSwitch(to: work)
        #expect(service.activeID == work && n.live?.refreshToken?.hasPrefix("rt-work-") == true)
    }

    // MARK: the backup

    func backup(savedEndsIn: TimeInterval, liveEndsIn: TimeInterval, liveExpiresIn: TimeInterval = 3600) throws -> (saved: String?, live: String?) {
        let f = Fixture(), now = f.now
        defer { f.remove() }
        let saved = ["work", "home"].map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0)) }
        try f.save("work", login: Fixture.login("work-saved", endsIn: savedEndsIn, from: now), id: AccountID("work"))
        try f.save("home", login: Fixture.login("home", endsIn: 20 * Self.day, from: now), id: AccountID("home"))
        try f.signIn("work", login: Fixture.login("work-live", expiresIn: liveExpiresIn, endsIn: liveEndsIn, from: now))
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

    /// Nor when the server named a much sooner end at that renewal: Claude Code renewed it after the saved copy was made.
    @Test func aRenewedLoginIsBackedUpThoughTheServerShortenedIt() throws {
        #expect(try backup(savedEndsIn: 20 * Self.day, liveEndsIn: 15 * Self.day, liveExpiresIn: 8 * 3600).saved == "rt-work-live")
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
