import Foundation
import Testing
@testable import AccountKit

/// What comes after a login died (the review of fix/accounts-next-account): the loop rests, the login Claude Code holds is
/// never renewed, a new sign-in is not lost, and what the person does meanwhile holds.
@MainActor
@Suite("Accounts: after a dead login")
struct AfterADeadLoginTests {
    /// Every 3 minutes a reading of the active account, the saved ones and their retries between them: far below this.
    static let passesAnHour = 60

    // MARK: the loop rests

    /// The owner's night, then the rest of it: home waits for the person, and nothing hurries because of it.
    @Test func afterTheOwnersNightTheLoopRests() async throws {
        let n = try Night(expiresIn: 24 * 3600)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.server["work"].five = 93
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "side" && n.account("home").needsSignIn)
        await n.run(for: 1800)
        for _ in 0 ..< 3 {
            let passes = await n.run(for: 3600)
            #expect(passes <= Self.passesAnHour, "\(passes) passes in an hour")
        }
        // Signed in again it is read at once.
        try await n.signInAgain("home", 7)
        await n.service.tick()
        #expect(!n.account("home").needsSignIn && n.account("home").usage?.fetchedAt == n.clock.now)
    }

    /// Given up by Claude Code, and nothing to switch to.
    @Test func afterAGivenUpLoginTheLoopRests() async throws {
        let n = try Night(auto: false, expiresIn: 24 * 3600)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        n.clock.advance(60)
        await n.service.tick()
        #expect(n.active == "work" && n.account("work").needsSignIn)
        await n.run(for: 1800)
        let passes = await n.run(for: 3600)
        #expect(passes <= Self.passesAnHour, "\(passes) passes in an hour")
    }

    /// Only the active account is read while claude-swap runs: the others' times pass by.
    @Test func whileClaudeSwapRunsTheLoopRests() async throws {
        final class Swap: SwapToolDetecting, @unchecked Sendable {
            var running = false
            func isRunning() -> Bool { running }
        }
        let swap = Swap()
        let n = try Night(expiresIn: 24 * 3600) { $0.swapTool = swap }
        defer { n.remove() }
        await n.service.tick()
        swap.running = true
        await n.run(for: 1800)
        let asked = n.server.asked("home")
        let passes = await n.run(for: 3600)
        #expect(passes <= Self.passesAnHour && n.server.asked("home") == asked, "\(passes) passes in an hour")
        // Gone again: they are read at once.
        swap.running = false
        await n.service.tick()
        #expect(n.account("home").usage?.fetchedAt == n.clock.now)
    }

    /// The plan is asked for with the passes, so a loop that hurries floods the profile endpoint while the server fails.
    @Test func theProfileIsAskedCalmlyWithADeadAccountSaved() async throws {
        let n = try Night(expiresIn: 48 * 3600)
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.server["work"].five = 93
        n.server["work"].fiveReset = n.clock.now.addingTimeInterval(40 * 3600)
        n.clock.advance(200)
        await n.service.tick()
        await n.run(for: 5.9 * 3600)
        n.server[try #require(n.active)].down = 500
        func profiles() -> Int { n.f.transport.sent.count { $0.path == "/api/oauth/profile" } }
        let before = profiles()
        await n.run(for: 3600)
        #expect(profiles() - before <= Self.passesAnHour, "\(profiles() - before) questions in an hour")
    }

    // MARK: Claude Code's own login

    /// The keychain tool gives no answer at launch, so nobody knows that work is the live one: its login is about to run
    /// out, or the server refuses it. Renewing it would spend the refresh token that Claude Code holds.
    @Test(arguments: [true, false])
    func aLoginThatMayBeLiveIsNotRenewed(nearItsEnd: Bool) async throws {
        let n = try Night(expiresIn: nearItsEnd ? 300 : 8 * 3600)
        defer { n.remove() }
        if !nearItsEnd { n.server.refuseAccess("work") }
        n.f.claudeKeychain.failReads(.timedOut)
        await n.service.tick()
        #expect(n.active == nil && n.names.allSatisfy { n.server[$0].renewals == 0 })
        #expect(!n.account("work").needsSignIn && n.live?.refreshToken == "rt-work")
        // It answers again: work is the live one, and the others are renewed as they need it.
        n.f.claudeKeychain.failReads(nil)
        // (Refused, it would be left at the second look; that is another matter.)
        await n.run(for: nearItsEnd ? 600 : 60)
        #expect(n.active == "work" && n.server["work"].renewals == 0 && n.live?.refreshToken == "rt-work")
        #expect(n.account("home").fetch.lastError == nil)
    }

    /// Nor before a switch by hand: nothing is spent for a switch that cannot be made.
    @Test func noRenewalForASwitchWhileTheLiveLoginCannotBeRead() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        n.f.claudeKeychain.failReads(.timedOut)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "work" && n.server["home"].renewals == 0 && n.failures == [.init(to: "home", reason: "keychain")])
        n.f.claudeKeychain.failReads(nil)
        await n.service.requestSwitch(to: AccountID("home"))
        #expect(n.active == "home" && n.server["home"].renewals == 1)
    }

    // MARK: signing in again

    /// Claude Code rests, so its dead login is not given up, only refused (once or twice), and nobody else has room. The new
    /// login takes its place at once: left in the vault, the dead one would be backed up over it at the next switch.
    @Test(arguments: [1, 2])
    func aNewSignInOfARefusedActiveAccountIsNotLost(refusals: Int) async throws {
        let n = try Night(["work", "home"])
        defer { n.remove() }
        n.server["home"].five = 100
        n.server["home"].fiveReset = n.clock.now.addingTimeInterval(4 * 3600)
        await n.service.tick()
        n.server.kill("work")
        n.clock.advance(200)
        n.clock.advance(await n.service.tick())
        if refusals == 2 { await n.run(for: 600) }
        #expect(n.active == "work" && !n.account("work").needsSignIn && n.account("work").fetch.lastError == .unauthorized)
        try await n.signInAgain("work", 7)
        // The pair it signed in with, renewed once as every login that Claude Code is given.
        #expect(n.live?.refreshToken == "rt-work-8" && n.service.notice == .refreshed(AccountID("work")))
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work-8")
        n.server["home"].five = 0
        n.server["home"].fiveReset = nil
        await n.run(for: 5 * 3600)
        #expect(n.active == "work" && !n.account("work").needsSignIn && n.account("work").fetch.lastError == nil)
        #expect(n.switches.isEmpty && n.signInNeeded.isEmpty)
    }

    /// Claude Code gave the login up: signing in again in Zembil puts the new one in its place, whether a pass saw it already
    /// or it happened after the last one.
    @Test(arguments: [true, false])
    func signingInAgainRevivesALoginClaudeCodeGaveUp(seenByAPass: Bool) async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        try n.claudeGivesUp("work")
        if seenByAPass {
            await n.service.tick()
            #expect(n.account("work").needsSignIn)
        }
        try await n.signInAgain("work", 7)
        #expect(n.live?.refreshToken == "rt-work-8" && n.service.notice == .refreshed(AccountID("work")))
        await n.service.tick()
        #expect(n.active == "work" && !n.account("work").needsSignIn && n.account("work").fetch.lastError == nil)
        #expect(n.switches.isEmpty)
    }

    /// A login that works is Claude Code's own: a second sign-in of the same account only refreshes the saved copy.
    @Test func aWorkingLoginStaysWhereItIs() async throws {
        let n = try Night(auto: false)
        defer { n.remove() }
        await n.service.tick()
        let writes = n.f.claudeKeychain.value(service: ClaudeHome.keychainService, account: "tester")
        try await n.signInAgain("work", 7)
        #expect(n.f.claudeKeychain.value(service: ClaudeHome.keychainService, account: "tester") == writes)
        #expect(n.service.notice == .refreshed(AccountID("work")))
    }

    /// A saved account whose login was found dead, then signed in to with Claude Code's own `/login`: read again, so
    /// auto-switch knows its usage.
    @Test func aDeadSavedAccountSignedInToInClaudeCodeIsReadAgain() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.clock.advance(1000)
        await n.service.tick()
        #expect(n.account("home").needsSignIn && n.account("home").fetch.lastError == .needsSignIn)
        try n.claudeSignsIn("home", 7)
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "home" && !n.account("home").needsSignIn)
        #expect(n.account("home").fetch.lastError == nil && n.account("home").usage?.fetchedAt == n.clock.now)
    }

    /// The same with "Save current login" before any pass saw it.
    @Test func aDeadSavedAccountSavedAgainIsReadAgain() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("home")
        n.clock.advance(1000)
        await n.service.tick()
        try n.claudeSignsIn("home", 7)
        await n.service.addCurrentLogin()
        n.clock.advance(200)
        await n.service.tick()
        #expect(n.active == "home" && n.account("home").usage?.fetchedAt == n.clock.now)
    }

    // MARK: what the person does while the target is proven

    /// `/logout` while home is asked for its new token: Claude Code stays signed out, and nothing is called a failure.
    @Test func aSignOutDuringTheProofHolds() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["work"].five = 93
        n.clock.advance(200)
        n.server["home"].onRenewal = { [f = n.f] in
            try? f.claudeKeychain.delete(service: ClaudeHome.keychainService, account: "tester")
            try? Fixture.config(oauthAccount: nil).write(to: f.home.globalConfig)
        }
        await n.service.tick()
        #expect(n.live == nil && n.switches.isEmpty && n.failures.isEmpty && n.service.notice == nil)
        #expect(n.service.activity == .idle)
        let passes = await n.run(for: 3600)
        #expect(n.live == nil && n.active == nil && n.switches.isEmpty && passes <= Self.passesAnHour)
    }

    /// `/login` as another account meanwhile: the person's choice.
    @Test func aLoginAsAnotherAccountDuringTheProofHolds() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["work"].five = 93
        n.clock.advance(200)
        n.server["home"].onRenewal = { [f = n.f, server = n.server, now = n.clock.now] in try? f.claudeSignsIn("side", 7, server, at: now) }
        await n.service.tick()
        await n.run(for: 1800)
        #expect(n.active == "side" && n.live?.refreshToken == "rt-side-7" && n.switches.isEmpty && n.failures.isEmpty)
    }

    /// The refused account is signed in to again meanwhile: its login works, so there is nothing to leave.
    @Test func aNewLoginOfTheRefusedAccountDuringTheProofHolds() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server.kill("work")
        try n.claudeGivesUp("work")
        n.server["home"].onRenewal = { [f = n.f, server = n.server, now = n.clock.now] in try? f.claudeSignsIn("work", 9, server, at: now) }
        n.clock.advance(60)
        await n.service.tick()
        await n.run(for: 1800)
        #expect(n.active == "work" && n.live?.refreshToken == "rt-work-9" && n.switches.isEmpty && n.failures.isEmpty)
        #expect(!n.account("work").needsSignIn)
    }

    /// Claude Code renewing its own login meanwhile changes nothing: work is at its line all the same.
    @Test func aRenewalByClaudeCodeDuringTheProofHoldsNothingBack() async throws {
        let n = try Night()
        defer { n.remove() }
        await n.service.tick()
        n.server["work"].five = 93
        n.clock.advance(200)
        n.server["home"].onRenewal = { [f = n.f, server = n.server, now = n.clock.now] in try? f.claudeSignsIn("work", 9, server, at: now) }
        await n.service.tick()
        #expect(n.active == "home" && n.switches == [.init(to: "home", trigger: "fiveHour")])
        // Its newest login was kept.
        #expect(try n.f.vault.read(AccountID("work"))?.login.refreshToken == "rt-work-9")
    }
}
