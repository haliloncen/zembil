import Foundation
import Testing
@testable import AccountKit

@Suite("Accounts: config splice")
struct SpliceTests {
    @Test func replacesOnlyTheValue() throws {
        let before = Fixture.config(oauthAccount: Fixture.oauthAccount("work"))
        let after = try JSONSplice.replacing("oauthAccount", with: Fixture.oauthAccount("home"), in: before)
        let old = try #require(try JSONSplice.range(of: "oauthAccount", in: before))
        let new = try #require(try JSONSplice.range(of: "oauthAccount", in: after))
        // Every byte before and after the value is the same.
        #expect(before.prefix(old.lowerBound) == after.prefix(new.lowerBound))
        #expect(before.suffix(from: old.upperBound) == after.suffix(from: new.upperBound))
        #expect(try LiveLogin.identity(in: after)?.identity.email == "home@example.com")
        // A float the encoder would print differently stays as written.
        #expect(String(decoding: after, as: UTF8.self).contains("1.2500000000000002"))
    }

    @Test func addsAMissingKey() throws {
        let out = try JSONSplice.replacing("oauthAccount", with: Fixture.oauthAccount("work"), in: Fixture.config(oauthAccount: nil))
        #expect(try LiveLogin.identity(in: out)?.identity.accountUUID == "uuid-work")
        #expect((try JSONSerialization.jsonObject(with: out) as? [String: Any])?["numStartups"] as? Int == 412)
        let empty = try JSONSplice.replacing("oauthAccount", with: Fixture.oauthAccount("work"), in: Data("  {  }".utf8))
        #expect((try JSONSerialization.jsonObject(with: empty) as? [String: Any])?.count == 1)
    }

    @Test func keysInsideStringsAndNestedObjectsAreNotTheTopLevelKey() throws {
        let text = #"{"a": {"oauthAccount": 1}, "b": "\"oauthAccount\": 2", "oauthAccount": {"emailAddress": "x@y.z"}}"#
        let value = try #require(try JSONSplice.value(of: "oauthAccount", in: Data(text.utf8)))
        #expect(String(decoding: value, as: UTF8.self) == #"{"emailAddress": "x@y.z"}"#)
    }

    @Test func refusesWhatItCannotReadSafely() {
        #expect(throws: JSONSplice.Failure.duplicateKey) { try JSONSplice.range(of: "k", in: Data(#"{"k": 1, "k": 2}"#.utf8)) }
        #expect(throws: JSONSplice.Failure.notAnObject) { try JSONSplice.range(of: "k", in: Data("[1]".utf8)) }
        #expect(throws: (any Error).self) { try JSONSplice.range(of: "k", in: Data(#"{"k": "open"#.utf8)) }
        #expect(throws: JSONSplice.Failure.valueNotAnObject) { try JSONSplice.replacing("k", with: Data("3".utf8), in: Data("{}".utf8)) }
    }
}

