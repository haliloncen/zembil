import Foundation

/// How often each account's usage is asked for. The active account is read every `AccountSettings.readEvery` (3 minutes
/// unless the owner chose a longer one; Anthropic allows about 30 a sliding hour per account); saved accounts far less,
/// and every account backs off hard after a 429.
public enum PollSchedule {
    /// The default and the shortest `readEvery`: no account is read more often than this.
    public static let floor: TimeInterval = 180
    /// The active account was read this often, away from a line, before the interval became a setting; never less often now.
    public static let active: TimeInterval = 300
    /// Saved accounts that are not live: their usage moves only when used elsewhere.
    public static let saved: TimeInterval = 900
    /// While claude-swap manages the accounts, only the active one, rarely: its budget is shared.
    public static let deferring: TimeInterval = 900
    /// Points from a line inside which the active account is watched at the floor.
    public static let nearLine: Double = 15
    public static let maximumBackoff: TimeInterval = 1800
    /// The live token was refused before its date: asked again after this long, and refused again it counts as dead. Claude
    /// Code renews a refused token within seconds when it runs. A login found empty is looked at again after this long too: it
    /// may have been read while it was being written.
    public static let secondLook: TimeInterval = 120
    /// The shortest `readEvery`.
    public static let minimumEvery: TimeInterval = AccountSettings.readEveryRange.lowerBound

    public static func nextFetch(for account: Account, isActive: Bool, settings: AccountSettings, swapToolRunning: Bool, now: Date,
                                 jitter: Double = Double.random(in: -0.1 ... 0.1)) -> Date? {
        if swapToolRunning && !isActive { return nil }
        if account.needsSignIn { return nil }
        let every = settings.readEvery
        var interval: TimeInterval
        let f = account.fetch
        switch f.lastError {
        case .rateLimited?:
            // 1.5× for every 429 in a row, from 6 minutes up to half an hour.
            interval = min(maximumBackoff, 360 * pow(1.5, Double(max(0, f.rateLimitStreak - 1))))
            if let next = f.nextAt, next > now { return max(next, now.addingTimeInterval(interval)) }
        case .network?, .server?, .badResponse?, .keychain?:
            interval = min(maximumBackoff, 120 * pow(2, Double(max(0, f.failures - 1))))
        case .unauthorized?, .noToken?:
            // The live token expired: Claude Code renews it when it runs next. Look again now and then.
            interval = 600
        case .needsSignIn?:
            return nil
        case nil:
            if swapToolRunning {
                interval = max(every, deferring)
            } else if isActive {
                // Every `readEvery`, near a line or not; and before the reading goes stale, so that a short reading age
                // never leaves the active account unknown between two of its readings.
                interval = min(every, max(minimumEvery, settings.rules.staleAfter * 0.75))
            } else if settings.autoSwitch, account.inRotation {
                // Read again before the reading goes stale, so that auto-switch can count on it.
                interval = min(max(every, saved), max(every, settings.rules.staleAfter * 0.75))
            } else {
                interval = max(every, saved)
            }
        }
        // Never more often than `readEvery`, unless the reading would go stale before it (a long interval, a short age).
        let lowest = min(every, max(minimumEvery, settings.rules.staleAfter * 0.75))
        interval = max(lowest, interval * (1 + jitter))
        var next = (f.lastAttemptAt ?? .distantPast).addingTimeInterval(interval)
        // A window that resets makes the reading old at once: look right after.
        if let reset = account.usage?.nextReset(after: f.lastAttemptAt ?? now), reset.addingTimeInterval(60) < next {
            next = max(reset.addingTimeInterval(60), (f.lastAttemptAt ?? .distantPast).addingTimeInterval(lowest))
        }
        return next
    }
}
