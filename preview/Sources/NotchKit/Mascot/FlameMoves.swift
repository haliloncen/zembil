import Foundation

/// How Alev behaves. Fire has no joints: it talks with its height, its heat and its tongues, in bursts of a second or so.
/// Between two bursts it stands still in a pose that was drawn to look like fire.
enum FlameMoves {
    // MARK: moods

    static func pose(_ mood: MascotMood) -> MascotPose {
        let idle = MascotPose([.smile: 0.8])
        switch mood {
        case .idle: return idle
        case .drowsy: return idle.with([.open: 0.45, .reach: -2.4, .squash: -0.07, .smile: 0.3, .lookY: 0.35])
        case .asleep: return idle.with([.open: 0, .sleep: 1, .smile: 0.3])
        // Burns high and watches the ring on the other side of the camera.
        case .busy: return idle.with([.wing: 1, .tint: 0.45, .lookX: 0.9, .lookY: 0.05, .smile: 0.45, .open: 0.94])
        // As high as it can, turned to you, one tongue raised.
        case .waiting: return idle.with([.wing: 1.1, .tint: 1, .armL: 1, .wide: 1, .open: 1.1, .mouth: 0.34, .tail: 5])
        // Both tongues up, laughing.
        case .done: return idle.with([.wing: 0.62, .tint: 0.8, .armL: 0.92, .armR: 0.92, .open: 0, .joy: 1, .smile: 1])
        // Blown out, with a first small flame on its head again.
        case .failed: return idle.with([.ash: 1, .wing: 0.5, .sad: 1, .smile: -1, .open: 0.92, .lookY: 0.25, .squash: -0.05])
        }
    }

    // MARK: movements

