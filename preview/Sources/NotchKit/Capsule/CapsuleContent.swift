import Foundation
import ToolKit
import LocaleKit

/// What the capsule has to say, before it knows how much room there is.
struct CapsuleContent: Equatable {
    enum Value: Equatable {
        case none
        case percent(Int)
        /// Counts on from this moment (`RunClock`).
        case running(since: Double)
        case took(Double)

        func text(now: Double) -> String {
            switch self {
            case .none: return ""
            case .percent(let p): return LocaleFormat.percent(Double(p) / 100)
            case .running(let since): return RunClock.text(now - since)
            case .took(let seconds): return RunClock.text(seconds)
            }
        }

        /// The text whose width it is laid out for. A running time keeps that width while its digits change and asks for
        /// a new layout a step before it needs more (`RunClock.room`); the others do not change on their own.
        func widest(now: Double) -> String {
            if case .running(let since) = self { return RunClock.room(now - since) }
            return CapsuleText.steady(text(now: now))
        }
    }

    /// `idle`: nothing to report, only the mascot is at home.
    var state: NotchState = .idle
    /// What runs, the longest wording first.
    var leads: [String] = []
    /// The folder or the tab's own name (an agent's topic), or how it ended.
    var sub = ""
    /// The name gives way before this word does.
    var subStays = false
    var value = Value.none
    var progress: Double?
    /// Other tabs in the same state.
    var more = 0
    /// The tool at work: its mark leads the words.
    var mark: ToolMark?
    private var spoken = ""

    init() {}

    init(_ model: NotchModel) {
        guard let t = model.focus else { return }
        state = t.state
        progress = t.progress
        more = model.items.values.count { $0.state == t.state } - 1
        mark = t.mark
        let what = t.what ?? ""
        func add(_ s: String?) { if let s, !s.isEmpty, !leads.contains(s) { leads.append(s) } }
        switch t.state {
        case .idle: break
        case .busy:
            add(t.headline ?? (what.isEmpty ? t.text : what))
            if leads.isEmpty { add(t.name) } else if what.count < leads[0].count { add(what) }
            value = progress.map { .percent(Int(($0 * 100).rounded())) } ?? t.started.map { .running(since: $0) } ?? .none
        case .waiting:
            add(t.text.isEmpty ? t.title : t.text)
            // With its mark there, the tool's name alone still says who asks.
            if t.mark != nil { add(what) }
        case .done, .failed:
            add(what.isEmpty ? t.name : what)
            sub = t.status ?? (t.state == .done ? NotchKitStrings.done : NotchKitStrings.failed)
            subStays = true
            value = t.took.map { .took($0) } ?? .none
        }
        if !subStays, t.name != "~", !leads.contains(t.name) { sub = t.name }
        spoken = t.state == .waiting && !t.text.isEmpty ? "\(t.title): \(t.text)" : leads.first ?? ""
    }

