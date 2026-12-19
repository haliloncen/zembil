import CoreGraphics
import Foundation
import QuartzCore

/// Zembil out for a stroll: the rope slides along the top of the screen and the basket swings under it like a pendulum, pushed
/// in time with its own swing so that it really swings along; it twirls on the way, throws a little ball up and catches it,
/// and once in a while it lets itself down below the bar like a basket from a balcony and comes up with bread and a leek.
/// Hurried, it pulls itself up out of sight and comes down again at home. Units: from home, y down, the bar's lower edge at 0.
struct BasketSwinger: StrollBody, StrollPoser {
    /// Toy gravity: a swing of a bit more than a second on this rope.
    static let gravity: CGFloat = 760
    /// The rope at home, as the art has it.
    private static let rest: CGFloat = 8
    private static let above: CGFloat = 18

    private let track: StrollTrack
    private var run = StrollRun()
    private var face: StrollFace
    private var dice: MascotDice
    private var blink = StrollBlink()
    /// Where the rope runs along the top, and how fast.
    private var x: CGFloat = 0, vx: CGFloat = 0
    /// The pendulum: radians, positive swings the basket to the left.
    private var angle: CGFloat = 0, spin: CGFloat = 0
    private var rope: Soft, heave: Soft, tip = Soft(0), squash = Soft(0)
    private var twirl: CGFloat = 0
    /// The ball above the rim, while it flies.
    private var ball: CGFloat?
    private var thrown = 0.0
    /// Pulled up out of sight on the way home.
    private var duck: Double?

    init(pose: MascotPose, track: StrollTrack, seed: UInt64) {
        self.track = track
        face = StrollFace(pose)
        dice = MascotDice(seed: seed)
        rope = Soft(CGFloat(pose[.reach]))
        heave = Soft(CGFloat(pose[.reach]))
    }

    var isHome: Bool { run.isHome }
    var hurrying: Bool { run.hurry }
    var doing: String { duck != nil ? "duck" : run.doing }
    private var lowering: Bool { if case .act(.lower, _) = run.now { return true }; return false }
    private var length: CGFloat { Self.rest + rope.x + Self.above }
    var position: CGPoint { pt(x - sin(angle) * length, cos(angle) * length - Self.above - 32 + 9) }

    var rate: Int {
        if run.isHome { return 30 }
        let basket = x - sin(angle) * length
        if duck == nil, ball == nil, track.hidden(x, margin: 16), track.hidden(basket, margin: 16) { return 0 }
        return duck != nil || ball != nil ? 60 : 30
    }

    var pose: MascotPose {
        guard !run.isHome else { return face.base }
        var p = face.pose
        p[.open] = p[.open] * blink.open
        p[.swing] = Double(angle * 180 / .pi)
        p[.tip] = Double(tip.x)
        p[.reach] = Double(rope.x)
        p[.heave] = Double(heave.x)
        p[.turn] = Double(twirl)
        p[.squash] = p[.squash] + Double(squash.x)
        return p
    }

    mutating func begin(_ outing: StrollOuting) {
        run.begin(outing)
        face.want = [.open: 0.95, .rise: 1.1]
    }

    mutating func comeHome(hurry: Bool) {
        guard !run.isHome, !run.hurry, duck == nil else { return }
        guard hurry else { return run.instead([.go(0, .swing)], hurry: false) }
        if abs(x) < 4, ball == nil { run.instead([.go(0, .swing)], hurry: true) } else { duck = 0; run.instead([], hurry: true) }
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
        let before = vx
        var ropeGoal = CGFloat(face.base[.reach]), damping: CGFloat = 0.8
        if let d = duck {
            ropeGoal = ducking(d + h)
        } else {
            switch run.now {
            case .home: return
            case .go(let to, let gait):
                if go(to, gait, h) { vx = 0; run.next() }
            case .act(let a, let s):
                vx = 0
                if let r = act(a, s, h) { ropeGoal = r }
                if run.clock >= s, ball == nil { face.want = [.open: 0.95, .rise: 1.1]; thrown = 0; run.next() }
            case .settle:
                if abs(x) > 0.4 || twirl > 0 { _ = go(0, .swing, h) } else { x = 0; vx = 0; damping = 7; settle() }
            }
        }
        // The pendulum, pushed by the rope's own acceleration.
        let a = (vx - before) / CGFloat(h), l = max(10, length)
        spin += (-Self.gravity / l * sin(angle) + a / l * cos(angle) - damping * spin) * CGFloat(h)
        angle = clamp(angle + spin * CGFloat(h), -0.9, 0.9)
        rope.pull(ropeGoal, r: duck != nil ? 0.2 : lowering ? 0.25 : 0.45, d: 0.9, h)
        heave.pull(rope.x, r: 0.3, d: 0.55, h)
        tip.pull(angle * 180 / .pi * 0.85, r: 0.38, d: 0.55, h)
        squash.pull(0, r: 0.22, d: 0.45, h)
        face.step(h)
    }

    // MARK: along the top

    private mutating func go(_ to: CGFloat, _ gait: StrollGait, _ h: Double) -> Bool {
        let d = to - x, s: CGFloat = d < 0 ? -1 : 1
        let basket = x - sin(angle) * length
        let unseen = track.hidden(x, margin: 16) && track.hidden(basket, margin: 16)
        let turning = CGFloat(h / (run.hurry ? 0.4 : 1.25))
        if gait == .twirl, abs(d) > 0.4 {
            twirl += turning
            if twirl >= 1 { twirl -= 1 }
        } else if twirl > 0 {
            // Finishes the turn it is in.
            twirl = min(1, twirl + turning)
            if twirl >= 1 { twirl = 0 }
        }
        guard abs(d) > 0.4 || twirl > 0 else { x = to; return true }
        let w = sqrt(Self.gravity / max(10, length))
        var v = StrollBook.speed(.zembil, gait == .twirl ? .twirl : .swing)
        // Pushed in time with its swing, so that it swings along; gently at both ends.
        if gait == .swing { v *= 1 + 0.8 * CGFloat(sin(w * CGFloat(run.clock))) }
        v *= clamp(abs(d) / 16, 0.1, 1) * clamp(CGFloat(run.clock) / 0.6 + 0.15)
        if unseen { v = max(v, 160) }
        if run.hurry { v = max(v, 120) }
        vx = s * v
        x += vx * CGFloat(h)
        if (to - x) * s <= 0 { x = to }
        face.want[.lookX] = Double(s) * 0.5
        return false
    }

