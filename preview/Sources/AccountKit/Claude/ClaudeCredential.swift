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

    public var subscriptionType: String? { oauth?["subscriptionType"] as? String }
    public var scopes: [String] { oauth?["scopes"] as? [String] ?? [] }

    /// A Claude login with something to use: an access token or a refresh token.
    public var hasLogin: Bool { accessToken != nil || refreshToken != nil }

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

    /// This login with a new access token from the token endpoint. A new refresh token replaces the old one.
    public func refreshed(with grant: TokenGrant, at now: Date) -> ClaudeCredential? {
        guard var object, var oauth = object["claudeAiOauth"] as? [String: Any] else { return nil }
        oauth["accessToken"] = grant.accessToken
        oauth["expiresAt"] = Int64((now.timeIntervalSince1970 + grant.expiresIn) * 1000)
        if let r = grant.refreshToken, !r.isEmpty { oauth["refreshToken"] = r }
        if let s = grant.scopes, !s.isEmpty { oauth["scopes"] = s }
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

    public init(accessToken: String, expiresIn: TimeInterval, refreshToken: String?, scopes: [String]?) {
        self.accessToken = accessToken
        self.expiresIn = expiresIn
        self.refreshToken = refreshToken
        self.scopes = scopes
    }
}
