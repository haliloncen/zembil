import Foundation
import ToolKit
import LocaleKit

/// What a tab reports to the notch. `idle` removes the tab from the island.
public enum NotchState: String, Sendable, CaseIterable {
    case idle, busy, done, failed, waiting
}

/// A button of a card that is about no command (the app's own notices, e.g. an update that is ready): its id comes back in
/// `NotchEvent.action`, its title is shown on a pill. The first one is the primary pill.
public struct NotchAction: Equatable, Sendable {
    public var id: String
    public var title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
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
    /// Our own wording for the card title; nil uses the default for the state.
    public var headline: String?
    /// What runs or ran, for places with room for one name: a command line, "Claude Code".
    public var what: String?
    /// When this work began (`RunClock`), while it runs or waits for an answer.
    public var started: Double?
    /// Seconds it took, once it has ended. Nil when nobody saw it begin.
    public var took: Double?
    /// The mark of the tool at work (`ToolKit`), shown beside its words.
    public var mark: ToolMark?
    /// The tool's state in a few words ("214 passed", "waiting for you"), where a place has room for only that.
    public var status: String?
    /// Pills of a done or failed notice: its card has them as a question has Evet / Hayır (`IslandView.ask`). At most two.
    public var actions: [NotchAction]

    public init(tab: String, name: String, state: NotchState, text: String, progress: Double?, seq: Int, headline: String? = nil, what: String? = nil, started: Double? = nil, took: Double? = nil,
                mark: ToolMark? = nil, status: String? = nil, actions: [NotchAction] = []) {
        self.tab = tab
        self.name = name
        self.state = state
        self.text = text
        self.progress = progress
        self.seq = seq
        self.headline = headline
        self.what = what
        self.started = started
        self.took = took
        self.mark = mark
        self.status = status
        self.actions = actions
    }

    /// Short value shown in the right ear / capsule.
    public var shortValue: String {
        switch state {
        case .busy: return progress.map { LocaleFormat.percent($0) } ?? ""
        case .waiting: return NotchKitStrings.waiting
        case .failed: return NotchKitStrings.failed
        case .done: return NotchKitStrings.done
        case .idle: return ""
        }
    }

    public var title: String {
        if let headline { return headline }
        switch state {
        case .busy: return NotchKitStrings.running
        case .done: return NotchKitStrings.commandFinished
        case .failed: return NotchKitStrings.commandFailed
        case .waiting: return NotchKitStrings.agentNeedsApproval
        case .idle: return ""
        }
    }
}

/// The views of design B ("Yüzen cam", `isl.sync()` in the mock).
public enum IslandView: String, Sendable {
    /// Nothing to show: draws nothing (only an invisible hit rect over the camera housing).
    case none
    /// Nothing to report, but the mascot is at home: one small ear for it.
    case perch
    /// Idle + pointer over the notch: the black notch grows to 197 x 37.
    case nudge
    /// Busy or waiting at rest: narrow ears (glyph left, value right).
    case mini
    /// Done / failed after the card timed out: small ears with the status dot only.
    case dot
    /// Done / failed card.
    case toast
    /// Waiting card with Evet / Hayır, or a notice with its own pills (`NotchItem.actions`).
    case ask
    /// Hover while busy: list of active tabs.
    case list

    var isCard: Bool { self == .toast || self == .ask || self == .list }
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
    /// - Parameter started: when the work began, if that was before `now` (`RunClock`)
    @discardableResult
    public mutating func apply(state: NotchState, tab rawTab: String, name: String?, text: String?, progress: Double?, headline: String? = nil,
                               what: String? = nil, started: Double? = nil, mark: ToolMark? = nil, status: String? = nil, actions: [NotchAction] = [],
                               now: Double = RunClock.now) -> Bool {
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
        let running = state == .busy || state == .waiting
        // A question in between does not start the clock again, and neither does progress.
        let before = old?.state == .busy || old?.state == .waiting ? old : nil
        let begun = before?.started.flatMap { s in started.map { abs($0 - s) < 1 } ?? true ? s : nil } ?? started
        let cleanText = StatusText.sanitize(text), cleanWhat = StatusText.sanitize(what, limit: 80)
        // A bar without a name of its own is a command's, and its text is the command line.
        let known = before?.what ?? (old?.state == state ? old?.what : nil)
        let what = !cleanWhat.isEmpty ? cleanWhat : state == .busy ? Self.what(headline: headline, text: cleanText) ?? known : known
        let item = NotchItem(
            tab: tab,
            name: cleanName.isEmpty ? (old?.name ?? tab) : cleanName,
            state: state,
            text: cleanText,
            progress: state == .busy ? p : nil,
            seq: keepSeq ? (old?.seq ?? seq) : seq,
            headline: headline.map { StatusText.sanitize($0, limit: 48) },
            what: what,
            started: running ? begun ?? (state == .busy ? now : nil) : nil,
            took: running ? nil : begun.map { max(1, (now - $0).rounded()) } ?? (old?.state == state ? old?.took : nil),
            mark: mark,
            status: status.map { StatusText.sanitize($0, limit: 48) }.flatMap { $0.isEmpty ? nil : $0 },
            // Only a result carries pills; the titles are the app's own words, capped as a headline is.
            actions: state == .done || state == .failed
                ? actions.prefix(2).map { NotchAction(id: StatusText.sanitize($0.id, limit: 32), title: StatusText.sanitize($0.title, limit: 32)) } : []
        )
        items[tab] = item
        switch state {
        case .done, .failed, .waiting:
            // New pills are a new notice too (an update found, then downloaded: the same state, other actions).
            guard let old, old.state == state, old.actions == item.actions else { return true }
            return old.text != item.text && !Self.onlyMoved(old, item)
        default:
            return false
        }
    }

