import CoreGraphics
import Foundation

/// Tekir out for a stroll: gets up, walks with a real four-beat gait (planted paws never slide), trots, runs, sneaks along the
/// edge, sits, washes, looks round, stretches, chases his tail, and goes through the camera housing as through a tunnel.
/// Rarely he chases his tail so fast that he becomes a wheel of fur and rolls.
struct CatWalker: StrollBody {
    enum Phase: Equatable, Sendable {
        case home, rise
        case go(CGFloat, StrollGait)
        case act(StrollAct, Double)
        case settle
    }

    /// A paw: on the ground, in a step, or held up by the body (washing, curled up).
    struct Paw: Equatable, Sendable {
        var p: CGPoint
        var down = true
        var from = CGPoint.zero
        var to = CGPoint.zero
        var s = 1.0
        var length = 0.2
        var height: CGFloat = 2
        var held: CGPoint?
    }

    private(set) var phase = Phase.home
    private(set) var clock = 0.0
    private(set) var queue = StrollQueue()
    let track: StrollTrack

    /// The point on the ground under the middle of the body, and its speed.
    private(set) var x: CGFloat = 0
    private(set) var vx: CGFloat = 0
    /// 1 faces right, -1 left; in between it turns, and at 0 it looks at you.
    private(set) var facing = Soft(1)
    /// 0 lies as at home, 1 stands in profile.
    private(set) var profile = Soft(0)
    private(set) var chest = Joint(-1.2, -5.4), hip = Joint(8.1, -8.9), head = Joint(0, -8.8)
    /// Near fore, far fore, near hind, far hind.
    private(set) var paws: [Paw]
    private(set) var tail: [Joint]
    private(set) var turn = Soft(0)
    private(set) var chestSize = Soft(5), hipSize = Soft(8.3), belly = Soft(0)
    /// Curled into a ball of fur and how far it has rolled (radians).
    private(set) var ball = Soft(0)
    private(set) var spin: CGFloat = 0
    private(set) var face: MascotRig
    private var dice: MascotDice

    private var gait = StrollGait.walk
    private var heading: CGFloat = 1
    private var cycle = 0.0
    private var lastU: [Double] = [0, 0, 0, 0]
    private var blinkAt = 2.0, blinkUntil = -1.0
    private var age = 0.0
    private var expression: [MascotChannel: Double] = [:]
    private var lookAt = (x: 0.0, y: 0.0)
    private var hop = Soft(0)
    private var rest = 0.0

    static let ballRadius: CGFloat = 10.5
    /// Paws stand here, so that the round of the sock ends on the edge and nothing shows under the housing.
    static let ground: CGFloat = -3.0
    /// From this far inside the housing nothing of it can be seen.
    static let unseen: CGFloat = 34
    static let tailLength: CGFloat = 19.4
    static let rump = pt(4.5, 2.4)
    /// The layout at home, as `CatBodyArt` draws the cat lying in its ear.
    static let homeChest = pt(-1.2, -5.4), homeHip = pt(8.1, -8.9), homeHead = pt(0, -8.8)
    static let homePaws = [pt(6.6, 1.1), pt(-6.6, 1.1), pt(11.5, -3.5), pt(4, -3.5)]

    init(pose: MascotPose, track: StrollTrack, seed: UInt64) {
        self.track = track
        face = MascotRig(base: pose)
        dice = MascotDice(seed: seed)
        paws = Self.homePaws.map { Paw(p: $0) }
        tail = Self.chain(from: Self.homeHip + Self.rump, 78, 4.4, -7.2, floor: 9.5).map { Joint($0) }
        blinkAt = Double.random(in: 1.5...3, using: &dice)
    }

    var isHome: Bool { phase == .home }
    var pose: MascotPose { face.pose }
    var hurrying: Bool { queue.hurry }
    var position: CGPoint { (chest.p + hip.p) * 0.5 }
    var doing: String {
        switch phase {
        case .go(_, let g): return g.rawValue
        case .act(let a, _): return a.rawValue
        default: return String("\(phase)".prefix { $0 != "(" })
        }
    }

    /// Where it is hidden by the housing, nothing needs drawing.
    var rate: Int {
        if isHome || unseen { return 0 }
        switch phase {
        case .go(_, .run), .go(_, .roll), .act(.chase, _): return 60
        default: return 30
        }
    }

