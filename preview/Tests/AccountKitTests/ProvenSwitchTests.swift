import Foundation
import Testing
@testable import AccountKit

/// The parts of "on to the next account" one by one: the proof before a switch, the second try, the wait, and what is said.
@MainActor
@Suite("Accounts: a switch is proven first", .serialized)
struct ProvenSwitchTests {
    final class Notes: @unchecked Sendable {
        private let lock = NSLock()
        private var list: [TimeInterval] = []
        var pauses: [TimeInterval] { lock.withLock { list } }
        func add(_ s: TimeInterval) { lock.withLock { list.append(s) } }
    }

    static let serverError = FakeTransport.Reply(status: 500, json: "{}")

    /// Work at its line, everybody read a moment ago.
    func atTheLine(_ n: Night) async {
        await n.service.tick()
        n.server["work"].five = 93
        n.clock.advance(200)
    }

    // MARK: the proof

    /// The saved login changed while the old one was refused (the person signed in again): the new one is tried once.
    @Test func aLoginThatChangedMeanwhileIsTriedOnce() async throws {
        let n = try Night()
        defer { n.remove() }
        await atTheLine(n)
        n.server.kill("home")
        let f = n.f, start = n.clock.now
        n.server["home"].onRenewal = { [server = n.server] in
            guard server["home"].renewals == 1 else { return }
            server["home"].access = ["at-home-9"]
            server["home"].refresh = ["rt-home-9"]
            try? f.save("home", login: Fixture.login("home-9", expiresIn: 8 * 3600, from: start), id: AccountID("home"))
        }
        await n.service.tick()
        #expect(n.active == "home" && n.server["home"].renewals == 2 && n.failures.isEmpty)
        #expect(n.live?.refreshToken == "rt-home-2")
    }

