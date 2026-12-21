import Foundation

/// Whom a failed switch is about, and so what auto-switch does next. The one place that sorts them.
public enum SwitchFailureScope: Equatable, Sendable {
    /// The account cannot be used until the person does something: on to the next one at once.
    case account
    /// The server, the connection or this account's keychain item did not answer now: once more after a short pause, then
    /// on to the next one.
    case passing
    /// This Mac or Claude Code's own login, whatever the target: another account would not help, the switch waits.
    case mac
}

extension AccountEngine.Failure {
    public var scope: SwitchFailureScope {
        switch self {
        case .needsSignIn, .noLogin: .account
        // The saved copy is sealed or split (the live login's own mark comes as `.switchFailed(.unsupportedStorage)`).
        case .unsupportedStorage: .account
        case let .api(error):
            switch error {
            case .invalidGrant: .account
            case .invalidClient: .mac
            case .network, .server, .rateLimited, .unauthorized, .badResponse, .http: .passing
            }
        // The target's own item could not be read, or its new token not kept.
        case .keychain: .passing
        case .live, .liveExpired, .liveRefused, .notSignedIn, .apiKeyLogin: .mac
        case let .switchFailed(failure):
            switch failure {
            case .targetMissing, .targetHasNoLogin: .account
            // The target's item was read a moment before: what failed is the backup of the login that is left.
            case .vault: .mac
            case .liveUnreadable, .liveEmpty, .liveChanged, .configUnreadable, .busy, .rolledBack, .rollbackFailed, .unsupportedStorage: .mac
            }
        }
    }

    /// Worth one more try in the same pass, after `pause` seconds: a passing failure (unless the server asked for a longer
    /// wait) and Claude Code's lock, which it holds only for a moment.
    func deservesSecondTry(after pause: TimeInterval) -> Bool {
        switch self {
        case let .api(.rateLimited(retry?)): retry <= pause
        case .switchFailed(.busy): true
        default: scope == .passing
        }
    }

    /// The server's own wait, when it named one.
    var retryAfter: TimeInterval? { if case let .api(.rateLimited(retry)) = self { retry } else { nil } }
}