    /// Everything it is made of lies inside the housing.
    var unseen: Bool {
        guard let h = track.housing else { return false }
        var lo = min(head.p.x - 12, chest.p.x - 7, hip.p.x - 9), hi = max(head.p.x + 12, chest.p.x + 7, hip.p.x + 9)
        for q in paws.map(\.p) + tail.map(\.p) { lo = min(lo, q.x - 4); hi = max(hi, q.x + 4) }
        return lo > h.lowerBound + 1 && hi < h.upperBound - 1
    }

    // MARK: orders

    mutating func begin(_ outing: StrollOuting) {
        guard isHome else { return }
        queue = StrollQueue(parts: outing.parts)
        if case .go(let to, _)? = outing.parts.first { heading = to < x ? -1 : 1 } else { heading = -1 }
        facing = Soft(Self.homeHip.x > 0 ? 0.35 * heading : 0)
        go(.rise)
        look([.open: 1.05, .earL: 8, .earR: 8])
    }

    mutating func comeHome(hurry: Bool) {
        guard !isHome else { return }
        if hurry, queue.hurry { return }
        queue = StrollQueue(parts: [.go(0, ball.x > 0.5 ? .roll : hurry ? .run : .trot)], hurry: hurry)
        if hurry { look([.wide: 1, .open: 1.15, .earL: -6, .earR: -6]) }
        switch phase {
        case .settle: return
        case .rise: if hurry { go(.settle) }
        default: next()
        }
    }

    private mutating func go(_ p: Phase) {
        phase = p
        clock = 0
    }

    private mutating func next() {
        guard let part = queue.next() else {
            if abs(x) > 1 { return go(.go(0, .walk)) }
            return go(.settle)
        }
        switch part {
        case .go(let to, let g):
            gait = g
            go(.go(to, g))
            if g == .sneak { look([.wide: 0.4, .earL: 10, .earR: 10, .smile: 0.2]) } else if g != .roll { look([:]) }
        case .act(let a, let s):
            go(.act(a, s))
            switch a {
            case .wash: look([.open: 0, .joy: 0.5, .smile: 0.6])
            case .chase: look([.wide: 1, .open: 1.15, .earL: 12, .earR: 12, .smile: 0.6])
            case .dizzy: look([.open: 0.75, .wide: 0, .sad: 0.3, .smile: 0.1, .earL: -10, .earR: 6])
            case .stretch: look([.open: 0.4])
            default: look([:])
            }
        }
    }

    /// The face as at home, with `changes`.
    private mutating func look(_ changes: [MascotChannel: Double]) {
        guard changes != expression else { return }
        expression = changes
        refreshFace(force: true)
    }

    private mutating func refreshFace(force: Bool = false) {
        var b = MascotMoves.pose(.idle, .cat).with([.x: 0, .y: 0, .rot: 0]).with(expression)
        b[.lookX] = lookAt.x
        b[.lookY] = lookAt.y
        if age < blinkUntil { b[.open] = 0 }
        guard force || abs(b[.lookX] - face.base[.lookX]) + abs(b[.lookY] - face.base[.lookY]) + abs(b[.open] - face.base[.open]) > 0.04 else { return }
        face.setBase(b)
    }

    // MARK: time

    mutating func step(_ dt: Double) {
        var left = min(dt, 0.05)
        while left > 1e-6 {
            let h = min(1.0 / 120, left)
            left -= h
            clock += h
            age += h
            tick(h)
        }
        if age > blinkAt {
            blinkUntil = age + 0.11
            blinkAt = age + Double.random(in: 1.8...4.2, using: &dice)
        }
        refreshFace()
        face.step(dt)
    }

    private mutating func tick(_ h: Double) {
        switch phase {
        case .home:
            return
        case .rise:
            profile.pull(1, r: 0.34, d: 0.9, h)
            facing.pull(heading, r: 0.4, d: 0.85, h)
            stand(h, low: 0)
            if clock > 0.55 { next() }
        case .go(let to, let g):
            travel(h, to, g)
        case .act(let a, let seconds):
            act(h, a, seconds)
            if clock >= seconds { next() }
        case .settle:
            settle(h)
        }
        for i in 0..<tail.count where i > 0 {
            let d = tail[i].p - tail[i - 1].p
            tail[i].p = tail[i - 1].p + d.unit * (Self.tailLength / CGFloat(tail.count - 1))
        }
    }

    // MARK: going

