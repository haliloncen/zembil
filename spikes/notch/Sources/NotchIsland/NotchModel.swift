import Foundation

/// What a tab reports to the notch. `idle` removes the tab from the island.
public enum NotchState: String, Sendable, CaseIterable {
    case idle, busy, done, failed, waiting
}

/// One tab's status, already sanitised.
public struct NotchItem: Equatable, Sendable {
    public var tab: String
    public var name: String
    public var state: NotchState
    public var text: String
    /// 0...1 for determinate progress, nil for an indeterminate spinner.
    public var progress: Double?
    /// Monotonic sequence number of the last state change, used for ordering.
    public var seq: Int

    public init(tab: String, name: String, state: NotchState, text: String, progress: Double?, seq: Int) {
        self.tab = tab
        self.name = name
        self.state = state
        self.text = text
        self.progress = progress
        self.seq = seq
    }

    /// Short value shown in the right ear / capsule.
    public var shortValue: String {
        switch state {
        case .busy: return progress.map { "%\(Int(($0 * 100).rounded()))" } ?? ""
        case .waiting: return "Onay"
        case .failed: return "hata"
        case .done: return "bitti"
        case .idle: return ""
        }
    }

    public var title: String {
        switch state {
        case .busy: return "Çalışıyor"
        case .done: return "Komut bitti"
        case .failed: return "Komut başarısız"
        case .waiting: return "Ajan onay bekliyor"
        case .idle: return ""
        }
    }
}

/// The views of design B ("Yüzen cam", `isl.sync()` in the mock).
public enum IslandView: String, Sendable {
    /// Nothing to show: draws nothing (only an invisible hit rect over the camera housing).
    case none
    /// Idle + pointer over the notch: the black notch grows to 197 x 37.
    case nudge
    /// Busy or waiting at rest: narrow ears (glyph left, value right).
    case mini
    /// Done / failed after the card timed out: small ears with the status dot only.
    case dot
    /// Done / failed card.
    case toast
    /// Waiting card with Evet / Hayır.
    case ask
    /// Hover while busy: list of active tabs.
    case list
}

/// Pure state of the island: tab items, the peek timer flag, hover and suppression.
/// No AppKit here so it can be unit tested.
public struct NotchModel: Sendable {
    public private(set) var items: [String: NotchItem] = [:]
    private var seq = 0

    public init() {}

    public var isEmpty: Bool { items.isEmpty }

    /// Applies a new state for a tab. Returns true when it is a new event that should pop the card open
    /// (done, failed or waiting that differs from what was there).
    @discardableResult
    public mutating func apply(state: NotchState, tab rawTab: String, name: String?, text: String?, progress: Double?) -> Bool {
        let tab = StatusText.sanitize(rawTab, limit: 64)
        guard !tab.isEmpty else { return false }
        if state == .idle {
            items[tab] = nil
            return false
        }
        let old = items[tab]
        // Progress ticks keep their place: two busy tabs must not take turns in the ears on every update.
        let keepSeq = old?.state == state && state == .busy
        if !keepSeq { seq += 1 }
        let cleanName = StatusText.sanitize(name, limit: StatusText.nameLimit)
        let p = progress.map { min(1, max(0, $0.isFinite ? $0 : 0)) }
        let item = NotchItem(
            tab: tab,
            name: cleanName.isEmpty ? (old?.name ?? tab) : cleanName,
            state: state,
            text: StatusText.sanitize(text),
            progress: state == .busy ? p : nil,
            seq: keepSeq ? (old?.seq ?? seq) : seq
        )
        items[tab] = item
        switch state {
        case .done, .failed, .waiting:
            return old?.state != state || old?.text != item.text
        default:
            return false
        }
    }

    /// True when showing `b` instead of `a` changes nothing visible (same text, same whole percent).
    static func looksSame(_ a: NotchItem?, _ b: NotchItem?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return a.tab == b.tab && a.name == b.name && a.state == b.state && a.text == b.text && a.shortValue == b.shortValue
            && (a.progress == nil) == (b.progress == nil)
    }

    public mutating func clear(tab rawTab: String) {
        items[StatusText.sanitize(rawTab, limit: 64)] = nil
    }

    public mutating func clearAll() { items.removeAll() }

    /// The item the island is about: waiting first, then failed, done, busy; newest wins inside a group.
    public var focus: NotchItem? {
        let order: [NotchState] = [.waiting, .failed, .done, .busy]
        for s in order {
            if let it = items.values.filter({ $0.state == s }).max(by: { $0.seq < $1.seq }) { return it }
        }
        return nil
    }

    /// Items for the hover list, most urgent first.
    public var active: [NotchItem] {
        let rank: [NotchState: Int] = [.waiting: 0, .failed: 1, .done: 2, .busy: 3]
        return items.values.sorted { a, b in
            let ra = rank[a.state] ?? 9, rb = rank[b.state] ?? 9
            return ra != rb ? ra < rb : a.seq > b.seq
        }
    }

    /// Chooses the view, as `isl.sync()` does in the mock.
    public func view(hover: Bool, peek: Bool, suppressed: Bool) -> IslandView {
        if suppressed { return .none }
        guard let t = focus else { return hover ? .nudge : .none }
        switch t.state {
        case .busy: return hover ? .list : .mini
        case .waiting: return (hover || peek) ? .ask : .mini
        case .done, .failed: return (hover || peek) ? .toast : .dot
        case .idle: return .none
        }
    }
}
