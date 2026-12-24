import Foundation
import Testing
@testable import AccountKit

/// A made-up Anthropic: accounts by name, each with the tokens it accepts now, its usage and the ways it can fail. It hands
/// out a new pair of tokens for a refresh token it knows ("at-home" / "rt-home", then "at-home-2" / "rt-home-2", …) and
/// spends the old one, as the real one does, and counts what each account is asked.
final class FakeServer: @unchecked Sendable {
    struct Person {
        var five: Double? = 10
        var week: Double? = 10
        var fiveReset: Date?
        var weekReset: Date?
        var access: Set<String>
        var refresh: Set<String>
        var generation = 1
        /// Every question about this account is answered with this status (500), whatever the token.
        var down: Int?
        /// The next answers of the token endpoint, before it works as usual.
        var tokenAnswers: [FakeTransport.Reply] = []
        /// Every answer of the token endpoint, while set.
        var tokenAlways: FakeTransport.Reply?
        /// Every answer of the usage endpoint, while set.
        var usageAlways: FakeTransport.Reply?
        /// Seconds left until its sign-in ends, said with every new pair of tokens (`refresh_token_expires_in`); nil: not said.
        var loginLeft: TimeInterval?
        /// Called when the token endpoint is asked for this account, before it answers.
        var onRenewal: (@Sendable () -> Void)?
        var usageAsked = 0, renewals = 0
    }

    private let lock = NSLock()
    private var people: [String: Person] = [:]
    private var offline = false

    init(_ names: [String]) {
        for name in names { people[name] = Person(access: ["at-\(name)"], refresh: ["rt-\(name)"]) }
    }

    subscript(name: String) -> Person {
        get { lock.withLock { people[name]! } }
        set { lock.withLock { people[name] = newValue } }
    }

    /// No connection at all.
    var isOffline: Bool {
        get { lock.withLock { offline } }
        set { lock.withLock { offline = newValue } }
    }

    /// Both tokens refused, as a login that was revoked or ran out before its date.
    func kill(_ name: String) {
        self[name].access = []
        self[name].refresh = []
    }

    /// The access token refused hours before its date; the refresh token still works.
    func refuseAccess(_ name: String) { self[name].access = [] }

