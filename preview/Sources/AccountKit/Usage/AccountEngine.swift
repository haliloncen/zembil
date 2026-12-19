import Foundation

/// Runs one operation at a time, in order, across suspension points. Token renewals and switches go through it: a
/// renewal that interleaved with a switch could activate a refresh token it had just spent.
actor SerialGate {
    private var busy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func run<T: Sendable>(_ operation: @Sendable () async throws -> T) async rethrows -> T {
        if busy {
            await withCheckedContinuation { waiting.append($0) }
        } else {
            busy = true
        }
        defer {
            if waiting.isEmpty { busy = false } else { waiting.removeFirst().resume() }
        }
        return try await operation()
    }
}

/// Everything that touches a token: reading usage, renewing a saved account's token, switching, saving a login.
/// The live login (Claude Code's) is only ever read for usage; it is renewed by Claude Code, never here.
public actor AccountEngine {
    public let live: LiveLogin
    public let vault: AccountVault
    public let api: AnthropicAPI
    public var switcher: AccountSwitcher
    private let gate = SerialGate()
    // l10n-scan: off (a queue's label, not UI)
    private let io = DispatchQueue(label: "works.halil.zembil.accounts.io")
    // l10n-scan: on
    /// Successors the vault refused to store. Written before anything else; never spent again.
    private var unsaved: [AccountID: AccountVault.Entry] = [:]

    /// Renew a saved account's token when it would expire within this time.
    public static let renewalMargin: TimeInterval = 10 * 60
    /// Before a switch the target's token must last this long: twice Claude Code's own 5-minute margin, so a running
    /// Claude Code that looks again under its lock finds a valid token and does not renew it itself.
    public static let switchMargin: TimeInterval = 10 * 60

    public init(live: LiveLogin, vault: AccountVault, api: AnthropicAPI, locks: ClaudeLocks) {
        self.live = live
        self.vault = vault
        self.api = api
        switcher = AccountSwitcher(live: live, vault: vault, locks: locks)
    }

    public func setAfterStep(_ hook: (@Sendable (AccountSwitcher.Step) throws -> Void)?) { switcher.afterStep = hook }

    /// Blocking work (keychain tool, file locks) off the cooperative pool.
    private func onIO<T: Sendable>(_ body: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { c in io.async { c.resume(with: Result { try body() }) } }
    }

    // MARK: - Reading

    public struct LiveState: Sendable, Equatable {
        public var identity: AccountIdentity?
        public var oauthAccount: Data?
        public var hasLogin: Bool
        public var isAPIKey: Bool
        public var subscriptionType: String?
    }

    /// Who Claude Code is signed in as. Reads the config always, the login only to see that there is one.
    public func liveState() async throws -> LiveState {
        let live = self.live
        return try await onIO {
            let config = try live.readConfig()
            let id = try LiveLogin.identity(in: config)
            let login = try live.readCredential().credential
            return LiveState(identity: id?.identity, oauthAccount: id?.raw, hasLogin: login?.hasLogin ?? false, isAPIKey: login?.isAPIKey ?? false,
                             subscriptionType: login?.subscriptionType)
        }
    }

    public enum Failure: Error, Equatable, Sendable {
        case noLogin
        case needsSignIn
        case api(APIError)
        case keychain(KeychainError)
        case live(LiveLogin.Failure)
        case switchFailed(AccountSwitcher.Failure)
        case notSignedIn
        case apiKeyLogin
        /// Claude Code keeps this login sealed or split; Zembil does not save or switch it.
        case unsupportedStorage
    }

    // MARK: - Usage

    public struct Reading: Sendable, Equatable {
        public var usage: UsageReading
        public var plan: Plan?
    }

    /// Usage of the live login, with its own access token. An expired token is not renewed: Claude Code does that
    /// the next time it runs, and the reading waits until then.
    public func activeUsage(now: Date) async throws(Failure) -> UsageReading {
        let live = self.live
        let login: ClaudeCredential?
        do { login = try await onIO { try live.readCredential().credential } } catch let e as LiveLogin.Failure { throw .live(e) } catch {
            throw .keychain(.failed(-1))
        }
        guard let login, let token = login.accessToken else { throw .noLogin }
        if let expires = login.expiresAt, expires <= now { throw .api(.unauthorized) }
        do { return try await api.usage(accessToken: token, at: now) } catch { throw .api(error) }
    }

    /// Usage of a saved account that is not live, renewing its token when needed.
    public func savedUsage(_ id: AccountID, now: Date) async throws(Failure) -> UsageReading {
        do {
            return try await gate.run {
                let token = try await self.accessToken(for: id, margin: Self.renewalMargin, now: now)
                do { return try await self.api.usage(accessToken: token, at: now) } catch let e as APIError { throw Failure.api(e) }
            }
        } catch let f as Failure { throw f } catch { throw .api(.network) }
    }

    /// The plan of an account, from the profile endpoint. Uses the live token for the live account.
    public func profile(_ id: AccountID?, live isLive: Bool, now: Date) async throws(Failure) -> Profile {
        do {
            return try await gate.run {
                let token: String
                if isLive {
                    let live = self.live
                    guard let login = try await self.onIO({ try live.readCredential().credential }), let t = login.accessToken,
                          login.expiresAt.map({ $0 > now }) ?? true else { throw Failure.noLogin }
                    token = t
                } else {
                    guard let id else { throw Failure.noLogin }
                    token = try await self.accessToken(for: id, margin: Self.renewalMargin, now: now)
                }
                do { return try await self.api.profile(accessToken: token, at: now) } catch let e as APIError { throw Failure.api(e) }
            }
        } catch let f as Failure { throw f } catch { throw .api(.network) }
    }

    /// A usable access token of a saved account. Spends its refresh token when the access token is about to expire,
    /// and keeps the successor before returning.
    private func accessToken(for id: AccountID, margin: TimeInterval, now: Date) async throws(Failure) -> String {
        if let pending = unsaved[id] {
            let vault = self.vault
            if (try? await onIO({ try vault.write(pending, for: id) })) != nil { unsaved[id] = nil }
            else if pending.login.isFresh(at: now, for: 60), let t = pending.login.accessToken { return t }
            else { throw .keychain(.failed(-1)) }
        }
        let vault = self.vault
        let entry: AccountVault.Entry?
        do { entry = try await onIO { try vault.read(id) } } catch let k as KeychainError { throw .keychain(k) } catch { throw .keychain(.failed(-1)) }
        guard let entry else { throw .noLogin }
        let login = entry.login
        if login.isFresh(at: now, for: margin), let t = login.accessToken { return t }
        guard let refresh = login.refreshToken else {
            if let t = login.accessToken, login.expiresAt == nil { return t } // a long-lived token without renewal
            throw .needsSignIn
        }
        let grant: TokenGrant
        do { grant = try await api.refresh(refreshToken: refresh) } catch {
            if error == .invalidGrant { throw .needsSignIn }
            throw .api(error)
        }
        guard let next = login.refreshed(with: grant, at: now) else { throw .api(.badResponse) }
        let newEntry = AccountVault.Entry(credential: next, oauthAccount: entry.oauthAccountData)
        if (try? await onIO({ try vault.write(newEntry, for: id) })) == nil { unsaved[id] = newEntry }
        return grant.accessToken
    }

    // MARK: - Switching

    /// Renews the target's token if needed, asks whose the live token is, then switches under Claude Code's locks.
    public func switchTo(_ target: AccountID, saved: [Account], now: Date) async throws(Failure) -> AccountSwitcher.Outcome {
        do {
            return try await gate.run {
                // A token that lasts: renewed here, outside the locks.
                _ = try await self.accessToken(for: target, margin: Self.switchMargin, now: now)
                // Advisory: whose is the live token? Only with a valid live token; failure means "unknown".
                var owner: String?
                let live = self.live
                if let login = try? await self.onIO({ try live.readCredential().credential }), let t = login.accessToken,
                   login.expiresAt.map({ $0 > now }) ?? false {
                    owner = try? await self.api.profile(accessToken: t, at: now).accountUUID
                }
                let request = AccountSwitcher.Request(target: target, saved: saved, liveOwnerUUID: owner, now: now)
                let switcher = await self.switcher
                do {
                    return try await self.onIO { try switcher.perform(request) }
                } catch let f as AccountSwitcher.Failure { throw Failure.switchFailed(f) }
            }
        } catch let f as Failure { throw f } catch { throw .switchFailed(.rolledBack(nil)) }
    }

    // MARK: - Saving logins

    public struct Captured: Sendable, Equatable {
        public var identity: AccountIdentity
        public var subscriptionType: String?
    }

    /// Keeps the login Claude Code holds now under `id` (an existing account's id refreshes its copy).
    public func captureLive(into id: AccountID) async throws(Failure) -> Captured {
        let live = self.live, vault = self.vault
        do {
            return try await gate.run {
                try await self.onIO {
                    let (login, _) = try live.readCredential()
                    guard let login, !login.text.isEmpty else { throw Failure.notSignedIn }
                    if login.isAPIKey { throw Failure.apiKeyLogin }
                    guard login.hasLogin else { throw Failure.notSignedIn }
                    if login.usesSealedStorage || live.home.hasSealedOrSplitLogin { throw Failure.unsupportedStorage }
                    let config = try live.readConfig()
                    guard let id_ = try LiveLogin.identity(in: config) else { throw Failure.notSignedIn }
                    try vault.write(AccountVault.Entry(credential: login, oauthAccount: id_.raw), for: id)
                    return Captured(identity: id_.identity, subscriptionType: login.subscriptionType)
                }
            }
        } catch let f as Failure { throw f } catch let l as LiveLogin.Failure { throw .live(l) } catch let k as KeychainError { throw .keychain(k) } catch {
            throw .keychain(.failed(-1))
        }
    }

    /// Keeps a login read from elsewhere (a sign-in in a scratch profile).
    public func store(_ login: ClaudeCredential, oauthAccount: Data, into id: AccountID) async throws(Failure) {
        let vault = self.vault
        do {
            try await gate.run { try await self.onIO { try vault.write(AccountVault.Entry(credential: login, oauthAccount: oauthAccount), for: id) } }
        } catch let k as KeychainError { throw .keychain(k) } catch { throw .keychain(.failed(-1)) }
    }

    public func forget(_ id: AccountID) async {
        let vault = self.vault
        _ = try? await gate.run { try await self.onIO { try vault.delete(id) } }
    }
}
