import Foundation

/// How the basket lives. Its body language is the rope: it is let down, pulls itself up, turns and swings; the eyes do the talking.
/// The rope is never placed at an angle, only pushed (`push`), so every swing is the swing of something that has weight.
enum ZembilMoves {
    /// Rope let out below the resting length.
    private static let high = -2.6, low = 5.8, asking = 12.2, brought = 3.6
    /// Far above the edge: nothing of it can be seen.
    static let away = -36.0

    static func pose(_ mood: MascotMood) -> MascotPose {
        var p: MascotPose
        switch mood {
        // Pulled up under the edge and half asleep: there is nothing to fetch.
        case .idle: p = MascotPose([.reach: high, .open: 0.80, .rise: 1.1, .lookY: 0.30])
        case .drowsy: p = MascotPose([.reach: high, .open: 0.46, .rise: 0.9, .lookY: 0.55])
        // Sunk into itself, only the closed lids show over the rim.
        case .asleep: p = MascotPose([.reach: high - 0.8, .open: 0, .sleep: 1])
        // Let down on an errand, wide awake, with what it was sent for; half an eye on the ring on the other side of the camera.
        case .busy: p = MascotPose([.reach: low, .goods: 1, .side: -2.6, .rise: 0.5, .open: 1.06, .wide: 0.7, .lookX: 0.5, .lookY: 0.25])
        case .waiting: p = MascotPose([.reach: asking, .note: 1, .side: -2.0, .rise: 1.5, .open: 1.12, .wide: 1, .lookY: -0.05])
        case .done: p = MascotPose([.reach: brought, .gift: 1, .mouth: 1, .side: -3.3, .rise: 1.0, .open: 0, .joy: 1])
        case .failed: p = MascotPose([.reach: -1.4, .slip: 1, .sad: 1, .tint: 1, .open: 0.86, .lookX: 0.65, .lookY: 0.8])
        }
        p.roped = true
        return p
    }

