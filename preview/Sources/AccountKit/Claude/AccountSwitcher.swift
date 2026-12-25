import Foundation

/// One switch, as a transaction. Under Claude Code's locks, with only local reads and writes inside:
///
/// 1. Read the target's login from the vault, the live login, and the global config.
/// 2. Back the live login up into the saved account it belongs to, or keep it as a rescued copy when it belongs to
///    none. This step is never undone: the live login is that account's newest copy. A live login without a refresh token
///    (Claude Code gave it up) never replaces a saved copy that has one, nor does the old login replace a new sign-in
///    that Claude Code was not given yet (`Request.revives`, `ClaudeCredential.staysOver`). One that Claude Code emptied
///    after its end has nothing to back up.
/// 3. Write the target's login where Claude Code reads it, with the Mac's own entries (MCP sign-ins) carried over.
/// 4. Put the target's `oauthAccount` into the global config, every other byte unchanged.
/// 5. Read both back. Any failure in 3–5 restores the live login and the config as they were.
///
/// Network calls (renewing the target's token, asking whose the live token is) happen before, never under the locks.
public struct AccountSwitcher: Sendable {
    public var live: LiveLogin
    public var vault: AccountVault
    public var locks: ClaudeLocks
    /// Called after a step completes; a test throws here to see the rollback.
    public var afterStep: (@Sendable (Step) throws -> Void)?

    public init(live: LiveLogin, vault: AccountVault, locks: ClaudeLocks) {
        self.live = live
        self.vault = vault
        self.locks = locks
    }

    public enum Step: String, Sendable { case backedUp, credentialWritten, configWritten }

    public struct Request: Sendable {
        public var target: AccountID
        public var saved: [Account]
        /// The account UUID the live token belongs to, from the profile endpoint; nil when it could not be asked.
        public var liveOwnerUUID: String?
        /// What Zembil decided this on; nil when the person chose the account.
        public var decided: Decided?
        /// The target is the live account, and the person has signed in to it again (its login was over or near its end): the
        /// saved copy is the newer one and takes the live login's place.
        public var revives: Bool
        public var now: Date

        public init(target: AccountID, saved: [Account], liveOwnerUUID: String? = nil, decided: Decided? = nil, revives: Bool = false, now: Date = Date()) {
            self.target = target
            self.saved = saved
            self.liveOwnerUUID = liveOwnerUUID
            self.decided = decided
            self.revives = revives
            self.now = now
        }
    }

    /// The live login a switch was decided on. Proving the target takes a while; a `/logout` or `/login` the person makes
    /// meanwhile holds.
    public struct Decided: Sendable, Equatable {
        /// The account Claude Code was signed in as.
        public var account: AccountIdentity
        /// It is left because it is over. Then only that very login is left, told by its access token's one-way name (nil: it
        /// had none, Claude Code emptied it): one with another token is new, and none to leave.
        public var isOver = false
        public var mark: String?

        /// A sign-out takes the login's entry or the account's name away; an entry without tokens is a login that ended.
        func holds(_ login: ClaudeCredential?, _ identity: AccountIdentity?) -> Bool {
            guard let login, login.hasEntry, let identity, identity.isSameAccount(as: account) else { return false }
            return !isOver || mark == login.accessMark
        }
    }

    public struct Outcome: Sendable, Equatable {
        public enum Backup: Sendable, Equatable { case none, unchanged, updated }
        /// The saved account whose login was replaced.
        public var from: AccountID?
        public var to: AccountID
        public var backup: Backup
        /// Vault name of a live login that belonged to no saved account.
        public var rescued: String?
        /// The live login already was the target's; nothing but the vault copy (and perhaps the config) changed, or its
        /// saved copy, a new sign-in, took the place of the login Claude Code had.
        public var alreadyActive: Bool
        /// Claude Code was given the target's saved copy.
        public var gaveSaved: Bool
    }

