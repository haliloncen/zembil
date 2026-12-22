import Foundation
import Testing
@testable import AccountKit

/// Auto-switch never gets stuck on an account that cannot be used (the owner, 2026-12-21: at night it moved to an account
/// whose login had run out and stayed there): the next account is tried in the same pass, nothing is written before the
/// server took the target's tokens, and an active login that died is left.
@MainActor
@Suite("Accounts: on to the next account")
struct NextAccountTests {
    // MARK: the owner's night

    /// Work reaches its line, home looks fine by its date but the server refuses both of its tokens, side has room.
    @Test func aDeadLoginIsSkippedForTheNextAccount() async throws {
        let n = try Night()
        defer { n.remove() }
        n.server["work"].five = 50
        await n.service.tick()
        #expect(n.active == "work" && n.account("home").usage != nil)
        n.server.kill("home")
        n.server["work"].five = 93
        let writes = n.f.claudeKeychain.writeCount
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "side")
        #expect(n.account("home").needsSignIn)
        // Claude Code's login was written once, and never home's.
        #expect(n.f.claudeKeychain.writeCount == writes + 1)
        #expect(n.live?.accessToken?.hasPrefix("at-side") == true)
        #expect(n.switches == [.init(to: "side", trigger: "fiveHour")])
        #expect(n.failures == [.init(to: "home", reason: "needsSignIn")])
    }

    /// The saved account whose access token is refused is found at its next reading, not at the switch.
    @Test func aRefusedSavedLoginIsFoundAtTheReading() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.account("home").needsSignIn && n.signInNeeded == ["home"])
        let asked = n.server.asked("home")
        // An access token refused before its date whose refresh token works: renewed, read, and good again.
        n.server.refuseAccess("side")
        n.clock.advance(1000)
        await n.service.tick()
        let side = n.account("side")
        #expect(!side.needsSignIn && side.fetch.lastError == nil && side.usage?.fetchedAt == n.clock.now)
        #expect(n.server["side"].renewals == 1)
        // Home is not asked, nor written, again until the person signs in.
        #expect(n.server.asked("home") == asked && n.signInNeeded == ["home"])
        #expect(try n.f.vault.read(AccountID("side"))?.login.refreshToken == "rt-side-2")
    }

    // MARK: passing trouble

    @Test func anAccountTheServerFailsForIsPassedOver() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["home"].down = 500
        n.server["work"].five = 93
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "side" && !n.account("home").needsSignIn)
        #expect(n.failures == [.init(to: "home", reason: "server")])
        // Tried twice, each time with one renewal.
        #expect(n.server["home"].renewals == 2)
    }

    @Test func oneServerErrorDoesNotPassAnAccountOver() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["home"].tokenAnswers = [.init(status: 500, json: "{}")]
        // The access token is refused too, so only a renewal can prove the account.
        n.server.refuseAccess("home")
        n.server["work"].five = 93
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "home")
        #expect(n.live?.accessToken == "at-home-2" && n.live?.refreshToken == "rt-home-2")
        #expect(n.failures.isEmpty)
    }

    /// Home fails all night while its 5 hours have reset since, so by its old reading it has all the room there is and is
    /// higher than side, which auto-switch is on: tried again after each wait, written once, asked calmly. When the server
    /// is back, auto-switch goes back to it.
    @Test func aWholeNightWithAFailingAccountAboveStaysCalm() async throws {
        let n = try Night(expiresIn: 24 * 3600)
        defer { n.remove() }
        let start = n.clock.now
        n.server["home"].week = nil
        n.server["home"].five = 40
        n.server["home"].fiveReset = start.addingTimeInterval(3600)
        n.server["work"].fiveReset = start.addingTimeInterval(20 * 3600)
        await n.service.tick()
        n.server["home"].down = 500
        n.server["work"].five = 93
        await n.run(for: 1800)
        #expect(n.active == "side")
        let before = n.server.asked("home")
        for _ in 0 ..< 6 {
            let hour = n.server.asked("home")
            await n.run(for: 3600)
            #expect(n.server.asked("home") - hour <= 30, "an hour asked home \(n.server.asked("home") - hour) times")
        }
        #expect(n.active == "side" && n.server.asked("home") > before)
        #expect(n.switches == [.init(to: "side", trigger: "fiveHour")])
        #expect(n.failures == [.init(to: "home", reason: "server")])
        n.server["home"].down = nil
        n.server["home"].fiveReset = n.clock.now.addingTimeInterval(5 * 3600)
        n.server["home"].five = 2
        await n.run(for: 2 * 3600)
        #expect(n.active == "home")
        #expect(n.switches == [.init(to: "side", trigger: "fiveHour"), .init(to: "home", trigger: "priority")])
        #expect(n.failures.count == 1 && n.service.history.count == 3)
    }

    @Test func aBusyLockDoesNotPushTheSwitchToAnotherAccount() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["work"].five = 93
        try FileManager.default.createDirectory(at: n.f.home.legacyLock, withIntermediateDirectories: false)
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "work" && n.live?.accessToken == "at-work")
        #expect(n.failures == [.init(to: "home", reason: "busy")])
        #expect(n.server["side"].renewals == 0)
        // Free again: after the wait it goes where it wanted to go.
        try FileManager.default.removeItem(at: n.f.home.legacyLock)
        await n.service.tick()
        #expect(n.active == "work")
        n.clock.advance(31)
        await n.service.tick()
        #expect(n.active == "home" && n.failures.count == 1)
        // One renewal was enough for all of it.
        #expect(n.server["home"].renewals == 1)
    }

    @Test func whenNobodyWorksItStaysAndAsksCalmly() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["home"].down = 503
        n.server["side"].down = 503
        n.server["work"].five = 93
        n.clock.advance(200)
        let asked = (home: n.server.asked("home"), side: n.server.asked("side"))
        let wait = await n.service.tick()
        #expect(n.active == "work" && n.live?.accessToken == "at-work")
        #expect(n.failures == [.init(to: "home", reason: "server"), .init(to: "side", reason: "server")])
        #expect(wait <= 30)
        await n.run(for: 3600)
        #expect(n.active == "work" && n.failures.count == 2 && n.switches.isEmpty)
        #expect(n.server.asked("home") - asked.home <= 40 && n.server.asked("side") - asked.side <= 40)
    }

    // MARK: the active login

    @Test func aLoginClaudeCodeGaveUpIsLeft() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        n.clock.advance(60)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
        // The saved copy that could renew was kept, and tried: it is dead too, and the card says so.
        await n.service.tick()
        #expect(n.account("work").needsSignIn && n.signInNeeded == ["work"])
        #expect(n.active == "home")
    }

    @Test func aLoginRefusedTwiceIsLeft() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.refuseAccess("work")
        n.clock.advance(200)
        let wait = await n.service.tick()
        // Refused once: Claude Code gets the time to renew it.
        #expect(n.active == "work" && wait <= 150)
        n.clock.advance(wait)
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "loginRefused")])
        // Its refresh token still works: read as a saved account it is good again, not signed out.
        await n.service.tick()
        #expect(!n.account("work").needsSignIn && n.account("work").fetch.lastError == nil)
        #expect(n.signInNeeded.isEmpty)
    }

    /// Nobody was read lately: the older readings count too, in the list's order.
    @Test func aDeadLoginIsLeftForAnOlderReadingWhenThereIsNoFreshOne() async throws {
        let n = try Night(expiresIn: 24 * 3600)
        defer { n.remove() }
        await n.service.tick()
        n.server.isOffline = true
        n.clock.advance(7200)
        await n.service.tick()
        #expect(n.active == "work")
        n.server.isOffline = false
        try n.claudeGivesUp("work")
        // The saved accounts are not due yet after the errors: their readings are two hours old.
        await n.service.tick()
        #expect(n.active == "home" && n.switches.map(\.trigger) == ["loginRefused"])
    }

    @Test func aLoginClaudeCodeRenewedIsNotLeft() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.refuseAccess("work")
        n.clock.advance(200)
        n.clock.advance(await n.service.tick())
        // Claude Code ran in between and renewed its own login.
        try n.f.signIn("work", login: Fixture.login("work-2", expiresIn: 8 * 3600, from: n.clock.now))
        n.server["work"].access = ["at-work-2"]
        await n.run(for: 1800)
        #expect(n.active == "work" && n.switches.isEmpty)
        #expect(n.account("work").fetch.lastError == nil)
    }

    @Test func aLoginThatOnlyRanOutIsNotLeft() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        // Claude Code rests: its token runs out by its date and nobody renews it.
        try n.f.signIn("work", login: Fixture.login("work", expiresIn: 60, from: n.clock.now))
        n.server.refuseAccess("work")
        n.clock.advance(120)
        await n.run(for: 4 * 3600)
        #expect(n.active == "work" && n.switches.isEmpty && !n.account("work").needsSignIn)
    }

    @Test func aSignOutByThePersonIsRespected() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.refuseAccess("work")
        n.clock.advance(200)
        await n.service.tick()
        // `/logout`: no login and no identity.
        try n.f.claudeKeychain.delete(service: ClaudeHome.keychainService, account: "tester")
        try Fixture.config(oauthAccount: nil).write(to: n.f.home.globalConfig)
        await n.run(for: 3600)
        #expect(n.active == nil && n.switches.isEmpty && n.live == nil)
    }

    /// Auto-switch off: nothing switches, only the card says that the login Claude Code gave up needs a sign-in.
    @Test func withAutoSwitchOffOnlyTheCardSaysSo() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        await n.service.tick()
        #expect(n.active == "work" && n.switches.isEmpty)
        #expect(n.account("work").needsSignIn)
        #expect(n.service.notice == nil && n.service.history.isEmpty)
        // Signed in again in Claude Code itself (`/login`): the card is as before.
        try n.f.signIn("work", login: Fixture.login("work-2", expiresIn: 8 * 3600, from: n.clock.now))
        n.server["work"].access = ["at-work-2"]
        await n.service.tick()
        #expect(!n.account("work").needsSignIn && n.account("work").usage?.fetchedAt == n.clock.now)
    }

    // MARK: the vault

    @Test func theSavedCopyThatCanRenewSurvivesTheBackup() throws {
        let f = Fixture(), now = Date(timeIntervalSince1970: 1_800_000_000)
        defer { f.remove() }
        let saved = ["work", "home"].map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0)) }
        try f.save("work", login: Fixture.login("work", from: now), id: AccountID("work"))
        try f.save("home", login: Fixture.login("home", from: now), id: AccountID("home"))
        try f.signIn("work", login: Fixture.login("work-dead", from: now, refresh: false))
        let outcome = try f.switcher.perform(.init(target: AccountID("home"), saved: saved, now: now))
        #expect(outcome.from == AccountID("work") && outcome.rescued == nil)
        #expect(try f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work")
        #expect(f.liveLogin()?.accessToken == "at-home")
    }

    // MARK: the server's words

    @Test(arguments: [
        (400, #"{"error": "invalid_grant", "error_description": "Refresh token not found or invalid"}"#),
        (400, #"{"type":"error","error":{"type":"invalid_grant","message":"nope"}}"#),
        (400, #"{"type":"error","error":{"type":"invalid_request_error","message":"Refresh token not found or invalid"}}"#),
        (401, #"{"type":"error","error":{"type":"authentication_error","message":"The refresh token has expired"}}"#),
        (403, #"{"type":"error","error":{"type":"permission_error","message":"refresh_token is revoked"}}"#),
        (400, #"{"type":"error","error":{"type":"invalid_request_error","message":"invalid_grant: token was revoked"}}"#),
    ])
    func aRefusalInTheOtherShapeCounts(status: Int, body: String) async {
        let api = AnthropicAPI(transport: FakeTransport { _ in .init(status: status, json: body) })
        await #expect(throws: APIError.invalidGrant) { try await api.refresh(refreshToken: "r") }
    }

    @Test(arguments: [
        (400, #"{"type":"error","error":{"type":"invalid_request_error","message":"Invalid request: refresh_token is required"}}"#, 400),
        (400, #"{"type":"error","error":{"type":"invalid_request_error","message":"This endpoint has moved"}}"#, 400),
        (400, "not json", 400), (404, "{}", 404), (403, #"{"error": "access_denied"}"#, 403),
    ])
    func anUnknownAnswerStaysUnknown(status: Int, body: String, code: Int) async {
        let api = AnthropicAPI(transport: FakeTransport { _ in .init(status: status, json: body) })
        await #expect(throws: APIError.http(code)) { try await api.refresh(refreshToken: "r") }
    }

    /// The usage endpoint's own 401 stays what it was, whatever its message says.
    @Test func onlyTheTokenEndpointRefusesARefreshToken() async {
        let api = AnthropicAPI(transport: FakeTransport { _ in .init(status: 401, json: #"{"type":"error","error":{"type":"authentication_error","message":"Refresh token expired"}}"#) })
        await #expect(throws: APIError.unauthorized) { try await api.usage(accessToken: "x") }
    }

    @Test func anUnknown400SignsNobodyOut() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        for name in ["home", "side"] {
            n.server.refuseAccess(name)
            n.server[name].tokenAlways = .init(status: 400, json: #"{"type":"error","error":{"type":"invalid_request_error","message":"This endpoint has moved"}}"#)
        }
        n.server["work"].five = 93
        n.clock.advance(200)
        await n.run(for: 3600)
        #expect(n.active == "work" && n.switches.isEmpty)
        #expect(!n.account("home").needsSignIn && !n.account("side").needsSignIn)
        #expect(n.failures.map(\.to) == ["home", "side"])
    }

    // MARK: by hand

    @Test func byHandOfflineWithATokenGoodByDateWorks() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.isOffline = true
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "home" && n.live?.accessToken == "at-home")
    }

    @Test func byHandToADeadLoginChangesNothing() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        let writes = n.f.claudeKeychain.writeCount
        let config = try Data(contentsOf: n.f.home.globalConfig)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "work" && n.account("home").needsSignIn)
        #expect(n.f.claudeKeychain.writeCount == writes && n.live?.accessToken == "at-work")
        #expect(try Data(contentsOf: n.f.home.globalConfig) == config)
        // The whole entry: who was left, who was wanted, by hand, why.
        #expect(n.service.history.first?.event == .switchFailed(from: .account(AccountRef(id: AccountID("work"), label: "work")),
                                                                to: AccountRef(id: AccountID("home"), label: "home"), trigger: .manual, reason: .needsSignIn))
        // The failure says it; it is not written a second time as "has to sign in".
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.signInNeeded.isEmpty && n.failures.count == 1)
    }
}