    @Test func aTokenRenewedAMomentAgoIsNotRenewedAgain() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        await n.service.requestSwitch(to: AccountID("home"))
        await n.service.requestSwitch(to: AccountID("work"))
        n.clock.advance(20 * 60)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "home" && n.server["home"].renewals == 1)
        await n.service.requestSwitch(to: AccountID("work"))
        n.clock.advance(20 * 60)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "home" && n.server["home"].renewals == 2)
    }

    /// The new token could not be kept: it is not used, the spent one neither, and it is written when the vault takes it.
    @Test func aSuccessorThatCannotBeKeptIsNotSwitchedTo() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.f.vaultKeychain.failWrites(.interactionNotAllowed)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "work" && n.live?.accessToken == "at-work" && n.failures.map(\.reason) == ["keychain"])
        n.f.vaultKeychain.failWrites(nil)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "home" && n.live?.refreshToken == "rt-home-2" && n.server["home"].renewals == 1)
    }

    /// Its keychain item fails all night: the next account is used, and the history says it once though home reads well.
    @Test func aVaultThatFailsForOneAccountIsWrittenOnce() async throws {
        let n = try Night(expiresIn: 24 * 3600)
        defer { n.remove() }
        await atTheLine(n)
        n.f.vaultKeychain.failWrites(.interactionNotAllowed)
        await n.run(for: 6 * 3600)
        #expect(n.active == "work" && n.switches.isEmpty)
        #expect(n.failures == [.init(to: "home", reason: "keychain"), .init(to: "side", reason: "keychain")])
        n.f.vaultKeychain.failWrites(nil)
        await n.run(for: 1200)
        #expect(n.active == "home" && n.failures.count == 2)
    }

    @Test func aSealedLoginIsPassedOverWithoutARenewal() async throws {
        let n = try Night()
        defer { n.remove() }
        try n.f.save("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: n.clock.now, extra: ["wasSealed": true]), id: AccountID("home"))
        await atTheLine(n)
        await n.service.tick()
        #expect(n.active == "side" && n.server["home"].renewals == 0)
        #expect(n.failures == [.init(to: "home", reason: "unsupportedStorage")])
    }

    /// A long-lived token has no renewal: the server is asked with it.
    @Test func aLongLivedTokenIsAskedOnce() async throws {
        func save(_ n: Night) throws {
            try n.f.save("home", login: ClaudeCredential(text: #"{"claudeAiOauth":{"accessToken":"at-home","subscriptionType":"max"}}"#), id: AccountID("home"))
        }
        let good = try Night()
        defer { good.remove() }
        try save(good)
        await atTheLine(good)
        await good.service.tick()
        #expect(good.active == "home" && good.live?.accessToken == "at-home" && good.server["home"].renewals == 0)
        let refused = try Night()
        defer { refused.remove() }
        try save(refused)
        await atTheLine(refused)
        refused.server.refuseAccess("home")
        await refused.service.tick()
        #expect(refused.active == "side" && !refused.account("home").needsSignIn && refused.failures == [.init(to: "home", reason: "server")])
    }

    /// The token endpoint fails and the access token works: that is proof enough.
    @Test func theAccessTokenProvesItWhenItCannotBeRenewed() async throws {
        let n = try Night()
        defer { n.remove() }
        await atTheLine(n)
        n.server["home"].tokenAlways = Self.serverError
        await n.service.tick()
        #expect(n.active == "home" && n.live?.accessToken == "at-home" && n.server["home"].renewals == 1)
    }

    /// Offline an automatic switch has no proof and changes nothing.
    @Test func offlineNothingSwitchesByItself() async throws {
        let n = try Night()
        defer { n.remove() }
        await atTheLine(n)
        await n.service.tick()
        #expect(n.active == "home")
        n.server["home"].five = 95
        n.clock.advance(400)
        n.server["side"].onRenewal = { [server = n.server] in server.isOffline = true }
        // Work was just left and is full; side is asked and the connection goes.
        await n.service.tick()
        #expect(n.active == "home" && n.failures == [.init(to: "side", reason: "network")])
    }

    // MARK: the second try and the wait

    @Test func theSecondTryComesAfterAShortPause() async throws {
        let notes = Notes()
        let n = try Night { $0.sleep = { notes.add($0) } }
        defer { n.remove() }
        await atTheLine(n)
        n.server["home"].down = 500
        await n.service.tick()
        #expect(n.active == "side" && notes.pauses == [2])
    }

    @Test func aLongRetryAfterSkipsTheSecondTryAndIsKept() async throws {
        let notes = Notes()
        let n = try Night { $0.sleep = { notes.add($0) } }
        defer { n.remove() }
        await atTheLine(n)
        n.server["side"].down = 500
        n.server.refuseAccess("home")
        n.server["home"].tokenAlways = .init(status: 429, json: "{}", headers: ["Retry-After": "300"])
        await n.service.tick()
        #expect(n.active == "work" && n.server["home"].renewals == 1 && notes.pauses == [2])
        n.server["home"].tokenAlways = nil
        await n.run(for: 290)
        #expect(n.active == "work" && n.server["home"].renewals == 1)
        await n.run(for: 60)
        #expect(n.active == "home")
    }

    /// Auto-switch turned off while it waits for the second try: nothing more is asked, switched or written.
    @Test func turnedOffDuringThePauseItStops() async throws {
        final class Off: @unchecked Sendable { @MainActor var service: AccountService? }
        let off = Off()
        let n = try Night { $0.sleep = { _ in await MainActor.run { off.service?.setAutoSwitch(false) } } }
        defer { n.remove() }
        off.service = n.service
        await atTheLine(n)
        n.server["home"].down = 500
        await n.service.tick()
        #expect(n.active == "work" && n.server["home"].renewals == 1 && n.server["side"].renewals == 0)
        #expect(n.service.history.isEmpty && n.service.notice == nil && n.service.activity == .idle)
        off.service = nil
    }

    /// The server takes no access token of anybody, though it renews them all: it stays where it is, calmly.
    @Test func whenEveryTokenIsRefusedItStays() async throws {
        let n = try Night(expiresIn: 24 * 3600)
        defer { n.remove() }
        await n.service.tick()
        for name in n.names { n.server[name].usageAlways = FakeServer.refused }
        await n.run(for: 1800)
        // Each login was left for the next one that had not been refused yet, and none was gone back to.
        #expect(n.switches == [.init(to: "home", trigger: "loginRefused"), .init(to: "side", trigger: "loginRefused")])
        let before = (n.switches.count, n.names.map { n.server.asked($0) })
        await n.run(for: 6 * 3600)
        #expect(n.switches.count == before.0 && n.names.allSatisfy { !n.account($0).needsSignIn })
        for (name, asked) in zip(n.names, before.1) { #expect(n.server.asked(name) - asked <= 6 * 12, "\(name): \(n.server.asked(name) - asked)") }
    }

    // MARK: what is said

    @Test func oneNoticeForTheSwitchAndTheAccountPassedOver() async throws {
        let n = try Night()
        defer { n.remove() }
        await atTheLine(n)
        n.server.kill("home")
        var events: [AccountService.Event] = [], lines: [String] = []
        n.service.onEvent = { events.append($0) }
        n.service.onTrace = { lines.append($0) }
        await n.service.tick()
        let work = AccountID("work"), home = AccountID("home"), side = AccountID("side")
        #expect(n.service.notice == .switched(from: work, to: side, trigger: .fiveHour, signedOut: [home]))
        #expect(events == [.switched(from: work, to: side, trigger: .fiveHour, signedOut: [home])])
        #expect(lines.contains("switch to #2 failed (needsSignIn), going on to #3"))
        #expect(!lines.contains { l in n.names.contains { l.contains($0) } })
    }

    @Test func nobodyUsableIsSaidOnce() async throws {
        let n = try Night()
        defer { n.remove() }
        await atTheLine(n)
        n.server.kill("home")
        n.server["side"].down = 500
        var events: [AccountService.Event] = []
        n.service.onEvent = { events.append($0) }
        await n.service.tick()
        let home = AccountID("home"), side = AccountID("side")
        #expect(n.service.notice == .noneUsable(signedOut: [home]) && events == [.switchFailed(side)])
        n.service.dismissNotice()
        await n.run(for: 3600)
        #expect(n.service.notice == nil)
        #expect(events.count > 1 && events.dropFirst().allSatisfy { $0 == .switchFailed(side, again: true) })
    }

    /// A login that died is left, and found dead at the next reading: one notice says both.
    @Test func theDeadLoginLeftIsSaidWithTheSwitch() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        await n.service.tick()
        let work = AccountID("work"), home = AccountID("home")
        #expect(n.service.notice == .switched(from: work, to: home, trigger: .loginRefused))
        await n.service.tick()
        #expect(n.service.notice == .switched(from: work, to: home, trigger: .loginRefused, signedOut: [work]))
    }

    /// A switch by hand says nothing of what an earlier pass found.
    @Test func byHandOnlyTheSwitchIsSaid() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.service.notice == .needsSignIn(AccountID("home")))
        await n.service.requestSwitch(to: AccountID("side"))
        #expect(n.service.notice == .switched(from: AccountID("work"), to: AccountID("side"), trigger: .manual))
    }

    // MARK: signing in again

    /// Claude Code had given the active account's login up: signing in again in Zembil puts the new one in its place.
    @Test func signingInAgainRevivesTheActiveAccount() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        await n.service.tick()
        #expect(n.account("work").needsSignIn)
        _ = try #require(n.service.beginSignIn())
        // What the sign-in leaves behind.
        n.server["work"].access = ["at-work-7"]
        n.server["work"].refresh = ["rt-work-7"]
        let s = ScratchSignIn(directory: n.f.root.appendingPathComponent("sign-in"), keychain: n.f.claudeKeychain, userName: "tester")
        try n.f.claudeKeychain.write(Fixture.login("work-7", expiresIn: 8 * 3600, from: n.clock.now).data, service: s.keychainService, account: "tester")
        try Fixture.config(oauthAccount: Fixture.oauthAccount("work")).write(to: s.directory.appendingPathComponent(".claude.json"))
        #expect(await n.service.finishSignIn() == AccountID("work"))
        #expect(n.live?.refreshToken?.isEmpty == false && n.service.notice == .refreshed(AccountID("work")))
        await n.service.tick()
        #expect(n.active == "work" && !n.account("work").needsSignIn && n.account("work").fetch.lastError == nil)
        #expect(n.switches.isEmpty)
    }

    /// "Save current login" with a login Claude Code gave up: the saved copy that can renew stays.
    @Test func savingAGivenUpLoginKeepsTheSavedCopy() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        try n.claudeGivesUp("work")
        await n.service.addCurrentLogin()
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work")
        #expect(n.account("work").needsSignIn && n.service.notice == .needsSignIn(AccountID("work")))
    }
}