    /// The whole of it in words: what runs and how long.
    func spoken(now: Double) -> String {
        var parts = [spoken]
        switch value {
        case .none: if subStays { parts.append(sub) }
        case .percent(let p): parts.append(LocaleFormat.percent(Double(p) / 100))
        case .running(let since): parts.append(RunClock.spokenSince(now - since))
        case .took(let seconds):
            parts.append(sub)
            parts.append(NotchKitStrings.took(RunClock.spoken(seconds)))
        }
        if !subStays, !sub.isEmpty { parts.insert(sub, at: 1) }
        if more > 0 { parts.append(NotchKitStrings.moreTabs(more)) }
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// How much of the menu bar may be ours.
enum CapsuleRoom {
    static let widest: CGFloat = 260
    static let share: CGFloat = 0.15
    /// An app's menus can reach this far from the left edge. Nobody tells where they really end without the accessibility
    /// permission, so this is a rule: the longest menu bars of common apps (Photoshop in Turkish, 803 pt; Android Studio,
    /// 786; IntelliJ IDEA, 759; Xcode, 719) end before it. The status items get as much on the right.
    static let menus: CGFloat = 810

    static func height(menuBar: CGFloat) -> CGFloat {
        menuBar > 0 ? min(26, max(20, ((menuBar - 6) / 2).rounded(.down) * 2)) : 24
    }

    static func width(screen: CGFloat) -> CGFloat {
        max(0, min(widest, share * screen, screen - 2 * menus)).rounded(.down)
    }
}

/// Where everything in the capsule stands. Pure; x from its left end.
struct CapsuleFit: Equatable {
    var width: CGFloat = 0
    var height: CGFloat = 24
    /// Only the mascot and the mark, and the percentage when there is one.
    var isCompact = true
    var lead = ""
    var sub = ""
    var more = ""
    /// Takes the width of `Value.widest`.
    var hasValue = false
    /// The text the value's place is laid out for, and its width.
    var valueRoom = ""
    var valueWidth: CGFloat = 0
    var leadX: CGFloat = 0
    var subX: CGFloat = 0
    /// From the right end, so they stay beside the mark while the width changes.
    var valueRight: CGFloat = 0
    var moreRight: CGFloat = 0
    var moreWidth: CGFloat = 0
    var markX: CGFloat = 0
    var hasMark = true
    /// The tool's mark before the words; nil when there is none or no words.
    var toolX: CGFloat?
    /// The middle of the mascot.
    var mascotX: CGFloat = 0

    static let mark: CGFloat = 16
    /// The tool's mark and the gap after it.
    static let tool: CGFloat = 13, toolGap: CGFloat = 5
    static let mascotHalf: CGFloat = 15
    /// Less room than this for a name is worse than none.
    static let shortest: CGFloat = 44

    /// - Parameters:
    ///   - wide: say it in words; otherwise compact
    ///   - bare: the neck of a card, without the percentage
    static func make(_ c: CapsuleContent, height h: CGFloat, room: CGFloat, mascot: Bool, wide: Bool = true, bare: Bool = false, now: Double = 0,
                     measure: CapsuleText.Measure = CapsuleText.width) -> CapsuleFit {
        var f = CapsuleFit()
        f.height = h
        // Widths are even, so the middle is on a whole point.
        let room = (room / 2).rounded(.down) * 2
        func even(_ w: CGFloat) -> CGFloat { (w / 2).rounded(.up) * 2 }
        f.mascotX = mascotHalf + 1
        guard c.state != .idle else {
            f.hasMark = false
            f.width = 42
            f.mascotX = 21
            return f
        }
        let inset = (h - mark) / 2
        let widest = c.value.widest(now: now), valueWidth = widest.isEmpty ? 0 : measure(widest, .value)
        f.valueRoom = widest
        f.valueWidth = valueWidth
        // With a mascot the mark closes the line; without one it opens it.
        let opening = mascot ? f.mascotX + mascotHalf + 3 : inset + mark + 6
        let start = opening + (c.mark != nil && wide ? tool + toolGap : 0)
        let end = mascot ? inset + mark : 0
        f.valueRight = mascot ? end + 7 : 10
        f.leadX = start

        if wide, let text = c.leads.first {
            let moreWidth = c.more > 0 ? measure("+\(c.more)", .more) + 8 : 0
            let right = (valueWidth > 0 ? f.valueRight + valueWidth : end) + (moreWidth > 0 ? 6 + moreWidth : 0)
            let space = room - start - right - (right > 0 ? 10 : 11)
            var sub = c.sub, subWidth = c.sub.isEmpty ? 0 : 6 + measure(c.sub, .sub)
            let forName = space - (c.subStays ? subWidth : 0)
            // The folder tells two agents apart, the mark says that they work: "Claude Code" gives up its verb for it.
            var withSub = c.leads.first { measure($0, .lead) + subWidth <= space }
            // An agent's topic is longer than a folder: it is cut at its end beside the agent's name, also while the agent asks
            // (which one, where several are open). Beside a command the folder is whole or away.
            if withSub == nil, c.state == .busy || c.state == .waiting, c.mark?.isAgent == true, !sub.isEmpty, let least = c.leads.last {
                let left = space - measure(least, .lead) - 6
                if left >= shortest, let cut = CapsuleText.shorten(sub, to: left, .sub, measure: measure) {
                    (withSub, sub, subWidth) = (least, cut, 6 + measure(cut, .sub))
                }
            }
            let whole = withSub ?? c.leads.first { measure($0, .lead) <= forName }
            if let lead = whole ?? (forName >= shortest ? CapsuleText.shorten(text, to: forName, measure: measure) : nil) {
                f.isCompact = false
                f.lead = lead
                let width = measure(lead, .lead)
                f.sub = c.subStays || withSub != nil ? sub : ""
                f.subX = start + width + 6
                f.hasValue = valueWidth > 0
                if moreWidth > 0 {
                    f.more = "+\(c.more)"
                    f.moreWidth = moreWidth
                    f.moreRight = right - moreWidth
                }
                f.width = even(start + width + (f.sub.isEmpty ? 0 : subWidth) + (right > 0 ? 10 : 11) + right)
                f.markX = mascot ? f.width - inset - mark : inset
                if c.mark != nil { f.toolX = opening }
                return f
            }
        }
        if case .percent = c.value, !bare { f.hasValue = true }
        if mascot {
            f.width = even(opening + (f.hasValue ? valueWidth + 6 : 0) + mark + inset)
            f.valueRight = end + 6
        } else {
            f.width = f.hasValue ? even(opening - 1 + valueWidth + 9) : h
            f.valueRight = 9
        }
        f.markX = mascot ? f.width - inset - mark : inset
        return f
    }
}
