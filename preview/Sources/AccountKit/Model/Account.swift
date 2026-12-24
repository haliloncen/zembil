// The accounts Zembil keeps for Claude Code, as plain values. Nothing here is a secret:
// tokens live only in the keychain (AccountVault), never in these types or in the state file.

import Foundation

public struct AccountID: Hashable, Codable, Sendable, CustomStringConvertible {
    public let raw: String
    public init(_ raw: String) { self.raw = raw }
    public static func make() -> AccountID { AccountID(UUID().uuidString.lowercased()) }
    public var description: String { raw }

    public init(from decoder: any Decoder) throws { raw = try decoder.singleValueContainer().decode(String.self) }
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(raw)
    }
}

/// Who a login belongs to, read from `oauthAccount` in Claude Code's global config.
public struct AccountIdentity: Equatable, Codable, Sendable {
    public var email: String
    public var accountUUID: String?
    public var organizationUUID: String?
    public var organizationName: String?
    public var displayName: String?

    public init(email: String, accountUUID: String? = nil, organizationUUID: String? = nil, organizationName: String? = nil, displayName: String? = nil) {
        self.email = email
        self.accountUUID = accountUUID
        self.organizationUUID = organizationUUID
        self.organizationName = organizationName
        self.displayName = displayName
    }

    /// The same Claude account: by account UUID when both sides know it, otherwise by e-mail and organization.
    public func isSameAccount(as other: AccountIdentity) -> Bool {
        if let a = accountUUID, let b = other.accountUUID, !a.isEmpty, !b.isEmpty {
            return a == b && (organizationUUID ?? "") == (other.organizationUUID ?? "")
        }
        return email.caseInsensitiveCompare(other.email) == .orderedSame && (organizationUUID ?? "") == (other.organizationUUID ?? "")
    }

    /// Reads the fields Zembil needs from the `oauthAccount` object. Nil without an e-mail address.
    public init?(oauthAccount object: [String: Any]) {
        guard let email = object["emailAddress"] as? String, !email.isEmpty else { return nil }
        func text(_ key: String) -> String? { (object[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        self.init(email: email, accountUUID: text("accountUuid"), organizationUUID: text("organizationUuid"),
                  organizationName: text("organizationName"), displayName: text("displayName"))
    }
}

/// The subscription, as far as the server tells it. Views turn `kind` into a word.
public struct Plan: Equatable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case free, pro, max5x, max20x, team, enterprise, other
    }

    public var kind: Kind
    /// The server's own name when it gives one ("Ultra"), shown instead of the kind's word.
    public var serverName: String?
    public var checkedAt: Date?

    public init(kind: Kind, serverName: String? = nil, checkedAt: Date? = nil) {
        self.kind = kind
        self.serverName = serverName
        self.checkedAt = checkedAt
    }

    /// From the profile endpoint's organization fields. Organization type wins over the rate tier: a paying Pro
    /// subscription reports the free tier's rate bucket, and a Team seat is not a personal Max plan.
    public static func from(rateLimitTier: String?, organizationType: String?, displayName: String?, at date: Date? = nil) -> Plan? {
        let name = displayName.flatMap { $0.isEmpty ? nil : $0 }
        let kind: Kind? = switch organizationType {
        case "claude_team": .team
        case "claude_enterprise": .enterprise
        case "claude_pro": .pro
        default:
            switch rateLimitTier {
            case "default_claude_max_20x": .max20x
            case "default_claude_max_5x": .max5x
            case "default_claude_ai": .free
            case nil, "": nil
            default: .other
            }
        }
        guard let kind else { return name.map { Plan(kind: .other, serverName: $0, checkedAt: date) } }
        // A server name that only repeats the kind ("Max" for Max 20×) adds nothing.
        let useful = name.flatMap { n -> String? in
            switch kind {
            case .max5x, .max20x: n.lowercased() == "max" ? nil : n
            case .pro: n.lowercased() == "pro" ? nil : n
            case .team: n.lowercased() == "team" ? nil : n
            case .enterprise: n.lowercased() == "enterprise" ? nil : n
            case .free, .other: n
            }
        }
        return Plan(kind: kind, serverName: useful, checkedAt: date)
    }

    /// From `subscriptionType` in the credential, when the profile could not be asked.
    public static func from(subscriptionType: String?) -> Plan? {
        switch subscriptionType?.lowercased() {
        case "pro": Plan(kind: .pro)
        case "max": Plan(kind: .max5x)
        case "team": Plan(kind: .team)
        case "enterprise": Plan(kind: .enterprise)
        case "free": Plan(kind: .free)
        default: nil
        }
    }
}

public struct Account: Identifiable, Equatable, Codable, Sendable {
    public var id: AccountID
    /// What the user calls it ("Work"). Starts as the part of the e-mail before the @.
    public var name: String
    public var identity: AccountIdentity
    public var plan: Plan?
    public var usage: UsageReading?
    public var fetch = FetchState()
    /// "Use in auto-switch": auto-switch may move to this account. It still leaves it at its line when it is the active one.
    public var inRotation = true
    /// Its refresh token was refused: it has to be signed in again before it can be used.
    public var needsSignIn = false
    /// `needsSignIn` came from a date or from the login Claude Code held, not from the server. It holds only as long as they say
    /// so: the Mac's clock may have stood wrong, and the saved copy may be another sign-in.
    var signInPresumed = false
    public var addedAt: Date
    public var lastActiveAt: Date?
    /// When its login ends and it has to sign in again (`ClaudeCredential.loginEndsAt`): of the login Claude Code holds while
    /// the account is the active one, else of the saved copy. Nil: not known.
    public var loginEndsAt: Date?
    /// What the island said of this login's end already, so that neither the next pass nor a relaunch says it again.
    var loginSaid: LoginWord?
    /// The saved copy is a sign-in made in Zembil that Claude Code was not given yet (it held its lock, or is signed in as
    /// somebody else). Kept across a relaunch: until Claude Code has it, no older login may take its place in the vault.
    var newSignIn: NewSignIn?