    static func script(_ g: MascotGesture, mood: MascotMood) -> MascotScript {
        var s = MascotScript()
        switch g {
        case .blink: blink(&s, 0)
        case .doubleBlink:
            blink(&s, 0)
            blink(&s, 0.22)
        case .glance(let x, let y):
            s.at(0, [.open: 0.25], r: 0.06)
            s.at(0.05, [.lookX: x, .lookY: y])
            s.at(0.09, [.open: 1.04])
            turn(&s, 0.06, x)
            s.at(0.62, [.tail: nil])
        case .lookAround:
            s.at(0, [.open: 0.3], r: 0.06)
            s.at(0.05, [.lookX: -0.95, .lookY: -0.1])
            s.at(0.10, [.open: nil])
            turn(&s, 0.08, -1)
            s.at(1.05, [.open: 0.3], r: 0.06)
            s.at(1.10, [.lookX: 0.95, .lookY: 0.1])
            s.at(1.15, [.open: nil])
            turn(&s, 1.12, 1)
            s.at(2.1, [.open: 0], r: 0.06)
            s.at(2.15, [.lookX: nil, .lookY: nil, .tail: nil, .lean: nil])
            s.at(2.20, [.open: nil])
        case .fidget: flicker(&s, 0, 1)
        case .stretch:
            // Draws itself out into one long thin flame, then drops back into shape.
            s.at(0, [.squash: -0.14, .reach: -2])
            s.at(0.20, [.squash: 0.16, .wing: 1, .reach: 2.5, .open: 0, .joy: 0.5], r: 0.42, d: 0.75)
            s.at(0.62, [.tail: -7]); s.at(0.84, [.tail: 7])
            s.at(1.08, [.squash: -0.14, .wing: nil, .reach: -2.5, .tail: nil], r: 0.17, d: 0.7)
            s.at(1.22, [.squash: nil, .reach: nil, .open: nil, .joy: nil])
        case .yawn: yawn(&s, 0)
        case .trick(let i): trick(&s, i % MascotMoves.trickCount)
        case .dozeOff:
            yawn(&s, 0)
            // It sinks, catches itself once more, and gives up.
            s.at(1.6, [.open: 0.45, .reach: -4], r: 0.45, d: 0.9)
            s.at(2.5, [.open: 0.7, .reach: nil], r: 0.22)
            s.at(2.9, [.open: 0.15], r: 0.5)
        case .breathe:
            // An ember glows up and fades.
            s.rate = 12
            s.at(0, [.tint: 0.55, .squash: 0.06], r: 1.0, d: 1)
            s.at(1.05, [.tint: nil, .squash: nil], r: 1.3, d: 1)
        case .dream:
            s.rate = 15
            s.effect(0.1, .zz, seconds: 2.4)
            s.at(0, [.tint: 0.55, .squash: 0.06], r: 1.0, d: 1)
            s.at(1.05, [.tint: nil, .squash: nil], r: 1.3, d: 1)
        case .wake:
            // Catches: a breath of air, then it stands there, taller than it meant to.
            s.rate = 60
            s.at(0, [.squash: -0.16, .open: 0.3], r: 0.14)
            s.at(0.14, [.squash: 0.20, .reach: 6, .open: 1.2, .wide: 1, .tint: 0.8], r: 0.18, d: 0.5)
            s.at(0.34, [.reach: -2, .squash: -0.06, .tail: 9])
            s.at(0.46, [.reach: 2, .tail: -8]); s.at(0.58, [.reach: -1, .tail: 5, .open: 0], r: 0.12)
            s.at(0.66, [.open: 1.05]); s.at(0.74, [.reach: nil, .tail: nil, .squash: nil, .wide: nil, .open: nil, .tint: nil])
        case .pet: pet(&s, first: true)
        case .petMore: pet(&s, first: false)
        case .work: work(&s)
        case .alert: alert(&s, big: true)
        case .nudge: alert(&s, big: false)
        case .joy: joy(&s)
        case .dismay: dismay(&s)
        case .hello:
            s.rate = 60
            s.at(0, [.lookY: 1, .squash: -0.12, .reach: -2])
            s.at(0.12, [.squash: 0.10, .reach: 4.5, .tint: 0.6], r: 0.20, d: 0.5)
            s.at(0.34, [.squash: nil, .reach: nil])
            s.at(1.0, [.open: 0, .tint: nil], r: 0.06)
            s.at(1.08, [.open: nil, .lookY: nil])
        case .arrive:
            // Runs along the edge like fire on a fuse, low and bent back, and stands up where it stops.
            s.rate = 60
            s.at(0, [.x: 0], r: 0.42, d: 0.74)
            s.at(0, [.lookX: -1, .reach: -2.5, .tail: 26, .squash: -0.14], r: 0.10, d: 0.9)
            s.at(0.26, [.tail: -14, .reach: 6, .squash: 0.14, .tint: 0.8], r: 0.22, d: 0.5)
            s.at(0.46, [.tail: 6, .reach: -1.5, .squash: -0.05]); s.at(0.62, [.tail: nil, .reach: nil, .squash: nil, .tint: nil])
            s.at(0.85, [.open: 0], r: 0.06)
            s.at(0.93, [.open: nil, .lookX: nil, .x: nil])
        }
        return s
    }

