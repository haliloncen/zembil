import CoreGraphics
import Foundation

/// Alev out for a stroll: it hops along the bar's lower edge, crouching before each hop and squashed by each landing, and now
/// and then a landing leaves a spark that glows on the ground and goes out. Hurried, it blows itself out where it is and
/// lights up again at home. Units: from home, y down, the ground (the bar's lower edge) at 0.
struct FlameHopper: StrollBody, StrollPoser {
    private struct Hop: Equatable, Sendable {
        var from: CGFloat, to: CGFloat
        var t = 0.0
        var crouch: Double, air: Double
        var high: CGFloat
        var landed = false
    }

    private let track: StrollTrack
    private var run = StrollRun()
    private var face: StrollFace
    private var dice: MascotDice
    private var blink = StrollBlink()
    private var x: CGFloat = 0, y: CGFloat = 0, vx: CGFloat = 0, vy: CGFloat = 0
    private var squash = Soft(0), squashGoal: CGFloat = 0
    private var hop: Hop?
    private var sparks = StrollSparks()
    /// Sparks it may still leave behind, and landings so far.
    private var trail = 3, landings = 0
    /// The joy sparks of its own art and the one it tosses.
    private var effect: CGFloat = 0, toss: CGFloat = 0
    /// Blown out (1) on the way home.
    private var gone: CGFloat = 0
    private var vanish: Double?
    private var launched = 0

    init(pose: MascotPose, track: StrollTrack, seed: UInt64) {
        self.track = track
        face = StrollFace(pose)
        dice = MascotDice(seed: seed)
    }

    var isHome: Bool { run.isHome }
    var hurrying: Bool { run.hurry || vanish != nil }
    var doing: String { vanish != nil ? "puff" : run.doing }
    var position: CGPoint { pt(x, y - 10) }

    var rate: Int {
        if run.isHome { return 30 }
        let unseen = track.hidden(x, margin: 14) && sparks.isEmpty && vanish == nil
        if unseen { return 0 }
        if vanish != nil || (hop.map { $0.t > $0.crouch && !$0.landed } ?? false) { return 60 }
        if case .act(.burst, _) = run.now { return 60 }
        return 30
    }

    var pose: MascotPose {
        var p = face.pose
        guard !run.isHome else { return face.base }
        p[.y] = Double(y)
        p[.squash] = Double(squash.x)
        p[.lean] = Double(clamp(vx * 0.05, -4, 4))
        // The tip trails behind what the body does.
        p[.lagX] = Double(clamp(-vx * 0.07, -6, 6))
        p[.lagY] = Double(y + clamp(-vy * 0.025, -4, 4))
        p[.open] = p[.open] * blink.open
        p[.spark] = Double(effect)
        p[.flap] = Double(toss)
        return p
    }

    mutating func begin(_ outing: StrollOuting) {
        run.begin(outing)
        trail = Int.random(in: 2...3, using: &dice)
        face.want = [.open: 1, .smile: 0.9]
    }

    mutating func comeHome(hurry: Bool) {
        guard !run.isHome, vanish == nil else { return }
        if !hurry { if !run.hurry { run.instead([.go(0, .hop)], hurry: false) }; return }
        // Close to home it simply hops in; elsewhere it puffs out and lights up again in its place.
        if abs(x) < 6, y > -2 { run.instead([.go(0, .hop)], hurry: true) } else { vanish = 0; run.instead([], hurry: true) }
    }

    mutating func step(_ dt: Double) {
        // Small steps whatever the frame rate: the springs stay stable at 30 frames a second.
        var left = min(dt, 0.05)
        while left > 1e-6, !run.isHome {
            let h = min(1.0 / 120, left)
            advance(h)
            left -= h
        }
    }

    private mutating func advance(_ h: Double) {
        run.clock += h
        blink.step(h, &dice)
        for b in sparks.step(h, top: track.top) { burst(b) }
        squashGoal = 0
        if let v = vanish {
            puff(v + h, h)
        } else {
            switch run.now {
            case .home: return
            case .go(let to, _): if go(to, h) { run.next() }
            case .act(let a, let s): act(a, s, h); if run.clock >= s { face.want = [.open: 1, .smile: 0.9]; effect = 0; toss = 0; y = 0; launched = 0; run.next() }
            case .settle: settle(h)
            }
        }
        face.step(h)
        squash.pull(squashGoal, r: 0.16, d: 0.42, h)
        squash.x = clamp(squash.x, -0.45, 0.3)
    }

    // MARK: hopping

    /// One hop after the other towards `to`. True when it is there.
    private mutating func go(_ to: CGFloat, _ h: Double) -> Bool {
        if hop == nil {
            let d = to - x
            guard abs(d) > 0.6 else { x = to; vx = 0; return true }
            let s: CGFloat = d < 0 ? -1 : 1
            // Where nobody sees it, it covers ground quickly.
            let hidden = track.hidden(x, margin: 8) && track.hidden(x + s * min(40, abs(d)), margin: 8)
            let length = hidden ? min(40, abs(d)) : min(CGFloat.random(in: 12...15, using: &dice), abs(d))
            hop = Hop(from: x, to: x + s * length, crouch: hidden ? 0 : 0.075, air: hidden ? 0.12 : 0.23 + 0.006 * Double(length), high: hidden ? 2 : 4 + 0.3 * length)
            face.want[.lookX] = Double(s) * 0.55
            face.want[.wing] = 0.35
        }
        guard var p = hop else { return true }
        p.t += h
        let u = (p.t - p.crouch) / p.air
        if u < 0 {
            squashGoal = -0.22
        } else if u < 1 {
            let k = CGFloat(u)
            x = lerp(p.from, p.to, k)
            y = -p.high * 4 * k * (1 - k)
            vx = (p.to - p.from) / CGFloat(p.air)
            vy = -p.high * 4 * (1 - 2 * k) / CGFloat(p.air)
            squashGoal = 0.12
        } else {
            if !p.landed {
                p.landed = true
                x = p.to; y = 0; vx = 0; vy = 0
                squash.v -= 4.2
                landings += 1
                leaveSpark()
            }
            if p.t >= p.crouch + p.air + 0.09 { hop = nil; return abs(to - x) < 0.6 }
        }
        hop = p
        return false
    }

