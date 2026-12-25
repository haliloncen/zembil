import CryptoKit
import Foundation

/// Claude Code's login as it stores it: JSON with `claudeAiOauth` (the account's tokens) beside machine-wide entries
/// such as MCP sign-ins. The bytes are kept as they are; only the fields needed are read, on demand.
public struct ClaudeCredential: Sendable, Equatable {
    public let data: Data

    public init(_ data: Data) { self.data = data }
    public init(text: String) { data = Data(text.utf8) }

    public var text: String { String(decoding: data, as: UTF8.self) }

    /// Siblings of `claudeAiOauth` that belong to the Mac, not to the account: the live copy is the current one, so a
    /// switch keeps them from the login it replaces.
    public static let machineKeys: Set<String> = ["mcpOAuth", "mcpOAuthClientConfig", "mcpXaaIdp", "mcpXaaIdpConfig", "pluginSecrets", "keychainOverflow"]

    var object: [String: Any]? {
        guard let first = data.first(where: { !($0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09) }), first == UInt8(ascii: "{") else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    var oauth: [String: Any]? { object?["claudeAiOauth"] as? [String: Any] }

    /// A bare `sk-ant-…` key from `/login` with an API key. Zembil does not manage those.
    public var isAPIKey: Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.hasPrefix("sk-ant-") && !t.hasPrefix("sk-ant-o")
    }

    public var accessToken: String? { (oauth?["accessToken"] as? String).flatMap { $0.isEmpty ? nil : $0 } }
    public var refreshToken: String? { (oauth?["refreshToken"] as? String).flatMap { $0.isEmpty ? nil : $0 } }

    public var expiresAt: Date? {
        guard let ms = (oauth?["expiresAt"] as? NSNumber)?.doubleValue else { return nil }
        return Date(timeIntervalSince1970: ms / 1000)
    }

    /// When this login ends for good, whoever uses it: about 30 days after its sign-in. Claude Code keeps the date beside the
    /// tokens (`refreshTokenExpiresAt`); renewing the access token does not move it, only a new sign-in does. It is the latest
    /// end: the server may end the login up to a few days sooner. A login without a refresh token ends with its access
    /// token, which nobody can renew. Nil when the login does not say (older Claude Code versions).
    public var loginEndsAt: Date? {
        guard accessToken != nil, refreshToken == nil, let last = Self.end(oauth?["expiresAt"]) else { return signInEndsAt }
        return min(signInEndsAt ?? last, last)
    }

    private var signInEndsAt: Date? { Self.end(oauth?["refreshTokenExpiresAt"]) }

    /// Milliseconds since 1970 as a date. A value that cannot be the end of a login (none, zero, seconds instead of
    /// milliseconds) is no date: taken for one long past, it would sign the account out.
    private static func end(_ value: Any?) -> Date? {
        guard let ms = (value as? NSNumber)?.doubleValue, (1_577_836_800_000 ..< 4_102_444_800_000).contains(ms) else { return nil } // 2020 to 2100
        return Date(timeIntervalSince1970: ms / 1000)
    }

    public var subscriptionType: String? { oauth?["subscriptionType"] as? String }
    public var scopes: [String] { oauth?["scopes"] as? [String] ?? [] }

    /// A Claude login with something to use: an access token or a refresh token.
    public var hasLogin: Bool { accessToken != nil || refreshToken != nil }

    /// The login's entry is there, with tokens or without. A sign-out takes the entry away.
    public var hasEntry: Bool { oauth != nil }

    /// Claude Code wrote the login back without its tokens, as it may after the login's end. There is nothing left in it.
    public var isEmptied: Bool { hasEntry && !hasLogin }

    /// Nothing brings this login back but a new sign-in: its time is up, or it has no tokens left.
    public func isOver(at now: Date) -> Bool { isEmptied || loginEndsAt.map { $0 <= now } ?? false }

    /// Two ends of one account's logins further apart than this belong to two sign-ins.
    public static let signInGap: TimeInterval = 3 * 86400

    /// Going by the ends alone this copy comes from a later sign-in than `other`, of the same account. "Ends later" does not
    /// say so: at each renewal Claude Code keeps the earlier of two dates, so the login it holds ends a little sooner than an
    /// older copy of the same sign-in, whose refresh token is spent.
    func endsWellAfter(_ other: ClaudeCredential) -> Bool {
        guard let mine = loginEndsAt, let its = other.loginEndsAt else { return false }
        return mine.timeIntervalSince(its) > Self.signInGap
    }

    /// The same as far as two logins that both may work tell: one that Claude Code renewed after this copy was made is not
    /// given up for it, as the server may have named a sooner end at that renewal, and this copy would be the spent one.
    public func isNewerSignIn(than other: ClaudeCredential) -> Bool {
        guard endsWellAfter(other) else { return false }
        guard let mine = expiresAt, let its = other.expiresAt else { return true }
        return its <= mine
    }