    // MARK: acts

    /// The rope length it wants now, if not its own.
    private mutating func act(_ a: StrollAct, _ seconds: Double, _ h: Double) -> CGFloat? {
        let t = run.clock
        switch a {
        case .look:
            face.want = [.open: 1.05, .rise: 1.4, .lookX: t < seconds / 2 ? -0.8 : 0.8, .lookY: 0.15]
        case .ball:
            // Up and caught, one throw a second, as many as fit.
            let up = 0.12, air = 0.72
            var k = t - thrown
            if k >= 1, t + 1 <= seconds { thrown = t; k = 0 }
            let top = min(13, Self.above + Self.rest - 4)
            if k < up {
                face.want = [.open: 1.05, .rise: 1.6, .lookY: -0.2, .wide: 0.4]
                return CGFloat(face.base[.reach]) + 1.6
            } else if k < up + air {
                if ball == nil { squash.v += 2.4; rope.v -= 22 }
                let u = CGFloat((k - up) / air)
                ball = top * 4 * u * (1 - u)
                face.want = [.open: 1.1, .rise: 1.8, .lookY: Double(-0.9 * 4 * u * (1 - u)), .wide: 0.8]
            } else if ball != nil {
                ball = nil
                squash.v -= 2.8
                rope.v += 18
                face.want = [.open: 0, .joy: 1, .rise: 1.2]
            }
        case .lower:
            // Down below the bar like a basket from a balcony, and back up with the shopping.
            face.want = [.ledge: 1, .open: 1.05, .lookY: 0.8, .rise: 1.2]
            if t > 2.4 { face.want[.goods] = 1; face.want[.lookY] = -0.3 }
            if t > 2.9 { face.want[.joy] = 1; face.want[.open] = 0 }
            if t > seconds - 0.8 { face.want[.ledge] = 0 }
            // Hand over hand: about a second down, a tug when the bread is in, a little more than a second up.
            let home = CGFloat(face.base[.reach]), deep: CGFloat = 44
            if t >= 3.0, t - h < 3.0 { squash.v -= 2 }
            if t < 3.0 { return lerp(home, deep, smooth(CGFloat((t - 0.4) / 1.2))) }
            return lerp(deep, home, smooth(CGFloat((t - 3.1) / 1.4)))
        default: break
        }
        return nil
    }

    // MARK: home

    /// Up out of sight, over to home behind the top edge, and down again. Returns the rope it wants.
    private mutating func ducking(_ t: Double) -> CGFloat {
        duck = t
        ball = nil
        vx = 0
        face.want = [.open: 1.1, .wide: 1]
        if t < 0.3 { return -36 }
        if x != 0 { x = 0; angle = 0; spin = 0; twirl = 0; face.want = [:] }
        if t > 0.75 { duck = nil; run.instead([], hurry: true) }
        return CGFloat(face.base[.reach])
    }

    private mutating func settle() {
        face.want = [:]
        if face.rested, abs(angle) < 0.012, abs(spin) < 0.12, abs(rope.x - CGFloat(face.base[.reach])) < 0.03, abs(tip.x) < 0.1, abs(squash.x) < 0.01, twirl == 0 {
            run.arrive()
        }
    }

    // MARK: drawing

    @MainActor
    func paint(_ art: MascotArt, _ look: MascotLook) {
        var l = look
        // Room to let itself down below the bar.
        l.overhang = 70
        let p = pose
        art.draw(p, l)
        art.root.setAffineTransform(CGAffineTransform(translationX: art.length(x), y: 0))
        let layer = ballLayer(art)
        guard let b = ball else { layer.path = nil; return }
        let g = ZembilArt.hang(p, l)
        let c = pt(g.rim.x, g.rim.y - 2 - b)
        let q = CGMutablePath()
        q.addEllipse(in: CGRect(x: c.x - 2.1, y: c.y - 2.1, width: 4.2, height: 4.2))
        art.set(layer, q)
        let shine = ballShine(art)
        let s = CGMutablePath()
        s.addEllipse(in: CGRect(x: c.x - 1.3, y: c.y - 1.5, width: 1.3, height: 1.0))
        art.set(shine, s)
    }

    @MainActor
    private func ballLayer(_ art: MascotArt) -> CAShapeLayer {
        if let l = art.root.sublayers?.first(where: { $0.name == "stroll.ball" }) as? CAShapeLayer {
            if ball == nil { (art.root.sublayers?.first { $0.name == "stroll.shine" } as? CAShapeLayer)?.path = nil }
            return l
        }
        let l = art.shape(RGB(hex: 0xE85A4F), stroke: RGB(hex: 0x8E2A2A), width: 0.5)
        l.name = "stroll.ball"
        return l
    }

    @MainActor
    private func ballShine(_ art: MascotArt) -> CAShapeLayer {
        if let l = art.root.sublayers?.first(where: { $0.name == "stroll.shine" }) as? CAShapeLayer { return l }
        let l = art.shape(RGB(1, 1, 1), 0.85)
        l.name = "stroll.shine"
        return l
    }
}
