import CoreGraphics
import Foundation

/// The small, quick answers of the creature at home to the pointer, which need no teasing first: they show at once and are
/// over within a second. Pure data, like `MascotMoves`.
enum MascotReaction: Equatable, Sendable {
    /// The pointer shot past close by on `side` (-1 left, 1 right): a blink and a start away from it.
    case flinch(side: Double)
    /// A click on it: a squeeze, happy eyes, a little bounce.
    case boop
    /// A right click on it: eyes wide, ears up, while its menu opens.
    case perk

    var name: String {
        switch self {
        // l10n-scan: off (a debug description, not UI)
        case .flinch(let s): return s < 0 ? "flinch left" : "flinch right"
        // l10n-scan: on
        case .boop: return "boop"
        case .perk: return "perk"
        }
    }

    /// How much of it there is: Sakin less, Oyuncu more.
    static func amount(_ energy: MascotEnergy) -> Double {
        switch energy {
        case .calm: return 0.7
        case .normal: return 1
        case .playful: return 1.25
        }
    }

    /// The movement. Reduce Motion: only the eyes (a blink); Low Power Mode: a start is only a blink, the rest smaller.
    static func script(_ r: MascotReaction, _ kind: MascotKind, energy: MascotEnergy, reduceMotion: Bool = false, lowPower: Bool = false) -> MascotScript {
        var s = MascotScript(rate: 60)
        if reduceMotion || (lowPower && r != .boop && r != .perk) {
            s.rate = 30
            s.at(0, [.open: 0], r: 0.055)
            s.at(0.08, [.open: nil])
            return s
        }
        let k = amount(energy) * (lowPower ? 0.6 : 1)
        if lowPower { s.rate = 30 }
        switch r {
        case .flinch(let side): flinch(&s, kind, side, k)
        case .boop: boop(&s, kind, k)
        case .perk: perk(&s, kind, k)
        }
        return s
    }

    private static func flinch(_ s: inout MascotScript, _ kind: MascotKind, _ side: Double, _ k: Double) {
        // Eyes shut for a blink, the body gives a little.
        s.at(0, [.open: 0.3], r: 0.05)
        s.at(0.11, [.open: nil])
        switch kind {
        case .cat:
            s.at(0, [.earL: -15 * k, .earR: -15 * k, .rot: -4 * side * k, .squash: -0.08 * k])
            s.at(0.16, [.squash: nil])
            s.at(0.30, [.earL: nil, .earR: nil, .rot: nil])
        case .bat:
            s.at(0, [.earL: -11 * k, .earR: -11 * k, .nod: 7 * side * k, .wing: 0.22 * k], r: 0.16, d: 0.7)
            s.at(0.28, [.earL: nil, .earR: nil, .nod: nil, .wing: nil])
        case .flame:
            // As from a draught: it bends away and ducks.
            s.at(0, [.tail: -14 * side * k, .reach: -1.6 * k, .squash: -0.08 * k])
            s.at(0.30, [.tail: nil, .reach: nil, .squash: nil])
        case .zembil:
            // Into the basket for a moment; the rope swings away from it.
            s.at(0, [.rise: -0.9 * k, .rot: -4 * side * k])
            s.push(0.02, .swing, -side * 14 * k)
            s.at(0.30, [.rise: nil, .rot: nil])
        case .cursor, .drop:
            s.at(0, [.squash: -0.10 * k, .rot: -3 * side * k])
            s.at(0.2, [.squash: nil, .rot: nil])
        }
    }

    private static func boop(_ s: inout MascotScript, _ kind: MascotKind, _ k: Double) {
        // Squeezed, then a little bounce with happy eyes.
        s.at(0, [.squash: -0.15 * k, .open: 0, .joy: 1, .smile: 1], r: 0.08)
        s.at(0.11, [.squash: 0.09 * k], r: 0.16, d: 0.5)
        s.at(0.26, [.squash: nil], r: 0.2, d: 0.45)
        s.at(0.58, [.open: nil, .joy: nil, .smile: nil])
        switch kind {
        case .cat:
            s.at(0, [.earL: -12 * k, .earR: -12 * k, .y: 1.2 * k])
            s.at(0.12, [.earL: 10 * k, .earR: 12 * k, .y: -1.6 * k, .mouth: 0.3, .tail: 40], r: 0.2)
            s.at(0.32, [.y: nil])
            s.at(0.5, [.earL: nil, .earR: nil, .mouth: nil, .tail: nil])
        case .bat:
            s.at(0.04, [.earL: 9 * k, .earR: 9 * k, .wing: 0.45 * k], r: 0.16, d: 0.6)
            s.at(0.42, [.earL: nil, .earR: nil, .wing: nil])
        case .flame:
            s.at(0, [.reach: -1.5 * k])
            s.at(0.1, [.reach: 3.6 * k, .tint: 0.5], r: 0.2, d: 0.5)
            s.at(0.34, [.reach: nil])
            s.at(0.6, [.tint: nil])
        case .zembil:
            s.at(0, [.rise: -1])
            s.at(0.1, [.rise: 1.1 * k], r: 0.2, d: 0.5)
            s.push(0.1, .swing, 12 * k)
            s.at(0.4, [.rise: nil])
        case .cursor, .drop:
            s.at(0.1, [.y: kind == .cursor ? -2 * k : nil])
            s.at(0.3, [.y: nil])
        }
    }

