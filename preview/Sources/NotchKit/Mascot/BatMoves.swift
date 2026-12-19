import Foundation

/// Poses and movements of the bat. The springs and the five moods are the reference's
/// (research/ad-ve-maskot-2026-12-17/yarasa.html); yawning, stretching, petting and sleep are added in the same hand.
/// `rot` 0 is hanging: this bat is drawn upside down.
enum BatMoves {
    // MARK: moods

    static func pose(_ mood: MascotMood) -> MascotPose {
        // Wrapped in its wings, eyes closed, ears a little back.
        let idle = MascotPose([.open: 0, .reach: -0.5, .earL: -7, .earR: -7])
        switch mood {
        case .idle: return idle
        case .drowsy: return idle.with([.sleep: 0.22, .earL: -10, .earR: -10])
        case .asleep: return idle.with([.sleep: 1, .earL: -11, .earR: -11])
        // Wide awake, the echo stands beside the head.
        case .busy: return MascotPose([.open: 0.94, .earL: 6, .earR: 6, .echo: 1])
        // One wing held out, looking straight at you.
        case .waiting: return MascotPose([.open: 1, .wide: 1, .armR: 1, .nod: -7, .rot: 3.5, .earL: 6, .earR: 6])
        // Back on the edge, both wings still out.
        case .done: return MascotPose([.open: 1, .joy: 1, .wing: 0.86, .flap: -8, .curl: -8, .earL: 4, .earR: 4])
        // One foot has slipped.
        case .failed: return MascotPose([.open: 1, .sad: 1, .rot: -17, .armL: 0.7, .flap: -44, .curl: -44, .dizzy: 1, .earL: -16, .earR: 12, .nod: 5])
        }
    }

    /// Where it comes from when it appears: down out of the notch, or out from behind the camera into its ear.
    static func entrance(below: Bool) -> [MascotChannel: Double] {
        below ? [.y: -26, .open: 1, .wide: 1, .reach: 0] : [.x: 32, .open: 1, .reach: 0]
    }

    // MARK: springs

    private static let springs: [MascotChannel: (r: Double, d: Double)] = [
        .rot: (0.645, 0.267), .squash: (0.303, 0.362), .nod: (0.574, 0.411), .reach: (0.406, 0.549),
        .wing: (0.482, 0.537), .armL: (0.482, 0.537), .armR: (0.482, 0.537), .flap: (0.406, 0.452), .curl: (0.551, 0.395),
        .earL: (0.24, 0.40), .earR: (0.24, 0.40), .open: (0.252, 0.803), .openL: (0.252, 0.803), .openR: (0.252, 0.803),
        .wide: (0.363, 0.462), .lookX: (0.363, 0.779), .lookY: (0.363, 0.779), .sad: (0.456, 0.617), .kick: (0.482, 0.46),
        .joy: (0.307, 0.83), .dizzy: (0.331, 0.58), .echo: (0.30, 1), .sleep: (0.55, 0.86), .mouth: (0.30, 0.8),
    ]

    private static func go(_ s: inout MascotScript, _ t: Double, _ to: [MascotChannel: Double?]) {
        for c in MascotChannel.allCases {
            guard let v = to[c] else { continue }
            let k = springs[c]
            s.at(t, [c: v], r: k?.r, d: k?.d)
        }
    }

    /// A push: the springs bring it back. Degrees (or units) per second.
    private static func push(_ s: inout MascotScript, _ t: Double, _ by: [MascotChannel: Double]) {
        for c in MascotChannel.allCases { if let v = by[c] { s.push(t, c, v, r: springs[c]?.r, d: springs[c]?.d) } }
    }

    /// Wings turn at the shoulder, the tips follow.
    private static func flap(_ s: inout MascotScript, _ t: Double, _ v: Double?) { go(&s, t, [.flap: v, .curl: v]) }

