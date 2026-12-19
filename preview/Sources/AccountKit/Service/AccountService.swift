import Foundation
import Observation

/// What the views and the app talk to. Holds the state, keeps it on disk without secrets, polls usage on a calm
/// schedule while the feature is on, applies the auto-switch policy and runs switches one at a time.
@MainActor @Observable
public final class AccountService {
    public enum Activity: Equatable, Sendable {
        case idle
        case switching(AccountID)
        case signingIn
    }

    public enum Notice: Equatable, Sendable {
        case switched(from: AccountID?, to: AccountID, trigger: SwitchRecord.Trigger)
        case switchFailed(AccountID, AccountEngine.Failure)
        case needsSignIn(AccountID)
        case added(AccountID)
        case refreshed(AccountID)
        case rescuedLogin
        case notSignedIn
        case apiKeyLogin
        case signInFailed
        case keychain
        /// Claude Code keeps its login sealed or split; Zembil does not save or switch it.
        case unsupportedStorage
    }

    public enum Event: Equatable, Sendable {
        case switched(from: AccountID?, to: AccountID, trigger: SwitchRecord.Trigger)
        case switchFailed(AccountID)
        case swapToolChanged(Bool)
        /// Auto-switch found every account at its limit; said once until something changes.
        case allExhausted(until: Date?)
    }

    /// One line per question to Anthropic and per pass, for the owner's log: what was asked, what came back, when the
    /// next reading is due. Accounts by their place in the list, never by name or e-mail; no token, no figure.
    public var onTrace: ((String) -> Void)?

    public private(set) var state: AccountsState
    /// The saved account Claude Code is signed in as now.
    public private(set) var activeID: AccountID?
    /// Claude Code is signed in as an account that is not saved.
    public private(set) var unsavedLogin: AccountIdentity?
    public private(set) var swapToolRunning = false
    public private(set) var activity: Activity = .idle
    public private(set) var notice: Notice?
    public private(set) var lastDecision: AutoSwitchPolicy.Decision?

    public var onEvent: ((Event) -> Void)?

    /// What happened to the accounts, newest first: switches by hand and automatic ones (with both accounts' usage as it
    /// stood when the switch was decided), failed switches, Claude Code's login changed outside Zembil, accounts added and
    /// removed, a refused login, every account at its limit. Kept 30 days and at most 1000 entries, in
    /// `accounts-history.json` beside the state (`AccountHistoryFile`); in memory when the state is. Views follow it by
    /// observation.
    public private(set) var history: [AccountHistoryEntry] = []
    @ObservationIgnored private var historyLog: AccountHistory
    @ObservationIgnored private let historyWriter = HistoryWriter()

    public var settings: AccountSettings { state.settings }
    public var accounts: [Account] { state.accounts }
    public var activeAccount: Account? { state.account(activeID) }
    /// Switching is possible now. A running Claude turn does not matter: a switch never waits for it (owner, 2026-12-19).
    public var canSwitch: Bool { state.settings.enabled && !swapToolRunning && activity != .signingIn }

    private let env: AccountEnvironment
    private let engine: AccountEngine
    private var loop: Task<Void, Never>?
    private var sleeper: LoopSleeper?
    private var signIn: ScratchSignIn?
    /// "Every account is at its limit" was said; it is said again only after the policy decided something else.
    private var toldAllExhausted = false
    /// Automatic switches that failed, by target. Auto-switch tries a target that failed again only after its wait
    /// (`retryDelay`: 30 s, doubling up to 10 minutes), and the history writes one entry per reason until a switch succeeds
    /// or the active account is back under its lines. A failure changes none of the policy's input (no connection, Claude
    /// Code's lock, a missing keychain item), so before, the same switch was tried and written again at once, pass after
    /// pass: 700 entries in 2 s, the whole history gone in 3 (review of feat/acct-history).
    private var failedAuto: [AccountID: FailedAutoSwitch] = [:]
    struct FailedAutoSwitch {
        var attempts: Int
        var retryAt: Date
        var written: Set<AccountHistoryEntry.FailureReason>
    }
    /// Claude Code's login was read at least once since launch: a change after that is one Zembil can tell.
    private var liveSeen = false