    /// The same words in another place: an agent's topic is the tab's name or, once the tab has another name, the text below
    /// it. The name may have the folder after the topic ("Fix login · web") or an ellipsis where it was cut.
    private static func onlyMoved(_ a: NotchItem, _ b: NotchItem) -> Bool {
        func has(_ name: String, _ text: String) -> Bool { name.hasPrefix(text) || name.last == "…" && text.hasPrefix(name.dropLast()) }
        return a.text.isEmpty ? has(a.name, b.text) : b.text.isEmpty && has(b.name, a.text)
    }

    /// Who works, when nobody says it: the program of a bare command line, the agent of "Claude Code is working" (the
    /// words around the name are those of the language shown: "Claude Code çalışıyor").
    static func what(headline: String?, text: String) -> String? {
        guard let headline else { return text.isEmpty ? nil : text }
        let clean = StatusText.sanitize(headline, limit: 48), mark = "\u{1}"
        let parts = NotchKitStrings.working(mark).components(separatedBy: mark)
        guard parts.count == 2, clean.hasPrefix(parts[0]), clean.hasSuffix(parts[1]), clean.count > parts[0].count + parts[1].count else { return nil }
        return String(clean.dropFirst(parts[0].count).dropLast(parts[1].count))
    }

    /// True when showing `b` instead of `a` changes nothing visible (same text, same whole percent).
    static func looksSame(_ a: NotchItem?, _ b: NotchItem?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return a.tab == b.tab && a.name == b.name && a.state == b.state && a.text == b.text && a.title == b.title && a.shortValue == b.shortValue
            && (a.progress == nil) == (b.progress == nil) && a.what == b.what && a.started == b.started && a.mark == b.mark && a.status == b.status
            && a.actions == b.actions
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
    /// - Parameters:
    ///   - details: hovering may open cards and the list (the user's setting)
    ///   - mascot: the mascot lives here, so there is always at least its ear
    public func view(hover: Bool, peek: Bool, suppressed: Bool, details: Bool = true, mascot: Bool = false) -> IslandView {
        let nothing: IslandView = mascot ? .perch : .none
        guard !suppressed, let t = focus else { return hover && !suppressed ? .nudge : nothing }
        let open = (hover && details) || peek
        switch t.state {
        case .busy: return hover && details ? .list : .mini
        case .waiting: return open ? .ask : .mini
        case .done, .failed: return open ? (t.actions.isEmpty ? .toast : .ask) : .dot
        case .idle: return nothing
        }
    }
}

/// Work that has not lasted long enough to be worth showing (`NotchIsland.minimumSeconds`). Pure: the caller brings the clock.
struct ShortWork {
    var minimum: Double = 0
    private var since: [String: Double] = [:]

    init(minimum: Double = 0) { self.minimum = minimum }

    /// A tab reports `state` while the island shows `shown` for it. True: keep it away from the island for now.
    mutating func holds(_ state: NotchState, _ key: String, now: Double, shown: NotchState?) -> Bool {
        if state == .busy {
            guard minimum > 0, shown != .busy else { return false }
            since[key] = since[key] ?? now
            return true
        }
        // Questions always show, and so do results of work that was never announced.
        guard let start = since.removeValue(forKey: key) else { return false }
        return (state == .done || state == .failed) && now - start < minimum
    }

    /// Since when this work has been held back.
    func start(_ key: String) -> Double? { since[key] }

    /// When the first held work has lasted long enough.
    var nextDue: Double? { since.values.min().map { $0 + minimum } }

    /// The work that may show now; it is forgotten here.
    mutating func due(now: Double) -> [String] {
        let keys = since.filter { now - $0.value >= minimum - 0.005 }.keys.sorted()
        keys.forEach { since[$0] = nil }
        return keys
    }

    mutating func forget(_ key: String) { since[key] = nil }
}
