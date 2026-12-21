import Foundation
import Testing
@testable import AccountKit

/// The accounts history (feat/acct-history): what is written at each point, the usage taken before a switch, how long
/// it is kept, the file, and that it never holds a switch up.
@MainActor
@Suite("Accounts: history")
struct HistoryTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Usage answers by token, each account with its own two figures; a refused token renewal when `refuseRenewal`.
    func answer(_ f: Fixture, work: (Double?, Double?), home: (Double?, Double?), refuseRenewal: Bool = false) {
        f.transport.answer { request in
            let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
            switch request.url?.path {
            case "/api/oauth/usage":
                if auth.hasPrefix("Bearer at-work") { return .init(json: Fixture.usageJSON(five: work.0, week: work.1)) }
                if auth.hasPrefix("Bearer at-home") { return .init(json: Fixture.usageJSON(five: home.0, week: home.1)) }
                return .init(status: 401, json: "{}")
            case "/api/oauth/profile":
                let who = auth.hasPrefix("Bearer at-work") ? "work" : "home"
                return .init(json: #"{"account": {"uuid": "uuid-\#(who)"}, "organization": {"uuid": "org-\#(who)", "rate_limit_tier": "default_claude_max_20x"}}"#)
            case "/v1/oauth/token":
                if refuseRenewal { return .init(status: 400, json: #"{"error": "invalid_grant"}"#) }
                // Each account gets its own: an automatic switch renews its target first, whoever that is.
                let body = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: String] } ?? [:]
                let who = body["refresh_token"]?.hasPrefix("rt-work") == true ? "work" : "home"
                return .init(json: #"{"access_token": "at-\#(who)-2", "refresh_token": "rt-\#(who)-2", "expires_in": 28800}"#)
            default: return nil
            }
        }
    }

    func service(_ f: Fixture, clock: TestClock, environment: AccountEnvironment? = nil) -> AccountService {
        let s = AccountService(environment: environment ?? f.environment(clock: clock.closure))
        s.setEnabled(true)
        s.stop() // driven by tick()
        return s
    }

    /// Saved home, then work; Claude Code signed in as work. Work is below home in the priority order.
    func twoAccounts(_ s: AccountService, _ f: Fixture, clock: TestClock) async throws -> (work: AccountID, home: AccountID) {
        try f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: clock.now))
        let home = try #require(await s.addCurrentLogin())
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        let work = try #require(await s.addCurrentLogin())
        return (work, home)
    }

    func switches(_ s: AccountService) -> [(from: AccountHistoryEntry.Login, to: AccountRef, trigger: SwitchRecord.Trigger?, fromUsage: UsageSnapshot?, toUsage: UsageSnapshot?)] {
        s.history.compactMap { if case let .switched(a, b, t, u, v) = $0.event { (a, b, t, u, v) } else { nil } }
    }

    func historyFile(_ f: Fixture) -> URL { f.root.appendingPathComponent("state/accounts-history.json") }

    // MARK: what is written

    @Test func addingTwoAccountsWritesTwoEntries() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        #expect(s.history.map(\.event) == [.added(AccountRef(id: ids.work, label: "work")), .added(AccountRef(id: ids.home, label: "home"))])
        // Adding the same login again only refreshes it: nothing new.
        _ = await s.addCurrentLogin()
        #expect(s.history.count == 2)
    }

    @Test func aManualSwitchIsWrittenWithBothAccountsUsage() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (30, 12), home: (10, 4))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        await s.tick()
        clock.advance(60)
        await s.requestSwitch(to: ids.home)
        let entry = try #require(s.history.first)
        #expect(entry.at == clock.now)
        let sw = try #require(switches(s).first)
        #expect(sw.from == .account(AccountRef(id: ids.work, label: "work")) && sw.to == AccountRef(id: ids.home, label: "home"))
        #expect(sw.trigger == .manual)
        #expect(sw.fromUsage == UsageSnapshot(fiveHour: 30, weekly: 12, readAt: start))
        #expect(sw.toUsage == UsageSnapshot(fiveHour: 10, weekly: 4, readAt: start))
        // A switch to the account already active is no switch.
        await s.requestSwitch(to: ids.home)
        #expect(switches(s).count == 1)
    }

    @Test func theUsageIsTheOneBeforeTheSwitch() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (93, 20), home: (10, 5))
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        s.setAutoSwitch(true)
        await s.tick()
        let sw = try #require(switches(s).first)
        #expect(sw.trigger == .fiveHour)
        #expect(sw.fromUsage?.fiveHour == 93 && sw.toUsage?.fiveHour == 10)
        // Readings after the switch change the accounts, not what the history says of that moment.
        answer(f, work: (40, 20), home: (55, 5))
        clock.advance(400)
        await s.tick()
        let same = try #require(switches(s).last)
        #expect(same.fromUsage?.fiveHour == 93 && same.toUsage?.fiveHour == 10)
        #expect(same.fromUsage?.readAt == start)
    }

    @Test func aWeeklyLineIsWrittenAsWeekly() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 96), home: (10, 5))
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        s.setAutoSwitch(true)
        await s.tick()
        let sw = try #require(switches(s).first)
        #expect(sw.trigger == .weekly && sw.fromUsage?.weekly == 96)
    }

    @Test func aFullAccountIsWrittenAsExhausted() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (100, 30), home: (10, 5))
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        s.setAutoSwitch(true)
        await s.tick()
        let sw = try #require(switches(s).first)
        #expect(sw.trigger == .exhausted && sw.fromUsage?.fiveHour == 100)
    }

    @Test func theWayBackToPriorityIsWrittenAsPriority() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        // Home is first in the order; it is full, so auto-switch leaves it for work.
        answer(f, work: (10, 5), home: (93, 20))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        await s.requestSwitch(to: ids.home)
        // After the pause that follows any switch.
        clock.advance(400)
        s.setAutoSwitch(true)
        await s.tick()
        #expect(s.activeID == ids.work)
        // Its five hours reset: once the pause is over and it is read again, auto-switch goes back to it.
        answer(f, work: (12, 5), home: (5, 20))
        clock.advance(600)
        s.setUsageForTesting(ids.home, UsageReading(fiveHour: UsageWindow(percent: 5, resetsAt: clock.now.addingTimeInterval(5 * 3600)),
                                                     weekly: UsageWindow(percent: 20, resetsAt: clock.now.addingTimeInterval(86400)), fetchedAt: clock.now))
        await s.tick()
        #expect(s.activeID == ids.home)
        #expect(switches(s).map(\.trigger) == [.priority, .fiveHour, .manual])
        let back = try #require(switches(s).first)
        #expect(back.from.account?.id == ids.work && back.to.id == ids.home && back.toUsage?.fiveHour == 5)
    }

    @Test func aFailedSwitchIsWrittenWithItsReason() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10), refuseRenewal: true)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        // Home's stored token has run out and its renewal is refused.
        clock.advance(9 * 3600)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.work)
        let entry = try #require(s.history.first)
        #expect(entry.event == .switchFailed(from: .account(AccountRef(id: ids.work, label: "work")), to: AccountRef(id: ids.home, label: "home"),
                                             trigger: .manual, reason: .needsSignIn))
        // The refused login is said by the failure; it is not written a second time as "has to sign in".
        await s.tick()
        #expect(!s.history.contains { if case .signInNeeded = $0.event { true } else { false } })
    }

    // MARK: a failed automatic switch (review of feat/acct-history)

    /// Work at 95 % of 5 hours, home at 5 %, auto-switch on, Claude Code signed in as work. Home has no keychain item yet,
    /// so a switch to it fails ("other") and changes none of the policy's input; the server answers 500 to everything.
    func failingScene(_ f: Fixture, clock: TestClock) throws -> AccountService {
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: start))
        f.transport.answer { _ in .init(status: 500, json: "{}") }
        let s = AccountService(environment: f.environment(clock: clock.closure))
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        state.accounts = ["work", "home"].map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0), addedAt: start) }
        s.setStateForTesting(state)
        s.stop()
        for (id, five) in [("work", 95.0), ("home", 5.0)] {
            s.setUsageForTesting(AccountID(id), UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: start.addingTimeInterval(3 * 3600)), weekly: nil, fetchedAt: start))
        }
        s.setActiveForTesting(AccountID("work"))
        return s
    }

    func failures(_ s: AccountService) -> [(to: AccountRef, trigger: SwitchRecord.Trigger?, reason: AccountHistoryEntry.FailureReason)] {
        s.history.compactMap { if case let .switchFailed(_, to, t, r) = $0.event { (to, t, r) } else { nil } }
    }

    final class Count { var n = 0 }

    func countingFailures(_ s: AccountService) -> Count {
        let tries = Count()
        s.onEvent = { if case .switchFailed = $0 { tries.n += 1 } }
        return tries
    }

    @Test func aFailedAutomaticSwitchIsWrittenOnceAndTriedAgainOnlyAfterAWait() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = try failingScene(f, clock: clock)
        let tries = countingFailures(s)
        // Five passes in a row (each one at once, as the poke after a failure makes them): one try, one entry.
        for _ in 0 ..< 5 { await s.tick() }
        #expect(tries.n == 1)
        #expect(failures(s).map(\.reason) == [.other])
        #expect(failures(s).first?.trigger == .fiveHour && failures(s).first?.to.id == AccountID("home"))
        // After 30 s it is tried again; the same reason is not written again.
        clock.advance(31)
        await s.tick()
        #expect(tries.n == 2 && failures(s).count == 1)
        // The wait doubles: 60 s after the second failure.
        clock.advance(31)
        await s.tick()
        #expect(tries.n == 2)
        clock.advance(30)
        await s.tick()
        #expect(tries.n == 3 && failures(s).count == 1)
        // A switch by hand is the person's own: written each time.
        await s.requestSwitch(to: AccountID("home"))
        await s.requestSwitch(to: AccountID("home"))
        #expect(failures(s).map(\.trigger) == [.manual, .manual, .fiveHour])
        #expect(AccountService.retryDelay(after: 1) == 30 && AccountService.retryDelay(after: 3) == 120 && AccountService.retryDelay(after: 12) == 600)
    }

    @Test func aFailedAutomaticSwitchDoesNotSpinTheLoop() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = try failingScene(f, clock: clock)
        let tries = countingFailures(s)
        // The review's run: 694 entries in 2 s.
        s.start()
        try await Task.sleep(for: .seconds(1))
        s.stop()
        #expect(tries.n == 1)
        #expect(failures(s).count == 1)
    }

    @Test func aNewReasonIsWrittenAndASwitchThatWorksEndsTheWait() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        let s = try failingScene(f, clock: clock)
        await s.tick()
        #expect(failures(s).map(\.reason) == [.other])
        // Home's login is saved now, but its token ran out and the server fails to renew it: another reason, written.
        try f.save("home", login: Fixture.login("home", expiresIn: -60, from: clock.now), id: AccountID("home"))
        clock.advance(31)
        await s.tick()
        #expect(failures(s).map(\.reason) == [.server, .other])
        // The server renews it once the wait is over: the switch goes through, and nothing waits any more.
        answer(f, work: (95, 10), home: (5, 10))
        clock.advance(61)
        await s.tick()
        #expect(s.activeID == AccountID("home"))
        #expect(switches(s).count == 1 && failures(s).count == 2)
    }

    @Test func theReasonsOfAFailureReadAsTheHistorySaysThem() {
        #expect(AccountHistoryEntry.FailureReason(.api(.network)) == .network)
        #expect(AccountHistoryEntry.FailureReason(.api(.server(503))) == .server)
        #expect(AccountHistoryEntry.FailureReason(.api(.rateLimited(retryAfter: 60))) == .server)
        #expect(AccountHistoryEntry.FailureReason(.switchFailed(.busy("x"))) == .busy)
        #expect(AccountHistoryEntry.FailureReason(.noLogin) == .other)
    }

    // MARK: Claude Code's login changed outside Zembil

    @Test func aLoginChangedOutsideZembilIsWritten() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        let work = AccountRef(id: ids.work, label: "work"), home = AccountRef(id: ids.home, label: "home")
        func outside() -> [AccountHistoryEntry.Event] { s.history.compactMap { if case .loginChanged = $0.event { $0.event } else { nil } } }
        // The first reading after launch has nothing to compare with.
        await s.tick()
        #expect(outside().isEmpty)
        // claude-swap (or a `/login`) moves Claude Code to home overnight.
        try f.signIn("home", login: Fixture.login("home", expiresIn: 8 * 3600, from: clock.now))
        clock.advance(60)
        await s.tick()
        #expect(s.activeID == ids.home)
        #expect(outside() == [.loginChanged(from: .account(work), to: .account(home))])
        // A login that is not saved, then none at all.
        try f.signIn("stranger", login: Fixture.login("stranger", from: clock.now))
        await s.tick()
        try f.claudeKeychain.delete(service: ClaudeHome.keychainService, account: "tester")
        try Fixture.config(oauthAccount: nil).write(to: f.home.globalConfig)
        await s.tick()
        #expect(outside().first == .loginChanged(from: .unsaved, to: .signedOut))
        #expect(outside().count == 3)
        // Zembil's own switch is a switch, from no login at all; the next reading sees nothing new.
        await s.requestSwitch(to: ids.work)
        #expect(s.activeID == ids.work)
        #expect(switches(s).first?.from == .signedOut)
        await s.tick()
        #expect(outside().count == 3)
        // Removing the live account leaves Claude Code signed in as it was: no change to write.
        await s.remove(ids.work)
        await s.tick()
        #expect(outside().count == 3)
    }

    @Test func everyAccountFullIsOneEntryWhileItsResetTimeMovesALittle() async throws {
        #expect(AccountService.sameEpisode(start, start.addingTimeInterval(0.004), now: start.addingTimeInterval(7200)))
        #expect(AccountService.sameEpisode(start, start.addingTimeInterval(-1800), now: start.addingTimeInterval(-3600)))
        #expect(!AccountService.sameEpisode(start, start.addingTimeInterval(3600), now: start.addingTimeInterval(60)))
        #expect(AccountService.sameEpisode(nil, nil, now: start) && !AccountService.sameEpisode(nil, start, now: start))
    }

    @Test func aRefusedLoginIsWrittenOnceEachTimeItHappens() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10), refuseRenewal: true)
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        clock.advance(9 * 3600)
        try f.signIn("work", login: Fixture.login("work", expiresIn: 8 * 3600, from: clock.now))
        await s.tick()
        clock.advance(3600)
        await s.tick()
        let refused = s.history.filter { $0.event == .signInNeeded(AccountRef(id: ids.home, label: "home")) }
        #expect(refused.count == 1)
    }

    @Test func removingAnAccountIsWritten() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        s.rename(ids.home, to: "Home")
        await s.remove(ids.home)
        #expect(s.history.first?.event == .removed(AccountRef(id: ids.home, label: "Home")))
    }

    @Test func everyAccountFullIsWrittenOncePerEpisodeEvenAcrossALaunch() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        func scene() -> AccountService {
            let s = AccountService(environment: f.environment(clock: clock.closure))
            var state = AccountsState()
            state.settings.enabled = true
            state.settings.autoSwitch = true
            state.accounts = ["work", "home"].map { Account(id: AccountID($0), name: $0, identity: Fixture.identity($0), addedAt: start) }
            s.setStateForTesting(state)
            s.stop()
            for id in ["work", "home"] {
                s.setUsageForTesting(AccountID(id), UsageReading(fiveHour: UsageWindow(percent: 100, resetsAt: start.addingTimeInterval(3600)), weekly: nil, fetchedAt: start))
            }
            s.setActiveForTesting(AccountID("work"))
            return s
        }
        try f.signIn("work", login: Fixture.login("work", from: start))
        f.transport.answer { _ in .init(status: 500, json: "{}") }
        let s = scene()
        await s.tick()
        await s.tick()
        let full = AccountHistoryEntry.Event.allExhausted(until: start.addingTimeInterval(3600))
        #expect(s.history.filter { $0.event == full }.count == 1)
        s.flushHistoryForTesting()
        // Zembil starts again in the middle of the same episode: still one.
        let again = scene()
        #expect(again.history.filter { $0.event == full }.count == 1)
        await again.tick()
        #expect(again.history.filter { $0.event == full }.count == 1)
    }

    // MARK: kept, read back, cleared

    @Test func entriesOlderThanThirtyDaysGo() {
        var history = AccountHistory()
        let old = AccountHistoryEntry(at: start.addingTimeInterval(-31 * 86400), event: .rescuedLogin)
        let recent = AccountHistoryEntry(at: start.addingTimeInterval(-29 * 86400), event: .rescuedLogin)
        history.append(old, now: start.addingTimeInterval(-31 * 86400))
        history.append(recent, now: start.addingTimeInterval(-29 * 86400))
        #expect(history.count == 2)
        history.prune(now: start)
        #expect(history.entries == [recent])
    }

    @Test func atMostAThousandEntriesTheNewestKept() {
        var history = AccountHistory()
        for i in 0 ..< 1005 { history.append(AccountHistoryEntry(id: "e\(i)", at: start.addingTimeInterval(Double(i)), event: .rescuedLogin), now: start.addingTimeInterval(Double(i))) }
        #expect(history.count == AccountHistory.maxCount)
        #expect(history.entries.first?.id == "e1004" && history.entries.last?.id == "e5")
    }

    @Test func anEntryOutOfOrderTakesItsPlace() {
        var history = AccountHistory()
        for (id, t) in [("a", 10.0), ("c", 30), ("b", 20)] { history.append(AccountHistoryEntry(id: id, at: start.addingTimeInterval(t), event: .rescuedLogin), now: start) }
        #expect(history.entries.map(\.id) == ["c", "b", "a"])
    }

    @Test func theFileRoundTripsEveryKind() throws {
        let f = Fixture()
        defer { f.remove() }
        let file = AccountHistoryFile(url: historyFile(f))
        let work = AccountRef(id: AccountID("work"), label: "Work"), home = AccountRef(id: AccountID("home"), label: "Home")
        let events: [AccountHistoryEntry.Event] = [
            .added(work),
            .switched(from: .account(work), to: home, trigger: .fiveHour, fromUsage: UsageSnapshot(fiveHour: 95, weekly: nil, readAt: start), toUsage: UsageSnapshot(fiveHour: 3, weekly: 40, readAt: start)),
            .switched(from: .unsaved, to: work, trigger: .manual, fromUsage: nil, toUsage: nil),
            .switchFailed(from: .account(home), to: work, trigger: .priority, reason: .keychain),
            .allExhausted(until: start.addingTimeInterval(3600)), .allExhausted(until: nil),
            .signInNeeded(home), .removed(home), .rescuedLogin,
            .loginChanged(from: .account(work), to: .signedOut), .loginChanged(from: .unsaved, to: .account(home)),
            .switchFailed(from: .signedOut, to: home, trigger: .weekly, reason: .server),
        ]
        var history = AccountHistory()
        for (i, e) in events.enumerated() { history.append(AccountHistoryEntry(at: start.addingTimeInterval(Double(i)), event: e), now: start) }
        try file.save(history)
        let read = file.load(now: start.addingTimeInterval(60))
        #expect(read == history)
        // Names only: no token, no e-mail.
        let text = try String(contentsOf: historyFile(f), encoding: .utf8)
        #expect(!text.contains("@") && !text.contains("at-") && !text.contains("rt-"))
        let mode = try FileManager.default.attributesOfItem(atPath: historyFile(f).path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
    }

    @Test func aMissingOrDamagedFileStartsEmpty() throws {
        let f = Fixture()
        defer { f.remove() }
        let file = AccountHistoryFile(url: historyFile(f))
        #expect(file.load(now: start).count == 0)
        try FileManager.default.createDirectory(at: historyFile(f).deletingLastPathComponent(), withIntermediateDirectories: true)
        for junk in ["", "not json", "{\"version\": 1, \"entries\": 7}", "[1, 2]", "{\"entries\": [{\"kind\": \"added\"}]}"] {
            try Data(junk.utf8).write(to: historyFile(f))
            #expect(file.load(now: start).count == 0)
        }
        // The service starts with it too.
        let clock = TestClock(start)
        let s = AccountService(environment: f.environment(clock: clock.closure))
        #expect(s.history.isEmpty)
    }

    @Test func entriesOfANewerBuildAreKeptAndWrittenBack() throws {
        let f = Fixture()
        defer { f.remove() }
        let t = start.timeIntervalSince1970
        let json = """
        {"version": 2, "entries": [
          {"id": "a", "at": \(t - 30), "kind": "added", "account": {"id": "work", "label": "Work"}},
          {"id": "x", "at": \(t - 20), "kind": "teleported", "where": {"planet": "Mars"}},
          {"id": "y", "kind": "noTime"},
          {"id": "b", "at": \(t - 10), "kind": "switchFailed", "to": {"id": "work", "label": "Work"}, "trigger": "manual", "reason": "solarFlare"}
        ]}
        """
        try FileManager.default.createDirectory(at: historyFile(f).deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(json.utf8).write(to: historyFile(f))
        let file = AccountHistoryFile(url: historyFile(f))
        var history = file.load(now: start)
        #expect(history.entries.map(\.id) == ["b", "a"])
        #expect(history.count == 3) // the unknown kind is kept, the one without a time is not
        // A reason this build does not know reads as "other".
        #expect(history.entries.first?.event == .switchFailed(from: .unsaved, to: AccountRef(id: AccountID("work"), label: "Work"), trigger: .manual, reason: .other))
        history.append(AccountHistoryEntry(id: "c", at: start, event: .rescuedLogin), now: start)
        try file.save(history)
        let text = try String(contentsOf: historyFile(f), encoding: .utf8)
        #expect(text.contains("teleported") && text.contains("Mars"))
        #expect(file.load(now: start).count == 4)
    }

    @Test func clearingEmptiesTheFileToo() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        s.flushHistoryForTesting()
        #expect(AccountHistoryFile(url: historyFile(f)).load(now: clock.now).count == 2)
        s.clearHistory()
        #expect(s.history.isEmpty)
        s.flushHistoryForTesting()
        #expect(AccountHistoryFile(url: historyFile(f)).load(now: clock.now).count == 0)
        // And a new launch reads it empty.
        #expect(AccountService(environment: f.environment(clock: clock.closure)).history.isEmpty)
    }

    @Test func theHistoryOutlivesALaunchAndAgesOut() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        _ = try await twoAccounts(s, f, clock: clock)
        s.flushHistoryForTesting()
        #expect(AccountService(environment: f.environment(clock: clock.closure)).history == s.history)
        clock.advance(31 * 86400)
        #expect(AccountService(environment: f.environment(clock: clock.closure)).history.isEmpty)
        // A running service drops them at its next pass.
        await s.tick()
        #expect(s.history.isEmpty)
    }

    @Test func aTriggerOfANewerBuildStillShowsAndGoesBackAsItWas() throws {
        let f = Fixture()
        defer { f.remove() }
        let t = start.timeIntervalSince1970
        let json = """
        {"version": 3, "entries": [
          {"id": "a", "at": \(t - 30), "kind": "switched", "from": {"id": "work", "label": "Work"}, "to": {"id": "home", "label": "Home"}, "trigger": "sunrise"},
          {"id": "b", "at": \(t - 20), "kind": "loginChanged", "fromLogin": "signedOut", "to": {"id": "home", "label": "Home"}},
          {"id": "c", "at": \(t - 10), "kind": "switched", "fromLogin": "signedOut", "to": {"id": "work", "label": "Work"}, "trigger": "manual"}
        ]}
        """
        try FileManager.default.createDirectory(at: historyFile(f).deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(json.utf8).write(to: historyFile(f))
        let file = AccountHistoryFile(url: historyFile(f))
        var history = file.load(now: start)
        let work = AccountRef(id: AccountID("work"), label: "Work"), home = AccountRef(id: AccountID("home"), label: "Home")
        #expect(history.entries.map(\.event) == [
            .switched(from: .signedOut, to: work, trigger: .manual, fromUsage: nil, toUsage: nil),
            .loginChanged(from: .signedOut, to: .account(home)),
            .switched(from: .account(work), to: home, trigger: nil, fromUsage: nil, toUsage: nil),
        ])
        history.append(AccountHistoryEntry(id: "d", at: start, event: .rescuedLogin), now: start)
        try file.save(history)
        let text = try String(contentsOf: historyFile(f), encoding: .utf8)
        // The newer build's trigger and version go back as they were.
        #expect(text.contains("sunrise") && text.contains("\"version\":3"))
        #expect(file.load(now: start) == history)
    }

    @Test func theFileLivesBesideTheState() {
        let state = AccountStateFile(url: URL(fileURLWithPath: "/tmp/somewhere/accounts.json"))
        #expect(AccountHistoryFile.beside(state).url?.path == "/tmp/somewhere/accounts-history.json")
        #expect(AccountHistoryFile.beside(AccountStateFile(url: nil)).url == nil)
    }

    // MARK: never in the way

    @Test func aFailedWriteDoesNotHoldASwitchUp() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        // The history's folder is a file: every write fails.
        let blocker = f.root.appendingPathComponent("blocker")
        try Data("x".utf8).write(to: blocker)
        var env = f.environment(clock: clock.closure)
        env.historyFile = AccountHistoryFile(url: blocker.appendingPathComponent("accounts-history.json"))
        answer(f, work: (30, 10), home: (10, 10))
        let s = service(f, clock: clock, environment: env)
        let ids = try await twoAccounts(s, f, clock: clock)
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.home)
        #expect(f.liveLogin()?.accessToken == "at-home-2")
        #expect(switches(s).count == 1)
        s.flushHistoryForTesting()
        #expect(s.historyWriteFailuresForTesting >= 3)
        // The state is still written.
        #expect(FileManager.default.fileExists(atPath: f.root.appendingPathComponent("state/accounts.json").path))
    }

    @Test func aNotSavedLoginThatWasReplacedIsWritten() async throws {
        let f = Fixture(), clock = TestClock(start)
        defer { f.remove() }
        answer(f, work: (10, 10), home: (10, 10))
        let s = service(f, clock: clock)
        let ids = try await twoAccounts(s, f, clock: clock)
        try f.signIn("stranger", login: Fixture.login("stranger", from: clock.now))
        await s.tick()
        await s.requestSwitch(to: ids.home)
        #expect(s.activeID == ids.home)
        let sw = try #require(switches(s).first)
        #expect(sw.from == .unsaved && sw.to.id == ids.home)
        #expect(s.history.dropFirst().first?.event == .rescuedLogin)
    }
}