    private func speed(_ g: StrollGait) -> CGFloat { StrollBook.speed(.cat, g) }
    private static func stride(_ g: StrollGait) -> CGFloat {
        switch g { case .trot: return 19; case .run: return 32; case .sneak: return 9; default: return 13 }
    }
    private static func duty(_ g: StrollGait) -> Double {
        switch g { case .trot: return 0.5; case .run: return 0.3; case .sneak: return 0.76; default: return 0.62 }
    }
    /// Near fore, far fore, near hind, far hind: when each leaves the ground in the cycle.
    private static func offsets(_ g: StrollGait) -> [Double] {
        switch g { case .trot: return [0.5, 0, 0, 0.5]; case .run: return [0.5, 0.58, 0, 0.08]; default: return [0.25, 0.75, 0, 0.5] }
    }

    private mutating func travel(_ h: Double, _ to: CGFloat, _ g: StrollGait) {
        let way = to - x, dir: CGFloat = way < 0 ? -1 : 1
        profile.pull(1, r: 0.3, d: 0.9, h)
        // Turn round first, on the spot, before it sets off the other way. A ball just rolls.
        if g == .roll { heading = dir }
        if g != .roll, abs(way) > 1.5, facing.x * dir < 0.6 || heading != dir {
            heading = dir
            vx += (0 - vx) * CGFloat(min(1, 14 * h))
            x += vx * CGFloat(h)
            facing.pull(heading, r: g == .run ? 0.16 : 0.3, d: 0.9, h)
            stand(h, low: 0.15)
            return
        }
        facing.pull(heading, r: 0.25, d: 0.9, h)
        var top = speed(g)
        // In the dark of the housing it hurries; it slows down before it comes out again.
        if let hz = track.housing, track.hidden(x, margin: 26), !hz.contains(to) {
            let exit = dir > 0 ? hz.upperBound - x : x - hz.lowerBound, fast: CGFloat = queue.hurry || g == .run ? 420 : 150
            if exit > (fast > 200 ? 110 : 50) { top = max(top, fast) }
        }
        if g == .roll { top = queue.hurry ? 260 : top }
        // Brakes so that it stops at its place, not past it.
        let brake = sqrt(max(0, 2 * (g == .run || g == .roll ? 600 : 160) * abs(way)))
        let want = dir * min(top, brake + 2)
        let a: CGFloat = g == .run || g == .roll ? 900 : 260
        vx += clamp(want - vx, -a * CGFloat(h), a * CGFloat(h))
        if abs(way) < 0.4, abs(vx) < 4 { vx = 0; x = to; return next() }
        x += vx * CGFloat(h)
        if (to - x) * dir < 0 { x = to }
        if g == .roll { return rolling(h) }
        ball.pull(0, r: 0.2, d: 1, h)
        let low: CGFloat = g == .sneak ? 1 : 0
        stand(h, low: low, moving: true)
        steps(h, g)
    }

    /// The body over its legs. `low` 1: crouched for sneaking.
    private mutating func stand(_ h: Double, low: CGFloat, moving: Bool = false) {
        let f = facing.x, pr = profile.x
        let g = moving ? gait : .walk
        let u = cycle * 2 * .pi
        // A walk dips twice in a cycle, a trot bounces, a run bends and stretches the back.
        var bob: CGFloat = 0, flex: CGFloat = 0
        if moving {
            switch g {
            case .walk: bob = 0.45 * CGFloat(cos(2 * u))
            case .trot: bob = 0.9 * CGFloat(cos(2 * u))
            case .run: bob = 1.6 * CGFloat(sin(u)); flex = 3.2 * CGFloat(cos(u))
            case .sneak: bob = 0.2 * CGFloat(cos(2 * u))
            default: break
            }
        }
        let wobble = low * CGFloat(sin(age * 2 * .pi * 0.7)) * 1.4
        let c = pt(x + f * (5.2 + flex * 0.5), -10.4 + low * 2.4 + bob)
        let q = pt(x - f * (6.8 + flex * 0.5), -11 + low * 1.8 - bob * 0.6)
        let n = pt(x + f * (8.6 + low * 2.2), -16.6 + low * 3.6 + bob * 0.5 + (g == .run && moving ? 2 : 0))
        pullBody(h, chest: mix(Self.homeChest, c, pr), hip: mix(Self.homeHip, q, pr), head: mix(Self.homeHead, n, pr), r: moving ? 0.12 : 0.22)
        chestSize.pull(lerp(5, 5.2, pr), r: 0.2, d: 0.9, h)
        hipSize.pull(lerp(8.3, 6.0, pr), r: 0.2, d: 0.9, h)
        belly.pull(0, r: 0.2, d: 1, h)
        turn.pull(f * (moving ? 4 : 2) + wobble * 3, r: 0.3, d: 0.7, h)
        gaze(f * 0.6, low > 0 ? 0.2 : 0.05)
        // The tail: up with a hook while walking, straight out behind for balance when sneaking, streaming when running.
        if moving && g == .run {
            tailCurve(h, up: 0.15, hook: 0, whip: CGFloat(sin(age * 9)) * 6)
        } else if low > 0.5 {
            tailCurve(h, up: 0.05 + 0.15 * CGFloat(sin(age * 2 * .pi * 0.7 + 1)), hook: -0.2, whip: wobble * 6)
        } else {
            tailCurve(h, up: lerp(0.2, 1, pr), hook: 1, whip: CGFloat(sin(age * 2.2)) * (moving ? 3 : 6))
        }
        if !moving { shuffle(h, goals: neutral()) }
    }