    /// Every second or third landing, while it has some, a spark is left on the ground.
    private mutating func leaveSpark() {
        guard trail > 0, !track.hidden(x, margin: 4), landings % 2 == 0 || Double.random(in: 0...1, using: &dice) < 0.3 else { return }
        trail -= 1
        let s: CGFloat = Bool.random(using: &dice) ? 1 : -1
        sparks.add(.init(p: pt(x - s * 2, -1.5), v: pt(s * CGFloat.random(in: 4...9, using: &dice), -CGFloat.random(in: 16...24, using: &dice)),
                         life: Double.random(in: 1.0...1.5, using: &dice), size: 1.25, fall: 80))
    }

    // MARK: acts

    private mutating func act(_ a: StrollAct, _ seconds: Double, _ h: Double) {
        let t = run.clock
        switch a {
        case .look:
            face.want = [.lookX: t < seconds / 2 ? -0.85 : 0.8, .lookY: -0.1, .wing: 0.25, .open: 1.05, .smile: 0.7]
        case .dance:
            let w = 2 * .pi * 2.1, s = sin(w * t)
            face.want = [.tail: 13 * s, .armL: max(0, s) * 0.95, .armR: max(0, -s) * 0.95, .joy: 0.85, .smile: 1, .wing: 0.55, .open: 0]
            y = -2.6 * CGFloat(abs(sin(w * t)))
            vy = -2.6 * CGFloat(w * cos(w * t)) * (sin(w * t) < 0 ? -1 : 1)
            squashGoal = CGFloat(0.07 * cos(2 * w * t))
        case .spark:
            // Its own burst of joy, then a spark tossed up and caught; two fly off and land beside it.
            face.want = [.joy: 0.7, .smile: 1, .wing: 0.6, .armL: t < 0.5 ? 0.8 : 0, .open: 0.4, .lookY: -0.5]
            effect = clamp(CGFloat(t / 0.9))
            toss = t > 0.5 ? CGFloat(6 * sin(.pi * clamp((t - 0.5) / max(0.4, seconds - 0.6)))) : 0
            if launched == 0, t > 0.15 { launched = 1; fling(-1) }
            if launched == 1, t > 0.35 { launched = 2; fling(1) }
        case .burst:
            // Fireworks: two rockets from its head, each bursting into a ring of sparks.
            face.want = [.lookY: -0.85, .wide: 1, .open: 1.1, .wing: 0.9, .smile: 1, .tint: 0.8]
            for (i, at) in [0.35, 1.45].enumerated() where launched == i && t > at {
                launched = i + 1
                squash.v -= 5
                let side: CGFloat = i == 0 ? -1 : 1
                sparks.add(.init(p: pt(x + side * 4, -20), v: pt(side * 14, -58), life: 0.4, size: 1.4, fall: 200, rocket: true))
            }
            if t > 0.6 { face.want[.joy] = 1; face.want[.open] = 0 }
        default: break
        }
    }

    private mutating func fling(_ s: CGFloat) {
        sparks.add(.init(p: pt(x + s * 3, -16), v: pt(s * 28, -40), life: 1.3, size: 1.2, fall: 120))
    }

    private mutating func burst(_ c: CGPoint) {
        // The bar is low: the ring opens wide and rains down around it, like a willow.
        let n = 14
        for i in 0..<n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi + CGFloat.random(in: -0.12...0.12, using: &dice)
            let v = CGFloat.random(in: 34...46, using: &dice)
            sparks.add(.init(p: c, v: pt(cos(a) * v, sin(a) * v * 0.3), life: Double.random(in: 1.2...1.6, using: &dice), size: 1.0, fall: 34))
        }
    }

    // MARK: home

    /// Out like a candle where it is, and alight again at home.
    private mutating func puff(_ t: Double, _ h: Double) {
        vanish = t
        if t < 0.2 {
            gone = CGFloat(t / 0.2)
            squashGoal = -0.4
            face.want = [.open: 0, .sad: 0.3]
            hop = nil
        } else if t < 0.26 {
            gone = 1
            x = 0; y = 0; vx = 0; vy = 0
            face.want = [:]
        } else {
            gone = max(0, 1 - CGFloat((t - 0.26) / 0.3))
            squashGoal = 0
            if gone == 0 { vanish = nil; run.instead([], hurry: true) }
        }
    }

    private mutating func settle(_ h: Double) {
        if abs(x) > 0.6 || hop != nil { if go(0, h) { hop = nil }; return }
        x = 0; y = 0; vx = 0; vy = 0
        face.want = [:]
        effect = 0; toss = 0
        if face.rested, abs(squash.x) < 0.01, abs(squash.v) < 0.1, sparks.isEmpty || run.hurry || run.clock > 2.5 { gone = 0; run.arrive() }
    }

    // MARK: drawing

    @MainActor
    func paint(_ art: MascotArt, _ look: MascotLook) {
        art.draw(pose, look)
        art.root.setAffineTransform(CGAffineTransform(translationX: art.length(x), y: 0))
        art.root.opacity = Float(1 - gone)
        StrollSparks.draw(sparks.all, into: art, shift: pt(-x, PlayCast.edge(.flame)))
    }
}
