import Foundation
import Testing
@testable import AccountKit

/// The switch by hand tells what became of it, for an app that asks from outside. The switch itself is the menu's.
@MainActor
@Suite("Accounts: what became of a switch by hand")
struct SwitchByHandTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Two saved accounts on a made-up server, Claude Code signed in as work.
    func scene(swapTool: Bool = false, expiresIn: TimeInterval = 8 * 3600) async throws -> (f: Fixture, s: AccountService, server: FakeServer, clock: TestClock, work: AccountID, home: AccountID) {
        let f = Fixture(), clock = TestClock(start), server = FakeServer(["work", "home"])
        f.transport.answer { [server] in server.answer($0) }
        let s = AccountService(environment: f.environment(swapTool: swapTool, clock: clock.closure))
        s.setEnabled(true)
        s.stop()
        try f.signIn("home", login: Fixture.login("home", expiresIn: expiresIn, from: clock.now))
        let home = try #require(await s.addCurrentLogin())
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        let work = try #require(await s.addCurrentLogin())
        return (f, s, server, clock, work, home)
    }

    @Test func switchedOnceThenAlready() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .switched)
        #expect(try c.f.liveIdentity()?.email == "home@example.com")
        #expect(c.s.activeID == c.home)
        // The history and the notice are the menu's.
        #expect(c.s.notice == .switched(from: c.work, to: c.home, trigger: .manual))
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .already)
    }

    @Test func looksAtWhoIsSignedInNow() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        // The person signed in as home in Claude Code itself since Zembil last looked.
        try c.f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: c.clock.now))
        #expect(c.s.activeID == c.work)
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .already)
        #expect(c.s.activeID == c.home)
        // And back to work there: Zembil remembers home, but home is not in use, so asking for it is a switch.
        try c.f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: c.clock.now))
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .switched)
        #expect(try c.f.liveIdentity()?.email == "home@example.com")
    }

    @Test func refusalsHaveTheirOwnAnswerAndChangeNothing() async throws {
        let c = try await scene(expiresIn: 60)
        defer { c.f.remove() }
        #expect(await c.s.switchByHand(to: AccountID("nobody"), looksFirst: true) == .noAccount)
        c.clock.advance(3600)
        c.server.isOffline = true
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .offline)
        c.server.isOffline = false
        c.server.kill("home")
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .needsSignIn)
        // Known now: the second question does not ask the server again.
        let asked = c.f.transport.sent.count
        #expect(await c.s.switchByHand(to: c.home) == .needsSignIn)
        #expect(c.f.transport.sent.count == asked)
        #expect(try c.f.liveIdentity()?.email == "work@example.com")
        #expect(c.f.liveLogin()?.accessToken == "at-work")
        c.s.setEnabled(false)
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .off)
    }

    /// Zembil remembers work; the person is home by now and the keychain does not answer.
    @Test func whatCannotBeReadIsNotCalledAlready() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        try c.f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: c.clock.now))
        c.f.claudeKeychain.failReads(.timedOut)
        #expect(await c.s.look() == false)
        #expect(await c.s.switchByHand(to: c.work, looksFirst: true) == .failed(.keychain))
        c.f.claudeKeychain.failReads(nil)
        #expect(await c.s.switchByHand(to: c.work, looksFirst: true) == .switched)
    }

    /// Only the config still names work: Claude Code has no login.
    @Test func signedOutIsNotAlready() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        #expect(c.s.accountInUse == c.work)
        try c.f.claudeKeychain.delete(service: ClaudeHome.keychainService, account: "tester")
        #expect(await c.s.look())
        #expect(c.s.activeID == c.work)
        #expect(c.s.accountInUse == nil)
        #expect(await c.s.switchByHand(to: c.work, looksFirst: true) == .needsSignIn)
        #expect(await c.s.switchByHand(to: c.home, looksFirst: true) == .switched)
        #expect(c.s.accountInUse == c.home)
    }

    @Test func anotherToolIsSaid() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        c.s.setSwapToolForTesting(true)
        #expect(await c.s.switchByHand(to: c.home) == .swapTool)
        #expect(try c.f.liveIdentity()?.email == "work@example.com")
    }

    /// Claude Code holds its login's lock: nothing is written, and the asker hears "busy".
    @Test func claudesOwnLockIsBusy() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        let lock = c.f.root.appendingPathComponent(".claude/.oauth_refresh.lock")
        try FileManager.default.createDirectory(at: lock, withIntermediateDirectories: true)
        #expect(await c.s.switchByHand(to: c.home) == .busy)
        #expect(try c.f.liveIdentity()?.email == "work@example.com")
        try FileManager.default.removeItem(at: lock)
        #expect(await c.s.switchByHand(to: c.home) == .switched)
    }

    /// Two at once (the menu and another app, or auto-switch): one goes, the other is told.
    @Test func twoAtOnceAreOneSwitch() async throws {
        let c = try await scene()
        defer { c.f.remove() }
        let s = c.s, home = c.home
        async let first = s.switchByHand(to: home, looksFirst: true)
        async let second = s.switchByHand(to: home, looksFirst: true)
        let ends = await [first, second]
        #expect(ends.contains(.switched))
        #expect(ends.contains(.busy) || ends.contains(.already))
        #expect(c.s.history.filter { if case .switched = $0.event { true } else { false } }.count == 1)
        #expect(try c.f.liveIdentity()?.email == "home@example.com")
    }
}