    private mutating func pullBody(_ h: Double, chest c: CGPoint, hip q: CGPoint, head n: CGPoint, r: Double) {
        chest.pull(c, r: r, d: 0.8, h)
        hip.pull(q, r: r * 1.15, d: 0.8, h)
        head.pull(n, r: r * 0.9, d: 0.75, h)
    }

    private mutating func gaze(_ gx: Double, _ gy: Double) { lookAt = (gx, gy) }

    /// Where each leg starts: as `CatBodyArt` has them lying at home, in profile when standing.
    func roots() -> [CGPoint] {
        let f = facing.x, pr = profile.x
        let a = (hip.p - chest.p).unit, s: CGFloat = a.across.x < 0 ? -1 : 1
        let lying = [chest.p + pt(4.4, -2.2), chest.p + pt(-4.4, -2.2),
                     hip.p + a.across * (s * hipSize.x * 0.42), hip.p + a.across * (-s * hipSize.x * 0.42)]
        let fore = chest.p + pt(f * 1.4, 2.3), back = hip.p + pt(-f * 0.6, 2.4)
        let standing = [fore + pt(f * 0.5, 0), fore + pt(-f * 1.1, -0.4), back + pt(f * 0.3, 0), back + pt(-f * 1.2, -0.4)]
        return (0..<4).map { mix(lying[$0], standing[$0], pr) }
    }

    /// Paws under their roots, standing still.
    private func neutral() -> [CGPoint] {
        let r = roots(), f = facing.x
        let g = Self.ground
        return [pt(r[0].x + f * 0.6, g), pt(r[1].x - f * 0.4, g), pt(r[2].x + f * 0.4, g), pt(r[3].x - f * 0.6, g)]
    }

    /// The gait: each paw leaves the ground at its moment in the cycle and lands ahead, where the body will be over it.
    private mutating func steps(_ h: Double, _ g: StrollGait) {
        let S = Self.stride(g), beta = Self.duty(g), off = Self.offsets(g)
        let v = abs(vx), dir: CGFloat = vx < 0 ? -1 : 1
        if v > 0.5 {
            cycle += Double(v) * h / Double(S)
            for i in 0..<4 {
                let u = (cycle + off[i]).truncatingRemainder(dividingBy: 1), was = lastU[i]
                let crossed = was < beta && u >= beta || (u < was && beta > was)
                lastU[i] = u
                if crossed, paws[i].down, paws[i].held == nil {
                    lift(i, length: (1 - beta) * Double(S) / Double(max(speed(g), 10)), height: g == .run ? 3.6 : g == .trot ? 2.8 : g == .sneak ? 2.6 : 2.1)
                }
            }
        }
        let r = roots()
        for i in 0..<4 where !paws[i].down && paws[i].held == nil {
            let remaining = CGFloat(max(0, (1 - paws[i].s) * paws[i].length))
            let land = r[i].x + dir * (v * remaining + CGFloat(beta) * S * 0.5) * (v > 0.5 ? 1 : 0)
            paws[i].to = pt(land, Self.ground)
        }
        advance(h)
        // Inside the housing nobody sees the paws; it simply runs.
        if track.hidden(x, margin: 24) { for i in 0..<4 where paws[i].down { paws[i].p.x += (r[i].x - paws[i].p.x) * CGFloat(min(1, 10 * h)) } }
    }

