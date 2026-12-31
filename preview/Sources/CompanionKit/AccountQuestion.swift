import Foundation

// What a companion app and Zembil say to each other about the Claude accounts, as one JSON object each way
// (docs/v2/accounts.md, "Asked by another app"). Accounts by the id they have in accounts.json: no name, no e-mail, no token.

public struct AccountQuestion: Codable, Equatable, Sendable {
    public enum Ask: String, Codable, Sendable { case state, `switch` }

    public static let version = 1
    public var `protocol` = AccountQuestion.version
    public var ask: Ask
    /// One press of the person. The same request again gets the first one's answer; it never switches twice.
    public var request: String?
    public var account: String?
    /// When the person pressed, by this Mac's clock, in seconds since 1970. An old press switches nothing.
    public var pressedAt: Double?

    public init(ask: Ask, request: String? = nil, account: String? = nil, pressedAt: Double? = nil) {
        self.ask = ask
        self.request = request
        self.account = account
        self.pressedAt = pressedAt
    }
}

public struct AccountAnswer: Codable, Equatable, Sendable {
    public enum Result: String, Codable, Sendable {
        /// The answer to `state`.
        case state
        case switched
        /// Claude Code uses that account already.
        case already
        /// Another switch or a sign-in runs, or Claude Code holds its login just now. Nothing was changed.
        case busy
        /// That account has to sign in again. Nothing was changed.
        case signIn
        /// No connection, so the account's login could not be proven. Nothing was changed.
        case offline
        case noAccount
        /// Another tool manages the accounts, or the accounts were turned off meanwhile.
        case unavailable
        /// Pressed too long ago. Nothing was changed.
        case expired
        /// `reason` says why. Claude Code keeps the login it had, except for `rollbackFailed`: it may have to sign in again.
        case failed
        case badRequest
    }

    public enum Why: String, Codable, Sendable { case otherTool, busy, off }

    public var `protocol` = AccountQuestion.version
    public var result: Result
    public var request: String?
    /// The account Claude Code uses now; missing when it is signed out, signed in as an account that is not saved, or cannot
    /// be read just now.
    public var active: String?
    /// A switch or a sign-in runs now.
    public var busy: Bool?
    public var canSwitch: Bool?
    /// Why not, while `canSwitch` is false.
    public var why: Why?
    public var reason: String?

    public init(_ result: Result, request: String? = nil, active: String? = nil, busy: Bool? = nil, canSwitch: Bool? = nil, why: Why? = nil, reason: String? = nil) {
        self.result = result
        self.request = request
        self.active = active
        self.busy = busy
        self.canSwitch = canSwitch
        self.why = why
        self.reason = reason
    }
}