    static let refused = FakeTransport.Reply(status: 401, json: #"{"type":"error","error":{"type":"authentication_error","message":"Invalid authentication credentials"}}"#)
    static let deadRefresh = FakeTransport.Reply(status: 400, json: #"{"error": "invalid_grant", "error_description": "Refresh token not found or invalid"}"#)

    func answer(_ request: URLRequest) -> FakeTransport.Reply? {
        let path = request.url?.path ?? ""
        if path == "/v1/oauth/token" {
            let body = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: String] } ?? [:]
            let token = body["refresh_token"] ?? ""
            // "rt-home-2" belongs to home.
            guard let name = lock.withLock({ people.keys.first { token == "rt-\($0)" || token.hasPrefix("rt-\($0)-") } }) else { return isOffline ? nil : Self.deadRefresh }
            lock.withLock { people[name]!.renewals += 1 }
            self[name].onRenewal?()
            return lock.withLock { () -> FakeTransport.Reply? in
                if offline { return nil }
                if let status = people[name]!.down { return .init(status: status, json: "{}") }
                if !people[name]!.tokenAnswers.isEmpty { return people[name]!.tokenAnswers.removeFirst() }
                if let always = people[name]!.tokenAlways { return always }
                guard people[name]!.refresh.contains(token) else { return Self.deadRefresh }
                people[name]!.generation += 1
                let n = people[name]!.generation
                people[name]!.refresh = ["rt-\(name)-\(n)"]
                people[name]!.access.insert("at-\(name)-\(n)")
                let left = people[name]!.loginLeft.map { ", \"refresh_token_expires_in\": \(Int($0))" } ?? ""
                return .init(json: #"{"access_token": "at-\#(name)-\#(n)", "refresh_token": "rt-\#(name)-\#(n)", "expires_in": 28800\#(left)}"#)
            }
        }
        let token = (request.value(forHTTPHeaderField: "Authorization") ?? "").replacingOccurrences(of: "Bearer ", with: "")
        return lock.withLock { () -> FakeTransport.Reply? in
            guard let name = people.keys.first(where: { token == "at-\($0)" || token.hasPrefix("at-\($0)-") }) else { return offline ? nil : Self.refused }
            let p = people[name]!
            if path == "/api/oauth/usage" { people[name]!.usageAsked += 1 }
            if offline { return nil }
            if let status = p.down { return .init(status: status, json: "{}") }
            if path == "/api/oauth/usage", let always = p.usageAlways { return always }
            guard p.access.contains(token) else { return Self.refused }
            switch path {
            case "/api/oauth/usage":
                func text(_ d: Date?) -> String { ISO8601DateFormatter().string(from: d ?? Date(timeIntervalSince1970: 1_800_000_000 + 3 * 86400)) }
                return .init(json: Fixture.usageJSON(five: p.five, week: p.week, fiveReset: text(p.fiveReset), weekReset: text(p.weekReset)))
            case "/api/oauth/profile":
                return .init(json: #"{"account": {"uuid": "uuid-\#(name)"}, "organization": {"uuid": "org-\#(name)", "rate_limit_tier": "default_claude_max_20x"}}"#)
            default: return nil
            }
        }
    }

    /// Questions about an account so far: usage readings and renewals.
    func asked(_ name: String) -> Int { self[name].usageAsked + self[name].renewals }
}

/// A made-up night: saved accounts in the given order, Claude Code signed in as the first, auto-switch on, every login good
/// for `expiresIn` by its date, driven by `tick()` on a clock the test moves.
@MainActor
struct Night {
    let f = Fixture()
    let clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    let server: FakeServer
    let service: AccountService
    let names: [String]

    init(_ names: [String] = ["work", "home", "side"], active: String? = nil, auto: Bool = true, expiresIn: TimeInterval = 8 * 3600,
         prepare: (inout AccountEnvironment) -> Void = { _ in }) throws {
        self.names = names
        server = FakeServer(names)
        f.transport.answer { [server] in server.answer($0) }
        let start = clock.now
        for name in names { try f.save(name, login: Fixture.login(name, expiresIn: expiresIn, from: start), id: AccountID(name)) }
        let live = active ?? names[0]
        try f.signIn(live, login: Fixture.login(live, expiresIn: expiresIn, from: start))
        var env = f.environment(clock: clock.closure)
        prepare(&env)
        service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = auto
        state.accounts = names.map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0), addedAt: start) }
        service.setStateForTesting(state)
        service.stop()
    }

    func remove() { f.remove() }
    var active: String? { service.activeID?.raw }
    var live: ClaudeCredential? { f.liveLogin() }
    func account(_ name: String) -> Account { service.state.account(AccountID(name))! }

    /// Passes, as the loop runs them, until this much time has gone by. Returns how many. The clock stays on whole seconds, as
    /// the waits have jitter: a login keeps its end in milliseconds, and a time between two would not come back as it was.
    @discardableResult
    func run(for seconds: TimeInterval) async -> Int {
        let end = clock.now.addingTimeInterval(seconds)
        var passes = 0
        while clock.now < end {
            let wait = await service.tick()
            passes += 1
            clock.advance(max(1, min(wait.rounded(.up), end.timeIntervalSince(clock.now))))
        }
        return passes
    }

    struct Switch: Equatable { var to: String, trigger: String? }
    /// Oldest first.
    var switches: [Switch] {
        service.history.reversed().compactMap { if case let .switched(_, to, t, _, _) = $0.event { Switch(to: to.id.raw, trigger: t?.rawValue) } else { nil } }
    }
    struct Failed: Equatable { var to: String, reason: String }
    var failures: [Failed] {
        service.history.reversed().compactMap { if case let .switchFailed(_, to, _, r) = $0.event { Failed(to: to.id.raw, reason: r.rawValue) } else { nil } }
    }
    var signInNeeded: [String] { service.history.reversed().compactMap { if case let .signInNeeded(a) = $0.event { a.id.raw } else { nil } } }

    /// The person signs in to this account again through Zembil: both old tokens are gone, and the sign-in leaves the
    /// `n`th pair in its scratch profile ("rt-work-7").
    func signInAgain(_ name: String, _ n: Int, endsIn: TimeInterval? = nil) async throws {
        _ = try #require(service.beginSignIn())
        try leaveSignIn(name, n, endsIn: endsIn)
        #expect(await service.finishSignIn() == AccountID(name))
    }

    /// What `claude auth login` leaves in the scratch profile of the sign-in that has begun.
    func leaveSignIn(_ name: String, _ n: Int, endsIn: TimeInterval? = nil) throws {
        server[name].access = ["at-\(name)-\(n)"]
        server[name].refresh = ["rt-\(name)-\(n)"]
        server[name].generation = n
        let s = ScratchSignIn(directory: f.root.appendingPathComponent("sign-in"), keychain: f.claudeKeychain, userName: "tester")
        try f.claudeKeychain.write(Fixture.login("\(name)-\(n)", expiresIn: 8 * 3600, endsIn: endsIn, from: clock.now).data, service: s.keychainService, account: "tester")
        try Fixture.config(oauthAccount: Fixture.oauthAccount(name)).write(to: s.directory.appendingPathComponent(".claude.json"))
    }

    /// `/login` in Claude Code itself, as this account: the `n`th pair.
    func claudeSignsIn(_ name: String, _ n: Int) throws { try f.claudeSignsIn(name, n, server, at: clock.now) }

    /// Claude Code gave its login up: it writes it back with an empty refresh token and leaves the access token and its date.
    func claudeGivesUp(_ name: String) throws {
        let ms = Int64((clock.now.timeIntervalSince1970 + 6 * 3600) * 1000)
        try f.signIn(name, login: ClaudeCredential(text: #"{"claudeAiOauth":{"accessToken":"at-\#(name)","refreshToken":"","expiresAt":\#(ms),"subscriptionType":"max"}}"#))
    }

    /// The login of an account ends this long from now: its saved copy, and Claude Code's own when it is the live one. The
    /// server goes on taking its tokens, so a test sees who still asks with them.
    func loginEnds(_ name: String, in endsIn: TimeInterval, expiresIn: TimeInterval = 8 * 3600) throws {
        let login = Fixture.login(name, expiresIn: expiresIn, endsIn: endsIn, from: clock.now)
        try f.save(name, login: login, id: AccountID(name))
        if try f.liveIdentity()?.email == "\(name)@example.com" { try f.signIn(name, login: login) }
    }

    /// After the end of a login Claude Code writes it back with both tokens empty and leaves the date of its end.
    func claudeEmpties(_ name: String, endedAgo: TimeInterval?) throws {
        let end = endedAgo.map { #","refreshTokenExpiresAt":\#(Int64((clock.now.timeIntervalSince1970 - $0) * 1000))"# } ?? ""
        try f.signIn(name, login: ClaudeCredential(text: #"{"claudeAiOauth":{"accessToken":"","refreshToken":"","expiresAt":0,"subscriptionType":"max"\#(end)},"mcpOAuth":{"srv":"live"}}"#))
    }

    /// Zembil quits and starts again: a new service on the same files, driven by `tick()`.
    func relaunched() -> AccountService { AccountService(environment: f.environment(clock: clock.closure)) }
}

extension Fixture {
    /// `/login` in Claude Code itself; also while the server answers a question, off the main thread.
    func claudeSignsIn(_ name: String, _ n: Int, _ server: FakeServer, at now: Date) throws {
        server[name].access = ["at-\(name)-\(n)"]
        server[name].refresh = ["rt-\(name)-\(n)"]
        server[name].generation = n
        try signIn(name, login: Self.login("\(name)-\(n)", expiresIn: 8 * 3600, from: now))
    }
}
