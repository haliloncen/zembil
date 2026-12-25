import Foundation
import Testing
@testable import AccountKit

/// How long a login lasts: where the date comes from, how it is kept, and what is said of it.
@MainActor
@Suite("Accounts: how long a login lasts")
struct LoginTimeTests {
    static let day: TimeInterval = 86400
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let work = AccountID("work"), home = AccountID("home"), side = AccountID("side")

    final class Heard { var events: [AccountService.Event] = [] }

    /// The words about logins the island hears from now on.
    func listen(_ s: AccountService) -> Heard {
        let heard = Heard()
        s.onEvent = { event in
            switch event {
            case .loginEndsSoon, .loginEnded: heard.events.append(event)
            default: break
            }
        }
        return heard
    }

    func night(auto: Bool = true, _ names: [String] = ["work", "home", "side"]) throws -> Night {
        let n = try Night(names, auto: auto)
        for name in names { try n.loginEnds(name, in: 21 * Self.day) }
        return n
    }

    // MARK: the date in the login

    @Test func theLoginSaysWhenItEnds() {
        func end(_ value: String, tokens: String = #""accessToken":"a","refreshToken":"r","expiresAt":1800003600000"#) -> Date? {
            ClaudeCredential(text: #"{"claudeAiOauth":{\#(tokens),"refreshTokenExpiresAt":\#(value)}}"#).loginEndsAt
        }
        #expect(end("1801728000000") == Date(timeIntervalSince1970: 1_801_728_000))
        // No date at all, or none that can be meant: seconds would be January 1970, and sign the account out.
        for senseless in ["null", "0", "-5", "1801728000", "true", "\"soon\"", "9e15"] { #expect(end(senseless) == nil, "\(senseless)") }
        // Without a refresh token it ends with its access token, if that is sooner.
        #expect(end("1801728000000", tokens: #""accessToken":"a","refreshToken":"","expiresAt":1800003600000"#) == Date(timeIntervalSince1970: 1_800_003_600))
        #expect(end("null", tokens: #""accessToken":"a""#) == nil)
        // Emptied it still says when it ended.
        #expect(end("1799990000000", tokens: #""accessToken":"","refreshToken":"","expiresAt":0"#) == Date(timeIntervalSince1970: 1_799_990_000))
    }

    /// A renewal never makes the login last longer, whatever the server says, and never loses what was known.
    @Test func aRenewalKeepsTheEarlierEnd() throws {
        func after(stored: TimeInterval?, told: TimeInterval?) throws -> TimeInterval? {
            let grant = TokenGrant(accessToken: "b", expiresIn: 3600, refreshToken: "s", scopes: nil, loginLeft: told)
            let next = try #require(Fixture.login("work", endsIn: stored, from: now).refreshed(with: grant, at: now))
            return next.loginEndsAt?.timeIntervalSince(now)
        }
        #expect(try after(stored: 5 * Self.day, told: 30 * Self.day) == 5 * Self.day)
        #expect(try after(stored: 5 * Self.day, told: 2 * Self.day) == 2 * Self.day)
        #expect(try after(stored: 5 * Self.day, told: nil) == 5 * Self.day)
        #expect(try after(stored: 5 * Self.day, told: 0) == 5 * Self.day)
        #expect(try after(stored: nil, told: 9 * Self.day) == 9 * Self.day)
        #expect(try after(stored: nil, told: nil) == nil)
    }

    // MARK: what the account knows

    /// The active account's end follows the login Claude Code holds, a saved one's its copy in the vault: read once when it is
    /// not known, and told anew by a renewal.
    @Test func theAccountsLearnTheirEnds() async throws {
        let n = try night(["work", "home"])
        defer { n.remove() }
        // Nothing reads home in this pass, only its end is looked up.
        n.server.isOffline = true
        await n.service.tick()
        #expect(n.account("home").loginEndsAt == now.addingTimeInterval(21 * Self.day))
        #expect(n.account("work").loginEndsAt == now.addingTimeInterval(21 * Self.day))
        n.server.isOffline = false
        // `/login` in Claude Code itself, and home renewed with a sooner end.
        try n.f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, endsIn: 30 * Self.day, from: now))
        n.server.refuseAccess("home")
        n.server["home"].loginLeft = 5 * Self.day
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.account("work").loginEndsAt == now.addingTimeInterval(30 * Self.day))
        #expect(n.account("home").loginEndsAt == n.clock.now.addingTimeInterval(5 * Self.day))
    }

    /// Logins of an older Claude Code have no date: looked up once, not at every pass, and never taken for ended.
    @Test func anUnknownEndIsLookedUpOnce() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        n.server.isOffline = true
        await n.service.tick()
        let reads = n.f.vaultKeychain.readCount
        // Too soon to read their usage again: these passes have no other reason to open the vault.
        for _ in 0 ..< 3 {
            n.clock.advance(5)
            await n.service.tick()
        }
        #expect(n.f.vaultKeychain.readCount == reads)
        #expect(n.names.allSatisfy { n.service.loginTime(of: AccountID($0)) == .unknown && !n.account($0).needsSignIn })
    }

    @Test func theStateFileOfAnotherBuildIsRead() throws {
        var account = Account(id: work, name: "Work", identity: Fixture.identity("work"), addedAt: now, loginEndsAt: now.addingTimeInterval(Self.day))
        account.loginSaid = .soon
        account.signInPresumed = true
        account.newSignIn = NewSignIn(over: "a1b2")
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        let data = try encoder.encode(account)
        #expect(try decoder.decode(Account.self, from: data) == account)
        // An older build's has neither key; a newer one may write a word or a date this one does not know.
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["loginEndsAt"] = "tomorrow"
        object["loginSaid"] = "sunrise"
        object["signInPresumed"] = "perhaps"
        object["newSignIn"] = 7
        let newer = try decoder.decode(Account.self, from: JSONSerialization.data(withJSONObject: object))
        for key in ["loginEndsAt", "loginSaid", "signInPresumed", "newSignIn"] { object[key] = nil }
        let older = try decoder.decode(Account.self, from: JSONSerialization.data(withJSONObject: object))
        account.loginEndsAt = nil
        account.loginSaid = nil
        account.signInPresumed = false
        account.newSignIn = nil
        #expect(newer == account && older == account)
    }

    /// The four states a card draws, by the caller's clock, between two passes too.
    @Test func whatACardShows() async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        try n.loginEnds("home", in: 4 * Self.day)
        try n.f.save("side", login: Fixture.login("side", from: now), id: side)
        await n.service.tick()
        let end = now.addingTimeInterval(4 * Self.day)
        func home(_ after: TimeInterval) -> LoginTime { n.service.loginTime(of: self.home, now: now.addingTimeInterval(after)) }
        #expect(home(0) == .fine(until: end) && home(0).left(at: now) == 4 * Self.day)
        #expect(home(Self.day - 1) == .fine(until: end) && home(Self.day) == .soon(until: end))
        #expect(home(4 * Self.day) == .ended(at: end))
        #expect(n.service.loginTime(of: side) == .unknown)
        // Refused before its date: over all the same.
        n.server.kill("work")
        n.clock.advance(200)
        n.clock.advance(await n.service.tick())
        #expect(n.service.loginTime(of: work) == .fine(until: now.addingTimeInterval(21 * Self.day)))
        await n.service.tick()
        #expect(n.service.loginTime(of: work) == .ended(at: nil))
    }

    /// Signed out in Claude Code while its config still names the account: there is no login that lasts.
    @Test func aSignedOutAccountHasNoTimeLeft() async throws {
        let n = try night()
        defer { n.remove() }
        await n.service.tick()
        try n.f.claudeKeychain.write(Data(#"{"mcpOAuth":{"srv":"live"}}"#.utf8), service: ClaudeHome.keychainService, account: "tester")
        await n.run(for: 3600)
        #expect(n.active == "work" && n.switches.isEmpty && n.service.loginTime(of: work) == .unknown)
    }

    /// The Mac's clock stands a month ahead for one pass (after a sleep, before the time is set). Set right again nobody has to
    /// sign in for it, also when Zembil started again meanwhile; side, which the server refused before, still has to.
    @Test(arguments: [false, true])
    func aClockAheadForOnePassSignsNobodyOut(relaunch: Bool) async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("side")
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.account("side").needsSignIn && !n.account("home").needsSignIn)
        n.clock.advance(30 * Self.day)
        await n.service.tick()
        #expect(n.account("home").needsSignIn && n.account("work").needsSignIn)
        n.clock.advance(60 - 30 * Self.day)
        let service = relaunch ? n.relaunched() : n.service, asked = n.server.asked("side")
        await service.tick()
        #expect(service.accounts.filter(\.needsSignIn).map(\.id) == [side])
        #expect(service.loginTime(of: home) == .fine(until: now.addingTimeInterval(21 * Self.day)) && service.notice != .needsSignIn(home))
        #expect(service.state.account(home)?.usage?.fetchedAt == n.clock.now)
        await service.requestSwitch(to: home)
        #expect(service.activeID == home)
        n.clock.advance(3600)
        await service.tick()
        #expect(service.state.account(side)?.needsSignIn == true && n.server.asked("side") == asked)
    }

    // MARK: what is said

    /// Three days before the end, once per login: not at the next pass, not after a relaunch, again only for a new sign-in.
    /// Two accounts of the same evening each have their word; one left out of auto-switch has none.
    @Test func theIslandSaysOnceThatALoginEndsSoon() async throws {
        let n = try night(["work", "home", "side", "spare"])
        defer { n.remove() }
        try n.loginEnds("work", in: 3 * Self.day + 3600)
        try n.loginEnds("home", in: 3 * Self.day + 3000)
        try n.loginEnds("spare", in: 3 * Self.day)
        n.service.setInRotation(AccountID("spare"), false)
        let heard = listen(n.service)
        await n.service.tick()
        #expect(heard.events.isEmpty)
        n.clock.advance(3600)
        await n.service.tick()
        let homeWord = AccountService.Event.loginEndsSoon(home, at: now.addingTimeInterval(3 * Self.day + 3000))
        #expect(heard.events == [homeWord])
        await n.service.tick()
        let both = [homeWord, .loginEndsSoon(work, at: now.addingTimeInterval(3 * Self.day + 3600))]
        #expect(heard.events == both)
        await n.run(for: 3600)
        #expect(heard.events == both)

        let again = n.relaunched(), later = listen(again)
        again.stop()
        await again.tick()
        #expect(later.events.isEmpty)
        // Renewed, and thirty days later due again.
        try n.loginEnds("work", in: 30 * Self.day)
        await again.tick()
        try n.loginEnds("work", in: 2 * Self.day)
        await again.tick()
        #expect(later.events == [.loginEndsSoon(work, at: n.clock.now.addingTimeInterval(2 * Self.day))])
    }

    /// Auto-switch off: nothing moves; the card and one word say it, also when Zembil starts again meanwhile.
    @Test func withAutoSwitchOffTheEndIsSaidOnce() async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        let heard = listen(n.service)
        await n.run(for: 6 * 3600)
        #expect(n.active == "work" && n.switches.isEmpty && n.account("work").needsSignIn)
        #expect(n.service.loginTime(of: work) == .ended(at: now.addingTimeInterval(3600)))
        #expect(heard.events == [.loginEnded(work, nobodyElse: false)])
        let again = n.relaunched(), later = listen(again)
        await again.tick()
        #expect(later.events.isEmpty && again.activeAccount?.needsSignIn == true)
    }

    /// Refused for a while two days before its end, then renewed by Claude Code: its end is said when it really comes.
    @Test func aLoginThatCameBackHasItsEndSaidToo() async throws {
        let n = try night(auto: false, ["work", "home"])
        defer { n.remove() }
        try n.loginEnds("work", in: 2 * Self.day)
        let heard = listen(n.service)
        await n.service.tick()
        n.server["work"].access = []
        await n.run(for: 1800)
        #expect(heard.events == [.loginEndsSoon(work, at: now.addingTimeInterval(2 * Self.day)), .loginEnded(work, nobodyElse: false)])
        n.server["work"].access.insert("at-work-8")
        try n.f.signIn("work", login: Fixture.login("work-8", expiresIn: 3 * Self.day, endsIn: 2 * Self.day, from: now))
        await n.run(for: 1800)
        #expect(n.service.loginTime(of: work) == .soon(until: now.addingTimeInterval(2 * Self.day)) && heard.events.count == 2)
        n.clock.advance(2 * Self.day)
        await n.service.tick()
        #expect(heard.events.dropFirst(2) == [.loginEnded(work, nobodyElse: false)])
    }

    /// The active login is over (by its date, or refused before it) and waits for the person, perhaps for days: the vault is
    /// not opened at every pass for it, as macOS may ask for the keychain each time.
    @Test(arguments: [false, true])
    func aDeadLoginDoesNotOpenTheVaultAgainAndAgain(refused: Bool) async throws {
        let n = try night(auto: false, ["work"])
        defer { n.remove() }
        if refused { n.server.kill("work") } else { try n.loginEnds("work", in: 3600) }
        await n.service.tick()
        n.clock.advance(3600)
        await n.service.tick()
        #expect(n.service.loginTime(of: work).until == nil)
        let reads = n.f.vaultKeychain.readCount
        for _ in 0 ..< 5 {
            n.clock.advance(300)
            await n.service.tick()
        }
        #expect(n.f.vaultKeychain.readCount == reads)
    }

    /// Home fails and side is out of auto-switch: one word says that the login ended and nobody takes over, and not another
    /// one for home. When side may be used again it is moved to.
    @Test func whenNobodyCanTakeOverThatIsSaidOnce() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 3600)
        n.service.setInRotation(side, false)
        await n.service.tick()
        n.server.kill("home")
        var events: [AccountService.Event] = []
        n.service.onEvent = { events.append($0) }
        await n.run(for: 6 * 3600)
        #expect(n.active == "work" && n.switches.isEmpty)
        let news = events.filter { if case .switchFailed(_, again: true) = $0 { false } else if case .loginEndsSoon = $0 { false } else { true } }
        #expect(news == [.loginEnded(work, nobodyElse: true)])
        n.service.setInRotation(side, true)
        await n.service.tick()
        #expect(n.active == "side")
    }

    /// The switch says itself why it came: nothing is added for the account whose time was up, in the notice or the history.
    @Test func theSwitchSaysThatTheLoginEnded() async throws {
        let n = try night()
        defer { n.remove() }
        try n.loginEnds("work", in: 3600)
        await n.service.tick()
        let heard = listen(n.service)
        n.server.kill("home")
        n.clock.advance(3600)
        await n.service.tick()
        // Home, refused at its reading in this same pass, is no candidate.
        #expect(n.active == "side" && n.switches == [.init(to: "side", trigger: "loginRefused")] && n.failures.isEmpty)
        #expect(n.service.notice == .switched(from: work, to: side, trigger: .loginRefused, signedOut: [home]))
        let asked = n.server.asked("work")
        await n.run(for: 1800)
        #expect(n.account("work").needsSignIn && n.server.asked("work") == asked)
        #expect(n.signInNeeded == ["home"] && heard.events.isEmpty)
    }

    // MARK: signing in again

    /// The page is filled in with the account's address; signed in as somebody else, that account is saved and the notice
    /// says so.
    @Test func signingInAgainIsForOneAccount() async throws {
        let n = try night(auto: false, ["work", "home"])
        defer { n.remove() }
        await n.service.tick()
        let launch = try #require(n.service.beginSignIn(for: home))
        #expect(launch.command == ["claude", "auth", "login", "--email", "home@example.com"] && n.service.signingInFor == home)
        n.server["work"].access.insert("at-work-7")
        try n.leaveSignIn("work", 7, endsIn: 30 * Self.day)
        #expect(await n.service.finishSignIn() == work)
        #expect(n.service.notice == .signedInAs(work, insteadOf: home, added: false) && n.service.signingInFor == nil)
        #expect(n.account("home").loginEndsAt == now.addingTimeInterval(21 * Self.day))
        // The right one: as before, and its card counts anew.
        _ = try #require(n.service.beginSignIn(for: home))
        try n.leaveSignIn("home", 7, endsIn: 30 * Self.day)
        #expect(await n.service.finishSignIn() == home)
        #expect(n.service.notice == .refreshed(home) && n.account("home").loginEndsAt == now.addingTimeInterval(30 * Self.day))
        // An address that is no single word never reaches the command line.
        for odd in ["-x@example.com", "a b@example.com", "a@example.com\n", "nobody"] {
            let s = ScratchSignIn(directory: n.f.root, keychain: n.f.claudeKeychain, email: odd)
            #expect(s.command == ["claude", "auth", "login"], "\(odd)")
        }
    }

    /// Claude Code held its lock when the active account signed in again: it gets the new login as soon as it lets go, without
    /// a second failure said; so also after a relaunch, once the old login is over.
    @Test(arguments: [false, true])
    func aNewSignInThatCouldNotBeHandedOverIsTriedAgain(relaunch: Bool) async throws {
        let n = try night(auto: false)
        defer { n.remove() }
        try n.loginEnds("work", in: 2 * Self.day)
        await n.service.tick()
        try FileManager.default.createDirectory(at: n.f.home.legacyLock, withIntermediateDirectories: false)
        try await n.signInAgain("work", 7, endsIn: 30 * Self.day)
        #expect(n.live?.refreshToken == "rt-work" && n.failures == [.init(to: "work", reason: "busy")])
        n.clock.advance(31)
        await n.service.tick()
        #expect(n.live?.refreshToken == "rt-work" && n.failures.count == 1)
        try FileManager.default.removeItem(at: n.f.home.legacyLock)
        let service = relaunch ? n.relaunched() : n.service
        n.clock.advance(relaunch ? 2 * Self.day : 61)
        await service.tick()
        #expect(n.live?.refreshToken?.hasPrefix("rt-work-") == true && service.notice == .refreshed(work))
        #expect(service.activeID == work && service.activeAccount?.needsSignIn == false)
        #expect(service.loginTime(of: work) == .fine(until: now.addingTimeInterval(30 * Self.day)))
        #expect(service.history.count == 1)
    }
}