    private static func blink(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0], r: 0.055)
        s.at(t + 0.075, [.open: nil])
    }

    /// Looking somewhere: the fire leans after the eyes.
    private static func turn(_ s: inout MascotScript, _ t: Double, _ x: Double) {
        s.at(t, [.tail: x * 10, .lean: -x * 1.2])
    }

    /// A draught: three licks, never the same height.
    private static func flicker(_ s: inout MascotScript, _ t: Double, _ k: Double) {
        s.at(t, [.reach: 3.4 * k, .tail: 8 * k], r: 0.16, d: 0.6)
        s.at(t + 0.13, [.reach: -1.8 * k, .tail: -7 * k], r: 0.14, d: 0.6)
        s.at(t + 0.25, [.reach: 2.2 * k, .tail: 5 * k], r: 0.14, d: 0.6)
        s.at(t + 0.38, [.reach: nil, .tail: nil])
    }

    private static func yawn(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0.7, .reach: -1.5])
        s.at(t + 0.18, [.mouth: 1, .open: 0, .joy: 0.35, .squash: 0.10, .reach: 2], r: 0.36, d: 0.85)
        // What comes out is smoke.
        s.effect(t + 0.80, .trail, seconds: 0.9)
        s.at(t + 0.95, [.mouth: nil, .squash: nil, .reach: nil], r: 0.22)
        s.at(t + 1.10, [.open: 0.8, .joy: nil])
        s.at(t + 1.30, [.open: nil])
    }

    private static func trick(_ s: inout MascotScript, _ i: Int) {
        switch i {
        // Tosses a spark and catches it again, twice.
        case 0:
            s.at(0, [.squash: -0.12, .lookY: -0.6])
            for (t, h) in [(0.12, 6.5), (0.74, 9.0)] {
                s.at(t, [.squash: 0.12, .reach: 1.5, .lookY: -1], r: 0.16)
                s.at(t, [.flap: h], r: 0.30, d: 1)
                s.at(t + 0.12, [.squash: nil, .reach: nil])
                s.at(t + 0.28, [.flap: 0], r: 0.30, d: 1)
                s.at(t + 0.48, [.squash: -0.10, .tint: 0.5], r: 0.10)
            }
            s.at(1.34, [.squash: nil, .tint: nil, .open: 0, .joy: 1, .flap: nil]); s.at(1.75, [.open: nil, .joy: nil, .lookY: nil])
        // Hops off the edge; in the air it is a ball of fire with its tongues behind it.
        case 1: hop(&s, 0, 5.0)
        // Dances in a draught only it can feel.
        case 2:
            s.at(0.05, [.joy: 1, .open: 0])
            for k in 0..<4 {
                let t = Double(k) * 0.30, d = k % 2 == 0 ? 1.0 : -1
                s.at(t, [.tail: 17 * d, .lean: 5 * d, .reach: 2.5, .squash: -0.05], r: 0.30, d: 0.6)
                s.at(t + 0.15, [.reach: 0, .squash: 0.06])
            }
            s.at(1.2, [.tail: nil, .lean: nil, .reach: nil, .squash: nil, .joy: nil, .open: nil])
        // Ducks down to an ember, looks both ways, and is back. Boo.
        default:
            s.at(0, [.sleep: 0.75, .wide: 1, .lookX: -0.9], r: 0.26, d: 0.9)
            s.at(0.50, [.lookX: 0.9])
            s.at(0.95, [.sleep: 0, .lookX: 0, .wing: 0.9, .armL: 1, .armR: 1, .tint: 0.8, .joy: 1, .open: 0, .smile: 1], r: 0.20, d: 0.55)
            s.at(1.45, [.sleep: nil, .wing: nil, .armL: nil, .armR: nil, .tint: nil, .joy: nil, .open: nil, .smile: nil, .wide: nil, .lookX: nil], r: 0.30)
        }
    }

    private static func hop(_ s: inout MascotScript, _ t: Double, _ height: Double) {
        s.at(t, [.squash: -0.20, .reach: -1.5], r: 0.13, d: 0.7)
        s.at(t + 0.12, [.squash: 0.13, .y: -height, .reach: -3], r: 0.19, d: 0.8)
        s.at(t + 0.28, [.y: 0, .reach: 3], r: 0.17, d: 1)
        s.at(t + 0.38, [.squash: -0.18, .reach: -1], r: 0.10, d: 0.6)
        s.at(t + 0.48, [.squash: nil, .y: nil, .reach: nil])
    }

    private static func pet(_ s: inout MascotScript, first: Bool) {
        s.rate = first ? 60 : 30
        // The fire bows under the hand and leans into it.
        s.at(0, [.open: 0, .joy: 1, .smile: 0.9, .reach: -2.5, .tint: 0.6, .squash: -0.07])
        s.at(0.05, [.tail: -13, .lean: -4], r: 0.3)
        s.at(0.38, [.tail: 13, .lean: 4, .reach: 1], r: 0.3)
        s.at(0.72, [.tail: -9, .lean: -2, .reach: -1.5], r: 0.3)
        s.effect(0.1, .bubble, seconds: 1.3)
        s.at(1.12, [.open: nil, .joy: nil, .smile: nil, .reach: nil, .tint: nil, .tail: nil, .lean: nil, .squash: nil])
    }

    private static func work(_ s: inout MascotScript) {
        // Like a forge on its bellows: four even strokes, the tongues changing sides.
        s.effect(0.1, .bubble, seconds: 1.5)
        for k in 0..<4 {
            let t = Double(k) * 0.34, d = k % 2 == 0 ? 1.0 : -1
            s.at(t, [.reach: 3.0, .squash: 0.07, .tail: 9 * d, .tint: 0.9], r: 0.20, d: 0.65)
            s.at(t + 0.17, [.reach: -2.6, .squash: -0.07, .tint: 0.35], r: 0.20, d: 0.65)
        }
        s.at(1.36, [.reach: nil, .squash: nil, .tail: nil, .tint: nil])
    }

    private static func alert(_ s: inout MascotScript, big: Bool) {
        s.rate = big ? 60 : 30
        s.at(0, [.squash: -0.16, .reach: -4, .open: 1.2], r: 0.12)
        s.at(0.12, [.squash: 0.15, .reach: 2.5], r: 0.20, d: 0.5)
        if big { s.at(0.14, [.y: -3], r: 0.18, d: 0.8); s.at(0.30, [.y: nil], r: 0.16, d: 1) }
        s.at(0.34, [.squash: nil, .reach: nil])
        // The raised tongue waves.
        let waves = big ? 3 : 2
        for k in 0..<waves {
            let t = 0.30 + Double(k) * 0.30
            s.at(t, [.curl: 13, .lean: 2], r: 0.17, d: 0.7); s.at(t + 0.15, [.curl: -26, .lean: -2], r: 0.17, d: 0.7)
        }
        let end = 0.30 + Double(waves) * 0.30
        s.at(end, [.curl: nil, .lean: nil, .open: nil])
        blink(&s, end + 0.2)
    }

    private static func joy(_ s: inout MascotScript) {
        s.rate = 60
        s.effect(0.16, .spark, seconds: 0.9)
        s.at(0, [.squash: -0.22, .reach: -4, .armL: 0.2, .armR: 0.2], r: 0.12, d: 0.7)
        s.at(0.13, [.squash: 0.15, .y: -4.6, .reach: 2, .armL: 1.2, .armR: 1.2, .wing: 0.95, .tint: 1], r: 0.18, d: 0.7)
        s.at(0.30, [.y: 0, .reach: 0], r: 0.17, d: 1)
        s.at(0.40, [.squash: -0.17, .armL: 0.7, .armR: 0.7, .wing: 0.5], r: 0.11, d: 0.6)
        s.at(0.52, [.squash: 0.10, .y: -2.8, .armL: 1.1, .armR: 1.1, .wing: 0.8], r: 0.17, d: 0.7)
        s.at(0.66, [.y: 0], r: 0.16, d: 1)
        s.at(0.75, [.squash: -0.10], r: 0.11)
        s.at(0.85, [.squash: nil, .y: nil, .reach: nil, .armL: nil, .armR: nil, .wing: nil, .tint: nil])
    }

    private static func dismay(_ s: inout MascotScript) {
        s.rate = 60
        // A gust takes the flame; what is left is smoke and two worried eyes.
        s.at(0, [.ash: 0, .wing: 0.8, .tail: 30, .reach: 3, .wide: 1, .open: 1.2, .sad: 0, .lean: -5, .smile: 0, .mouth: 0.5], r: 0.10, d: 0.8)
        s.at(0.20, [.ash: 1, .wing: 0, .tail: 0, .reach: 0, .squash: -0.14, .lean: 0], r: 0.14, d: 0.9)
        s.effect(0.24, .trail, seconds: 1.5)
        s.at(0.45, [.sad: 1, .wide: 0, .mouth: 0, .open: 0.9, .smile: -1, .lookY: -0.9], r: 0.18)
        s.at(0.60, [.squash: nil])
        s.at(1.15, [.open: 0], r: 0.08); s.at(1.25, [.open: 0.95, .lookY: 0.4])
        // It catches again, small.
        s.at(1.80, [.wing: 0.95, .squash: 0.10, .lookY: -0.9], r: 0.16, d: 0.5)
        s.at(1.98, [.wing: nil, .squash: nil, .ash: nil, .tail: nil, .reach: nil, .lean: nil])
        s.at(2.35, [.lookY: nil, .open: nil, .sad: nil, .wide: nil, .mouth: nil, .smile: nil])
    }
}
