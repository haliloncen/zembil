import CoreGraphics
import Foundation

/// Yarasa out for a stroll along its branch, the housing's lower edge and a little beyond. It climbs upside down hand over
/// hand, the body swinging after every reach; it drops off and flies with beating wings, or glides with them spread, and
/// turns over to hook its feet in again; it loops; and once in a while it swings right round the branch. Hurried, it flies
/// straight home. Units: from home, y down, the branch at 0; hanging, its feet are on the branch.
struct BatStroller: StrollBody, StrollPoser {
    private struct Flight: Equatable, Sendable {
        var from: CGPoint, to: CGPoint, bend: CGPoint
        var t = 0.0, length: Double
        var round: CGFloat
        /// The turn it flies with, and the one it hooks in with.
        var upright: CGFloat
        var glide: Bool, fast: Bool
    }

    private struct Reach: Equatable, Sendable {
        var from: CGFloat, to: CGFloat
        var t = 0.0, length: Double
    }

    static let rest = BatPlayer.rest

    private let track: StrollTrack
    private var run = StrollRun()
    private var face: StrollFace
    private var dice: MascotDice
    private var blink = StrollBlink()
    /// Its feet on the branch while it hangs.
    private var x: CGFloat = 0
    private var loose = false
    /// The middle of the body while it is loose.
    private var core = Joint(pt(0, rest))
    /// Degrees, not wrapped: 0 hangs, ±180 is upright.
    private var turn = Soft(0)
    private var tuck = Soft(0), spread = Soft(0), effort = Soft(0), sway = Soft(0), squash = Soft(0)
    private var beat = 0.0
    private var flight: Flight?
    private var reach: Reach?
    private var left = true
    /// The loop of its own figure, 0 to 1, and how fast it runs.
    private var loop: CGFloat = 0, loopRate: CGFloat = 0
    /// Round the branch: angle (radians, 0 hanging) and its speed.
    private var swing: (a: CGFloat, w: CGFloat)?

    init(pose: MascotPose, track: StrollTrack, seed: UInt64) {
        self.track = track
        face = StrollFace(pose)
        dice = MascotDice(seed: seed)
    }

    var isHome: Bool { run.isHome }
    var hurrying: Bool { run.hurry }
    var doing: String { run.doing }
    var position: CGPoint { loose ? core.p : pt(x, Self.rest) }
    var rate: Int { run.isHome ? 30 : loose || (loop > 0 && loop < 1) ? 60 : 30 }

    var pose: MascotPose {
        guard !run.isHome else { return face.base }
        var p = face.pose
        p[.open] = p[.open] * blink.open
        if !loose { p[.rot] = p[.rot] + Double(sway.x) }
        p[.squash] = p[.squash] + Double(squash.x)
        if spread.x > 0.02 {
            p[.wing] = p[.wing] + Double(spread.x)
            p[.flap] = p[.flap] + Double(effort.x) * sin(beat)
            p[.curl] = p[.curl] + Double(effort.x) * 1.25 * sin(beat - 0.95)
        }
        if loop > 0, loop < 1 { p[.flight] = Double(loop) }
        return p
    }

    mutating func begin(_ outing: StrollOuting) {
        run.begin(outing)
        face.want = [.open: 1, .earL: 5, .earR: 5]
    }

    mutating func comeHome(hurry: Bool) {
        guard !run.isHome, !run.hurry else { return }
        guard hurry else { return run.instead([.go(0, loose ? .fly : .climb)], hurry: false) }
        if loop > 0, loop < 1 {
            // A loop is finished quickly, then home.
            loopRate *= 4
            run.instead([.act(.loop, 9), .go(0, .fly)], hurry: true)
        } else if !loose, abs(x) < 4 {
            run.instead([.go(0, .climb)], hurry: true)
        } else {
            flight = nil
            reach = nil
            run.instead([.go(0, .fly)], hurry: true)
        }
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
        switch run.now {
        case .home: return
        case .go(let to, let gait):
            let there = gait == .climb && !loose ? climb(to, h) : fly(to, glide: gait == .glide, h)
            if there { run.next() }
        case .act(let a, let s):
            if act(a, s, h) { face.want = [.open: 1, .earL: 5, .earR: 5]; run.next() }
        case .settle:
            if loose || abs(x) > 0.3 { _ = fly(0, glide: false, h) } else { settle(h) }
        }
        face.step(h)
        let settling = run.now == .settle
        sway.pull(0, r: settling ? 0.5 : 1.1, d: settling ? 0.9 : 0.22, h)
        squash.pull(0, r: 0.2, d: 0.45, h)
        if !loose, flight == nil, swing == nil {
            spread.pull(0, r: 0.25, d: 0.8, h)
            effort.pull(0, r: 0.15, d: 1, h)
        }
    }