    public enum Failure: Error, Equatable, Sendable {
        case targetMissing
        case targetHasNoLogin
        case liveUnreadable(LiveLogin.Failure)
        /// The live login read as empty: a backup of it would erase the account's only copy.
        case liveEmpty
        /// The live login is not the one the switch was decided on any more (`Decided`); nothing was touched.
        case liveChanged
        case configUnreadable(LiveLogin.Failure)
        case busy(String)
        case vault(KeychainError)
        /// A write failed; the live login and the config are as they were.
        case rolledBack(Step?)
        /// A write failed and so did putting things back: Claude Code may need `/login`.
        case rollbackFailed
        /// Claude Code keeps the login sealed or split into overflow files; nothing was touched.
        case unsupportedStorage
    }

    public func perform(_ request: Request) throws(Failure) -> Outcome {
        do {
            return try locks.withLocks { try performLocked(request) }
        } catch let f as Failure {
            throw f
        } catch let l as DirectoryLock.Failure {
            switch l {
            case let .busy(name): throw .busy(name)
            case let .failed(name, _): throw .busy(name)
            }
        } catch {
            throw .rolledBack(nil)
        }
    }

    private enum Done {
        case credential(previous: ClaudeCredential?, store: LiveLogin.Store)
        case config(previous: Data, existed: Bool)
    }

    private func performLocked(_ request: Request) throws(Failure) -> Outcome {
        let entry: AccountVault.Entry
        do {
            guard let e = try vault.read(request.target) else { throw Failure.targetMissing }
            entry = e
        } catch let f as Failure { throw f } catch let k as KeychainError { throw .vault(k) } catch { throw .targetMissing }
        guard entry.login.hasLogin else { throw .targetHasNoLogin }

        let current: (credential: ClaudeCredential?, store: LiveLogin.Store)
        do { current = try live.readCredential() } catch { throw .liveUnreadable(error) }
        if let c = current.credential, c.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { throw .liveEmpty }
        // A storage format Zembil does not know: refuse before anything is written, not halfway.
        if live.home.hasSealedOrSplitLogin || current.credential?.usesSealedStorage == true || entry.login.usesSealedStorage {
            throw .unsupportedStorage
        }

        let configExisted = FileManager.default.fileExists(atPath: live.home.globalConfig.path)
        let config: Data
        let liveIdentity: (identity: AccountIdentity, raw: Data)?
        do {
            config = try live.readConfig()
            liveIdentity = try LiveLogin.identity(in: config)
        } catch { throw .configUnreadable(error) }
        if let decided = request.decided, !decided.holds(current.credential, liveIdentity?.identity) { throw .liveChanged }

        // Whose is the live login? The refresh lineage is the strongest sign; the config's identity next, unless the
        // profile endpoint said the token belongs to someone else.
        var owner: Account?
        var backup = Outcome.Backup.none
        var rescued: String?
        if let login = current.credential, login.hasEntry, !login.isAPIKey {
            let lineage = login.lineage
            let byLineage = lineage == nil ? nil : request.saved.first { account in
                (try? vault.read(account.id))?.login.lineage == lineage
            }
            var byIdentity = liveIdentity.flatMap { id in request.saved.first { $0.identity.isSameAccount(as: id.identity) } }
            if let uuid = request.liveOwnerUUID, let named = liveIdentity?.identity.accountUUID, uuid != named { byIdentity = nil }
            owner = byLineage ?? byIdentity

            if let owner {
                // The config's identity goes with the login only when it names the same account.
                let ownIdentity: Data
                if let id = liveIdentity, owner.identity.isSameAccount(as: id.identity) {
                    ownIdentity = id.raw
                } else if let stored = try? vault.read(owner.id) {
                    ownIdentity = stored.oauthAccountData
                } else {
                    ownIdentity = Data("{}".utf8)
                }
                let previous = try? vault.read(owner.id)
                if login.isEmptied || previous?.login.staysOver(login, newSignIn: owner.newSignIn) == true
                    || request.revives && owner.id == request.target && previous?.login.refreshToken != nil {
                    // The saved copy may still renew, or is a new sign-in, there to replace this login.
                    backup = .unchanged
                } else if previous?.login != login || previous?.oauthAccountData != ownIdentity {
                    do { try vault.write(AccountVault.Entry(credential: login, oauthAccount: ownIdentity), for: owner.id) } catch let k as KeychainError {
                        throw .vault(k)
                    } catch { throw .vault(.failed(-1)) }
                    backup = .updated
                } else {
                    backup = .unchanged
                }
            } else if !login.isEmptied {
                rescued = try rescue(login, identity: liveIdentity?.raw, at: request.now)
            }
        } else if let login = current.credential, !login.text.isEmpty {
            // An API key or a login without tokens: not ours to manage, but not ours to lose either.
            rescued = try rescue(login, identity: liveIdentity?.raw, at: request.now)
        }
        try? afterStep?(.backedUp)

        // Already there: the vault copy is now the newest; only a config naming someone else needs a fix. Unless Claude Code
        // gave this login up, or it was refused, and the saved copy can renew (the account signed in again): then that copy
        // takes its place.
        let revives = owner?.id == request.target && entry.login.refreshToken != nil && (current.credential?.refreshToken == nil || request.revives)
        let isLive = owner?.id == request.target && !revives
        if isLive {
            if let id = liveIdentity, let target = request.saved.first(where: { $0.id == request.target }), target.identity.isSameAccount(as: id.identity) {
                return Outcome(from: request.target, to: request.target, backup: backup, rescued: rescued, alreadyActive: true, gaveSaved: false)
            }
        }

        let activation = isLive ? (current.credential ?? entry.login) : entry.login.activating(over: current.credential)
        var done: [Done] = []
        do {
            if !isLive {
                let store: LiveLogin.Store = current.store == .none ? .keychain : current.store
                try live.writeCredential(activation, store: store)
                done.append(.credential(previous: current.credential, store: store))
                try afterStep?(.credentialWritten)
            }
            let newConfig = try LiveLogin.config(config, with: entry.oauthAccountData)
            try live.writeConfig(newConfig)
            done.append(.config(previous: config, existed: configExisted))
            try afterStep?(.configWritten)
            try verify(activation: activation, oauthAccount: entry.oauthAccountData)
        } catch {
            let step: Step? = switch done.last {
            case .credential?: .credentialWritten
            case .config?: .configWritten
            case nil: nil
            }
            guard rollBack(done) else { throw .rollbackFailed }
            throw .rolledBack(step)
        }
        return Outcome(from: owner?.id, to: request.target, backup: backup, rescued: rescued, alreadyActive: revives, gaveSaved: !isLive)
    }

