import Foundation

/// How a creature says it has had enough of the pointer, played by the figure at home. Nil: its usual gesture (joy, yawn,
/// dismay). Every ending is over in about two seconds, when the game hands the creature back to its own life.
enum PlayEndings {
    /// - Parameters:
    ///   - side: where the pointer was, -1 left, 1 right
    ///   - rope: the basket's rope as its mood has it (`reach`)
    static func script(_ kind: MascotKind, _ e: PlayEnding, side: Double, rope: Double = 0) -> MascotScript? {
        switch kind {
        case .flame: return flame(e, side)
        case .zembil: return zembil(e, side, rope)
        default: return nil
        }
    }

    // MARK: Alev

    private static func flame(_ e: PlayEnding, _ side: Double) -> MascotScript {
        var s = MascotScript(rate: 60)
        switch e {
        case .content:
            // Both tongues up and a shower of sparks, then it settles low and warm and sways like something that purrs.
            s.effect(0.18, .spark, seconds: 0.9)
            s.at(0, [.squash: -0.18, .reach: -3, .open: 0, .joy: 1, .smile: 1], r: 0.12, d: 0.7)
            s.at(0.14, [.squash: 0.12, .reach: 3, .wing: 0.9, .armL: 1, .armR: 1, .tint: 1], r: 0.18, d: 0.6)
            s.at(0.52, [.armL: 0.25, .armR: 0.25, .wing: 0.3, .reach: -1.5, .squash: -0.06], r: 0.3, d: 0.8)
            for k in 0..<3 {
                let t = 0.78 + Double(k) * 0.42, d = k % 2 == 0 ? 1.0 : -1
                s.at(t, [.tail: 7 * d, .tint: 0.85], r: 0.4, d: 0.7)
                s.at(t + 0.21, [.tint: 0.45])
            }
            s.at(2.0, [.tail: nil, .squash: nil, .reach: nil, .wing: nil, .armL: nil, .armR: nil, .tint: nil], r: 0.35, d: 0.8)
            s.at(2.15, [.open: nil, .joy: nil, .smile: nil])
        case .worn:
            // Burns down towards an ember, yawns a sigh of smoke and slowly catches again.
            s.rate = 30
            s.at(0, [.reach: -3.5, .squash: -0.12, .open: 0.4, .sleep: 0.35, .tint: 0, .smile: 0.1], r: 0.45, d: 0.9)
            s.at(0.55, [.mouth: 1, .open: 0, .joy: 0.35, .squash: 0.05, .reach: -1], r: 0.36, d: 0.85)
            s.effect(1.0, .trail, seconds: 0.9)
            s.at(1.2, [.mouth: nil, .open: 0.35, .joy: nil, .squash: -0.12, .reach: -3.5], r: 0.3)
            s.at(1.85, [.open: 0.8, .sleep: nil, .reach: nil, .squash: nil, .tint: nil, .smile: nil], r: 0.5, d: 0.9)
            s.at(2.3, [.open: nil])
        case .sulk:
            // Turns away from the pointer, smoulders, puffs once, and looks back over its shoulder.
            let a = side < 0 ? 1.0 : -1.0
            s.rate = 30
            s.at(0, [.tail: 14 * a, .rot: 4 * a, .lookX: a, .lookY: -0.2, .open: 0.55, .smile: -0.8, .reach: -2.5, .squash: -0.08, .tint: 0], r: 0.3, d: 0.75)
            s.effect(0.38, .trail, seconds: 0.75)
            s.at(0.36, [.squash: 0.06, .reach: -1], r: 0.12, d: 0.6)
            s.at(0.52, [.squash: -0.08, .reach: -2.5], r: 0.2)
            s.at(1.3, [.lookX: -a * 0.7, .open: 0.75], r: 0.2)
            s.at(1.62, [.lookX: a, .open: 0.55])
            s.at(1.95, [.tail: nil, .rot: nil, .lookX: nil, .lookY: nil, .open: nil, .smile: nil, .reach: nil, .squash: nil, .tint: nil])
        }
        return s
    }

    // MARK: Zembil

    private static func zembil(_ e: PlayEnding, _ side: Double, _ rope: Double) -> MascotScript {
        var s = MascotScript(rate: 60)
        switch e {
        case .content:
            // Laughs and dances a little on its rope.
            s.effect(0.12, .spark, seconds: 0.85)
            s.at(0, [.open: 0, .joy: 1, .rise: 1.2, .mouth: 0.45], r: 0.12)
            s.at(0, [.reach: rope - 3], r: 0.2, d: 0.7)
            s.at(0.18, [.reach: rope + 2.5], r: 0.24, d: 0.55)
            s.push(0.2, .swing, 30)
            s.at(0.2, [.rot: 5]); s.at(0.5, [.rot: -5])
            s.push(0.55, .swing, -32)
            s.at(0.85, [.rot: 3])
            s.at(1.1, [.reach: nil, .rot: nil, .mouth: nil], r: 0.3, d: 0.6)
            s.at(1.6, [.open: nil, .joy: nil, .rise: nil])
        case .worn:
            // The rope sags, the rim yawns, and it hauls itself up again in two slow pulls.
            s.rate = 30
            s.at(0, [.reach: rope + 5, .open: 0.45, .rise: -0.6], r: 0.7, d: 0.8)
            s.at(0.5, [.mouth: 1.15, .open: 0, .joy: 0.62, .rise: -1.5, .squash: 0.12], r: 0.42, d: 0.9)
            s.at(1.25, [.mouth: nil, .squash: nil, .joy: nil, .rise: -0.6, .open: 0.4], r: 0.26, d: 0.7)
            s.push(1.25, .swing, 12)
            s.at(1.6, [.reach: rope + 1.5], r: 0.3, d: 0.7)
            s.at(1.95, [.reach: nil, .open: nil, .rise: nil], r: 0.3, d: 0.7)
        case .sulk:
            // Turns its back on the pointer, bobs once, hmph, and looks back over its shoulder before it turns round again.
            s.rate = 30
            s.at(0, [.nod: -150 * side, .rise: 0.6, .open: 0.7], r: 0.45, d: 0.8)
            s.push(0.1, .swing, 14 * side)
            s.at(0.5, [.reach: rope - 2.5, .squash: 0.06], r: 0.14, d: 0.6)
            s.at(0.66, [.reach: nil, .squash: nil], r: 0.2)
            s.at(1.2, [.nod: -110 * side], r: 0.3, d: 0.8)
            s.at(1.5, [.nod: -150 * side])
            s.at(1.8, [.nod: nil, .rise: nil, .open: nil], r: 0.5, d: 0.8)
        }
        return s
    }
}