    // MARK: along the branch

    /// Hand over hand, upside down. True when it is there.
    private mutating func climb(_ to: CGFloat, _ h: Double) -> Bool {
        if reach == nil {
            let d = to - x
            guard abs(d) > 0.3 else { x = to; return true }
            let length = min(6.5, abs(d))
            reach = Reach(from: x, to: x + (d < 0 ? -length : length), length: run.hurry ? 0.14 : 0.12 + 0.028 * Double(length))
            left.toggle()
            face.want = [.open: 1, .earL: 7, .earR: 7, .lookX: d < 0 ? -0.5 : 0.5, left ? .armL : .armR: 0.5]
        }
        guard var r = reach else { return true }
        r.t += h
        let u = CGFloat(min(1, r.t / r.length)), s: CGFloat = r.to < r.from ? -1 : 1
        x = lerp(r.from, r.to, smooth(u))
        // The body hangs back while the hand reaches, then swings after it.
        sway.pull(-s * 9 * sin(.pi * u), r: 0.45, d: 0.4, h)
        spread.pull(0.18, r: 0.2, d: 0.8, h)
        if u >= 1 {
            reach = nil
            face.want[.armL] = nil; face.want[.armR] = nil
            squash.v += 0.6
            return abs(to - x) < 0.3
        }
        reach = r
        return false
    }

    // MARK: in the air

    /// Drops off, flies (or glides) and hooks in again at `to`. True when its feet have the branch.
    private mutating func fly(_ to: CGFloat, glide: Bool, _ h: Double) -> Bool {
        if flight == nil {
            if !loose {
                guard abs(to - x) > 0.3 else { x = to; return true }
                loose = true
                core = Joint(pt(x, Self.rest))
                turn = Soft(0)
            }
            swing = nil
            let end = pt(to, Self.rest), d = end.x - core.p.x, fast = run.hurry
            let deep = fast ? 8 : glide ? 30 : clamp(14 + abs(d) * 0.1, 14, 30)
            let bend = pt((core.p.x + end.x) / 2, max(core.p.y, end.y) + 2 * deep)
            let way = Double(abs(d) + 2 * deep)
            let speed = Double(fast ? 340 : StrollBook.speed(.bat, glide ? .glide : .fly))
            let round: CGFloat = d < 0 ? -1 : 1
            flight = Flight(from: core.p, to: end, bend: bend, length: max(fast ? 0.22 : 0.6, way / speed), round: round,
                            upright: (turn.x / 360).rounded() * 360 + round * 180, glide: glide && !fast, fast: fast)
            face.want = [.open: 1, .wide: 0.5, .earL: 10, .earR: 10]
        }
        guard var f = flight else { return true }
        f.t += h
        let u = CGFloat(min(1, f.t / f.length)), e = smooth(u)
        func at(_ e: CGFloat) -> CGPoint {
            let a = 1 - e
            return f.from * (a * a) + f.bend * (2 * a * e) + f.to * (e * e)
        }
        let was = core.p
        core.p = at(e)
        // Each wingbeat lifts it a little.
        if !f.glide { core.p.y -= CGFloat(cos(beat)) * 0.5 * (1 - u) }
        core.v = (core.p - was) * CGFloat(1 / h)
        let over = (f.length - f.t) < (f.fast ? 0.1 : 0.22)
        turn.pull(over ? f.upright + f.round * 180 : f.upright + clamp(core.v.x * (f.glide ? 0.12 : 0.05), -38, 38), r: over ? 0.18 : 0.24, d: 0.88, h)
        spread.pull(over ? 0.6 : 1, r: 0.14, d: 0.7, h)
        effort.pull(f.glide ? 3 : over ? 14 : 30, r: 0.10, d: 1, h)
        tuck.pull(over ? 0 : 1, r: 0.12, d: 1, h)
        beat += h * 2 * .pi * (f.glide ? 1.6 : 7.5)
        if u >= 1 {
            // The feet have it; what is left of the turn and the speed goes into the swing.
            let tilt = turn.x - (turn.x / 360).rounded() * 360
            loose = false
            x = f.to.x
            sway = Soft(clamp(tilt, -50, 50))
            sway.v = clamp(-core.v.x * 0.35, -120, 120)
            squash.v += 1.6
            turn = Soft(0)
            tuck = Soft(0)
            flight = nil
            face.want = [.open: 1, .earL: 5, .earR: 5]
            return true
        }
        flight = f
        return false
    }