    public init(id: AccountID = .make(), name: String, identity: AccountIdentity, plan: Plan? = nil, usage: UsageReading? = nil,
                inRotation: Bool = true, needsSignIn: Bool = false, addedAt: Date = Date(), lastActiveAt: Date? = nil, loginEndsAt: Date? = nil) {
        self.id = id
        self.name = name
        self.identity = identity
        self.plan = plan
        self.usage = usage
        self.inRotation = inRotation
        self.needsSignIn = needsSignIn
        self.addedAt = addedAt
        self.lastActiveAt = lastActiveAt
        self.loginEndsAt = loginEndsAt
    }

    /// The fields of the login's end and of a new sign-in are lenient: files of older builds have none, and one this build cannot read is left
    /// out, never the account with it.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(AccountID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        identity = try c.decode(AccountIdentity.self, forKey: .identity)
        plan = try c.decodeIfPresent(Plan.self, forKey: .plan)
        usage = try c.decodeIfPresent(UsageReading.self, forKey: .usage)
        fetch = try c.decode(FetchState.self, forKey: .fetch)
        inRotation = try c.decode(Bool.self, forKey: .inRotation)
        needsSignIn = try c.decode(Bool.self, forKey: .needsSignIn)
        addedAt = try c.decode(Date.self, forKey: .addedAt)
        lastActiveAt = try c.decodeIfPresent(Date.self, forKey: .lastActiveAt)
        loginEndsAt = (try? c.decodeIfPresent(Date.self, forKey: .loginEndsAt)) ?? nil
        loginSaid = (try? c.decodeIfPresent(LoginWord.self, forKey: .loginSaid)) ?? nil
        signInPresumed = (try? c.decodeIfPresent(Bool.self, forKey: .signInPresumed)) ?? false
        newSignIn = (try? c.decodeIfPresent(NewSignIn.self, forKey: .newSignIn)) ?? nil
    }

    /// Its login ended by its date. (It may have ended before that: `needsSignIn`.)
    public func loginEnded(at now: Date) -> Bool { loginEndsAt.map { $0 <= now } ?? false }

    /// Its login lasts this much longer, as far as is known.
    func loginLasts(_ time: TimeInterval, from now: Date) -> Bool { loginEndsAt.map { $0.timeIntervalSince(now) >= time } ?? true }

    /// How long its login lasts still, as its card says it. The active account's is `AccountService.loginTime(of:)`, which also
    /// knows a login the server refuses.
    public func loginTime(at now: Date) -> LoginTime {
        if needsSignIn || loginEnded(at: now) { return .ended(at: loginEndsAt.flatMap { $0 <= now ? $0 : nil }) }
        guard let end = loginEndsAt else { return .unknown }
        return end.timeIntervalSince(now) <= LoginTime.soon ? .soon(until: end) : .fine(until: end)
    }

    public static func defaultName(for email: String) -> String {
        let local = email.split(separator: "@").first.map(String.init) ?? email
        return local.isEmpty ? email : local
    }
}

/// A sign-in that waits in the vault for Claude Code.
struct NewSignIn: Equatable, Codable, Sendable {
    /// The login Claude Code held when it was made, by its one-way name (`ClaudeCredential.lineage`); nil when it had none. No
    /// token, and none can be made from it.
    var over: String?
}

/// What the island said of a login's end.
enum LoginWord: String, Codable, Sendable { case soon, ended }

/// How long an account can go on without signing in again. Only a new sign-in makes a login last longer, never its use.
public enum LoginTime: Equatable, Sendable {
    /// More than three days left.
    case fine(until: Date)
    /// Three days or less: time to sign in again.
    case soon(until: Date)
    /// Over: it has to sign in again. `at`: when its time was up; nil when it ended before that (the server refused it, Claude
    /// Code gave it up) or its date was not known.
    case ended(at: Date?)
    /// The login does not say (made by an older Claude Code); known after the next sign-in.
    case unknown

    /// Three days: what Claude Code warns at too.
    public static let soon: TimeInterval = 3 * 86400

    /// The latest end of a login that still lasts; Claude may end it up to a few days sooner.
    public var until: Date? {
        switch self {
        case let .fine(end), let .soon(end): end
        case .ended, .unknown: nil
        }
    }

    /// Seconds left; nil when it is over or not known.
    public func left(at now: Date) -> TimeInterval? { until.map { max(0, $0.timeIntervalSince(now)) } }
}

/// When an account's usage was asked for last and how that went. Drives the poll schedule.
public struct FetchState: Equatable, Codable, Sendable {
    public var lastAttemptAt: Date?
    public var nextAt: Date?
    public var failures = 0
    public var lastError: FetchError?
    /// Consecutive 429 answers; the interval grows while they repeat.
    public var rateLimitStreak = 0

    public init() {}
}

public enum FetchError: String, Equatable, Codable, Sendable {
    case rateLimited, unauthorized, needsSignIn, network, server, badResponse, noToken, keychain
}