    private mutating func lift(_ i: Int, length: Double, height: CGFloat) {
        paws[i].down = false
        paws[i].from = paws[i].p
        paws[i].s = 0
        paws[i].length = max(0.06, length)
        paws[i].height = height
    }

    /// Steps in flight move on along their arc; held paws follow what holds them.
    private mutating func advance(_ h: Double) {
        for i in 0..<4 {
            if let target = paws[i].held {
                paws[i].p = paws[i].p + (target - paws[i].p) * CGFloat(min(1, h / 0.045))
                continue
            }
            guard !paws[i].down else { continue }
            paws[i].s = min(1, paws[i].s + h / paws[i].length)
            let u = CGFloat(paws[i].s)
            paws[i].p = mix(paws[i].from, paws[i].to, smooth(u)) - pt(0, paws[i].height * sin(.pi * u))
            if paws[i].s >= 1 { paws[i].down = true; paws[i].p = paws[i].to }
        }
    }

    /// Standing still, a paw that is far from where it belongs takes a small step; one at a time, the fore and hind in turn.
    private mutating func shuffle(_ h: Double, goals: [CGPoint], tolerance: CGFloat = 1.4, height: CGFloat = 1.8, length: Double = 0.14) {
        for i in 0..<4 where paws[i].held == nil {
            if paws[i].down {
                guard (paws[i].p - goals[i]).size > tolerance, !paws.contains(where: { !$0.down && $0.held == nil }) else { continue }
                lift(i, length: length, height: height)
            }
            paws[i].to = goals[i]
        }
        advance(h)
    }

    /// Hold a paw up at `p`, or let it go back down.
    private mutating func hold(_ i: Int, _ p: CGPoint?) {
        if let p {
            if paws[i].held == nil { paws[i].down = false }
            paws[i].held = p
        } else if paws[i].held != nil {
            paws[i].held = nil
            lift(i, length: 0.16, height: 1.5)
            paws[i].s = 0.3
        }
    }

    // MARK: the wheel

    private mutating func rolling(_ h: Double) {
        ball.pull(1, r: 0.16, d: 0.9, h)
        let r = Self.ballRadius, k = clamp(ball.x)
        // Rolls without slipping once it is round.
        spin += vx * CGFloat(h) / r * k
        let c = pt(x, -r)
        pullBody(h, chest: c + pt(heading * 3, 0.5), hip: c + pt(-heading * 3, 1.2), head: c + pt(heading * 2.5, -3.5), r: 0.08)
        chestSize.pull(lerp(5.2, 7.4, k), r: 0.12, d: 0.9, h)
        hipSize.pull(lerp(6, 8.2, k), r: 0.12, d: 0.9, h)
        belly.pull(0.6 * k, r: 0.15, d: 1, h)
        turn.pull(0, r: 0.2, d: 0.9, h)
        for i in 0..<4 {
            let a = CGFloat(i) * .pi / 2 + 0.6
            paws[i].held = c + pt(cos(a) * 6.5, sin(a) * 5 + 2)
        }
        advance(h)
        tailWrap(h, c, r)
        gaze(0, 0)
        look([.open: 0, .joy: 1, .smile: 1, .earL: 14, .earR: 14])
    }

    /// Out of the ball: it turns on until it is upright, then the paws come down.
    private mutating func unroll(_ h: Double) {
        let upright = (spin / (2 * .pi)).rounded() * 2 * .pi
        spin += (upright - spin) * CGFloat(min(1, 9 * h))
        if abs(upright - spin) < 0.05 { spin = upright }
        ball.pull(0, r: 0.22, d: 0.9, h)
        if ball.x < 0.4 { for i in 0..<4 where paws[i].held != nil { hold(i, nil) } }
    }

    private mutating func tailWrap(_ h: Double, _ c: CGPoint, _ r: CGFloat) {
        let goal = (0...9).map { i -> CGPoint in
            let a = -heading * (CGFloat(i) * 0.33) + .pi * (heading > 0 ? 0.8 : 0.2)
            return c + pt(cos(a), sin(a)) * (r * 0.92)
        }
        tail[0].p = goal[0]
        for i in 1..<tail.count { tail[i].pull(goal[i], moving: hip.v, r: 0.06, d: 0.7, h) }
    }