@Suite("Accounts: Claude Code's login")
struct CredentialTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func readsTheFieldsItNeeds() {
        let login = Fixture.login("work", expiresIn: 600, from: now)
        #expect(login.accessToken == "at-work")
        #expect(login.refreshToken == "rt-work")
        #expect(login.isFresh(at: now, for: 300))
        #expect(!login.isFresh(at: now, for: 900))
        #expect(login.subscriptionType == "max")
        #expect(login.lineage != nil && login.lineage != Fixture.login("home", from: now).lineage)
        #expect(ClaudeCredential(text: "sk-ant-api03-xyz").isAPIKey)
        #expect(!ClaudeCredential(text: "sk-ant-oat01-xyz").isAPIKey)
    }

    @Test func activationKeepsTheMachinesEntriesAndTheAccountsOwn() throws {
        let live = Fixture.login("work", from: now, extra: ["mcpOAuth": ["server": "live-token"], "pluginSecrets": ["p": 1]])
        let target = Fixture.login("home", from: now, extra: ["mcpOAuth": ["server": "stale-token"], "mcpXaaIdp": ["old": true], "trustedDeviceToken": "device-home"])
        let out = try #require(target.activating(over: live).object)
        #expect((out["mcpOAuth"] as? [String: String])?["server"] == "live-token")
        #expect(out["pluginSecrets"] != nil)
        // The Mac no longer has it: not brought back from the stored copy.
        #expect(out["mcpXaaIdp"] == nil)
        // Bound to the account: stays with it.
        #expect(out["trustedDeviceToken"] as? String == "device-home")
        #expect((out["claudeAiOauth"] as? [String: Any])?["accessToken"] as? String == "at-home")
    }

    @Test func activationWithoutSharedEntriesKeepsTheBytes() {
        let target = Fixture.login("home", from: now)
        #expect(target.activating(over: Fixture.login("work", from: now)).data == target.data)
        #expect(target.activating(over: nil).data == target.data)
    }

    @Test func anOverflowPointerWithMoreThanASlotStaysAsStored() throws {
        let live = Fixture.login("work", from: now, extra: ["keychainOverflow": ["slot": 1, "key": "a", "extra": true]])
        let target = Fixture.login("home", from: now, extra: ["keychainOverflow": ["slot": 2, "key": "b"]])
        let out = try #require(target.activating(over: live).object)
        #expect((out["keychainOverflow"] as? [String: Any])?["slot"] as? Int == 2)
        let plainLive = Fixture.login("work", from: now, extra: ["keychainOverflow": ["slot": 7, "key": "m"]])
        #expect((try #require(target.activating(over: plainLive).object)["keychainOverflow"] as? [String: Any])?["slot"] as? Int == 7)
    }

    @Test func aRenewalReplacesTheTokensAndKeepsTheRest() throws {
        let login = Fixture.login("home", from: now, extra: ["trustedDeviceToken": "d"])
        let next = try #require(login.refreshed(with: TokenGrant(accessToken: "at-2", expiresIn: 28800, refreshToken: "rt-2", scopes: ["user:inference"]), at: now))
        #expect(next.accessToken == "at-2")
        #expect(next.refreshToken == "rt-2")
        #expect(next.expiresAt == now.addingTimeInterval(28800))
        #expect(next.scopes == ["user:inference"])
        #expect(next.object?["trustedDeviceToken"] as? String == "d")
        let same = try #require(login.refreshed(with: TokenGrant(accessToken: "at-3", expiresIn: 60, refreshToken: nil, scopes: nil), at: now))
        #expect(same.refreshToken == "rt-home")
    }

    @Test func profileServicesNameTheirItemFromTheFolder() {
        // The service carries the first 8 hex digits of the folder's SHA-256.
        let name = ClaudeHome.keychainService(forConfigDirectory: "/tmp/x")
        #expect(name.hasPrefix("Claude Code-credentials-"))
        #expect(name.count == "Claude Code-credentials-".count + 8)
        #expect(name == ClaudeHome.keychainService(forConfigDirectory: "/tmp/x"))
        #expect(name != ClaudeHome.keychainService(forConfigDirectory: "/tmp/x/"))
    }
}