    private struct VerifyFailed: Error {}

    private func verify(activation: ClaudeCredential, oauthAccount: Data) throws {
        let (back, _) = try live.readCredential()
        guard back == activation else { throw VerifyFailed() }
        let config = try live.readConfig()
        guard let raw = try LiveLogin.identity(in: config)?.raw,
              let a = try JSONSerialization.jsonObject(with: raw) as? NSDictionary,
              let b = try JSONSerialization.jsonObject(with: oauthAccount) as? NSDictionary, a == b else { throw VerifyFailed() }
    }

    private func rescue(_ login: ClaudeCredential, identity: Data?, at date: Date) throws(Failure) -> String {
        do { return try vault.rescue(AccountVault.Entry(credential: login, oauthAccount: identity ?? Data("{}".utf8)), at: date) } catch let k as KeychainError {
            throw .vault(k)
        } catch { throw .vault(.failed(-1)) }
    }

    /// Reverse order. True when everything was put back.
    private func rollBack(_ done: [Done]) -> Bool {
        var ok = true
        for step in done.reversed() {
            switch step {
            case let .config(previous, existed):
                if existed {
                    ok = ((try? live.writeConfig(previous)) != nil) && ok
                } else {
                    ok = ((try? FileManager.default.removeItem(at: live.home.globalConfig)) != nil) && ok
                }
            case let .credential(previous, store):
                if let previous {
                    ok = ((try? live.writeCredential(previous, store: store)) != nil) && ok
                } else {
                    ok = ((try? live.deleteCredentialItem()) != nil) && ok
                }
            }
        }
        return ok
    }
}
