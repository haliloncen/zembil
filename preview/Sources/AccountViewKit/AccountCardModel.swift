import AccountKit
import Foundation

/// What one card shows, worked out from the service's state at one moment. Plain values, so cards can be drawn and
/// tested without a service.
public struct AccountCardModel: Equatable, Sendable {
    public struct Window: Equatable, Sendable {
        public var kind: UsageWindowKind
        /// False for a limit the account does not have: `label` is then the quiet line that says so ("No 5-hour limit")
        /// and there is no figure, bar or caption (fix/v2-accounts-menubar).
        public var hasLimit = true
        public var label: String
        /// 0…1, nil without a reading.
        public var fraction: Double?
        public var percent: Double?
        public var percentText: String
        /// "resets 14:30", "back in 2 h", or empty.
        public var caption: String
        /// The auto-switch line, 0…1.
        public var line: Double
    }

    public enum Phase: Equatable, Sendable {
        case idle, switching, needsSignIn
    }

    public var id: AccountID
    public var name: String
    public var initials: String
    public var email: String
    public var plan: String?
    public var isActive: Bool
    public var windows: [Window]
    public var inRotation: Bool
    /// The "In auto-switch" toggle can be used (not while claude-swap manages the accounts).
    public var canChangeRotation: Bool
    public var phase: Phase
    /// The switch button can be used (the feature is on, claude-swap does not run, nothing else is switching).
    public var canSwitch: Bool
    /// How long its login lasts still: always in sight on every card (the owner, 2026-12-25).
    public var login: LoginLine
    /// A sign-in can begin now: no switch and no other sign-in runs.
    public var canSignIn: Bool
    /// "read 25 min ago" when the reading is old.
    public var age: String?
    public var accessibility: String

    /// `login`: the service's word on the account's login (`AccountService.loginTime(of:)`), which also knows an active login
    /// the server refuses; without it the account's own date counts.
    public static func make(_ account: Account, activeID: AccountID?, activity: AccountService.Activity, canSwitch: Bool, settings: AccountSettings,
                            swapToolRunning: Bool = false, login: LoginTime? = nil, now: Date) -> AccountCardModel {
        let usage = account.usage
        let lines = settings.lines
        func window(_ kind: UsageWindowKind) -> Window {
            let w = usage?.window(kind)
            if usage != nil && w == nil {
                // A limit this account does not have: a quiet line, never an empty bar or 0 %.
                return Window(kind: kind, hasLimit: false, label: AccountStrings.noLimit(kind), fraction: nil, percent: nil, percentText: "", caption: "",
                              line: lines.line(for: kind) / 100)
            }
            let percent = w?.percent(at: now)
            var caption = ""
            if let w, let reset = w.resetsAt, reset > now {
                caption = (percent ?? 0) >= 100 ? AccountStrings.backIn(AccountFormat.duration(reset.timeIntervalSince(now)))
                    : AccountStrings.resets(AccountFormat.time(reset, now: now))
            }
            return Window(kind: kind, label: kind == .fiveHour ? AccountStrings.fiveHours : AccountStrings.week, fraction: w?.fraction(at: now), percent: percent,
                          percentText: percent.map { AccountFormat.percent($0) } ?? "–", caption: caption, line: lines.line(for: kind) / 100)
        }
        let windows = [window(.fiveHour), window(.weekly)]
        // A login whose time was up a moment ago is over here too, before the service's next pass writes it down.
        let login = LoginLine(login ?? account.loginTime(at: now), now: now)
        let signedOut = account.needsSignIn || login.tone == .ended
        let phase: Phase = switch activity {
        case .switching(account.id): .switching
        default: signedOut ? .needsSignIn : .idle
        }
        var age: String?
        if let fetched = usage?.fetchedAt, now.timeIntervalSince(fetched) > 15 * 60 {
            age = AccountStrings.updatedAgo(AccountFormat.duration(now.timeIntervalSince(fetched)))
        }
        let busy: Bool = switch activity {
        case .switching, .signingIn: true
        default: false
        }
        func said(_ w: Window) -> String { w.hasLimit ? w.percent.map { AccountFormat.percent($0) } ?? AccountStrings.unknownShort : AccountStrings.noLimitShort }
        var spoken = AccountStrings.cardLabel(account.name, account.identity.email, said(windows[0]), said(windows[1]))
        if account.id == activeID { spoken += ", " + AccountStrings.active }
        if login.isKnown { spoken += ", " + login.text }
        return AccountCardModel(id: account.id, name: account.name, initials: AccountFormat.initials(account.name), email: account.identity.email,
                                plan: account.plan.map(AccountStrings.plan), isActive: account.id == activeID, windows: windows,
                                inRotation: account.inRotation, canChangeRotation: settings.enabled && !swapToolRunning, phase: phase, canSwitch: canSwitch && !busy && !signedOut, login: login,
                                canSignIn: activity == .idle, age: age, accessibility: spoken)
    }
}