    // MARK: acts

    private mutating func act(_ h: Double, _ a: StrollAct, _ seconds: Double) {
        let f = facing.x, t = clock
        if ball.x > 0.01 || spin != 0 { unroll(h) }
        profile.pull(1, r: 0.3, d: 0.9, h)
        switch a {
        case .look:
            // To one side, the other, and back: head and eyes, ears after them.
            let side: CGFloat = sin(t * 2 * .pi / max(1.2, seconds)) >= 0 ? 1 : -1
            facing.pull(heading, r: 0.4, d: 0.9, h)
            stand(h, low: 0)
            let k = smooth(CGFloat(t / 0.25)) * smooth(CGFloat((seconds - t) / 0.25))
            gaze(Double(side * k) * 1.0, -0.15 * Double(k))
            turn.pull(side * 9 * k, r: 0.25, d: 0.6, h)
            head.pull(head.p + pt(side * 1.2 * k, -0.6 * k), r: 0.2, d: 0.8, h)
        case .sit:
            sit(h, f)
            let k = smooth(CGFloat((t - 0.5) / 0.3))
            gaze(Double(f) * 0.3 + sin(t * 1.3) * 0.5 * Double(k), -0.1)
        case .wash:
            sit(h, f)
            // The near fore paw comes up to the mouth, is licked, then wipes over the ear.
            let lick = t > 0.35 && t < seconds * 0.62, wipe = t >= seconds * 0.62 && t < seconds - 0.3
            if lick {
                let k = CGFloat(sin(t * 2 * .pi * 3.2)) * 0.9
                hold(0, head.p + pt(f * 4.6, 6.2 - k))
                turn.pull(f * -6 + k * 2, r: 0.12, d: 0.7, h)
                expressionMouth(k > 0 ? 0.5 : 0.15)
            } else if wipe {
                let u = CGFloat((t - seconds * 0.62) / max(0.3, seconds * 0.38 - 0.3))
                let a = -0.3 - 2.6 * CGFloat(sin(.pi * min(1, u * 1.6)).magnitude) * 0.5
                hold(0, head.p + pt(f * (3 + 6 * cos(a)), -1 + 7 * sin(a)))
                turn.pull(f * -14, r: 0.16, d: 0.7, h)
                expressionMouth(0)
            } else {
                hold(0, nil)
                turn.pull(0, r: 0.25, d: 0.8, h)
                expressionMouth(0)
            }
            gaze(0, 0.3)
        case .stretch:
            // The bow: fore paws far ahead, chest down, hips high; a yawn; then up again.
            let k = smooth(CGFloat(t / 0.45)) * smooth(CGFloat((seconds - t) / 0.4))
            facing.pull(heading, r: 0.4, d: 0.9, h)
            let c = pt(x + f * (8 - 2 * (1 - k)), lerp(-10.4, -5.2, k)), q = pt(x - f * 6, lerp(-11, -13.6, k)), n = pt(x + f * lerp(8.6, 12, k), lerp(-16.6, -10.5, k))
            pullBody(h, chest: c, hip: q, head: n, r: 0.2)
            hipSize.pull(6, r: 0.2, d: 0.9, h)
            chestSize.pull(5.2, r: 0.2, d: 0.9, h)
            turn.pull(f * 10 * k, r: 0.3, d: 0.8, h)
            let r = roots()
            shuffle(h, goals: [pt(x + f * lerp(f * (r[0].x - x), 16, k), Self.ground), pt(x + f * lerp(f * (r[1].x - x), 14.5, k), Self.ground), pt(r[2].x, Self.ground), pt(r[3].x, Self.ground)], tolerance: 1.2, height: 1.2, length: 0.2)
            tailCurve(h, up: 1.1, hook: 0.6, whip: CGFloat(sin(t * 3)) * 4)
            expressionMouth(t > seconds * 0.3 && t < seconds * 0.75 ? 1 : 0)
            gaze(0, 0)
        case .chase:
            chase(h, t, seconds)
        case .dizzy:
            let k = smooth(CGFloat((seconds - t) / 0.4))
            facing.pull(heading, r: 0.5, d: 0.6, h)
            stand(h, low: 0)
            let s = CGFloat(sin(t * 2 * .pi * 1.3)) * k
            chest.pull(chest.p + pt(s * 1.6, 0), r: 0.25, d: 0.6, h)
            head.pull(head.p + pt(s * 2.4, abs(s) * 0.6), r: 0.25, d: 0.6, h)
            turn.pull(s * 12, r: 0.3, d: 0.5, h)
            gaze(cos(t * 9) * 0.8 * Double(k), sin(t * 9) * 0.6 * Double(k))
        default:
            stand(h, low: 0)
        }
    }

