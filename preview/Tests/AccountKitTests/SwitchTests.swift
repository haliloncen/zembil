import Foundation
import Testing
@testable import AccountKit

@Suite("Accounts: the switch transaction")
struct SwitchTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let work = AccountID("work"), home = AccountID("home")

    var saved: [Account] {
        [Account(id: work, name: "Work", identity: Fixture.identity("work")), Account(id: home, name: "Personal", identity: Fixture.identity("home"))]
    }

    /// Claude Code signed in as work (rotated since it was saved), home kept in the vault.
    func scene() throws -> Fixture {
        let f = Fixture()
        let liveWork = Fixture.login("work-rotated", from: now, extra: ["mcpOAuth": ["srv": "live"]])
        try f.signIn("work", login: liveWork)
        try f.save("work", login: Fixture.login("work", from: now), id: work)
        try f.save("home", login: Fixture.login("home", from: now, extra: ["mcpOAuth": ["srv": "old"]]), id: home)
        return f
    }

    @Test func switchesAndBacksUpTheLoginItLeaves() throws {
        let f = try scene()
        defer { f.remove() }
        let configBefore = try Data(contentsOf: f.home.globalConfig)
        let outcome = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        #expect(outcome.from == work && outcome.to == home && outcome.backup == .updated && outcome.rescued == nil && !outcome.alreadyActive)

        let live = try #require(f.liveLogin())
        #expect(live.accessToken == "at-home")
        // The Mac's MCP sign-ins came along from the login that was replaced.
        #expect((live.object?["mcpOAuth"] as? [String: String])?["srv"] == "live")
        #expect(try f.liveIdentity()?.email == "home@example.com")
        // Work's newest copy (rotated by Claude Code) is in the vault now.
        #expect(try f.vault.read(work)?.login.accessToken == "at-work-rotated")

        // Only the oauthAccount value of the config changed.
        let configAfter = try Data(contentsOf: f.home.globalConfig)
        let a = try #require(try JSONSplice.range(of: "oauthAccount", in: configBefore)), b = try #require(try JSONSplice.range(of: "oauthAccount", in: configAfter))
        #expect(configBefore.prefix(a.lowerBound) == configAfter.prefix(b.lowerBound))
        #expect(configBefore.suffix(from: a.upperBound) == configAfter.suffix(from: b.upperBound))
        // No lock left behind.
        for lock in [f.home.refreshLock, f.home.storageWriteLock, f.home.legacyLock, f.home.configLock] { #expect(!FileManager.default.fileExists(atPath: lock.path)) }
    }

    @Test func andBackAgain() throws {
        let f = try scene()
        defer { f.remove() }
        _ = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        let back = try f.switcher.perform(.init(target: work, saved: saved, now: now))
        #expect(back.from == home && back.backup == .updated)
        #expect(f.liveLogin()?.accessToken == "at-work-rotated")
        #expect(try f.liveIdentity()?.accountUUID == "uuid-work")
    }

    @Test func aLoginThatBelongsToNoSavedAccountIsKept() throws {
        let f = try scene()
        defer { f.remove() }
        try f.signIn("stranger", login: Fixture.login("stranger", from: now))
        let outcome = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        let name = try #require(outcome.rescued)
        #expect(outcome.from == nil)
        #expect(try f.vault.readRescued(name)?.login.accessToken == "at-stranger")
        #expect(f.liveLogin()?.accessToken == "at-home")
    }

    @Test func theProfileEndpointOverrulesTheConfig() throws {
        let f = try scene()
        defer { f.remove() }
        // The config says work, but the token is someone else's (a /login landed between the two writes).
        try f.claudeKeychain.write(Fixture.login("other", from: now).data, service: ClaudeHome.keychainService, account: "tester")
        let outcome = try f.switcher.perform(.init(target: home, saved: saved, liveOwnerUUID: "uuid-other", now: now))
        #expect(outcome.rescued != nil && outcome.from == nil)
        // Work's stored copy was not overwritten with a stranger's token.
        #expect(try f.vault.read(work)?.login.accessToken == "at-work")
    }

    @Test func theLineageFindsTheOwnerWhateverTheConfigSays() throws {
        let f = try scene()
        defer { f.remove() }
        // Live holds home's exact stored login while the config still names work.
        try f.claudeKeychain.write(Fixture.login("home", from: now, extra: ["mcpOAuth": ["srv": "old"]]).data, service: ClaudeHome.keychainService, account: "tester")
        let outcome = try f.switcher.perform(.init(target: work, saved: saved, now: now))
        #expect(outcome.from == home && outcome.backup == .unchanged)
        #expect(f.liveLogin()?.accessToken == "at-work")
    }

    @Test func switchingToTheLiveAccountChangesNothingLive() throws {
        let f = try scene()
        defer { f.remove() }
        let before = try #require(f.liveLogin())
        let outcome = try f.switcher.perform(.init(target: work, saved: saved, now: now))
        #expect(outcome.alreadyActive && outcome.backup == .updated)
        #expect(f.liveLogin() == before)
    }

    @Test func refusesAnEmptyLiveLogin() throws {
        let f = try scene()
        defer { f.remove() }
        try f.claudeKeychain.write(Data("  ".utf8), service: ClaudeHome.keychainService, account: "tester")
        let vaultBefore = try f.vault.read(work)
        #expect(throws: AccountSwitcher.Failure.liveEmpty) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        #expect(try f.vault.read(work) == vaultBefore)
    }

    @Test func refusesWhenTheKeychainCannotBeRead() throws {
        let f = try scene()
        defer { f.remove() }
        f.claudeKeychain.failReads(.interactionNotAllowed)
        #expect(throws: AccountSwitcher.Failure.liveUnreadable(.keychain(.interactionNotAllowed))) {
            try f.switcher.perform(.init(target: home, saved: saved, now: now))
        }
        #expect(try f.liveIdentity()?.email == "work@example.com")
    }

    @Test func aFailureAfterTheLoginWasWrittenPutsEverythingBack() throws {
        let f = try scene()
        defer { f.remove() }
        let liveBefore = f.liveLogin(), configBefore = try Data(contentsOf: f.home.globalConfig)
        for step in [AccountSwitcher.Step.credentialWritten, .configWritten] {
            var s = f.switcher
            s.afterStep = { if $0 == step { throw CocoaError(.fileWriteUnknown) } }
            #expect(throws: AccountSwitcher.Failure.rolledBack(step)) { try s.perform(.init(target: home, saved: saved, now: now)) }
            #expect(f.liveLogin() == liveBefore)
            #expect(try Data(contentsOf: f.home.globalConfig) == configBefore)
        }
        // The backup of the departing login is the one step that stays: it is that account's newest copy.
        #expect(try f.vault.read(work)?.login.accessToken == "at-work-rotated")
    }

    @Test func aFailedKeychainWriteChangesNothing() throws {
        let f = try scene()
        defer { f.remove() }
        let configBefore = try Data(contentsOf: f.home.globalConfig)
        f.claudeKeychain.failWrites(.denied)
        #expect(throws: AccountSwitcher.Failure.rolledBack(nil)) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        #expect(try Data(contentsOf: f.home.globalConfig) == configBefore)
    }

    @Test func theCredentialsFileIsRewrittenOnlyWhenItExists() throws {
        let f = try scene()
        defer { f.remove() }
        _ = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        #expect(!FileManager.default.fileExists(atPath: f.home.credentialsFile.path))

        try Data("{}".utf8).write(to: f.home.credentialsFile)
        _ = try f.switcher.perform(.init(target: work, saved: saved, now: now))
        #expect(ClaudeCredential(try Data(contentsOf: f.home.credentialsFile)).accessToken == "at-work-rotated")
        let perms = try FileManager.default.attributesOfItem(atPath: f.home.credentialsFile.path)[.posixPermissions] as? NSNumber
        #expect(perms != nil)
    }

    @Test func fileOnlyLogin() throws {
        let f = try scene()
        defer { f.remove() }
        // No keychain item: Claude Code keeps the login in the file.
        let live = try #require(f.liveLogin())
        try f.claudeKeychain.delete(service: ClaudeHome.keychainService, account: "tester")
        try live.data.write(to: f.home.credentialsFile)
        _ = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        #expect(ClaudeCredential(try Data(contentsOf: f.home.credentialsFile)).accessToken == "at-home")
        #expect(f.liveLogin() == nil)
    }

    @Test func waitsForClaudeCodesLockThenGivesUp() throws {
        let f = try scene()
        defer { f.remove() }
        try FileManager.default.createDirectory(at: f.home.legacyLock, withIntermediateDirectories: false)
        #expect(throws: AccountSwitcher.Failure.busy(".claude.lock")) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        // The lock it did take first is released again; the held one is left alone.
        #expect(!FileManager.default.fileExists(atPath: f.home.refreshLock.path))
        #expect(FileManager.default.fileExists(atPath: f.home.legacyLock.path))
        #expect(f.liveLogin()?.accessToken == "at-work-rotated")
    }

    @Test func takesOverALockItsHolderLeftBehind() throws {
        let f = try scene()
        defer { f.remove() }
        try FileManager.default.createDirectory(at: f.home.configLock, withIntermediateDirectories: false)
        let old = Date().addingTimeInterval(-30)
        try FileManager.default.setAttributes([.modificationDate: old], ofItemAtPath: f.home.configLock.path)
        _ = try f.switcher.perform(.init(target: home, saved: saved, now: now))
        #expect(f.liveLogin()?.accessToken == "at-home")
        #expect(!FileManager.default.fileExists(atPath: f.home.configLock.path))
    }

    @Test func aTargetWithoutAStoredLoginIsRefused() throws {
        let f = try scene()
        defer { f.remove() }
        #expect(throws: AccountSwitcher.Failure.targetMissing) {
            try f.switcher.perform(.init(target: AccountID("ghost"), saved: saved, now: now))
        }
    }

    @Test func aSignInLeavesALoginToCollect() throws {
        let f = Fixture()
        defer { f.remove() }
        let s = ScratchSignIn(directory: f.root.appendingPathComponent("sign-in"), keychain: f.claudeKeychain, userName: "tester")
        try s.prepare()
        #expect(s.environment.set["CLAUDE_CONFIG_DIR"] == s.directory.path)
        #expect(throws: ScratchSignIn.Failure.noLogin) { try s.collect() }
        // What `claude auth login` leaves behind.
        try f.claudeKeychain.write(Fixture.login("third", from: now).data, service: s.keychainService, account: "tester")
        try Fixture.config(oauthAccount: Fixture.oauthAccount("third")).write(to: s.directory.appendingPathComponent(".claude.json"))
        let got = try s.collect()
        #expect(got.identity.email == "third@example.com" && got.login.accessToken == "at-third")
        try s.cleanUp()
        #expect(f.claudeKeychain.value(service: s.keychainService, account: "tester") == nil)
        #expect(!FileManager.default.fileExists(atPath: s.directory.path))
        // The live login was never touched.
        #expect(f.liveLogin() == nil)
    }
}
