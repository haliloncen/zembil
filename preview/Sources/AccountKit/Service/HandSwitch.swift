import Foundation

/// What became of a switch the person asked for, for whoever has to tell them (another app cannot see the notice).
public enum HandSwitch: Equatable, Sendable {
    case switched
    /// Claude Code used that account already.
    case already
    /// Another switch or a sign-in runs, or Claude Code holds its login's lock.
    case busy
    case needsSignIn
    /// No connection: the account's login could not be proven.
    case offline
    case noAccount
    /// Another tool manages the accounts.
    case swapTool
    case off
    case failed(AccountHistoryEntry.FailureReason)

    init(_ failure: AccountEngine.Failure) {
        self = switch failure {
        case .needsSignIn, .noLogin, .api(.invalidGrant), .switchFailed(.targetMissing), .switchFailed(.targetHasNoLogin): .needsSignIn
        case .api(.network): .offline
        case .switchFailed(.busy): .busy
        default: .failed(.init(failure))
        }
    }
}
