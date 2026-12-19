import CoreGraphics
import Foundation

/// The stretch of the menu bar a creature may stroll along. Pure. Units are the creature's own (points at scale 1), x from its
/// home to the right, y down; the ground (for the bat: the branch) is y 0, the lower edge of the bar.
///
/// What lies in the bar cannot be known without Accessibility, so the rule is careful: it may pass over anything for a moment,
/// but it stays for a while only at home, and the bat also under the camera housing, where the bar has nothing. Right of the
/// housing lie the status items, however few or many: there it only passes and turns round, and nothing it does there takes
/// a second. On a display without a notch it keeps close to its capsule and rests only in it.
struct StrollTrack: Equatable, Sendable {
    /// How far it may go to each side.
    var left: CGFloat
    var right: CGFloat
    /// The camera housing along the ground; what is inside cannot be seen.
    var housing: ClosedRange<CGFloat>?
    /// Where it may stay a while; home first.
    var rests: [ClosedRange<CGFloat>]
    /// Where it turns round after it has come through the housing; it never stays there.
    var turn: ClosedRange<CGFloat>?
    /// It hangs from the edge (the bat under the notch) instead of standing on it.
    var hangs = false
    /// Room above the ground up to the screen's top edge, and below it, in units.
    var top: CGFloat = 32
    var depth: CGFloat = 70

    /// Points of the ear left of the housing that are its own (black, the island's).
    static let ear: ClosedRange<CGFloat> = -19.5...18.5

    /// Inside the housing: nobody sees it there.
    func hidden(_ x: CGFloat, margin: CGFloat = 0) -> Bool {
        guard let h = housing else { return false }
        return x > h.lowerBound + margin && x < h.upperBound - margin
    }

    /// Away from home where it may rest (for the bat the far end under the housing); nil when there is none.
    var far: ClosedRange<CGFloat>? { rests.count > 1 ? rests[1] : nil }

    /// May it stay at `x` for a while?
    func mayRest(_ x: CGFloat) -> Bool { rests.contains { $0.contains(x) } }

    /// Its own ear, beside a housing at `housing` (AppKit global), on a screen. `rightEar`: points of island right of the housing.
    static func ear(home: CGFloat, scale s: CGFloat, housing h: ClosedRange<CGFloat>, screen: ClosedRange<CGFloat>, rightEar: CGFloat = 0, top: CGFloat = 32, hangs: Bool = false) -> StrollTrack {
        let lo = (h.lowerBound - home) / s, hi = (h.upperBound - home) / s, edge = (screen.upperBound - home) / s - 16
        let start = hi + rightEar / s + 14
        let turn = start...min(start + 50, edge)
        return StrollTrack(left: max(ear.lowerBound - 40, (screen.lowerBound - home) / s + 16), right: min(start + 175, edge), housing: lo...hi,
                           rests: [-8...8], turn: turn.upperBound - turn.lowerBound > 20 ? turn : nil, hangs: hangs, top: top / s)
    }

    /// Hanging under the housing: its branch is the housing's lower edge and a little beyond. `blocked`: stretches with window
    /// buttons under them (units), where it never stops.
    static func below(home: CGFloat, scale s: CGFloat = 1, housing h: ClosedRange<CGFloat>, blocked: [ClosedRange<CGFloat>] = []) -> StrollTrack {
        let lo = (h.lowerBound - home) / s, hi = (h.upperBound - home) / s
        // Under the housing there is nothing of the bar: it may stay anywhere there but over window buttons. The ends first,
        // the farther one as `far`. Beyond the ends lie menus and status items: there it only passes.
        var ends = [(lo + 16)...(lo + 60), (hi - 60)...(hi - 16)].filter { r in !blocked.contains { $0.overlaps(r) } && !r.contains(0) }
        ends.sort { abs($0.lowerBound + $0.upperBound) > abs($1.lowerBound + $1.upperBound) }
        var rests: [ClosedRange<CGFloat>] = [-6...6] + ends
        let under = (lo + 12)...(hi - 12)
        if !blocked.contains(where: { $0.overlaps(under) }) { rests.append(under) }
        return StrollTrack(left: lo - 34, right: hi + 34, housing: nil, rests: rests, hangs: true, top: 0, depth: 80)
    }

    /// In a capsule on a display without a notch: it keeps close and rests only at home.
    static func capsule(scale s: CGFloat, hangs: Bool = false, top: CGFloat = 24) -> StrollTrack {
        StrollTrack(left: -90 / s, right: 90 / s, housing: nil, rests: [-6...6], hangs: hangs, top: top / s, depth: 60)
    }
}

/// How it goes from one place to another.
enum StrollGait: String, Sendable, CaseIterable {
    /// Tekir
    case walk, trot, run, sneak, roll
    /// Alev
    case hop
    /// Yarasa
    case climb, fly, glide
    /// Zembil
    case swing, twirl
}

/// What it does where it is.
enum StrollAct: String, Sendable, CaseIterable {
    case look, sit, wash, chase, stretch, dizzy
    case dance, spark, burst
    case loop, wrap, giant
    case ball, lower
}

/// One piece of an outing.
enum StrollPart: Equatable, Sendable {
    /// To `x` on the ground (or the branch). Across the housing it goes through, as through a tunnel.
    case go(CGFloat, StrollGait)
    case act(StrollAct, Double)
}

/// A whole outing: where it goes and what it does, in order. After the last part it settles at home by itself.
struct StrollOuting: Equatable, Sendable {
    var name: String
    var parts: [StrollPart]
    var rare = false

    /// Rough length in seconds, for the planner and the tests.
    func estimate(_ kind: MascotKind) -> Double {
        var x: CGFloat = 0, t = 1.0
        for p in parts {
            switch p {
            case .go(let to, let gait): t += Double(abs(to - x) / StrollBook.speed(kind, gait)); x = to
            case .act(_, let s): t += s
            }
        }
        return t + Double(abs(x) / StrollBook.speed(kind, .walk))
    }
}