    static func script(_ g: MascotGesture, mood: MascotMood) -> MascotScript {
        var s = MascotScript()
        let rope = pose(mood)[.reach]
        switch g {
        case .blink: blink(&s, 0)
        case .doubleBlink: blink(&s, 0); blink(&s, 0.22)
        case .glance(let x, let y): glance(&s, 0, x, y, rope)
        case .lookAround:
            glance(&s, 0, -1, 0.1, rope)
            glance(&s, 1.15, 1, -0.1, rope)
            s.at(2.3, [.open: 0], r: 0.06)
            s.at(2.35, [.lookX: nil, .lookY: nil, .rot: nil, .side: nil, .reach: nil])
            s.at(2.4, [.open: nil])
        case .fidget where mood == .busy || mood == .waiting:
            // Shifts what it carries: a duck, and up again.
            s.at(0, [.rise: -1.6, .open: 0.6], r: 0.18)
            s.at(0.16, [.rise: 1.0 + pose(mood)[.rise], .open: nil], r: 0.20)
            s.at(0.34, [.rise: nil])
            s.push(0.10, .swing, 20)
        case .fidget:
            // A breath of wind: it sways a little and the eyes nearly fall shut.
            s.at(0.1, [.open: 0.44, .rise: 0.7], r: 0.5, d: 1)
            s.push(0, .swing, 24)
            s.at(1.0, [.open: 0.88, .rise: 1.3], r: 0.16)
            s.at(1.35, [.open: nil, .rise: nil], r: 0.4, d: 1)
        case .stretch:
            // Pulls itself together, then lets go of all the rope it has.
            s.at(0, [.reach: rope - 4, .squash: -0.10, .open: 0.5, .rise: -1.4], r: 0.30, d: 0.8)
            s.at(0.28, [.reach: rope + 8, .squash: 0.16, .open: 0, .joy: 0.55, .rise: 0.8], r: 0.52, d: 0.72)
            s.at(1.0, [.reach: rope - 1.5, .squash: -0.10], r: 0.30, d: 0.7)
            s.at(1.2, [.reach: nil, .squash: nil, .rise: nil])
            s.at(1.3, [.open: nil, .joy: nil])
            s.push(1.0, .swing, 14)
        case .yawn: yawn(&s, 0)
        case .trick(let i): trick(&s, i, rope)
        case .dozeOff:
            yawn(&s, 0)
            s.at(1.45, [.open: 0.46, .rise: 0.2], r: 0.5, d: 1)
            s.at(2.35, [.open: 0.75, .rise: 0.6], r: 0.2)
            s.at(2.7, [.open: 0, .rise: -0.9], r: 0.6, d: 1)
        case .breathe: breathe(&s)
        case .dream:
            breathe(&s)
            s.rate = 15
            s.effect(0.1, .zz, seconds: 2.4)
        case .wake:
            s.rate = 60
            s.at(0, [.open: 1.2, .wide: 1, .rise: 2.6, .reach: rope + 1.5], r: 0.16)
            s.at(0.20, [.open: 0], r: 0.05); s.at(0.28, [.open: 1.1])
            // Shakes the sleep off.
            for (k, a) in [7.0, -7, 5, -3].enumerated() { s.at(0.42 + Double(k) * 0.085, [.rot: a], r: 0.12, d: 0.7) }
            s.at(0.78, [.rot: nil, .rise: nil, .reach: nil, .wide: nil, .open: nil])
        case .pet, .petMore:
            let first = g == .pet
            s.rate = first ? 60 : 30
            // Rocked like a cradle.
            s.at(0, [.open: 0, .joy: 1, .rise: 0.9], r: 0.12)
            s.push(0, .swing, first ? 56 : 40)
            s.at(0.1, [.rot: 4]); s.at(0.42, [.rot: -4]); s.at(0.80, [.rot: nil])
            s.effect(0.1, .bubble, seconds: 1.3)
            s.at(1.25, [.open: nil, .joy: nil, .rise: nil])
        case .work:
            // The errand: the rope runs out, something is put into the basket, up it comes, hand over hand.
            s.at(0, [.goods: 0], r: 0.20, d: 1)
            s.at(0, [.reach: rope + 6.6, .lookX: 0, .lookY: 0.95, .side: 0, .rise: 0.2], r: 0.60, d: 0.92)
            s.at(0.60, [.goods: nil, .side: nil, .lookX: nil, .lookY: 0.3])
            s.push(0.60, .swing, 20)
            s.at(0.98, [.reach: rope + 1.4, .lookY: -0.9], r: 0.26, d: 0.78)
            s.at(1.20, [.reach: rope - 3.6], r: 0.28, d: 0.74)
            s.push(1.20, .swing, -16)
            s.at(1.50, [.reach: nil, .rise: nil], r: 0.44, d: 0.56)
            s.at(1.80, [.open: 0, .lookY: nil], r: 0.055); s.at(1.885, [.open: nil])
        case .alert:
            // Let down in one go; the note comes up as the rope stops.
            s.rate = 60
            s.at(0, [.note: 0], r: 0.1, d: 1)
            s.at(0, [.reach: asking, .open: 1.2, .wide: 1, .side: 0, .rise: 0.4], r: 0.50, d: 0.52)
            s.push(0.04, .swing, 26)
            s.at(0.30, [.note: nil, .side: nil, .rise: nil])
            wave(&s, 0.62)
            s.at(1.45, [.open: nil, .wide: nil, .reach: nil])
            blink(&s, 1.5)
        case .nudge:
            // A small hop on the rope: look here.
            s.at(0, [.reach: rope - 2.4, .open: 1.2], r: 0.20, d: 0.8)
            s.at(0.15, [.reach: nil, .rise: 2.4], r: 0.26, d: 0.38)
            wave(&s, 0.18)
            s.at(0.5, [.rise: nil])
            s.at(0.8, [.open: nil])
        case .joy:
            s.rate = 60
            // Comes up from above with something in it and cannot keep still.
            s.at(0, [.gift: 0], r: 0.08, d: 1)
            s.at(0, [.reach: brought - 4.2, .squash: -0.06, .open: 1.1, .lookX: 0, .lookY: 0.7], r: 0.20, d: 0.8)
            s.at(0.15, [.reach: brought + 2.8, .mouth: 1.1], r: 0.24, d: 0.55)
            s.at(0.26, [.gift: nil])
            s.at(0.38, [.open: 0, .joy: 1, .rise: 1.2], r: 0.12)
            s.at(0.40, [.reach: brought - 3.2, .squash: -0.04], r: 0.20, d: 0.7)
            s.at(0.58, [.reach: brought + 1.8], r: 0.20, d: 0.6)
            s.at(0.78, [.reach: brought - 1.8], r: 0.20, d: 0.7)
            s.at(0.94, [.reach: nil, .squash: nil, .mouth: nil], r: 0.28, d: 0.42)
            s.push(0.40, .swing, 34); s.push(0.78, .swing, -40)
            s.effect(0.30, .spark, seconds: 0.85)
            s.at(1.75, [.open: nil, .joy: nil, .rise: nil, .lookX: nil, .lookY: nil])
        case .dismay:
            s.rate = 60
            // A crack above: it looks up, one end of the handle lets go, it hangs there and takes it in.
            s.at(0, [.slip: 0, .sad: 0, .tint: 1, .open: 1.25, .wide: 2, .lookX: 0.7, .lookY: -1, .rise: 1.0], r: 0.10, d: 1)
            for (k, a) in [3.4, -3.4, 3.0, -2.4].enumerated() { s.at(0.04 + Double(k) * 0.075, [.rot: a], r: 0.09, d: 0.8) }
            s.at(0.36, [.slip: nil, .rot: nil, .rise: 2.2, .lookX: 0.1, .lookY: 0.2])
            s.at(0.36, [.flap: -34], r: 0.30, d: 0.5); s.at(0.48, [.flap: nil], r: 0.34, d: 0.16)
            s.push(0.36, .swing, -22)
            s.at(1.05, [.open: 0], r: 0.06)
            s.at(1.13, [.open: nil, .wide: nil, .sad: nil, .tint: nil, .rise: nil, .lookX: nil, .lookY: nil])
        case .hello:
            // The panel comes down too: it goes along a little and looks after it.
            s.rate = 60
            s.at(0, [.reach: rope + 4.5, .lookY: 0.95, .open: 1.1], r: 0.36, d: 0.5)
            s.push(0.05, .swing, 18)
            s.at(0.55, [.reach: nil], r: 0.42, d: 0.6)
            s.at(1.1, [.open: 0], r: 0.06)
            s.at(1.18, [.open: nil, .lookY: nil])
        case .arrive:
            // Down from the sky.
            s.rate = 60
            s.at(0, [.reach: rope, .lookY: 0.95, .open: 1.15, .wide: 0.6], r: 0.66, d: 0.56)
            s.push(0.16, .swing, 34)
            s.at(0.80, [.lookY: 0, .lookX: -0.9])
            s.at(1.25, [.open: 0], r: 0.06)
            s.at(1.33, [.open: nil, .wide: nil, .lookX: nil, .lookY: nil])
        }
        return s
    }