    /// This saved copy stays when the login Claude Code holds for the same account is to be saved in its place. `newSignIn`:
    /// what is remembered of the copy (`Account.newSignIn`); without it only the two logins themselves can tell.
    func staysOver(_ live: ClaudeCredential, newSignIn: NewSignIn?) -> Bool {
        // Emptied there is nothing left of it; given up, this copy may still renew.
        if live.isEmptied || live.refreshToken == nil && refreshToken != nil { return true }
        guard let newSignIn else { return isNewerSignIn(than: live) }
        if let over = newSignIn.over, over == live.lineage { return true }
        // Another login than then: the old one renewed, which ends no later for it, or a later `/login`, which does.
        guard let end = loginEndsAt else { return false }
        return live.loginEndsAt.map { $0 < end } ?? true
    }

    /// Entries of the sealed or split storage of newer Claude Code versions. Their meaning is not public, so a login
    /// that has any of them is never switched: writing it back could leave Claude Code unable to open its login.
    public static let sealedStorageKeys: Set<String> = ["keychainOverflow", "keychainOlderVersionAt", "lastSealed", "keyFromBackup", "itemOpenedAt",
                                                         "wasSealed", "slotInUse", "lastBackupKey", "sealed"]

    /// This login uses Claude Code's sealed or split storage.
    public var usesSealedStorage: Bool {
        guard let object else { return false }
        if object.keys.contains(where: Self.sealedStorageKeys.contains) { return true }
        return oauth?.keys.contains(where: Self.sealedStorageKeys.contains) ?? false
    }

    /// Whether the access token can still be used for `lifetime` seconds.
    public func isFresh(at now: Date, for lifetime: TimeInterval) -> Bool {
        guard accessToken != nil, let expiresAt else { return false }
        return expiresAt.timeIntervalSince(now) > lifetime
    }

    /// A short, one-way name for the login's refresh lineage, to compare two copies without keeping a token.
    public var lineage: String? {
        (refreshToken ?? accessToken).map(Self.mark)
    }

    /// The same kind of name for the access token alone: whether the token the server refused is still the one in use.
    public var accessMark: String? { accessToken.map(Self.mark) }

    static func mark(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// The login to activate: this account's own entries, with the machine-wide entries of the login it replaces
    /// (absent ones included: an entry the Mac no longer has is not brought back). A `keychainOverflow` pointer that
    /// holds more than a slot and a key stays as this login stored it.
    public func activating(over live: ClaudeCredential?) -> ClaudeCredential {
        guard var target = object, target["claudeAiOauth"] != nil, let liveObject = live?.object else { return self }
        let ownOverflow = target["keychainOverflow"]
        let liveShared = liveObject.filter { Self.machineKeys.contains($0.key) }
        let targetShared = target.filter { Self.machineKeys.contains($0.key) }
        if liveShared.isEmpty && targetShared.isEmpty { return self }
        for key in Self.machineKeys { target[key] = nil }
        for (k, v) in liveShared { target[k] = v }
        func plainPointer(_ value: Any?) -> Bool {
            guard let value else { return true }
            guard let dict = value as? [String: Any] else { return false }
            return Set(dict.keys).isSubset(of: ["slot", "key"])
        }
        if !plainPointer(liveShared["keychainOverflow"]) || !plainPointer(ownOverflow) {
            target["keychainOverflow"] = ownOverflow
        }
        guard let out = try? JSONSerialization.data(withJSONObject: target, options: [.withoutEscapingSlashes]) else { return self }
        return ClaudeCredential(out)
    }

    /// This login with a new access token from the token endpoint. A new refresh token replaces the old one. The end of the
    /// login stays, or comes sooner when the server says so: a renewal never makes it last longer.
    public func refreshed(with grant: TokenGrant, at now: Date) -> ClaudeCredential? {
        guard var object, var oauth = object["claudeAiOauth"] as? [String: Any] else { return nil }
        oauth["accessToken"] = grant.accessToken
        oauth["expiresAt"] = Int64((now.timeIntervalSince1970 + grant.expiresIn) * 1000)
        if let r = grant.refreshToken, !r.isEmpty { oauth["refreshToken"] = r }
        if let s = grant.scopes, !s.isEmpty { oauth["scopes"] = s }
        let told = grant.loginLeft.flatMap { $0 > 0 ? Self.end((now.timeIntervalSince1970 + $0) * 1000) : nil }
        if let end = [signInEndsAt, told].compactMap({ $0 }).min() { oauth["refreshTokenExpiresAt"] = Int64((end.timeIntervalSince1970 * 1000).rounded()) }
        object["claudeAiOauth"] = oauth
        return (try? JSONSerialization.data(withJSONObject: object, options: [.withoutEscapingSlashes])).map(ClaudeCredential.init)
    }

    public static func == (a: ClaudeCredential, b: ClaudeCredential) -> Bool { a.data == b.data }
}

/// What the token endpoint returns for a refresh.
public struct TokenGrant: Sendable, Equatable {
    public var accessToken: String
    public var expiresIn: TimeInterval
    public var refreshToken: String?
    public var scopes: [String]?
    /// Seconds until the login itself ends (`refresh_token_expires_in`); nil when the server does not say.
    public var loginLeft: TimeInterval?

    public init(accessToken: String, expiresIn: TimeInterval, refreshToken: String?, scopes: [String]?, loginLeft: TimeInterval? = nil) {
        self.accessToken = accessToken
        self.expiresIn = expiresIn
        self.refreshToken = refreshToken
        self.scopes = scopes
        self.loginLeft = loginLeft
    }
}
