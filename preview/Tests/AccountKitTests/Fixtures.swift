import Darwin
import Foundation
@testable import AccountKit

/// A made-up Claude Code installation in a temporary folder: no real home, no real keychain, no network.
struct Fixture {
    let root: URL
    let home: ClaudeHome
    let claudeKeychain = MemoryKeychain()
    let vaultKeychain = MemoryKeychain()
    let transport = FakeTransport()
    var now = Date(timeIntervalSince1970: 1_800_000_000)

    init() {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-accounts-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root.appendingPathComponent(".claude"), withIntermediateDirectories: true)
        home = ClaudeHome(home: root, userName: "tester")
    }

    func remove() { try? FileManager.default.removeItem(at: root) }

    var live: LiveLogin { LiveLogin(home: home, keychain: claudeKeychain) }
    var vault: AccountVault { AccountVault(keychain: vaultKeychain, service: "works.halil.zembil.test.vault") }
    var locks: ClaudeLocks { ClaudeLocks(home: home, timeout: 0.6) }
    var switcher: AccountSwitcher { AccountSwitcher(live: live, vault: vault, locks: locks) }

    /// `sleep`: the pause before the second try of a switch; none here.
    func environment(swapTool: Bool = false, clock: @escaping @Sendable () -> Date,
                     sleep: @escaping @Sendable (TimeInterval) async throws -> Void = { _ in }) -> AccountEnvironment {
        AccountEnvironment(home: home, claudeKeychain: claudeKeychain, vaultKeychain: vaultKeychain, vaultService: "works.halil.zembil.test.vault",
                           transport: transport, stateFile: AccountStateFile(url: root.appendingPathComponent("state/accounts.json")),
                           swapTool: FixedSwapTool(running: swapTool), signInDirectory: root.appendingPathComponent("sign-in"),
                           userAgent: "Zembil/test", clock: clock, lockTimeout: 0.6, sleep: sleep)
    }

    // MARK: made-up logins

    /// `endsIn`: the end of the sign-in itself, as newer Claude Code versions keep it (`refreshTokenExpiresAt`).
    static func login(_ name: String, expiresIn: TimeInterval = 3600, endsIn: TimeInterval? = nil, from now: Date, refresh: Bool = true, extra: [String: Any] = [:]) -> ClaudeCredential {
        var oauth: [String: Any] = ["accessToken": "at-\(name)", "expiresAt": Int64((now.timeIntervalSince1970 + expiresIn) * 1000),
                                    "scopes": ["user:inference", "user:profile"], "subscriptionType": "max"]
        if refresh { oauth["refreshToken"] = "rt-\(name)" }
        if let endsIn { oauth["refreshTokenExpiresAt"] = Int64((now.timeIntervalSince1970 + endsIn) * 1000) }
        var object: [String: Any] = ["claudeAiOauth": oauth]
        for (k, v) in extra { object[k] = v }
        return ClaudeCredential(try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
    }

    static func oauthAccount(_ name: String) -> Data {
        let object: [String: Any] = ["emailAddress": "\(name)@example.com", "accountUuid": "uuid-\(name)", "organizationUuid": "org-\(name)",
                                     "displayName": name.capitalized, "organizationName": "\(name.capitalized) Org"]
        return try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    static func identity(_ name: String) -> AccountIdentity {
        AccountIdentity(email: "\(name)@example.com", accountUUID: "uuid-\(name)", organizationUUID: "org-\(name)", organizationName: "\(name.capitalized) Org",
                        displayName: name.capitalized)
    }

    /// A config with more in it than the login, pretty printed as Claude Code writes it.
    static func config(oauthAccount: Data?) -> Data {
        var text = "{\n  \"numStartups\": 412,\n  \"theme\": \"dark\",\n"
        if let oauthAccount { text += "  \"oauthAccount\": \(String(decoding: oauthAccount, as: UTF8.self)),\n" }
        text += "  \"projects\": {\n    \"/tmp/proje {x}\": {\n      \"note\": \"a \\\"quoted\\\" } brace\",\n      \"cost\": 1.2500000000000002\n    }\n  },\n  \"userID\": \"abc\"\n}\n"
        return Data(text.utf8)
    }

    // MARK: setting the scene

    func signIn(_ name: String, login: ClaudeCredential) throws {
        try claudeKeychain.write(login.data, service: ClaudeHome.keychainService, account: "tester")
        try Data(Self.config(oauthAccount: Self.oauthAccount(name))).write(to: home.globalConfig)
    }

    func save(_ name: String, login: ClaudeCredential, id: AccountID) throws {
        try vault.write(AccountVault.Entry(credential: login, oauthAccount: Self.oauthAccount(name)), for: id)
    }

    /// What Claude Code writes under `~/.claude/sessions` (here the made-up home) while a person's turn runs in it: this
    /// live process as the instance, busy and interactive, with its real start time as `startedAt` (milliseconds), so a
    /// session reader that checks the record against the process (as the removed `ClaudeSessionFiles` did) would count it
    /// as a running turn. Zembil no longer looks at it (owner, 2026-12-19); the tests put it there to show that a turn
    /// holds no switch back.
    func claudeTurnRuns() throws {
        let dir = home.configDirectory.appendingPathComponent("sessions", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let me = getpid()
        let object: [String: Any] = ["pid": me, "status": "busy", "kind": "interactive", "startedAt": try Self.startedAt(of: me)]
        try JSONSerialization.data(withJSONObject: object).write(to: dir.appendingPathComponent("\(me).json"))
    }

    struct NoStartTime: Error {}

    /// A process's start time in milliseconds since 1970, as Claude Code writes `startedAt`.
    static func startedAt(of pid: pid_t) throws -> Int64 {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { throw NoStartTime() }
        return Int64(info.pbi_start_tvsec) * 1000 + Int64(info.pbi_start_tvusec) / 1000
    }

    func liveLogin() -> ClaudeCredential? {
        claudeKeychain.value(service: ClaudeHome.keychainService, account: "tester").map(ClaudeCredential.init)
    }

    func liveIdentity() throws -> AccountIdentity? {
        try LiveLogin.identity(in: try Data(contentsOf: home.globalConfig))?.identity
    }

    static func usageJSON(five: Double?, week: Double?, fiveReset: String = "2027-01-15T12:00:00.123456+00:00", weekReset: String = "2027-01-20T08:00:00Z") -> String {
        func w(_ p: Double?, _ r: String) -> String { p.map { "{\"utilization\": \($0), \"resets_at\": \"\(r)\"}" } ?? "null" }
        return "{\"five_hour\": \(w(five, fiveReset)), \"seven_day\": \(w(week, weekReset)), \"extra_usage\": {\"is_enabled\": false}}"
    }
}

/// A clock the test moves by hand.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date
    init(_ start: Date) { value = start }
    var now: Date { lock.lock(); defer { lock.unlock() }; return value }
    func advance(_ seconds: TimeInterval) { lock.lock(); value = value.addingTimeInterval(seconds); lock.unlock() }
    var closure: @Sendable () -> Date { { [unowned self] in self.now } }
}