@Suite("Accounts: usage endpoint")
struct UsageParsingTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func readsBothWindows() throws {
        let r = try AnthropicAPI.parseUsage(Data(Fixture.usageJSON(five: 37.5, week: 12).utf8), at: now)
        #expect(r.fiveHour?.percent == 37.5)
        #expect(r.weekly?.percent == 12)
        let reset = try #require(r.fiveHour?.resetsAt)
        let whole = try #require(ISO8601DateFormatter().date(from: "2027-01-15T12:00:00Z"))
        #expect(abs(reset.timeIntervalSince(whole) - 0.123) < 0.001)
        #expect(r.weekly?.resetsAt == ISO8601DateFormatter().date(from: "2027-01-20T08:00:00Z"))
        #expect(r.fetchedAt == now)
    }

    /// fix/v2-accounts-menubar: a null utilization is a limit the account does not have, as a null window is (it used to
    /// be kept as a window without a figure). Offsets in the reset time are read.
    @Test func absentAndNullWindows() throws {
        let r = try AnthropicAPI.parseUsage(Data(#"{"five_hour": null, "seven_day": {"utilization": null, "resets_at": "2027-01-20T08:00:00+03:00"}}"#.utf8), at: now)
        #expect(r.fiveHour == nil)
        #expect(r.weekly == nil)
        let offset = try AnthropicAPI.parseUsage(Data(#"{"seven_day": {"utilization": 4, "resets_at": "2027-01-20T08:00:00+03:00"}}"#.utf8), at: now)
        #expect(offset.weekly?.resetsAt == ISO8601DateFormatter().date(from: "2027-01-20T05:00:00Z"))
    }

    @Test func refusesWhatIsNotAMeasurement() {
        #expect(throws: APIError.badResponse) { try AnthropicAPI.parseUsage(Data(#"{"five_hour": {"utilization": true}}"#.utf8), at: now) }
        #expect(throws: APIError.badResponse) { try AnthropicAPI.parseUsage(Data(#"{"five_hour": {"resets_at": "x"}}"#.utf8), at: now) }
        #expect(throws: APIError.badResponse) { try AnthropicAPI.parseUsage(Data(#"{"five_hour": {"utilization": -1}}"#.utf8), at: now) }
        #expect(throws: APIError.badResponse) { try AnthropicAPI.parseUsage(Data("[]".utf8), at: now) }
    }

    @Test func aWindowThatResetIsEmpty() {
        let w = UsageWindow(percent: 96, resetsAt: now.addingTimeInterval(-1))
        #expect(w.percent(at: now) == 0)
        #expect(UsageWindow(percent: 96, resetsAt: now.addingTimeInterval(60)).percent(at: now) == 96)
    }

    @Test func plans() throws {
        func plan(_ tier: String?, _ type: String?, _ name: String? = nil) -> Plan.Kind? { Plan.from(rateLimitTier: tier, organizationType: type, displayName: name)?.kind }
        #expect(plan("default_claude_max_20x", "claude_max") == .max20x)
        #expect(plan("default_claude_max_5x", nil) == .max5x)
        #expect(plan("default_claude_ai", "claude_pro") == .pro)
        #expect(plan("default_claude_ai", nil) == .free)
        #expect(plan("default_claude_zero", "claude_enterprise") == .enterprise)
        #expect(Plan.from(rateLimitTier: "default_claude_max_20x", organizationType: "claude_max", displayName: "Ultra")?.serverName == "Ultra")
        #expect(Plan.from(rateLimitTier: "default_claude_max_20x", organizationType: "claude_max", displayName: "Max")?.serverName == nil)
        let profile = try AnthropicAPI.parseProfile(Data(#"{"account": {"uuid": "u1", "email": "a@b.c"}, "organization": {"uuid": "o1", "rate_limit_tier": "default_claude_max_5x"}}"#.utf8), at: now)
        #expect(profile.accountUUID == "u1" && profile.organizationUUID == "o1" && profile.plan?.kind == .max5x)
        #expect(throws: APIError.badResponse) { try AnthropicAPI.parseProfile(Data(#"{"account": {}}"#.utf8), at: now) }
    }

    @Test func httpVerdicts() async throws {
        let t = FakeTransport { request in
            switch request.url?.path {
            case "/api/oauth/usage": .init(status: 429, json: "{}", headers: ["Retry-After": "120"])
            case "/api/oauth/profile": .init(status: 401, json: "{}")
            default: .init(status: 400, json: #"{"error": "invalid_grant", "error_description": "not shown"}"#)
            }
        }
        let api = AnthropicAPI(transport: t)
        await #expect(throws: APIError.rateLimited(retryAfter: 120)) { try await api.usage(accessToken: "x") }
        await #expect(throws: APIError.unauthorized) { try await api.profile(accessToken: "x") }
        await #expect(throws: APIError.invalidGrant) { try await api.refresh(refreshToken: "r") }
        let sent = t.sent
        #expect(sent.count == 3)
        #expect(sent[0].authorization == "Bearer x")
        #expect(sent[2].method == "POST")
        let body = try #require(sent[2].body)
        let object = try JSONSerialization.jsonObject(with: body) as? [String: String]
        #expect(object?["grant_type"] == "refresh_token" && object?["client_id"] == AnthropicAPI.clientID)
    }
}

@Suite("Accounts: auto-switch policy")
struct PolicyTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func account(_ name: String, five: Double?, week: Double? = 10, age: TimeInterval = 60, rotation: Bool = true) -> Account {
        var a = Account(id: AccountID(name), name: name, identity: Fixture.identity(name))
        a.inRotation = rotation
        a.usage = UsageReading(fiveHour: five.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(3600)) },
                               weekly: week.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(86400 * 3)) },
                               fetchedAt: now.addingTimeInterval(-age))
        return a
    }

    func input(_ accounts: [Account], active: String = "work", swap: Bool = false, last: SwitchRecord? = nil,
               change: (inout AccountSettings) -> Void = { _ in }) -> AutoSwitchPolicy.Input {
        var s = AccountSettings()
        s.enabled = true
        s.autoSwitch = true
        change(&s)
        return .init(accounts: accounts, activeID: AccountID(active), settings: s, lastSwitch: last, swapToolRunning: swap, now: now)
    }

    @Test func staysUnderTheLine() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 89), account("home", five: 0)])) == .stay(.underLine))
    }

    /// "Most room" is a strategy of its own since the rules (accounts2); "By priority" is the default (RulesTests).
    @Test func leavesForTheAccountWithTheMostRoom() {
        let d = AutoSwitchPolicy.decide(input([account("work", five: 91), account("home", five: 40), account("side", five: 5)]) { $0.rules.strategy = .mostRoom })
        #expect(d == .switchTo(AccountID("side"), .fiveHour))
    }

    @Test func weeklyLineIsItsOwn() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 20, week: 94), account("home", five: 0)])) == .stay(.underLine))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 20, week: 95), account("home", five: 0)])) == .switchTo(AccountID("home"), .weekly))
    }

    @Test func aCandidateNeedsMarginAndRoomUnderEveryLine() {
        // 91 vs 85: room −1 against 5, only 6 points better.
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 91), account("home", five: 85)])) == .stay(.noCandidate))
        // Plenty of 5-hour room, but its weekly window is over the line.
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 92), account("home", five: 0, week: 96)])) == .stay(.noCandidate))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 92), account("home", five: 0, rotation: false)])) == .stay(.noCandidate))
    }

    /// A running turn does not hold the switch back (owner, 2026-12-19): the policy has no turn in its input and no answer
    /// that waits; at the line and at the limit it says switch now.
    @Test func switchesAtTheLineAndAtTheLimitAtOnce() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99), account("home", five: 0)])) == .switchTo(AccountID("home"), .fiveHour))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 100), account("home", five: 0)])) == .switchTo(AccountID("home"), .exhausted))
    }

    @Test func claudeSwapManages() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99), account("home", five: 0)], swap: true)) == .stay(.swapToolManages))
    }

    @Test func offUnlessBothSwitchesAreOn() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99), account("home", five: 0)]) { $0.autoSwitch = false }) == .stay(.off))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99), account("home", five: 0)]) { $0.enabled = false }) == .stay(.off))
    }

    @Test func cooldownUnlessAtTheLimit() {
        let last = SwitchRecord(from: AccountID("side"), to: AccountID("work"), at: now.addingTimeInterval(-60), trigger: .fiveHour)
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 95), account("home", five: 0)], last: last)) == .stay(.coolingDown(until: now.addingTimeInterval(240))))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 100), account("home", five: 0)], last: last)) == .switchTo(AccountID("home"), .exhausted))
    }

    @Test func doesNotGoBackWithoutANewReading() {
        let last = SwitchRecord(from: AccountID("home"), to: AccountID("work"), at: now.addingTimeInterval(-600), trigger: .fiveHour)
        // home's reading is recent, but from before we left it.
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 95), account("home", five: 0, age: 700)], last: last)) == .stay(.noCandidate))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 95), account("home", five: 0, age: 60)], last: last)) == .switchTo(AccountID("home"), .fiveHour))
    }

    @Test func oldReadingsDoNotDecide() {
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99, age: 3600), account("home", five: 0)])) == .stay(.unknownUsage))
        #expect(AutoSwitchPolicy.decide(input([account("work", five: 99), account("home", five: 0, age: 3600)])) == .stay(.noCandidate))
    }

    @Test func everyAccountAtItsLimit() {
        let d = AutoSwitchPolicy.decide(input([account("work", five: 100), account("home", five: 100)]))
        #expect(d == .stay(.allExhausted(until: now.addingTimeInterval(3600))))
    }
}