    private static func blink(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0], r: 0.055)
        s.at(t + 0.075, [.open: nil])
    }

    /// An ear, once: the most frequent sign of life, so it is short.
    private static func twitch(_ s: inout MascotScript, _ t: Double, _ ear: MascotChannel) {
        s.push(t, ear, 900, r: 0.17, d: 0.5)
    }

    private static func flick(_ s: inout MascotScript, _ t: Double, _ ear: MascotChannel) {
        push(&s, t, [ear: 700])
        push(&s, t + 0.16, [ear: 480])
    }

    private static func sleepy(_ mood: MascotMood) -> Bool { mood == .idle || mood == .drowsy || mood == .asleep }

    // MARK: movements

    static func script(_ g: MascotGesture, mood: MascotMood) -> MascotScript {
        var s = MascotScript()
        let dozing = sleepy(mood)
        switch g {
        case .blink:
            if dozing {
                // Its eyes are closed: what moves is an ear. Eyes that were open for something sink shut again.
                s.at(0, [.open: nil], r: 0.42, d: 1)
                twitch(&s, 0, .earR)
            } else if mood == .done || mood == .failed { twitch(&s, 0, .earL) } else { blink(&s, 0) }
        case .doubleBlink:
            if dozing {
                // Comes up for a moment and is gone again.
                s.at(0, [.open: 0.5], r: 0.26, d: 1)
                twitch(&s, 0.05, .earL)
                s.at(0.8, [.open: nil], r: 0.45, d: 1)
            } else if mood == .done || mood == .failed { flick(&s, 0, .earR) } else { blink(&s, 0); blink(&s, 0.22) }
        case .glance(let x, let y):
            s.at(0, [.open: 0.92], r: 0.16, d: 0.9)
            s.at(0.05, [.lookX: x, .lookY: y], r: 0.16, d: 0.9)
            s.at(0.05, [.nod: -x * 7, .reach: 0], r: 0.34, d: 0.75)
            s.at(0.05, [(x < 0 ? MascotChannel.earL : .earR): 8], r: 0.2, d: 0.6)
        case .lookAround:
            s.at(0, [.open: 0.92, .reach: 0], r: 0.16, d: 0.9)
            s.at(0.05, [.earL: 6, .earR: 6], r: 0.2, d: 0.6)
            s.at(0.08, [.lookX: -1, .nod: 7], r: 0.24, d: 0.8)
            s.at(1.05, [.lookX: 1, .nod: -7], r: 0.24, d: 0.8)
            s.at(2.0, [.open: nil, .lookX: nil, .nod: nil, .reach: nil, .earL: nil, .earR: nil], r: 0.36, d: 1)
        case .fidget:
            if mood == .busy {
                // A short call to one side.
                s.at(0, [.echo: 0], r: 0.16)
                s.effect(0.05, .echoR, seconds: 1.21)
                go(&s, 0.05, [.lookX: 0.8, .nod: -5]); push(&s, 0.05, [.earR: 700, .squash: 0.6])
                go(&s, 1.0, [.lookX: nil, .nod: nil])
                s.at(1.2, [.echo: nil], r: 0.4)
            } else {
                // One deep breath under the blanket, and an ear.
                s.rate = 20
                s.at(0, [.squash: 0.055, .reach: 0.1], r: 0.8, d: 1)
                flick(&s, 0.45, .earL)
                s.at(0.95, [.squash: nil, .reach: nil], r: 0.9, d: 1)
            }
        case .stretch:
            go(&s, 0, [.squash: -0.09, .wing: -0.08, .open: 0, .reach: -0.8])
            go(&s, 0.18, [.wing: 1.02, .squash: 0.09, .reach: 0.9, .joy: 1, .earL: -14, .earR: -14, .armR: 0])
            flap(&s, 0.18, -7)
            // The trembling at the end of every good stretch.
            for k in 0..<4 { flap(&s, 0.66 + Double(k) * 0.1, k % 2 == 0 ? 5 : -7) }
            flap(&s, 1.1, 0)
            go(&s, 1.1, [.wing: nil, .armR: nil, .squash: nil, .reach: nil, .earL: nil, .earR: nil])
            go(&s, 1.4, [.joy: nil, .open: nil])
            flap(&s, 1.5, nil)
        case .yawn:
            yawn(&s, 0)
        case .trick(let i):
            trick(&s, i % MascotMoves.trickCount)
        case .dozeOff:
            yawn(&s, 0)
            // The wings creep up over the face, slip once, and close.
            s.at(1.35, [.sleep: 0.55], r: 0.9, d: 1)
            s.at(2.0, [.sleep: 0.12], r: 0.26, d: 0.9)
            s.at(2.08, [.openR: 0.5], r: 0.2, d: 1)
            s.at(2.5, [.openR: nil], r: 0.4, d: 1)
            s.at(2.75, [.sleep: 1], r: 1.0, d: 1) // held: the mood that follows is sleep
        case .breathe:
            s.rate = 12
            s.at(0, [.squash: 0.055], r: 0.95, d: 1)
            s.at(1.0, [.squash: nil], r: 1.2, d: 1)
        case .dream:
            s.rate = 15
            s.effect(0.1, .zz, seconds: 2.4)
            s.at(0, [.squash: 0.055], r: 0.95, d: 1)
            s.at(1.0, [.squash: nil], r: 1.2, d: 1)
            flick(&s, 1.5, .earL)
        case .wake:
            s.rate = 60
            s.at(0, [.sleep: 0], r: 0.22, d: 0.8)
            go(&s, 0, [.squash: 0.1, .reach: 1])
            go(&s, 0.06, [.open: 1.1, .wide: 1, .earL: 12, .earR: 12])
            // Shakes the sleep out of its wings.
            go(&s, 0.35, [.wing: 0.42, .squash: 0])
            for (k, a) in [130.0, -150, 120, -90].enumerated() { push(&s, 0.36 + Double(k) * 0.1, [.rot: a, .nod: -a]) }
            go(&s, 0.8, [.wing: nil, .wide: nil, .earL: nil, .earR: nil, .reach: nil, .squash: nil])
            blink(&s, 1.1)
            s.at(1.5, [.open: nil, .sleep: nil], r: 0.4, d: 1)
        case .pet, .petMore:
            s.rate = g == .pet ? 60 : 30
            go(&s, 0, [.open: 0, .joy: 1, .earL: -12, .earR: -12, .reach: 0.6, .sleep: 0, .dizzy: 0])
            s.effect(0.1, .bubble, seconds: 1.3)
            let r = MascotMoves.pose(mood, .bat)[.rot]
            s.at(0, [.rot: r + 7, .nod: 6], r: 0.34, d: 0.7)
            s.at(0.36, [.rot: r - 7, .nod: -6], r: 0.34, d: 0.7)
            s.at(0.74, [.rot: r + 4, .nod: 4], r: 0.34, d: 0.7)
            s.at(1.1, [.rot: nil, .nod: nil], r: 0.4, d: 0.7)
            go(&s, 1.2, [.joy: nil, .earL: nil, .earR: nil, .reach: nil, .sleep: nil, .dizzy: nil])
            s.at(1.3, [.open: nil], r: 0.4, d: 1)
        case .work:
            work(&s)
        case .alert:
            s.rate = 60
            // Draws itself together, then the wing goes out and waves.
            go(&s, 0, [.squash: -0.07, .armR: -0.1, .nod: 3, .earL: -8, .earR: -8, .open: 0.7, .wing: 0, .flap: 0, .curl: 0])
            go(&s, 0.18, [.squash: 0, .armR: 1, .nod: -7, .rot: 3.5, .earL: 6, .earR: 6, .open: 1, .wide: 1])
            push(&s, 0.18, [.armR: 5, .squash: 1.2, .earL: 240, .earR: 240])
            wave(&s, 0.8)
            blink(&s, 1.75)
            go(&s, 1.9, all)
        case .nudge:
            push(&s, 0, [.earL: 420, .earR: 420, .squash: 0.8])
            wave(&s, 0.05)
            wave(&s, 0.75)
            blink(&s, 1.5)
            go(&s, 1.6, [.flap: nil, .curl: nil])
        case .joy:
            s.rate = 60
            fly(&s)
        case .dismay:
            s.rate = 60
            go(&s, 0, [.wide: 1.15, .squash: 0.05, .earL: 10, .earR: 10, .open: 1, .joy: 0, .dizzy: 0, .sad: 0, .rot: 0, .armL: 0, .flap: 0, .curl: 0, .nod: 0])
            go(&s, 0.14, [.sad: 1, .rot: -17, .armL: 0.7, .squash: 0]); flap(&s, 0.14, -44)
            push(&s, 0.14, [.rot: -60, .squash: 1.1, .earL: 260, .earR: 260])
            go(&s, 0.40, [.dizzy: 1, .wide: 0, .earL: -16, .earR: 12, .nod: 5])
            // Reaches for the edge with the loose foot, misses, swings.
            go(&s, 1.6, [.kick: 1]); push(&s, 1.6, [.squash: -0.6])
            go(&s, 1.84, [.kick: 0]); push(&s, 1.84, [.rot: -95, .nod: 50, .earL: 160, .earR: 160])
            go(&s, 2.4, all)
        case .hello:
            s.rate = 60
            go(&s, 0, [.open: 1, .wide: 0.6, .reach: 0.8, .lookY: 0.9, .earL: 9, .earR: 9, .sleep: 0])
            push(&s, 0, [.squash: 1.2])
            go(&s, 0.7, [.lookY: nil, .reach: nil, .wide: nil])
            blink(&s, 1.0)
            go(&s, 1.1, [.earL: nil, .earR: nil, .sleep: nil])
            s.at(1.5, [.open: nil], r: 0.4, d: 1)
        case .arrive:
            s.rate = 60
            s.at(0, [.x: nil], r: 0.45, d: 0.62)
            s.at(0, [.y: nil], r: 0.42, d: 0.68)
            go(&s, 0, [.open: 1, .reach: 0])
            push(&s, 0.02, [.rot: 60])
            push(&s, 0.22, [.squash: 1.1, .earL: 300, .earR: 300, .rot: -70])
            go(&s, 0.5, [.lookX: -0.9, .nod: 6]); go(&s, 0.95, [.lookX: 0.9, .nod: -6])
            go(&s, 1.35, [.lookX: nil, .nod: nil])
            blink(&s, 1.5)
            go(&s, 1.6, [.reach: nil, .wide: nil])
            s.at(1.9, [.open: nil], r: 0.45, d: 1)
        }
        return s
    }

    /// Every channel a status reaction may have touched goes back to the mood.
    private static let all: [MascotChannel: Double?] = {
        var d: [MascotChannel: Double?] = [:]
        for c in [MascotChannel.squash, .sleep, .armL, .armR, .wing, .flap, .curl, .nod, .rot, .reach, .earL, .earR, .open, .wide, .joy, .dizzy, .sad, .kick, .lookX, .lookY] { d.updateValue(nil, forKey: c) }
        return d
    }()

    private static func wave(_ s: inout MascotScript, _ t: Double) {
        for (k, a) in [15.0, -9, 14, 0].enumerated() { flap(&s, t + Double(k) * 0.17, a) }
    }

    private static func yawn(_ s: inout MascotScript, _ t: Double) {
        go(&s, t, [.open: 0.3, .squash: -0.04])
        s.at(t + 0.18, [.mouth: 1], r: 0.4, d: 0.8)
        go(&s, t + 0.18, [.open: 0, .reach: 2.2, .wing: 0.14, .squash: 0.07, .earL: -17, .earR: -17, .nod: 4])
        go(&s, t + 0.95, [.mouth: 0, .reach: nil, .wing: nil, .squash: nil, .earL: nil, .earR: nil, .nod: nil])
        flick(&s, t + 1.2, .earR)
        go(&s, t + 1.3, [.open: nil])
    }

    private static func trick(_ s: inout MascotScript, _ i: Int) {
        switch i {
        // Swings on the edge for fun.
        case 0:
            go(&s, 0, [.joy: 1, .open: 0, .earL: -10, .earR: -10])
            push(&s, 0, [.rot: 150]); push(&s, 0.34, [.rot: -190, .nod: 40]); push(&s, 0.68, [.rot: 170, .nod: -40])
            go(&s, 1.3, [.joy: nil, .earL: nil, .earR: nil])
            go(&s, 1.4, [.open: nil])
        // One eye opens and has a look around.
        case 1:
            go(&s, 0, [.openR: 0.78, .earR: 3])
            go(&s, 0.45, [.lookX: 0.95, .nod: -3]); go(&s, 1.0, [.lookX: -0.95, .nod: 3])
            go(&s, 1.6, [.openR: nil, .lookX: nil, .earR: nil, .nod: nil])
            flick(&s, 1.9, .earL)
        // Airs the blanket: the wings loosen, shiver, and close tighter.
        case 2:
            go(&s, 0, [.wing: 0.26, .reach: 0.4])
            for (k, a) in [90.0, -110, 100, -80].enumerated() { push(&s, 0.14 + Double(k) * 0.09, [.rot: a]) }
            go(&s, 0.55, [.wing: -0.1, .squash: -0.06, .reach: -0.9])
            go(&s, 0.9, [.wing: nil, .squash: nil, .reach: nil])
        // What was that? Tilts its head one way, then the other.
        default:
            s.at(0, [.open: 1, .wide: 0.7, .reach: 0.2, .earL: 12, .earR: 12], r: 0.2, d: 0.8)
            s.at(0.1, [.nod: 17], r: 0.34, d: 0.62)
            s.at(1.0, [.nod: -17], r: 0.36, d: 0.62)
            s.at(1.9, [.open: nil, .nod: nil, .wide: nil, .reach: nil, .earL: nil, .earR: nil], r: 0.36, d: 1)
        }
    }

    /// Calls to the left, listens, calls to the right.
    private static func work(_ s: inout MascotScript) {
        s.at(0, [.echo: 0], r: 0.16)
        for (t, side) in [(0.05, -1.0), (1.05, 1.0)] {
            let ear: MascotChannel = side < 0 ? .earL : .earR
            s.effect(t, side < 0 ? .echoL : .echoR, seconds: 1.21)
            go(&s, t, [.lookX: 0.85 * side, .nod: -5 * side])
            push(&s, t, [ear: 700, .squash: 0.6, .rot: -14 * side])
            push(&s, t + 0.16, [ear: 380])
        }
        go(&s, 1.95, [.lookX: nil, .nod: nil])
        s.at(2.2, [.echo: nil], r: 0.4)
        blink(&s, 2.2)
    }

    /// Lets go, flies one quick loop, hooks back on and shows off.
    private static func fly(_ s: inout MascotScript) {
        let start = 0.22, length = 0.98
        go(&s, 0, [.squash: -0.13, .open: 0, .joy: 0, .earL: -12, .earR: -12, .reach: -0.5, .wing: 0, .flap: 0, .curl: 0,
                   .rot: 0, .nod: 0, .sad: 0, .dizzy: 0, .armL: 0, .armR: 0, .sleep: 0])
        go(&s, start, [.squash: 0, .reach: 0, .open: 1, .earL: 0, .earR: 0])
        s.effect(start, .flight, seconds: length)
        for i in 0..<16 {
            let u = Double(i) / 16, low = pow(sin(.pi * min(1, u + 0.1)), 2)
            go(&s, start + u * length, [.wing: 0.34 + 0.66 * pow(low, 1.6)])
            flap(&s, start + u * length, 18 * sin(u * .pi * 7) * low)
        }
        push(&s, start, [.wing: 8])
        let land = start + length
        go(&s, land - 0.16, [.joy: 1])
        go(&s, land, [.wing: 0.1]); flap(&s, land, 0)
        push(&s, land, [.rot: 70, .squash: 1.5, .earL: 200, .earR: 200, .nod: -50])
        go(&s, land + 0.3, all)
    }
}
