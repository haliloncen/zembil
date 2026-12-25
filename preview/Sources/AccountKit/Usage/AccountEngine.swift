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
/// The live login (Claude Code's) is only ever read, for its usage; it is renewed by Claude Code, never here.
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
    /// The access tokens this engine renewed last, by their one-way names: a young one needs no new proof before a switch,
    /// and one the server refuses all the same is not renewed again and again.
    private var renewed: [AccountID: Renewal] = [:]
    private struct Renewal {
        var mark: String?
        var at: Date
        var refused = false
    }

    /// When each saved account's login ends, as its copy in the vault said when it was last read or written. No entry: not
    /// read since launch; nil inside: the copy does not say.
    public private(set) var loginEnds: [AccountID: Date?] = [:]
    /// Copies that could not be read when only their end was wanted. Not asked for again for that: macOS may ask the person
    /// each time.
    private var unreadable: Set<AccountID> = []

    /// Renew a saved account's token when it would expire within this time.
    public static let renewalMargin: TimeInterval = 10 * 60
    /// Before a switch the target's token must last this long: twice Claude Code's own 5-minute margin, so a running
    /// Claude Code that looks again under its lock finds a valid token and does not renew it itself.
    public static let switchMargin: TimeInterval = 10 * 60
    /// A token renewed within this time is proven: the server gave it out itself.
    public static let proofAge: TimeInterval = 30 * 60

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
        /// The access token's one-way name (`ClaudeCredential.accessMark`).
        public var accessMark: String?
        /// Its refresh lineage's one-way name (`ClaudeCredential.lineage`).
        public var lineage: String?
        /// Claude Code gave this login up: after a refused renewal it empties the refresh token and leaves the access token
        /// and its date as they were. Told by the saved copy of the same account, which has a refresh token.
        public var gaveUp = false
        /// When the login ends (`ClaudeCredential.loginEndsAt`).
        public var loginEndsAt: Date?
        /// Its entry is there; without one the person signed out.
        public var hasEntry = false
        /// Its entry has no tokens: Claude Code emptied it after its end, or is in the middle of writing it.
        public var isEmptied = false
    }

    /// Who Claude Code is signed in as. Reads the config always, the login only to see that there is one and that Claude
    /// Code can renew it.
    public func liveState(saved: [Account] = []) async throws -> LiveState {
        let live = self.live, vault = self.vault
        return try await onIO {
            let config = try live.readConfig()
            let id = try LiveLogin.identity(in: config)
            let login = try live.readCredential().credential
            var gaveUp = false
            if let login, login.accessToken != nil, login.refreshToken == nil, let identity = id?.identity,
               let account = saved.first(where: { $0.identity.isSameAccount(as: identity) }) {
                gaveUp = (try? vault.read(account.id)?.login.refreshToken != nil) ?? false
            }
            return LiveState(identity: id?.identity, oauthAccount: id?.raw, hasLogin: login?.hasLogin ?? false, isAPIKey: login?.isAPIKey ?? false,
                             subscriptionType: login?.subscriptionType, accessMark: login?.accessMark, lineage: login?.lineage, gaveUp: gaveUp,
                             loginEndsAt: login?.loginEndsAt, hasEntry: login?.hasEntry ?? false, isEmptied: login?.isEmptied ?? false)
        }
    }

    /// The saved copy of the active account beside the login Claude Code holds.
    enum SavedSignIn: Sendable {
        /// A newer sign-in, which Claude Code should have.
        case newer
        /// Nothing Claude Code needs now.
        case nothing
        /// Claude Code holds the new sign-in, or one the person made there later: none waits any more.
        case settled
        /// One of the two could not be read now.
        case unreadable
    }

    /// `newSignIn`: the person signed in through Zembil after the live login was made, and Claude Code was not given that yet;
    /// else only ends far enough apart tell. `isOver`: the live login is of no use.
    func savedSignIn(of id: AccountID, newSignIn: NewSignIn?, isOver: Bool, now: Date) async -> SavedSignIn {
        let live = self.live
        guard let held = try? await onIO({ try live.readCredential() }).credential else { return .unreadable }
        guard held.hasEntry else { return .nothing }
        if newSignIn == nil {
            // Asked at every pass while the live login is over: the vault is opened only for a copy that is known to last longer.
            await gate.run { await self.learnLoginEnd(id) }
            guard let end = loginEnds[id] ?? nil, let its = held.loginEndsAt, end > now, end.timeIntervalSince(its) > ClaudeCredential.signInGap else { return .nothing }
        }
        guard let saved = try? await savedEntry(id)?.login else { return .unreadable }
        guard saved.refreshToken != nil, !saved.isOver(at: now) else { return .nothing }
        guard let newSignIn else { return saved.endsWellAfter(held) ? .newer : .nothing }
        if saved.lineage == held.lineage { return .settled }
        if isOver { return .newer }
        guard saved.staysOver(held, newSignIn: newSignIn) else { return .settled }
        // The live login works and neither says that the new one lasts longer: Claude Code keeps its own.
        guard let end = saved.loginEndsAt else { return .nothing }
        return held.loginEndsAt.map { $0 < end } ?? true ? .newer : .nothing
    }

    public enum Failure: Error, Equatable, Sendable {
        case noLogin
        case needsSignIn
        case api(APIError)
        case keychain(KeychainError)
        case live(LiveLogin.Failure)
        /// The live token ran out by its date: normal while Claude Code rests; it renews it when it runs next.
        case liveExpired
        /// The server refused the live token though its date is good; which one, by its one-way name.
        case liveRefused(String)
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
        if let expires = login.expiresAt, expires <= now { throw .liveExpired }
        do { return try await api.usage(accessToken: token, at: now) } catch {
            if error == .unauthorized, let mark = login.accessMark { throw .liveRefused(mark) }
            throw .api(error)
        }
    }

    /// Usage of a saved account that is not live, renewing its token when needed: when it runs out, and when the server
    /// refuses it before its date (once; a renewal that is refused too means that the account must sign in again).
    public func savedUsage(_ id: AccountID, now: Date) async throws(Failure) -> UsageReading {
        do {
            return try await gate.run {
                let token = try await self.accessToken(for: id, margin: Self.renewalMargin, now: now)
                do { return try await self.api.usage(accessToken: token, at: now) } catch APIError.unauthorized {
                    let next = try await self.renew(id, refused: token, now: now)
                    do { return try await self.api.usage(accessToken: next, at: now) } catch let e as APIError {
                        if e == .unauthorized { await self.noteRefused(id) }
                        throw Failure.api(e)
                    }
                } catch let e as APIError { throw Failure.api(e) }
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
        if let pending = unsaved[id], await !keepUnsaved(id) {
            if pending.login.isFresh(at: now, for: 60), let t = pending.login.accessToken { return t }
            throw .keychain(.failed(-1))
        }
        guard let entry = try await savedEntry(id) else { throw .noLogin }
        let login = entry.login
        // Its access token may work for some hours more: not worth asking, nobody can go on with this login.
        if login.isOver(at: now) { throw .needsSignIn }
        if login.isFresh(at: now, for: margin), let t = login.accessToken { return t }
        if login.refreshToken == nil, let t = login.accessToken, login.expiresAt == nil { return t } // a long-lived token without renewal
        return try await renew(id, entry, now: now)
    }

    private func savedEntry(_ id: AccountID) async throws(Failure) -> AccountVault.Entry? {
        let vault = self.vault
        let entry: AccountVault.Entry?
        do { entry = try await onIO { try vault.read(id) } } catch let k as KeychainError { throw .keychain(k) } catch { throw .keychain(.failed(-1)) }
        noteEnd(entry?.login, of: id)
        return entry
    }

    private func noteEnd(_ login: ClaudeCredential?, of id: AccountID) {
        loginEnds.updateValue(login?.loginEndsAt, forKey: id)
        unreadable.remove(id)
    }

    /// Reads the saved copies nobody has read since launch, once each. One that cannot be read tells at its next renewal.
    public func learnLoginEnds(of ids: [AccountID]) async {
        for id in ids { await gate.run { await self.learnLoginEnd(id) } }
    }

    private func learnLoginEnd(_ id: AccountID) async {
        guard loginEnds[id] == nil, !unreadable.contains(id) else { return }
        do { _ = try await savedEntry(id) } catch { unreadable.insert(id) }
    }

    /// Writes a successor the vault refused before. True when nothing is left to write.
    private func keepUnsaved(_ id: AccountID) async -> Bool {
        guard let pending = unsaved[id] else { return true }
        let vault = self.vault
        guard (try? await onIO({ try vault.write(pending, for: id) })) != nil else { return false }
        unsaved[id] = nil
        return true
    }

    /// The vault has a newer login of this account (a sign-in, a backup): an older successor must not replace it.
    private func dropUnsaved(_ id: AccountID) { unsaved[id] = nil }

    /// Claude Code holds this very login now (its config may name someone else for a moment): only Claude Code renews it.
    /// Fails when its login cannot be read (the keychain tool gave no answer, as on a busy Mac at launch): this may be the
    /// one it holds, and a renewal would spend its refresh token.
    private func isLive(_ login: ClaudeCredential) async throws(Failure) -> Bool {
        guard let token = login.refreshToken else { return false }
        let live = self.live
        do { return try await onIO { try live.readCredential().credential?.refreshToken == token } } catch let e as LiveLogin.Failure { throw .live(e) } catch {
            throw .keychain(.failed(-1))
        }
    }

    /// Spends a saved account's refresh token and returns the new access token. Refused: the saved copy is read once more,
    /// as the person may have signed in again meanwhile, and a new refresh token gets its one try.
    private func renew(_ id: AccountID, _ entry: AccountVault.Entry, now: Date) async throws(Failure) -> String {
        guard let token = entry.login.refreshToken else { throw .needsSignIn }
        do { return try await spend(token, of: id, entry, now: now) } catch {
            guard error == .needsSignIn, let again = try await savedEntry(id), let other = again.login.refreshToken, other != token else { throw error }
            return try await spend(other, of: id, again, now: now)
        }
    }

    /// One question to the token endpoint, never with the login Claude Code holds. The successor is kept before the new
    /// token is used.
    private func spend(_ refresh: String, of id: AccountID, _ entry: AccountVault.Entry, now: Date) async throws(Failure) -> String {
        if try await isLive(entry.login) { throw .api(.unauthorized) }
        let grant: TokenGrant
        do { grant = try await api.refresh(refreshToken: refresh) } catch {
            if error == .invalidGrant { throw .needsSignIn }
            throw .api(error)
        }
        guard let next = entry.login.refreshed(with: grant, at: now) else { throw .api(.badResponse) }
        unsaved[id] = AccountVault.Entry(credential: next, oauthAccount: entry.oauthAccountData)
        noteEnd(next, of: id)
        _ = await keepUnsaved(id)
        renewed[id] = Renewal(mark: next.accessMark, at: now)
        return grant.accessToken
    }

    /// The server refused a saved account's access token before its date. That alone does not prove the login dead: its
    /// refresh token may work. Renewed once, unless this very token was just renewed.
    private func renew(_ id: AccountID, refused token: String, now: Date) async throws(Failure) -> String {
        if isYoung(token, of: id, now: now) {
            noteRefused(id)
            throw .api(.unauthorized)
        }
        // Its successor still waits for the vault, which holds the spent one.
        guard unsaved[id] == nil else { throw .keychain(.failed(-1)) }
        guard let entry = try await savedEntry(id) else { throw .noLogin }
        // A long-lived token has nothing to renew with; the date of any other says that it was meant to be renewed.
        if entry.login.refreshToken == nil, entry.login.expiresAt == nil { throw .api(.unauthorized) }
        return try await renew(id, entry, now: now)
    }

    /// This engine renewed this access token within `proofAge`.
    private func isYoung(_ token: String?, of id: AccountID, now: Date) -> Bool {
        guard let token, let r = renewed[id] else { return false }
        return r.mark == ClaudeCredential.mark(token) && now.timeIntervalSince(r.at) < Self.proofAge
    }

    private func noteRefused(_ id: AccountID) { renewed[id]?.refused = true }

    // MARK: - Switching

    /// Proves that the target's login works before anything is written (the owner, 2026-12-21: at night auto-switch moved to
    /// an account whose login had run out before its date, and stayed there). A new token from the token endpoint is the
    /// proof that both of its tokens work, and gives Claude Code the longest time before it has to renew itself; so it is
    /// renewed whatever its date says, once per attempt, and not at all when this engine did so a moment ago. When it can
    /// not be renewed now, the server is asked with the token there is. No answer to that either: an automatic switch
    /// fails (`needsProof`), one by hand goes on, as the person asked for it and a good date is all there is offline.
    private func prove(_ id: AccountID, needsProof: Bool, now: Date) async throws(Failure) {
        guard await keepUnsaved(id) else { throw .keychain(.failed(-1)) }
        guard let entry = try await savedEntry(id) else { throw .noLogin }
        let login = entry.login
        if login.usesSealedStorage { throw .unsupportedStorage }
        // Its time is up: never switched to, by hand neither, though the server may still take its token for some hours.
        if login.isOver(at: now) { throw .needsSignIn }
        // Claude Code uses this login already: there is nothing to prove, and it is not ours to renew.
        if try await isLive(login) { return }
        if login.refreshToken == nil {
            guard login.expiresAt == nil && login.accessToken != nil || login.isFresh(at: now, for: Self.switchMargin) else { throw .needsSignIn }
            switch await asked(login, now: now) {
            case nil: return
            case .unauthorized?: throw login.expiresAt == nil ? .api(.unauthorized) : .needsSignIn
            case let error?: if needsProof { throw .api(error) }
            }
            return
        }
        if isYoung(login.accessToken, of: id, now: now), renewed[id]?.refused != true, login.isFresh(at: now, for: Self.switchMargin) { return }
        do { _ = try await renew(id, entry, now: now) } catch {
            guard case .api = error, login.isFresh(at: now, for: Self.switchMargin) else { throw error }
            // Its access token is refused as well, or nobody answers: the renewal's own error says more (how long to wait).
            guard let refusal = await asked(login, now: now) else { return }
            if needsProof || refusal == .unauthorized { throw error }
            return
        }
        // The switch reads the vault: the old, spent login must not be what it finds there.
        if unsaved[id] != nil { throw .keychain(.failed(-1)) }
    }

    /// Asks the usage endpoint whether it takes this login's access token: nil when it does.
    private func asked(_ login: ClaudeCredential, now: Date) async -> APIError? {
        guard let token = login.accessToken else { return .unauthorized }
        do { _ = try await api.usage(accessToken: token, at: now) } catch { return error }
        return nil
    }

    /// Proves the target's login, asks whose the live token is, then switches under Claude Code's locks. `needsProof`: an
    /// automatic switch, which never goes on without the server's word. `decided` and `revives`: `AccountSwitcher.Request`.
    public func switchTo(_ target: AccountID, saved: [Account], needsProof: Bool = false, decided: AccountSwitcher.Decided? = nil, revives: Bool = false,
                         now: Date) async throws(Failure) -> AccountSwitcher.Outcome {
        do {
            return try await gate.run {
                // A login that works and lasts: proven here, outside the locks.
                try await self.prove(target, needsProof: needsProof, now: now)
                // Advisory: whose is the live token? Only with a valid live token; failure means "unknown".
                var owner: String?
                let live = self.live
                if let login = try? await self.onIO({ try live.readCredential().credential }), let t = login.accessToken,
                   login.expiresAt.map({ $0 > now }) ?? false {
                    owner = try? await self.api.profile(accessToken: t, at: now).accountUUID
                }
                let request = AccountSwitcher.Request(target: target, saved: saved, liveOwnerUUID: owner, decided: decided, revives: revives, now: now)
                let switcher = await self.switcher
                do {
                    let outcome = try await self.onIO { try switcher.perform(request) }
                    if let from = outcome.from {
                        if outcome.backup == .updated { await self.dropUnsaved(from) }
                        // Its saved copy counts from now on.
                        _ = try? await self.savedEntry(from)
                    }
                    return outcome
                } catch let f as AccountSwitcher.Failure { throw Failure.switchFailed(f) }
            }
        } catch let f as Failure { throw f } catch { throw .switchFailed(.rolledBack(nil)) }
    }

    // MARK: - Saving logins

    public struct Captured: Sendable, Equatable {
        public var identity: AccountIdentity
        public var subscriptionType: String?
        /// Claude Code gave this login up and the saved copy can renew: that copy was kept.
        public var keptSaved = false
        /// The saved copy is this login now; else a newer sign-in was kept.
        public var isSaved = false
        /// When the login Claude Code holds ends.
        public var loginEndsAt: Date?
    }

    /// Keeps the login Claude Code holds now under `id` (an existing account's id refreshes its copy, unless that is a sign-in
    /// Claude Code was not given yet: `newSignIn`).
    func captureLive(into id: AccountID, newSignIn: NewSignIn?) async throws(Failure) -> Captured {
        let live = self.live, vault = self.vault
        do {
            return try await gate.run {
                let captured = try await self.onIO {
                    let (login, _) = try live.readCredential()
                    guard let login, !login.text.isEmpty else { throw Failure.notSignedIn }
                    if login.isAPIKey { throw Failure.apiKeyLogin }
                    guard login.hasLogin else { throw Failure.notSignedIn }
                    if login.usesSealedStorage || live.home.hasSealedOrSplitLogin { throw Failure.unsupportedStorage }
                    let config = try live.readConfig()
                    guard let id_ = try LiveLogin.identity(in: config) else { throw Failure.notSignedIn }
                    let saved = login.refreshToken == nil ? try vault.read(id)?.login : (try? vault.read(id))?.login
                    if login.refreshToken == nil, saved?.refreshToken != nil {
                        return Captured(identity: id_.identity, subscriptionType: login.subscriptionType, keptSaved: true, loginEndsAt: login.loginEndsAt)
                    }
                    let isKept = saved?.staysOver(login, newSignIn: newSignIn) == true
                    if !isKept { try vault.write(AccountVault.Entry(credential: login, oauthAccount: id_.raw), for: id) }
                    return Captured(identity: id_.identity, subscriptionType: login.subscriptionType, isSaved: !isKept, loginEndsAt: login.loginEndsAt)
                }
                if !captured.keptSaved { await self.dropUnsaved(id) }
                _ = try? await self.savedEntry(id)
                return captured
            }
        } catch let f as Failure { throw f } catch let l as LiveLogin.Failure { throw .live(l) } catch let k as KeychainError { throw .keychain(k) } catch {
            throw .keychain(.failed(-1))
        }
    }

    /// Keeps a login read from elsewhere (a sign-in in a scratch profile).
    public func store(_ login: ClaudeCredential, oauthAccount: Data, into id: AccountID) async throws(Failure) {
        let vault = self.vault
        do {
            try await gate.run {
                try await self.onIO { try vault.write(AccountVault.Entry(credential: login, oauthAccount: oauthAccount), for: id) }
                await self.dropUnsaved(id)
                await self.noteEnd(login, of: id)
            }
        } catch let k as KeychainError { throw .keychain(k) } catch { throw .keychain(.failed(-1)) }
    }

    public func forget(_ id: AccountID) async {
        let vault = self.vault
        _ = try? await gate.run { try await self.onIO { try vault.delete(id) } }
        loginEnds[id] = nil
    }
}