    private mutating func expressionMouth(_ m: Double) {
        guard abs((expression[.mouth] ?? 0) - m) > 0.05 else { return }
        var e = expression
        e[.mouth] = m
        look(e)
    }

    private mutating func sit(_ h: Double, _ f: CGFloat) {
        facing.pull(heading, r: 0.4, d: 0.9, h)
        let k = smooth(CGFloat(clock / 0.4))
        let c = pt(x + f * lerp(5.2, 3.4, k), lerp(-10.4, -12.4, k)), q = pt(x - f * lerp(6.8, 3.2, k), lerp(-11, -6.8, k)), n = pt(x + f * lerp(8.6, 5.2, k), lerp(-16.6, -18, k))
        pullBody(h, chest: c, hip: q, head: n, r: 0.2)
        chestSize.pull(5.2, r: 0.2, d: 0.9, h)
        hipSize.pull(lerp(6, 7.4, k), r: 0.2, d: 0.9, h)
        turn.pull(0, r: 0.3, d: 0.8, h)
        let r = roots()
        shuffle(h, goals: [pt(r[0].x + f * 0.4, Self.ground), pt(r[1].x, Self.ground), pt(x + f * 1.6, Self.ground), pt(x + f * 0.2, Self.ground)], tolerance: 1.2, height: 1.2, length: 0.18)
        // The tail comes round the paws along the ground.
        tailAround(h, f)
    }

    private mutating func chase(_ h: Double, _ t: Double, _ seconds: Double) {
        // Round and round after the tail: it turns, hops, turns again, faster and faster, and the tail is always just away.
        let k = smooth(CGFloat(t / 0.3)) * smooth(CGFloat((seconds - t) / 0.35))
        let w = 2 * .pi * (1.2 + 0.6 * min(1, t / seconds))
        let f = CGFloat(cos(t * w))
        facing = Soft(lerp(heading, f, k))
        let c = pt(x + facing.x * 4.6, -9.6 + abs(CGFloat(sin(t * w))) * -1.6 * k)
        let q = pt(x - facing.x * 6, -10.6)
        let n = pt(x + facing.x * 6, -14.8)
        pullBody(h, chest: c, hip: q, head: n, r: 0.08)
        x += CGFloat(sin(t * w)) * 6 * CGFloat(h) * k
        turn.pull(-facing.x * 14 * k, r: 0.1, d: 0.7, h)
        gaze(-Double(facing.x) * 0.9, 0.5)
        shuffle(h, goals: neutral(), tolerance: 1.0, height: 2.4, length: 0.1)
        // The tail whips round ahead of the head.
        let back = (hip.p - chest.p).unit
        let goal = Self.chain(from: hip.p + back * (hipSize.x * 0.62), back.degrees + CGFloat(sin(t * w + 1.2)) * 50 * k, -facing.x * 9, -facing.x * 14, floor: -0.5)
        tail[0].p = goal[0]
        for i in 1..<tail.count { tail[i].pull(goal[i], moving: hip.v, r: 0.05 + 0.01 * Double(i), d: 0.5, h) }
    }

    // MARK: home

    private mutating func settle(_ h: Double) {
        if ball.x > 0.01 || spin != 0 { unroll(h) }
        for i in 0..<4 where paws[i].held != nil { hold(i, nil) }
        let k = queue.hurry ? 1.8 : 1.0
        vx = 0
        x += (0 - x) * CGFloat(min(1, 8 * h))
        profile.pull(0, r: 0.32 / k, d: 0.95, h)
        facing.pull(heading, r: 0.4, d: 0.9, h)
        pullBody(h, chest: Self.homeChest, hip: Self.homeHip, head: Self.homeHead, r: 0.2 / k)
        chestSize.pull(5, r: 0.2, d: 0.9, h)
        hipSize.pull(8.3, r: 0.2, d: 0.9, h)
        belly.pull(0, r: 0.2, d: 1, h)
        turn.pull(0, r: 0.25, d: 0.9, h)
        gaze(0, 0)
        // Hind paws fold under, fore paws go over the edge, one after the other.
        if clock > 0.12 { shuffle(h, goals: Self.homePaws, tolerance: 0.6, height: 1.6, length: 0.15 / k) } else { advance(h) }
        tailCurve(h, up: 0, hook: 0, whip: 0, home: true)
        if !expression.isEmpty, clock > 0.2 { look([:]) }
        let near = (chest.p - Self.homeChest).size + (hip.p - Self.homeHip).size + (head.p - Self.homeHead).size
        let pawsHome = zip(paws, Self.homePaws).allSatisfy { $0.down && ($0.p - $1).size < 0.7 }
        if clock > 0.4, near < 0.6, profile.x < 0.03, pawsHome {
            snapHome()
        } else if clock > 2.5 {
            snapHome()
        }
    }