@Suite("Accounts: poll schedule")
struct ScheduleTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func account(five: Double, error: FetchError? = nil, streak: Int = 0, failures: Int = 0) -> Account {
        var a = Account(name: "a", identity: Fixture.identity("a"))
        a.usage = UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: now.addingTimeInterval(4 * 3600)), weekly: nil, fetchedAt: now)
        a.fetch.lastAttemptAt = now
        a.fetch.lastError = error
        a.fetch.rateLimitStreak = streak
        a.fetch.failures = failures
        return a
    }

    func next(_ a: Account, active: Bool = true, swap: Bool = false, settings: AccountSettings = AccountSettings()) -> TimeInterval? {
        PollSchedule.nextFetch(for: a, isActive: active, settings: settings, swapToolRunning: swap, now: now, jitter: 0)?.timeIntervalSince(now)
    }

    /// The active account is read every `readEvery`, near a line or not (3 minutes by default; before the interval became
    /// a setting, 5 minutes away from a line). Saved accounts stay rare.
    @Test func theActiveAccountIsReadAtTheChosenInterval() {
        #expect(next(account(five: 20)) == PollSchedule.floor)
        #expect(next(account(five: 80)) == PollSchedule.floor)
        #expect(next(account(five: 20), active: false) == PollSchedule.saved)
        var five = AccountSettings()
        five.readEvery = 300
        #expect(next(account(five: 20), settings: five) == 300)
        #expect(next(account(five: 20), active: false, settings: five) == PollSchedule.saved)
        // A 429 still backs off, whatever the interval.
        #expect(next(account(five: 20, error: .rateLimited, streak: 1)) == 360)
        var slow = AccountSettings()
        slow.readEvery = 600
        #expect(next(account(five: 20), settings: slow) == 600)
        slow.readEvery = 900
        #expect(next(account(five: 20), settings: slow) == 900)
    }

    @Test func theIntervalStaysInItsRangeAndTravels() throws {
        var s = AccountSettings()
        s.readEvery = 5
        #expect(s.readEvery == 180)
        // Files from before 2026-12-19 may hold 30 s or 1 minute: Anthropic answered 429 at that pace.
        s.readEvery = 30
        #expect(s.readEvery == 180)
        s.readEvery = 60
        #expect(s.readEvery == 180)
        s.readEvery = 10_000
        #expect(s.readEvery == 900)
        s.readEvery = .nan
        #expect(s.readEvery == PollSchedule.floor)
        // The choices only: a second in between (the slider of 202612181729 wrote any) goes to the nearest.
        s.readEvery = 100
        #expect(s.readEvery == 180)
        s.readEvery = 800
        #expect(s.readEvery == 900)
        s.readEvery = 250
        #expect(s.readEvery == 300)
        s.readEvery = 300
        let back = try JSONDecoder().decode(AccountSettings.self, from: JSONEncoder().encode(s))
        #expect(back.readEvery == 300)
        let between = try JSONDecoder().decode(AccountSettings.self, from: Data(#"{"enabled":true,"readEvery":30}"#.utf8))
        #expect(between.readEvery == 180)
        // A file from before the setting: the default.
        let old = try JSONDecoder().decode(AccountSettings.self, from: Data(#"{"enabled":true}"#.utf8))
        #expect(old.readEvery == PollSchedule.floor)
    }

    @Test func backsOffAfter429s() {
        #expect(next(account(five: 20, error: .rateLimited, streak: 1)) == 360)
        #expect(next(account(five: 20, error: .rateLimited, streak: 3)) == 810)
        #expect(next(account(five: 20, error: .rateLimited, streak: 20)) == PollSchedule.maximumBackoff)
        #expect(next(account(five: 20, error: .network, failures: 1)) == PollSchedule.floor)
        #expect(next(account(five: 20, error: .network, failures: 5)) == 1800)
    }

    @Test func whileClaudeSwapRunsOnlyTheActiveAndRarely() {
        #expect(next(account(five: 20), active: false, swap: true) == nil)
        #expect(next(account(five: 20), swap: true) == PollSchedule.deferring)
    }

    @Test func neverLaterThanAReset() {
        var a = account(five: 20)
        a.usage?.fiveHour?.resetsAt = now.addingTimeInterval(200)
        #expect(next(a, active: false) == 260)
    }
}

@Suite("Accounts: state on disk")
struct StateFileTests {
    @Test func roundTripsWithoutSecrets() throws {
        let f = Fixture()
        defer { f.remove() }
        let file = AccountStateFile(url: f.root.appendingPathComponent("s/accounts.json"))
        var state = AccountsState()
        // Whole seconds: a Date with a fraction can move by a few ulps through seconds-since-1970.
        var a = Account(name: "Work", identity: Fixture.identity("work"), plan: Plan(kind: .max20x), addedAt: Date(timeIntervalSince1970: 1_799_990_000))
        a.usage = UsageReading(fiveHour: UsageWindow(percent: 42, resetsAt: Date(timeIntervalSince1970: 1_800_003_600)), weekly: nil, fetchedAt: Date(timeIntervalSince1970: 1_800_000_000))
        state.accounts = [a]
        state.settings.enabled = true
        try file.save(state)
        #expect(file.load() == state)
        let text = try String(contentsOf: try #require(file.url), encoding: .utf8)
        for secret in ["accessToken", "refreshToken", "at-", "rt-", "sk-ant"] { #expect(!text.contains(secret)) }
        let perms = try FileManager.default.attributesOfItem(atPath: try #require(file.url).path)[.posixPermissions] as? NSNumber
        #expect(perms?.intValue == 0o600)
        #expect(AccountStateFile(url: nil).load() == AccountsState())
    }
}

@Suite("Accounts: signals")
struct SignalTests {
    @Test func recognisesClaudeSwap() {
        #expect(SwapToolDetector.isSwapTool(path: "/Applications/claude-swap Menubar.app/Contents/MacOS/python"))
        #expect(SwapToolDetector.isSwapTool(path: "/Users/x/.local/bin/cswap"))
        #expect(!SwapToolDetector.isSwapTool(path: "/usr/bin/python3"))
        #expect(SwapToolDetector.isSwapTool(argument: "/Users/x/.local/bin/cswap"))
        #expect(SwapToolDetector.isSwapTool(argument: "-mclaude_swap"))
        #expect(!SwapToolDetector.isSwapTool(argument: "manage.py"))
        // The real scan runs and answers; what it answers depends on the Mac.
        _ = SwapToolDetector().isRunning()
    }
}
