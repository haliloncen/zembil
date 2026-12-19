import Foundation

/// One rate-limit window as the usage endpoint reports it.
public struct UsageWindow: Equatable, Codable, Sendable {
    /// 0…100 (can pass 100). A reading never holds a window without a figure: the server's null is "no such limit" and
    /// `UsageReading` drops it (fix/v2-accounts-menubar).
    public var percent: Double?
    public var resetsAt: Date?

    public init(percent: Double?, resetsAt: Date? = nil) {
        self.percent = percent
        self.resetsAt = resetsAt
    }

    /// The figure as it stands at `now`: a window whose reset time has passed is empty again.
    public func percent(at now: Date) -> Double? {
        if let resetsAt, resetsAt <= now { return 0 }
        return percent
    }

    /// 0…1 for a bar.
    public func fraction(at now: Date) -> Double? { percent(at: now).map { min(1, max(0, $0 / 100)) } }
}

public enum UsageWindowKind: String, CaseIterable, Sendable, Codable {
    case fiveHour, weekly
}

/// What one usage request returned. Absent windows are limits the account does not have: some accounts have no 5-hour
/// limit, some no weekly one, a few neither. An absent window is never 0 % and never at its limit; nothing measures it.
public struct UsageReading: Equatable, Codable, Sendable {
    public var fiveHour: UsageWindow? { didSet { if fiveHour?.percent == nil { fiveHour = nil } } }
    public var weekly: UsageWindow? { didSet { if weekly?.percent == nil { weekly = nil } } }
    public var fetchedAt: Date

    /// A window without a figure is the same as none: the account has no such limit.
    public init(fiveHour: UsageWindow?, weekly: UsageWindow?, fetchedAt: Date) {
        self.fiveHour = fiveHour?.percent == nil ? nil : fiveHour
        self.weekly = weekly?.percent == nil ? nil : weekly
        self.fetchedAt = fetchedAt
    }

    private enum CodingKeys: String, CodingKey { case fiveHour, weekly, fetchedAt }

    /// A state file from an older build may hold a window without a figure (the server's null): read as no limit.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(fiveHour: try c.decodeIfPresent(UsageWindow.self, forKey: .fiveHour), weekly: try c.decodeIfPresent(UsageWindow.self, forKey: .weekly),
                  fetchedAt: try c.decode(Date.self, forKey: .fetchedAt))
    }

    /// The windows this account has, 5 hours first.
    public var kinds: [UsageWindowKind] { UsageWindowKind.allCases.filter { window($0) != nil } }

    /// The account has no usage limit at all: neither window.
    public var hasNoLimit: Bool { fiveHour == nil && weekly == nil }

    /// Points left before the nearest line, of the windows it has; unlimited (`.infinity`) for an account without any
    /// limit. Auto-switch compares this: a window the account does not have never holds it back.
    public func roomLeft(at now: Date, lines: Lines) -> Double { room(at: now, lines: lines) ?? .infinity }

    public func window(_ kind: UsageWindowKind) -> UsageWindow? {
        switch kind {
        case .fiveHour: fiveHour
        case .weekly: weekly
        }
    }

    /// Windows that report a figure at `now`, with the line each is judged against.
    func measured(at now: Date, lines: Lines) -> [(kind: UsageWindowKind, percent: Double, line: Double)] {
        UsageWindowKind.allCases.compactMap { kind in
            guard let p = window(kind)?.percent(at: now) else { return nil }
            return (kind, p, lines.line(for: kind))
        }
    }

    /// Points left before the nearest line; negative when a line is crossed. Nil without any figure.
    public func room(at now: Date, lines: Lines) -> Double? {
        measured(at: now, lines: lines).map { $0.line - $0.percent }.min()
    }

    /// The window closest to (or furthest over) its line.
    public func binding(at now: Date, lines: Lines) -> UsageWindowKind? {
        measured(at: now, lines: lines).min { ($0.line - $0.percent) < ($1.line - $1.percent) }?.kind
    }

    /// Some window is at its limit.
    public func isExhausted(at now: Date) -> Bool {
        UsageWindowKind.allCases.contains { (window($0)?.percent(at: now) ?? 0) >= 100 }
    }

    /// When the last exhausted window resets: the account is usable again then.
    public func usableAgainAt(_ now: Date) -> Date? {
        UsageWindowKind.allCases.compactMap { kind -> Date? in
            guard let w = window(kind), (w.percent(at: now) ?? 0) >= 100 else { return nil }
            return w.resetsAt
        }.max()
    }

    /// The earliest reset still ahead.
    public func nextReset(after now: Date) -> Date? {
        UsageWindowKind.allCases.compactMap { window($0)?.resetsAt }.filter { $0 > now }.min()
    }
}

/// The switch lines, per window, in percent.
public struct Lines: Equatable, Codable, Sendable {
    public var fiveHour: Double
    public var weekly: Double

    public init(fiveHour: Double, weekly: Double) {
        self.fiveHour = fiveHour
        self.weekly = weekly
    }

    public func line(for kind: UsageWindowKind) -> Double {
        switch kind {
        case .fiveHour: fiveHour
        case .weekly: weekly
        }
    }
}
