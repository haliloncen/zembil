import Foundation
import Testing
@testable import AccountKit

/// What newer Claude Code versions add to their login storage: a lock while they save tokens, and sealed or split
/// logins. Zembil takes the lock and does not touch a login it cannot read the shape of.
@Suite("Accounts: Claude Code's newer storage")
struct StorageTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let work = AccountID("work"), home = AccountID("home")

    var saved: [Account] {
        [Account(id: work, name: "Work", identity: Fixture.identity("work")), Account(id: home, name: "Personal", identity: Fixture.identity("home"))]
    }

    func scene(live: ClaudeCredential? = nil, target: ClaudeCredential? = nil) throws -> Fixture {
        let f = Fixture()
        try f.signIn("work", login: live ?? Fixture.login("work", from: now))
        try f.save("work", login: Fixture.login("work", from: now), id: work)
        try f.save("home", login: target ?? Fixture.login("home", from: now), id: home)
        return f
    }

    @Test func waitsForTheTokenStoreLockToo() throws {
        let f = try scene()
        defer { f.remove() }
        try FileManager.default.createDirectory(at: f.home.storageWriteLock, withIntermediateDirectories: false)
        #expect(throws: AccountSwitcher.Failure.busy(".storage-write.lock")) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        // The lock taken before it is released; the held one stays; nothing changed.
        #expect(!FileManager.default.fileExists(atPath: f.home.refreshLock.path))
        #expect(FileManager.default.fileExists(atPath: f.home.storageWriteLock.path))
        #expect(f.liveLogin()?.accessToken == "at-work")
    }

    @Test func aSplitLiveLoginIsNotSwitched() throws {
        let f = try scene(live: Fixture.login("work", from: now, extra: ["keychainOverflow": ["slot": 1, "key": "k"]]))
        defer { f.remove() }
        let config = try Data(contentsOf: f.home.globalConfig)
        let writes = f.claudeKeychain.writeCount
        #expect(throws: AccountSwitcher.Failure.unsupportedStorage) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        #expect(f.claudeKeychain.writeCount == writes)
        #expect(try Data(contentsOf: f.home.globalConfig) == config)
        #expect(f.liveLogin()?.accessToken == "at-work")
    }

    @Test func aSealedTargetIsNotSwitchedTo() throws {
        let f = try scene(target: Fixture.login("home", from: now, extra: ["wasSealed": true]))
        defer { f.remove() }
        #expect(throws: AccountSwitcher.Failure.unsupportedStorage) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
        #expect(f.liveLogin()?.accessToken == "at-work")
    }

    @Test func sealedOrOverflowFilesBesideTheLoginStopASwitch() throws {
        for name in [".credentials.json.sealed", ".credentials.json.overflow-1"] {
            let f = try scene()
            defer { f.remove() }
            try Data("x".utf8).write(to: f.home.configDirectory.appendingPathComponent(name))
            #expect(f.home.hasSealedOrSplitLogin)
            #expect(throws: AccountSwitcher.Failure.unsupportedStorage) { try f.switcher.perform(.init(target: home, saved: saved, now: now)) }
            #expect(f.liveLogin()?.accessToken == "at-work")
        }
        let clean = try scene()
        defer { clean.remove() }
        #expect(!clean.home.hasSealedOrSplitLogin)
    }

    @Test func recognisesTheMarks() {
        #expect(!Fixture.login("a", from: now).usesSealedStorage)
        #expect(!Fixture.login("a", from: now, extra: ["mcpOAuth": ["x": 1], "pluginSecrets": [:]]).usesSealedStorage)
        #expect(Fixture.login("a", from: now, extra: ["keychainOverflow": ["slot": 1]]).usesSealedStorage)
        #expect(Fixture.login("a", from: now, extra: ["slotInUse": 2]).usesSealedStorage)
        #expect(!ClaudeCredential(text: "sk-ant-api03-x").usesSealedStorage)
    }

    @MainActor
    @Test func savingASealedLoginIsRefusedWithWords() async throws {
        let f = Fixture(), clock = TestClock(now)
        defer { f.remove() }
        let s = AccountService(environment: f.environment(clock: clock.closure))
        s.setEnabled(true)
        s.stop()
        try f.signIn("work", login: Fixture.login("work", from: now, extra: ["keychainOverflow": ["slot": 1, "key": "k"]]))
        #expect(await s.addCurrentLogin() == nil)
        #expect(s.notice == .unsupportedStorage)
        #expect(s.accounts.isEmpty)
        #expect(f.vaultKeychain.keys.isEmpty)
    }
}