    private static func perk(_ s: inout MascotScript, _ kind: MascotKind, _ k: Double) {
        // Up and all eyes, the head a little aside: "yes? what is it?" (2026-12-18 check: the first one hardly differed from
        // rest; more of everything, and the tilt).
        s.at(0, [.open: 1.22, .wide: 1, .squash: 0.11 * k], r: 0.09)
        s.at(0.2, [.squash: nil], r: 0.18, d: 0.55)
        switch kind {
        case .cat:
            s.at(0, [.earL: 15 * k, .earR: 15 * k, .y: -2.4 * k, .rot: 6 * k], r: 0.1)
            s.at(0.34, [.y: nil])
            s.at(0.72, [.rot: nil])
        case .bat:
            s.at(0, [.earL: 13 * k, .earR: 13 * k, .sleep: 0, .wing: 0.25 * k, .nod: 6 * k], r: 0.1)
            s.at(0.4, [.wing: nil])
            s.at(0.72, [.nod: nil])
        case .flame: s.at(0, [.reach: 2.6 * k, .tint: 0.45, .lean: 0.8 * k], r: 0.1); s.at(0.72, [.lean: nil])
        case .zembil: s.at(0, [.rise: 1.3 * k, .open: 1.16, .rot: 5 * k], r: 0.1); s.at(0.72, [.rot: nil])
        case .cursor, .drop: break
        }
        s.at(0.9, [.open: nil, .wide: nil, .earL: nil, .earR: nil, .reach: nil, .tint: nil, .rise: nil, .sleep: nil])
    }
}

extension MascotGaze {
    /// How far the pointer may be for the eyes to follow it, in points from where the creature rests; a little more before
    /// they let go again.
    static let reach: CGFloat = 150
    static let letGo: CGFloat = 172

    /// The gaze towards a pointer `look` units from the creature's eyes (y down), with as much head as the character and the
    /// energy allow; none under Reduce Motion or Low Power Mode, where only the eyes go.
    /// - Parameter open: how far its eyes are open as it rests; the bat dozes with them shut and opens them to watch.
    static func toward(_ look: CGPoint, kind: MascotKind, energy: MascotEnergy, reduceMotion: Bool = false, lowPower: Bool = false, open: Double = 1) -> MascotGaze {
        let eyes = MascotAttitude.gaze(look)
        let x = eyes[.lookX] ?? 0, y = eyes[.lookY] ?? 0
        var g = MascotGaze(x: x, y: y)
        // Eyes shut cannot follow anything: the bat opens them (only the eyes, so under Reduce Motion too).
        if kind == .bat, open < 0.8 { g.head[.open] = 0.85 - open }
        guard !reduceMotion, !lowPower else { return g }
        let k = MascotReaction.amount(energy)
        switch kind {
        case .cat: g.head = [.rot: x * 2.4 * k, (x > 0 ? MascotChannel.earL : .earR): -4 * abs(x) * k]
        case .bat: g.head[.nod] = -x * 5 * k
        case .flame: g.head = [.tail: x * 6 * k, .lean: -x * 0.8 * k]
        case .zembil: g.head = [.side: x * 0.7 * k, .rot: x * 2.6 * k]
        case .cursor: g.head = [.lean: -x * 1.6 * k, .x: x * 0.4 * k]
        case .drop: g.head = [.rot: -x * 3 * k]
        }
        return g
    }

    /// Worth a redraw: the eyes moved by more than `step` (-1...1 units) either way.
    func differs(from other: MascotGaze?, by step: Double) -> Bool {
        guard let other else { return true }
        return abs(x - other.x) > step || abs(y - other.y) > step
    }
}