    // MARK: acts

    /// True when it is done.
    private mutating func act(_ a: StrollAct, _ seconds: Double, _ h: Double) -> Bool {
        let t = run.clock
        switch a {
        case .look:
            face.want = [.open: 1, .earL: 9, .earR: 9, .lookX: t < seconds * 0.45 ? -0.8 : 0.75, .lookY: 0.2, .nod: t < seconds * 0.45 ? -4 : 4]
            return t >= seconds
        case .wrap:
            // Wraps itself up for a moment, ears back, eyes shut.
            face.want = t < seconds - 0.35 ? [.open: 0, .sleep: 0.25, .earL: -9, .earR: -9, .reach: -0.4] : [.open: 1, .earL: 6, .earR: 6]
            return t >= seconds
        case .loop:
            if loop <= 0 { loopRate = 1 / CGFloat(max(0.6, seconds)) }
            loop = min(1, loop + CGFloat(h) * loopRate)
            face.want = [.open: 1, .wide: 0.6, .earL: 10, .earR: 10, .joy: loop > 0.6 ? 1 : 0]
            if loop >= 1 { loop = 0; loopRate = 0; squash.v += 1.2; return true }
            return false
        case .giant:
            return giant(seconds, h)
        default:
            return t >= seconds
        }
    }

    /// Round and round the branch: it pumps until it goes over the top, twice, and lets go at the bottom.
    private mutating func giant(_ seconds: Double, _ h: Double) -> Bool {
        let k: CGFloat = 44
        if swing == nil {
            swing = (0, 1.6)
            loose = true
            turn = Soft(0)
            tuck = Soft(0)
            face.want = [.open: 1, .wide: 1, .earL: 10, .earR: 10]
        }
        guard var s = swing else { return true }
        let energy = 0.5 * s.w * s.w + k * (1 - cos(s.a))
        let rounds = abs(s.a) / (2 * .pi)
        let push: CGFloat = rounds < 2 && energy < 2.7 * k ? 17 * (s.w < 0 ? -1 : 1) : 0
        s.w += (-k * sin(s.a) + push - 0.15 * s.w) * CGFloat(h)
        s.a += s.w * CGFloat(h)
        swing = s
        turn = Soft(s.a * 180 / .pi)
        core.p = pt(x - Self.rest * sin(s.a), Self.rest * cos(s.a))
        core.v = pt(-Self.rest * cos(s.a) * s.w, -Self.rest * sin(s.a) * s.w)
        spread.pull(energy > 1.8 * k ? 0.55 : 0.25, r: 0.2, d: 0.8, h)
        effort.pull(4, r: 0.2, d: 1, h)
        if energy > 2 * k { face.want[.joy] = 1 }
        // Twice over the top, then it lets go on the way down and flies.
        let done = rounds >= 2 && cos(s.a) > 0.94
        if done || run.clock > seconds + 2 { swing = nil; return true }
        return false
    }

    // MARK: home

    private mutating func settle(_ h: Double) {
        x = 0
        face.want = [:]
        if face.rested, abs(sway.x) < 0.3, abs(sway.v) < 3, abs(squash.x) < 0.01, spread.x < 0.02 { run.arrive() }
    }

    // MARK: drawing

    @MainActor
    func paint(_ art: MascotArt, _ look: MascotLook) {
        var l = look
        // Nothing limits it while it is out.
        l.depth = 60
        l.room = 60
        if loose { l.loose = .init(turn: turn.x, tuck: clamp(tuck.x)) }
        art.draw(pose, l)
        let at = loose ? core.p - pt(0, Self.rest) : pt(x, 0)
        art.root.setAffineTransform(CGAffineTransform(translationX: art.length(at.x), y: art.length(at.y)))
    }
}