    private mutating func snapHome() {
        chest = Joint(Self.homeChest)
        hip = Joint(Self.homeHip)
        head = Joint(Self.homeHead)
        paws = Self.homePaws.map { Paw(p: $0) }
        profile = Soft(0)
        chestSize = Soft(5)
        hipSize = Soft(8.3)
        belly = Soft(0)
        turn = Soft(0)
        ball = Soft(0)
        spin = 0
        x = 0
        vx = 0
        tail = Self.chain(from: Self.homeHip + Self.rump, 78, 4.4, -7.2, floor: 9.5).map { Joint($0) }
        expression = [:]
        lookAt = (0, 0)
        refreshFace(force: true)
        queue = StrollQueue()
        go(.home)
    }

    // MARK: the tail

    /// `up` 0 hangs down as at home, 1 stands up behind; `hook` bends its end forward.
    private mutating func tailCurve(_ h: Double, up: CGFloat, hook: CGFloat, whip: CGFloat, home: Bool = false) {
        let back = (hip.p - chest.p).unit, low = clamp(belly.x)
        let root = hip.p + mix(Self.rump, back * (hipSize.x * 0.62), max(low, clamp((8.3 - hipSize.x) / 1.6)))
        let f = facing.x
        // For facing right, mirrored for left, blended through the front view: there it points straight up or down.
        let aR = lerp(78, 232, up) + whip, bR = lerp(4.4, 7 * hook, up), tR = lerp(-7.2, 9 * hook, up)
        let w = (f + 1) / 2, dR = CGPoint.direction(aR), d = mix(pt(-dR.x, dR.y), dR, w)
        let angle = home ? 78 : d.size > 0.05 ? d.degrees : (dR.y < 0 ? -90 : 90)
        let bend = home ? 4.4 : lerp(-bR, bR, w), tip = home ? -7.2 : lerp(-tR, tR, w)
        let goal = Self.chain(from: root, angle, bend, tip, floor: home || up < 0.3 ? 9.5 : -0.4)
        tail[0].p = goal[0]
        tail[0].v = hip.v
        for i in 1..<tail.count { tail[i].pull(goal[i], moving: hip.v * CGFloat(1 - Double(i) * 0.07), r: 0.09 + 0.022 * Double(i), d: 0.5, h) }
    }

    /// Sitting: down behind and forward round the paws.
    private mutating func tailAround(_ h: Double, _ f: CGFloat) {
        let back = (hip.p - chest.p).unit
        let root = hip.p + back * (hipSize.x * 0.62)
        var q = [root]
        for i in 1...9 {
            let u = CGFloat(i) / 9
            var n = root + pt(-f * 3 * sin(u * .pi), 0) + pt(f * u * 16 - f * 2, min(-0.9, -8 + u * 12))
            n.y = min(n.y, -0.9)
            q.append(n)
        }
        let flick = CGFloat(sin(age * 2 * .pi * 0.8)) * 2
        q[9] = q[9] + pt(0, -abs(flick))
        tail[0].p = q[0]
        for i in 1..<tail.count { tail[i].pull(q[i], moving: hip.v, r: 0.12 + 0.02 * Double(i), d: 0.6, h) }
    }

    static func chain(from: CGPoint, _ angle: CGFloat, _ bend: CGFloat, _ tip: CGFloat, floor: CGFloat) -> [CGPoint] {
        var q = [from], a = angle
        for i in 1...9 {
            let u = CGFloat(i) / 9
            a += bend + tip * u * u
            var n = q[i - 1] + .direction(a) * (tailLength / 9)
            n.y = min(n.y, floor)
            q.append(n)
        }
        return q
    }
}