    public init(environment: AccountEnvironment) {
        env = environment
        engine = environment.makeEngine()
        state = environment.stateFile.load()
        historyLog = environment.historyFile.load(now: environment.clock())
        history = historyLog.entries
    }

    /// For tests: the engine, to make a switch fail at a step.
    public var engineForTesting: AccountEngine { engine }

    // MARK: - Running

    /// Starts the background loop while the feature is on. Safe to call more than once.
    public func start() {
        guard loop == nil, state.settings.enabled else { return }
        // Each loop sleeps on its own sleeper: a loop stopped in the middle of a pass cannot take over the sleep of the
        // loop that replaced it.
        let sleeper = LoopSleeper()
        self.sleeper = sleeper
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let delay = await self.tick()
                if Task.isCancelled { return }
                await sleeper.sleep(delay)
            }
        }
    }

    public func stop() {
        loop?.cancel()
        loop = nil
        sleeper?.cancel()
        sleeper = nil
    }

    /// Looks now rather than at the next scheduled time: the panel was opened, a setting changed. A poke during a
    /// pass makes the next pass come at once.
    public func poke() { sleeper?.poke() }

    /// Loops that sleep now (at most one); for tests.
    public var sleepingLoopsForTesting: Int { sleeper?.isSleeping == true ? 1 : 0 }

    /// One pass: who is live, usage that is due, the policy. Returns the seconds until the next pass.
    @discardableResult
    public func tick() async -> TimeInterval {
        guard state.settings.enabled else { return 300 }
        let now = env.clock()
        defer { trace("pass done, next pass in \(Int(regularDelay().rounded())) s") }
        updateSwapTool()
        await readLive()
        // A loop stopped during the pass ends without writing what it was cancelled in the middle of.
        guard !Task.isCancelled else { return 0 }
        await fetchDue(now: now)
        guard !Task.isCancelled else { return 0 }
        await refreshPlanIfOld(now: env.clock())
        guard !Task.isCancelled, state.settings.enabled else { return 0 }
        await applyPolicy()
        save()
        pruneHistory()
        return regularDelay()
    }

    private func updateSwapTool() {
        let running = env.swapTool.isRunning()
        if running != swapToolRunning {
            swapToolRunning = running
            onEvent?(.swapToolChanged(running))
        }
    }

    private func readLive() async {
        guard let live = try? await engine.liveState() else { return }
        let was = liveLogin()
        defer {
            // A change Zembil did not make: Claude Code's `/login`, a sign-out, another tool such as claude-swap. Not at
            // the first reading after launch (nothing to compare with), nor while a switch of Zembil's runs (this pass can
            // read its result before the switch itself sets `activeID`; the switch writes its own entry).
            let now = liveLogin()
            let switching = if case .switching = activity { true } else { false }
            if liveSeen, !switching, now != was { record(.loginChanged(from: was, to: now)) }
            liveSeen = true
        }
        if let identity = live.identity {
            if let account = state.account(matching: identity) {
                if activeID != account.id {
                    trace("live login is #\(place(account.id)) (was \(activeID.map { "#\(place($0))" } ?? "none"))")
                    activeID = account.id
                    // The live account changed outside Zembil (a `/login`): its reading belongs to the old token.
                    mutate(account.id) { $0.fetch.nextAt = nil }
                }
                unsavedLogin = nil
            } else {
                if activeID != nil { trace("live login is not saved") }
                activeID = nil
                unsavedLogin = identity
            }
        } else {
            if activeID != nil { trace("no live login") }
            activeID = nil
            unsavedLogin = nil
        }
    }

    private func fetchDue(now: Date) async {
        for account in state.accounts {
            if Task.isCancelled { return }
            let isActive = account.id == activeID
            let due = account.fetch.nextAt.map { $0 <= now } ?? true
            guard due, PollSchedule.nextFetch(for: account, isActive: isActive, settings: state.settings, swapToolRunning: swapToolRunning, now: now) != nil else {
                continue
            }
            await fetch(account.id, isActive: isActive)
        }
    }

    private func fetch(_ id: AccountID, isActive: Bool) async {
        let now = env.clock()
        let previousAttempt = state.account(id)?.fetch.lastAttemptAt
        mutate(id) { $0.fetch.lastAttemptAt = now }
        do {
            let reading = isActive ? try await engine.activeUsage(now: now) : try await engine.savedUsage(id, now: now)
            mutate(id) {
                $0.usage = reading
                $0.fetch.failures = 0
                $0.fetch.rateLimitStreak = 0
                $0.fetch.lastError = nil
                $0.needsSignIn = false
            }
        } catch {
            // Stopped while asking: the request was cancelled, not refused. Nothing is counted.
            if Task.isCancelled {
                mutate(id) { $0.fetch.lastAttemptAt = previousAttempt }
                return
            }
            let wasSignedIn = state.account(id)?.needsSignIn == false
            mutate(id) { a in
                a.fetch.failures += 1
                switch error {
                case let .api(.rateLimited(retry)):
                    a.fetch.lastError = .rateLimited
                    a.fetch.rateLimitStreak += 1
                    a.fetch.nextAt = now.addingTimeInterval((retry ?? 300) + 60)
                case .api(.unauthorized): a.fetch.lastError = .unauthorized
                case .needsSignIn:
                    a.fetch.lastError = .needsSignIn
                    a.needsSignIn = true
                case .noLogin: a.fetch.lastError = .noToken
                case .keychain, .live: a.fetch.lastError = .keychain
                case .api(.server): a.fetch.lastError = .server
                case .api(.badResponse): a.fetch.lastError = .badResponse
                default: a.fetch.lastError = .network
                }
            }
            if error == .needsSignIn {
                notice = .needsSignIn(id)
                // Once each time it turns so: while it stays refused nothing more is written.
                if wasSignedIn, let account = state.account(id) { record(.signInNeeded(AccountRef(account))) }
            }
        }
        if let account = state.account(id) {
            let scheduled = PollSchedule.nextFetch(for: account, isActive: isActive, settings: state.settings, swapToolRunning: swapToolRunning, now: now)
            mutate(id) { a in
                // A Retry-After already set stays when it is later.
                if let s = scheduled, a.fetch.lastError != .rateLimited || (a.fetch.nextAt ?? .distantPast) < s { a.fetch.nextAt = s }
                if scheduled == nil { a.fetch.nextAt = nil }
            }
            if onTrace != nil, let a = state.account(id) {
                let outcome = a.fetch.lastError.map { "\($0)" } ?? "ok"
                let next = a.fetch.nextAt.map { "\(Int($0.timeIntervalSince(env.clock()).rounded())) s" } ?? "never"
                trace("usage #\(place(id)) \(isActive ? "live" : "saved"): \(outcome), took \(String(format: "%.1f", env.clock().timeIntervalSince(now))) s, next in \(next)")
            }
        }
    }

    private func trace(_ line: @autoclosure () -> String) { onTrace?(line()) }
    private func place(_ id: AccountID) -> Int { (state.accounts.firstIndex { $0.id == id } ?? -1) + 1 }

    private func refreshPlanIfOld(now: Date) async {
        guard let id = activeID, let account = state.account(id) else { return }
        if let checked = account.plan?.checkedAt, now.timeIntervalSince(checked) < 6 * 3600 { return }
        if let tried = account.fetch.lastAttemptAt, account.plan?.checkedAt == nil, account.fetch.lastError != nil, now.timeIntervalSince(tried) < 60 { return }
        guard let profile = try? await engine.profile(id, live: true, now: now) else {
            trace("profile #\(place(id)): failed")
            return
        }
        trace("profile #\(place(id)): ok, plan \(profile.plan == nil ? "unknown" : "known")")
        if let uuid = account.identity.accountUUID, uuid != profile.accountUUID { return }
        if let plan = profile.plan { mutate(id) { $0.plan = plan } }
    }

    private func regularDelay() -> TimeInterval {
        let now = env.clock()
        // A switch that waits after a failure is tried again when its wait is over.
        let retries = failedAuto.values.map(\.retryAt).filter { $0 > now }
        let next = (state.accounts.compactMap(\.fetch.nextAt) + retries).min().map { $0.timeIntervalSince(now) } ?? 300
        return min(300, max(5, next))
    }

    /// How long auto-switch waits before it tries a target that failed again: 30 s, doubling with each failure in a row,
    /// at most 10 minutes. Claude Code's lock is free again in seconds; a Mac offline all night is asked a few times an hour.
    static func retryDelay(after attempts: Int) -> TimeInterval { min(600, 30 * pow(2, Double(max(0, attempts - 1)))) }

    // MARK: - Policy and switching

    /// The policy's input as things stand now.
    private func policyInput() -> AutoSwitchPolicy.Input {
        .init(accounts: state.accounts, activeID: activeID, settings: state.settings, lastSwitch: state.lastSwitch,
              swapToolRunning: swapToolRunning, now: env.clock())
    }

    private func applyPolicy() async {
        guard activity == .idle else { return }
        let decision = AutoSwitchPolicy.decide(policyInput())
        lastDecision = decision
        if case let .stay(.allExhausted(until)) = decision {
            if !toldAllExhausted {
                toldAllExhausted = true
                onEvent?(.allExhausted(until: until))
                // Once per episode: a relaunch in the middle of the same one, or a pass whose reading went stale and came
                // back (no switch since, the same time to come back), adds nothing.
                let latest = history.first { entry in
                    switch entry.event {
                    case .allExhausted, .switched: true
                    default: false
                    }
                }
                let same = if case let .allExhausted(written)? = latest?.event { Self.sameEpisode(written, until, now: env.clock()) } else { false }
                if !same { record(.allExhausted(until: until)) }
            }
        } else {
            toldAllExhausted = false
        }
        switch decision {
        case .stay(.underLine), .stay(.off):
            // The reason to switch is gone: a failure after this one is tried and written at once.
            failedAuto.removeAll()
        case .stay: break
        case let .switchTo(id, trigger):
            if let failed = failedAuto[id], env.clock() < failed.retryAt {
                trace("switch to #\(place(id)) waits \(Int(failed.retryAt.timeIntervalSince(env.clock()).rounded())) s after \(failed.attempts) failed")
                return
            }
            await perform(id, trigger: trigger)
        }
    }

    /// The "every account at its limit" written is the same as this one: the same time to come back (to the minute: a
    /// reset time is read to the millisecond and moves a little between readings), or the one written has not come yet.
    static func sameEpisode(_ written: Date?, _ until: Date?, now: Date) -> Bool {
        guard let written else { return until == nil }
        return now < written || until.map { abs($0.timeIntervalSince(written)) < 60 } ?? false
    }

    /// The user asked for this account: switched at once, Claude turns running or not (owner, 2026-12-19: claude-swap
    /// switched mid-turn without a cut; waiting let the turn run into the limit). Claude Code's locks are still taken.
    public func requestSwitch(to id: AccountID) async {
        guard canSwitch, id != activeID, let target = state.account(id), !target.needsSignIn, activity == .idle else { return }
        await perform(id, trigger: .manual)
        save()
    }

    private func perform(_ id: AccountID, trigger: SwitchRecord.Trigger) async {
        updateSwapTool()
        guard !swapToolRunning, state.settings.enabled else {
            activity = .idle
            return
        }
        activity = .switching(id)
        let now = env.clock()
        // The accounts as they were when the switch was decided, before it changes anything: the history says what both
        // read then.
        let before = state.accounts
        let wasActive = activeID
        let wasLogin = liveLogin()
        do {
            let outcome = try await engine.switchTo(id, saved: state.accounts, now: now)
            if !outcome.alreadyActive {
                state.lastSwitch = SwitchRecord(from: outcome.from ?? activeID, to: id, at: now, trigger: trigger)
            }
            if let rescued = outcome.rescued {
                state.rescued.append(rescued)
                notice = .rescuedLogin
            } else {
                notice = .switched(from: outcome.from, to: id, trigger: trigger)
            }
            if let from = outcome.from { mutate(from) { $0.lastActiveAt = now } }
            activeID = id
            unsavedLogin = nil
            mutate(id) { a in
                a.lastActiveAt = now
                a.fetch.nextAt = nil // the new live account is read on the next pass
            }
            onEvent?(.switched(from: outcome.from, to: id, trigger: trigger))
            failedAuto.removeAll()
            if !outcome.alreadyActive, let to = Self.ref(id, in: before) {
                // Who was replaced: the saved account whose login it was; a login that belonged to no saved account (its
                // copy was kept); or none at all (Claude Code was signed out).
                let from: AccountHistoryEntry.Login = if outcome.rescued != nil { .unsaved } else {
                    Self.ref(outcome.from ?? wasActive, in: before).map { .account($0) } ?? .signedOut
                }
                if outcome.rescued != nil { record(.rescuedLogin, at: now) }
                record(.switched(from: from, to: to, trigger: trigger, fromUsage: Self.snapshot(from.account?.id, in: before, at: now),
                                 toUsage: Self.snapshot(id, in: before, at: now)), at: now)
            }
        } catch {
            notice = .switchFailed(id, error)
            if error == .needsSignIn { mutate(id) { $0.needsSignIn = true } }
            onEvent?(.switchFailed(id))
            let reason = AccountHistoryEntry.FailureReason(error)
            var write = true
            if trigger != .manual {
                // Tried again after a wait, not at the next pass; written once per reason until a switch succeeds. A switch
                // by hand is the person's own each time: written each time.
                var failed = failedAuto[id] ?? FailedAutoSwitch(attempts: 0, retryAt: now, written: [])
                failed.attempts += 1
                failed.retryAt = env.clock().addingTimeInterval(Self.retryDelay(after: failed.attempts))
                write = failed.written.insert(reason).inserted
                failedAuto[id] = failed
                trace("switch to #\(place(id)) failed (\(reason.rawValue)), next try in \(Int(Self.retryDelay(after: failed.attempts))) s")
            }
            // A refused login is said by the failure's reason; no second entry for the account turning signed out.
            if write, let to = Self.ref(id, in: before) {
                record(.switchFailed(from: wasLogin, to: to, trigger: trigger, reason: reason), at: now)
            }
        }
        activity = .idle
        save()
        poke()
    }

    // MARK: - Accounts

    /// Saves the login Claude Code holds now. An account already saved gets its copy refreshed.
    @discardableResult
    public func addCurrentLogin() async -> AccountID? {
        guard let live = try? await engine.liveState(), let identity = live.identity else {
            notice = .notSignedIn
            return nil
        }
        if live.isAPIKey {
            notice = .apiKeyLogin
            return nil
        }
        let existing = state.account(matching: identity)
        let id = existing?.id ?? .make()
        do {
            let captured = try await engine.captureLive(into: id)
            if existing == nil {
                var account = Account(id: id, name: Account.defaultName(for: captured.identity.email), identity: captured.identity,
                                      plan: Plan.from(subscriptionType: captured.subscriptionType), addedAt: env.clock())
                account.lastActiveAt = env.clock()
                state.accounts.append(account)
                notice = .added(id)
                record(.added(AccountRef(account)))
            } else {
                mutate(id) {
                    $0.identity = captured.identity
                    $0.needsSignIn = false
                }
                notice = .refreshed(id)
            }
            activeID = id
            unsavedLogin = nil
            save()
            await refreshPlanIfOld(now: env.clock())
            save()
            poke()
            return id
        } catch {
            notice = switch error {
            case .notSignedIn: .notSignedIn
            case .apiKeyLogin: .apiKeyLogin
            case .unsupportedStorage: .unsupportedStorage
            default: .keychain
            }
            return nil
        }
    }

    public struct SignInLaunch: Sendable, Equatable {
        public var command: [String]
        public var environment: [String: String]
        public var removing: [String]
        public var directory: URL
    }

    /// Prepares a sign-in of another account; the app runs `command` in a new tab with `environment`, then calls
    /// `finishSignIn()` when the command ends.
    public func beginSignIn() -> SignInLaunch? {
        guard activity == .idle else { return nil }
        let s = ScratchSignIn(directory: env.signInDirectory, keychain: env.claudeKeychain, userName: env.home.userName)
        do { try s.prepare() } catch {
            notice = .signInFailed
            return nil
        }
        signIn = s
        activity = .signingIn
        return SignInLaunch(command: s.command, environment: s.environment.set, removing: s.environment.removing, directory: s.directory)
    }

    @discardableResult
    public func finishSignIn() async -> AccountID? {
        guard let s = signIn else { return nil }
        signIn = nil
        defer {
            try? s.cleanUp()
            activity = .idle
        }
        guard let got = try? s.collect() else {
            notice = .signInFailed
            return nil
        }
        let existing = state.account(matching: got.identity)
        let id = existing?.id ?? .make()
        do {
            try await engine.store(got.login, oauthAccount: got.oauthAccount, into: id)
        } catch {
            notice = .keychain
            return nil
        }
        if existing == nil {
            let account = Account(id: id, name: Account.defaultName(for: got.identity.email), identity: got.identity,
                                  plan: Plan.from(subscriptionType: got.login.subscriptionType), addedAt: env.clock())
            state.accounts.append(account)
            notice = .added(id)
            record(.added(AccountRef(account)))
        } else {
            mutate(id) {
                $0.needsSignIn = false
                $0.fetch = FetchState()
            }
            notice = .refreshed(id)
        }
        save()
        poke()
        return id
    }

    public func cancelSignIn() {
        if let s = signIn { try? s.cleanUp() }
        signIn = nil
        if activity == .signingIn { activity = .idle }
    }

    public func rename(_ id: AccountID, to name: String) {
        let clean = String(name.trimmingCharacters(in: .whitespacesAndNewlines).filter { !$0.isNewline }.prefix(40))
        // An empty name takes the account back to its default, the e-mail's part before "@" (the nickname is cleared).
        mutate(id) { $0.name = clean.isEmpty ? Account.defaultName(for: $0.identity.email) : clean }
        save()
    }

    public func setInRotation(_ id: AccountID, _ on: Bool) {
        mutate(id) { $0.inRotation = on }
        save()
        poke()
    }

    /// Forgets the account and its keychain item. Claude Code stays signed in when it was the live one.
    public func remove(_ id: AccountID) async {
        await engine.forget(id)
        let account = state.account(id)
        state.accounts.removeAll { $0.id == id }
        if let account { record(.removed(AccountRef(account))) }
        if activeID == id {
            // Claude Code stays signed in, now as a login that is not saved: no login change to write.
            activeID = nil
            unsavedLogin = account?.identity
        }
        save()
        await readLive()
    }

    /// Puts the account at `index` of the list: its priority. Stored with the accounts at once.
    public func move(_ id: AccountID, to index: Int) {
        guard let from = state.index(of: id) else { return }
        let target = max(0, min(index, state.accounts.count - 1))
        guard target != from else { return }
        let account = state.accounts.remove(at: from)
        state.accounts.insert(account, at: target)
        save()
        poke()
    }

    /// The whole order at once (a drag that ended). Ids that are not saved are ignored; saved ones that are missing keep
    /// their places after the given ones.
    public func reorder(_ ids: [AccountID]) {
        var seen = Set<AccountID>()
        let wanted = ids.filter { state.index(of: $0) != nil && seen.insert($0).inserted }
        let rest = state.accounts.filter { !seen.contains($0.id) }
        let next = wanted.compactMap { state.account($0) } + rest
        guard next.map(\.id) != state.accounts.map(\.id) else { return }
        state.accounts = next
        save()
        poke()
    }

    /// 1 for the account auto-switch wants first.
    public func priority(of id: AccountID) -> Int? { state.priority(of: id) }

    // MARK: - Reading now

    /// When a press of Refresh would read at least one account: now, or the moment the rate budget allows it. nil when
    /// nothing can be read (the feature is off, or every account needs a sign-in).
    /// `now`: the caller's own reading of the clock. The panel compares the answer with the time it read; a second reading
    /// here, microseconds later, came back as "not yet" when nothing waited, so Refresh never came back (owner, 2026-12-18).
    public func refreshAllowedAt(now given: Date? = nil) -> Date? {
        guard state.settings.enabled else { return nil }
        let now = given ?? env.clock()
        let times = state.accounts.compactMap { account -> Date? in
            if account.needsSignIn { return nil }
            if swapToolRunning && account.id != activeID { return nil }
            return Self.earliestRead(account, every: state.settings.readEvery, now: now)
        }
        return times.min().map { max($0, now) }
    }

    /// The soonest this account may be asked again: never more often than `readEvery`, and not before a 429's wait is over.
    static func earliestRead(_ account: Account, every: TimeInterval, now: Date) -> Date {
        var at = (account.fetch.lastAttemptAt ?? .distantPast).addingTimeInterval(every)
        if account.fetch.lastError == .rateLimited, let next = account.fetch.nextAt { at = max(at, next) }
        return at
    }

    /// Reads every account the budget allows now, at the next pass (which comes at once). Returns whether any will be read.
    @discardableResult
    public func refreshNow() -> Bool {
        guard state.settings.enabled else { return false }
        let now = env.clock()
        var any = false
        for account in state.accounts where !account.needsSignIn && (!swapToolRunning || account.id == activeID) {
            guard Self.earliestRead(account, every: state.settings.readEvery, now: now) <= now else { continue }
            mutate(account.id) { $0.fetch.nextAt = now }
            any = true
        }
        if any { poke() }
        return any
    }

    /// What auto-switch would do, in the policy's terms, as things stand now.
    public var forecast: AutoSwitchPolicy.Forecast { AutoSwitchPolicy.forecast(policyInput()) }

    /// The service's clock (tests and demos fix it).
    public var now: Date { env.clock() }

    // MARK: - Settings

    public func setEnabled(_ on: Bool) {
        state.settings.enabled = on
        save()
        if on { start(); poke() } else { stop() }
    }

    public func setAutoSwitch(_ on: Bool) {
        state.settings.autoSwitch = on
        save()
        poke()
    }

    /// How often the active account is read (seconds, 3 up to 15 minutes); the next pass uses it at once. Each next
    /// reading is planned again from the last one: kept as planned with the old interval, a shorter one chosen later
    /// read only when the old wait was over (owner, 2026-12-18). A 429's or an error's wait stays.
    public func setReadEvery(_ seconds: TimeInterval) {
        let clamped = AccountSettings.clampedReadEvery(seconds)
        guard clamped != state.settings.readEvery else { return }
        state.settings.readEvery = clamped
        guard state.settings.enabled else { return }
        let now = env.clock()
        for account in state.accounts where account.fetch.lastError == nil && account.fetch.lastAttemptAt != nil {
            let next = PollSchedule.nextFetch(for: account, isActive: account.id == activeID, settings: state.settings,
                                              swapToolRunning: swapToolRunning, now: now)
            mutate(account.id) { $0.fetch.nextAt = next }
        }
        save()
        poke()
    }

    public func setLines(fiveHour: Double? = nil, weekly: Double? = nil) {
        var rules = state.settings.rules
        if let f = fiveHour { rules.fiveHourLine = f }
        if let w = weekly { rules.weeklyLine = w }
        setRules(rules)
    }

    /// The rules of auto-switch, from the settings (at launch and on every change). Kept in the state too, within range.
    public func setRules(_ rules: AutoSwitchRules) {
        let clamped = rules.clamped
        guard clamped != state.settings.rules else { return }
        state.settings.rules = clamped
        // With the feature off nothing is written: the rules come again from the settings at the next launch.
        guard state.settings.enabled else { return }
        save()
        poke()
    }

    public func dismissNotice() { notice = nil }

    // MARK: - History

    /// Forgets every entry, on disk too.
    public func clearHistory() {
        historyLog.removeAll()
        history = []
        saveHistory()
    }

    private func record(_ event: AccountHistoryEntry.Event, at: Date? = nil) {
        let now = env.clock()
        historyLog.append(AccountHistoryEntry(at: at ?? now, event: event), now: now)
        history = historyLog.entries
        saveHistory()
    }

    /// Entries that grew older than 30 days while Zembil ran go at the next pass.
    private func pruneHistory() {
        guard let oldest = history.last?.at, env.clock().timeIntervalSince(oldest) > AccountHistory.maxAge else { return }
        historyLog.prune(now: env.clock())
        history = historyLog.entries
        saveHistory()
    }

    /// The file is written off the main thread, one write after another (`HistoryWriter`): a slow or failing disk never
    /// holds a switch up, and a failed write loses nothing in memory.
    private func saveHistory() {
        guard env.historyFile.url != nil, let data = try? AccountHistoryFile.encode(historyLog) else { return }
        historyWriter.write(data, to: env.historyFile)
    }

    /// Who Claude Code is signed in as, as the last reading saw it.
    private func liveLogin() -> AccountHistoryEntry.Login {
        if let ref = Self.ref(activeID, in: state.accounts) { return .account(ref) }
        return unsavedLogin != nil ? .unsaved : .signedOut
    }

    /// Returns when every write of the history file asked for so far is done: at quit, so the last entry is not lost.
    public func flushHistory() { historyWriter.wait() }

    static func ref(_ id: AccountID?, in accounts: [Account]) -> AccountRef? {
        id.flatMap { id in accounts.first { $0.id == id } }.map(AccountRef.init)
    }

    static func snapshot(_ id: AccountID?, in accounts: [Account], at now: Date) -> UsageSnapshot? {
        UsageSnapshot(id.flatMap { id in accounts.first { $0.id == id } }?.usage, at: now)
    }

    // MARK: - Helpers

    private func mutate(_ id: AccountID, _ change: (inout Account) -> Void) {
        guard let i = state.index(of: id) else { return }
        change(&state.accounts[i])
    }

    private func save() { try? env.stateFile.save(state) }

    /// For tests and demos: put readings in without the network.
    public func setUsageForTesting(_ id: AccountID, _ usage: UsageReading?) { mutate(id) { $0.usage = usage } }
    public func setActiveForTesting(_ id: AccountID?) { activeID = id }
    public func setSwapToolForTesting(_ running: Bool) { swapToolRunning = running }
    public func setStateForTesting(_ state: AccountsState) { self.state = state }
    public func setActivityForTesting(_ activity: Activity) { self.activity = activity }
    public func setNoticeForTesting(_ notice: Notice?) { self.notice = notice }
    /// For tests and demos: an entry as the service would write it (a made-up night), written to the file too.
    public func recordForTesting(_ event: AccountHistoryEntry.Event, at: Date) { record(event, at: at) }
    /// For tests: returns when every write of the history file asked for so far is done.
    public func flushHistoryForTesting() { flushHistory() }
    /// For tests: history writes that failed.
    public var historyWriteFailuresForTesting: Int { historyWriter.failures }
}

/// One loop's sleep: ended early by a poke, at once by a stop. A poke that comes while the loop works is kept, so the
/// next sleep ends at once. The timer of a sleep that a poke ended is cancelled and cannot cut a later sleep short.
@MainActor
final class LoopSleeper {
    private var waiter: CheckedContinuation<Void, Never>?
    private var timer: Task<Void, Never>?
    private var poked = false
    private var cancelled = false

    var isSleeping: Bool { waiter != nil }

    func sleep(_ seconds: TimeInterval) async {
        if cancelled { return }
        if poked {
            poked = false
            return
        }
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            waiter = c
            timer = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(1, seconds)))
                guard !Task.isCancelled else { return }
                self?.wake()
            }
        }
    }

    func poke() {
        if waiter == nil { poked = true } else { wake() }
    }

    func cancel() {
        cancelled = true
        wake()
    }

    private func wake() {
        timer?.cancel()
        timer = nil
        guard let w = waiter else { return }
        waiter = nil
        w.resume()
    }
}