    private static func blink(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0], r: 0.055)
        s.at(t + 0.085, [.open: nil])
    }

    /// The eyes go there, their weight tilts the basket, the rope gives a little.
    private static func glance(_ s: inout MascotScript, _ t: Double, _ x: Double, _ y: Double, _ rope: Double) {
        s.at(t, [.open: 0.25], r: 0.06)
        s.at(t + 0.05, [.lookX: x, .lookY: y])
        s.at(t + 0.09, [.open: 1.04])
        s.at(t + 0.08, [.side: x * 1.1, .rot: x * 4, .reach: rope + (y > 0.3 ? y * 2.2 : y < -0.2 ? y : 0)])
        s.push(t + 0.08, .swing, x * 12)
    }

    /// The basket's mouth is its rim.
    private static func yawn(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0.6, .rise: -0.6, .squash: -0.04], r: 0.2)
        s.at(t + 0.20, [.mouth: 1.15, .open: 0, .joy: 0.62, .rise: -1.5, .squash: 0.12], r: 0.42, d: 0.9)
        s.at(t + 0.95, [.mouth: nil, .squash: nil, .joy: nil, .rise: -0.6], r: 0.26, d: 0.7)
        s.push(t + 0.95, .swing, 14)
        s.at(t + 1.12, [.open: 0.8, .rise: nil])
        s.at(t + 1.30, [.open: nil])
    }

    private static func breathe(_ s: inout MascotScript) {
        s.rate = 12
        s.at(0, [.rise: 0.75, .squash: 0.05], r: 0.95, d: 1)
        s.at(1.0, [.rise: nil, .squash: nil], r: 1.2, d: 1)
    }

    /// Waves the note.
    private static func wave(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.flap: 15], r: 0.22, d: 0.6); s.at(t + 0.11, [.flap: -13], r: 0.22, d: 0.6)
        s.at(t + 0.24, [.flap: 11], r: 0.22, d: 0.6); s.at(t + 0.36, [.flap: nil], r: 0.24, d: 0.32)
    }

    private static func trick(_ s: inout MascotScript, _ i: Int, _ rope: Double) {
        switch i % MascotMoves.trickCount {
        case 0:
            // Pulls itself up, handle and all, until only the eyes look out under the edge. Is anybody there?
            s.at(0, [.reach: rope + 1.2], r: 0.16)
            s.at(0.12, [.reach: -10.5, .rise: -2.6, .open: 1.1, .wide: 1], r: 0.28, d: 0.75)
            s.at(0.65, [.lookX: -1, .lookY: 0.3])
            s.at(1.15, [.lookX: 1, .lookY: 0.3])
            s.at(1.60, [.reach: nil, .rise: nil, .lookX: nil, .lookY: nil, .wide: nil], r: 0.40, d: 0.46)
            s.push(1.60, .swing, 22)
            s.at(1.95, [.open: 0], r: 0.06); s.at(2.03, [.open: nil])
        case 1:
            // Lets itself down to see what is going on, and hauls itself up again in two pulls.
            s.at(0, [.reach: rope + 9.5, .lookY: 0.95, .lookX: 0, .open: 1.1], r: 0.58, d: 0.66)
            s.at(0.55, [.lookX: -0.9, .lookY: 0.75, .rot: -4])
            s.at(1.05, [.lookX: 0.9, .rot: 4])
            s.push(1.05, .swing, 12)
            s.at(1.50, [.reach: rope + 4.5, .rot: nil, .lookX: nil, .lookY: -0.5], r: 0.22, d: 0.75)
            s.at(1.74, [.reach: nil, .open: nil], r: 0.24, d: 0.6)
            s.at(1.95, [.lookY: nil])
        case 2:
            // Once around on its rope.
            s.effect(0.05, .turn, seconds: 1.5)
            s.at(0, [.reach: rope + 1.6, .lookY: 0.1, .open: 1.05, .wide: 0.6], r: 0.4)
            s.push(0.5, .swing, 16)
            s.at(1.35, [.reach: nil, .lookY: nil])
            s.at(1.9, [.open: 0, .wide: nil], r: 0.06); s.at(1.98, [.open: nil])
        default:
            // Leans over the rim on one side to look what is under it.
            s.at(0, [.rise: -1.2, .side: 0.6], r: 0.16)
            s.at(0.14, [.side: -3.2, .rise: 1.9, .rot: -11, .lookX: -0.75, .lookY: 0.85, .open: 1.1, .wide: 0.8], r: 0.30, d: 0.58)
            s.push(0.14, .swing, -24)
            s.at(1.15, [.rise: -1.8, .side: 0, .rot: nil, .lookX: nil, .lookY: nil, .wide: nil], r: 0.20, d: 0.7)
            s.at(1.34, [.rise: nil, .side: nil, .open: nil])
        }
    }
}
