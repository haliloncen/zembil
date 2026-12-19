import CoreGraphics
import Foundation

/// Alev and a pointer that will not leave it alone. Fire has no paws: it answers with its height, its heat and its tongues.
/// It bends away from the pointer as from a draught and then flares at it, throwing sparks; or it gathers itself, leaps, a ball of
/// fire with its tongues streaming behind, touches the pointer's tip like a wick and springs back to its hearth, while the small
/// flame it lit there burns down on the pointer. A pointer that is whipped away blows that flame out. In between it dances on its
/// hearth, three hops and a puff of sparks at the pointer, or it gathers itself as for the leap, springs halfway and turns back,
/// to see whether the pointer comes after it.
struct FlamePlayer: PlayBody {
    static let moves = [PlayMove(name: "flare", range: 0...92), PlayMove(name: "dance", range: 0...PlayBrain.Limits.reach),
                        PlayMove(name: "leap", range: 12...PlayBrain.Limits.reach, leaves: true),
                        PlayMove(name: "feint", range: 24...PlayBrain.Limits.reach, leaves: true)]

    enum Phase: Equatable, Sendable {
        case home
        /// Bends away, then flares at it from its hearth.
        case flare
        /// Hops on its hearth.
        case dance
        /// Bends away as from a draught and gathers itself for the leap.
        case brace
        case leap
        /// Its foot on the pointer's tip, for a moment.
        case touch
        case miss
        case fly(hurry: Bool)
        case land(hurry: Bool)
    }

    /// The small flame it leaves on the pointer's tip.
    struct Wick: Equatable, Sendable {
        var age = 0.0
        var life: Double
        /// Seconds since it went out; nil while it burns.
        var out: Double?
        /// Blown out by a fast pointer, rather than burnt down.
        var blown = false
        /// How long its smoke rises once it is out.
        var smoke = 0.5
        /// The air of a moving pointer bends it back, -1...1.
        var lean = Soft(0)
        /// How high it burns, 0...1.
        var size: CGFloat {
            if let out { return max(0, (blown ? 0.6 : 0.3) * (1 - CGFloat(out) / 0.12)) }
            let grow = CGFloat(min(1, age / 0.14)), burn = CGFloat(max(0, (age - life * 0.5) / (life * 0.5)))
            return grow * (1 - 0.7 * burn)
        }
    }

    /// A spark thrown at the pointer.
    struct Fleck: Equatable, Sendable {
        var p: CGPoint
        var v: CGPoint
        var age = 0.0
        var life: Double
        var size: CGFloat
    }

    private(set) var phase = Phase.home
    private(set) var clock = 0.0
    private(set) var caught = false
    var home = CGPoint.zero

    /// The foot of the fire, where it stands on its edge.
    private(set) var foot = Joint(0, 0)
    /// 1 on its hearth, 0 in the air: the warm light on the edge under it.
    private(set) var hearth = Soft(1)
    private(set) var face: MascotRig
    private(set) var wick: Wick?
    private(set) var flecks: [Fleck] = []
    /// Where the pointer's tip was at the last step.
    private(set) var tip = CGPoint.zero
    /// Where it has just flown: embers it leaves behind.
    private(set) var trail: [CGPoint] = []
    private var gaze: (x: Soft, y: Soft)
    private let rest: MascotPose
    private var dice: MascotDice
    private var side: CGFloat = 1
    private var flight = 0.3
    private var fast = 0.0
    private var thrown = false
    private var landing = 0.42
    /// A leap that turns back halfway, to there.
    private var feintTo: CGPoint?
    private var hop = -1

    static let gravity: CGFloat = 1500

    init(pose: MascotPose, seed: UInt64) {
        rest = pose.with([.x: 0, .y: 0])
        face = MascotRig(base: pose)
        face.setBase(rest)
        gaze = (Soft(CGFloat(pose[.lookX])), Soft(CGFloat(pose[.lookY])))
        dice = MascotDice(seed: seed)
    }

    var isHome: Bool { phase == .home && wick == nil && flecks.isEmpty }
    var doing: String { String("\(phase)".prefix { $0 != "(" }) }
    var isAway: Bool { switch phase { case .leap, .touch, .miss, .fly: return true; default: return false } }

    /// The channels as they are drawn: the eyes on the pointer, the tongues streaming behind when it flies.
    var pose: MascotPose {
        var p = face.pose
        p[.lookX] = Double(gaze.x.x)
        p[.lookY] = Double(gaze.y.x)
        p[.ledge] = Double(clamp(hearth.x))
        let v = foot.v, air = 1 - clamp(hearth.x)
        guard air > 0.001 else { return p }
        p[.lagX] = p[.x] + Double(clamp(-v.x * 0.012, -6, 6) * air)
        // Falling, its tongues stream up; rising, it is pressed together.
        p[.lagY] = p[.y] + Double(clamp(v.y * 0.01, -3, 4) * air)
        p[.tail] += Double(clamp(-v.x * 0.028, -22, 22) * air)
        return p
    }

    var bounds: CGRect { CGRect(x: foot.p.x - 9, y: foot.p.y - 22, width: 18, height: 23) }

    // MARK: orders

    mutating func begin(_ move: PlayMove, _ pointer: PlayPointer) {
        guard isHome else { return }
        caught = false
        let x = pointer.p.x - home.x
        side = abs(x) > 3 ? (x < 0 ? -1 : 1) : (Bool.random(using: &dice) ? 1 : -1)
        feintTo = nil
        if move.name == "leap" || move.name == "feint" {
            if move.name == "feint" { feintTo = .zero }
            go(.brace)
            face.play(Self.brace(Double(side)))
        } else if move.name == "dance" {
            go(.dance)
            thrown = false
            hop = -1
            face.play(Self.dance(Double(side)))
        } else {
            go(.flare)
            thrown = false
            face.play(Self.flare(Double(side)))
        }
    }

    mutating func comeHome(hurry: Bool) {
        if var w = wick {
            if w.out == nil { w.out = 0; w.blown = true }
            if hurry { w.smoke = min(w.smoke, 0.2) }
            wick = w
        }
        for i in flecks.indices { flecks[i].age = max(flecks[i].age, flecks[i].life - 0.08) }
        switch phase {
        case .home: return
        case .flare, .brace, .dance:
            express([:])
            landing = 0.12
            go(.land(hurry: true))
        case .land: landing = min(landing, clock + 0.1)
        case .fly(let h) where h || !hurry: return
        default: takeOff(hurry: hurry)
        }
    }

    private mutating func go(_ p: Phase) {
        phase = p
        clock = 0
    }

    /// A new face; whatever a script still had to say is dropped.
    private mutating func express(_ changes: [MascotChannel: Double]) {
        face.play(MascotScript(rate: 60))
        face.setBase(rest.with(changes))
    }

    // MARK: scripts on the face

    /// The pointer's air: bent away, low, squinting; then the fire whips round at it and a tongue licks out.
    static func flare(_ s: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.tail: -20 * s, .rot: -4 * s, .reach: -2.6, .squash: -0.11, .open: 0.5, .wide: 0, .smile: -0.4, .tint: 0.1], r: 0.2, d: 0.7)
        // Holds its breath, lower still.
        k.at(0.2, [.tail: -26 * s, .reach: -3.6, .squash: -0.18, .tint: 0.4], r: 0.13, d: 0.8)
        // At it.
        let arm: MascotChannel = s < 0 ? .armL : .armR
        k.at(0.4, [.tail: 22 * s, .rot: 5 * s, .reach: 7.5, .squash: 0.16, .wing: 1, arm: 1.15, .curl: 16 * s, .tint: 1, .open: 1.18, .wide: 1, .mouth: 0.75, .smile: 0],
             r: 0.12, d: 0.55)
        k.at(0.66, [.tail: -5 * s, .rot: 0, .reach: 1.2, .squash: -0.04, .curl: -6 * s, .mouth: 0.2], r: 0.2, d: 0.6)
        k.at(0.86, [.tail: nil, .rot: nil, .reach: nil, .squash: nil, .wing: nil, .armL: nil, .armR: nil, .curl: nil, .tint: 0.5, .mouth: nil, .wide: nil])
        // Pleased with itself.
        k.at(0.9, [.open: 0, .joy: 1, .smile: 1], r: 0.1)
        k.at(1.32, [.open: nil, .joy: nil, .smile: nil, .tint: nil])
        return k
    }

    /// Bends away as from a draught, then gathers itself into a low glow with its eyes on the pointer.
    static func brace(_ s: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.tail: -20 * s, .rot: -4 * s, .reach: -2.4, .squash: -0.1, .open: 0.55, .wide: 0, .smile: -0.3], r: 0.2, d: 0.7)
        k.at(0.3, [.tail: -4 * s, .rot: 0, .squash: -0.22, .reach: -3.8, .wing: 0, .open: 1.12, .wide: 1, .smile: 0.6, .tint: 0.8], r: 0.12, d: 0.75)
        return k
    }

    static let braced = 0.46

    /// Three hops, side to side, the last one higher and at the pointer.
    static func dance(_ s: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.open: 0, .joy: 1, .smile: 1, .tint: 0.7, .wing: 0.6], r: 0.12, d: 0.7)
        for i in 0..<hops {
            let t = Double(i) * hopTime, d = i % 2 == 0 ? s : -s
            k.at(t, [.tail: 14 * d, .rot: 4 * d, .armL: d < 0 ? 1 : 0.3, .armR: d > 0 ? 1 : 0.3, .squash: -0.12], r: 0.1, d: 0.6)
            k.at(t + hopTime / 2, [.squash: 0.12, .reach: 2.2], r: 0.1, d: 0.6)
        }
        k.at(Double(hops) * hopTime, [.tail: nil, .rot: nil, .armL: nil, .armR: nil, .squash: nil, .reach: nil, .wing: nil], r: 0.2, d: 0.7)
        k.at(Double(hops) * hopTime + 0.3, [.open: nil, .joy: nil, .smile: nil, .tint: nil])
        return k
    }

    static let hops = 3, hopTime = 0.34

    // MARK: time

    mutating func step(_ dt: Double, _ pointer: PlayPointer) {
        tip = pointer.p
        var left = min(dt, 0.05)
        while left > 1e-6 {
            let h = min(1.0 / 240, left)
            left -= h
            clock += h
            tick(h, pointer)
            burn(h, pointer)
            look(h, pointer)
        }
        face.step(dt)
        if isAway { trail.append(foot.p + pt(0, -6)); if trail.count > 9 { trail.removeFirst() } } else if !trail.isEmpty { trail.removeFirst(min(2, trail.count)) }
    }

    private mutating func look(_ h: Double, _ pointer: PlayPointer) {
        let d = pointer.p - (foot.p + pt(0, -8)), n = max(26, d.size)
        gaze.x.pull(clamp(d.x / n * 1.2, -1, 1), r: 0.12, d: 0.95, h)
        gaze.y.pull(clamp(d.y / n * 1.2, -1, 1), r: 0.12, d: 0.95, h)
    }

    private mutating func tick(_ h: Double, _ pointer: PlayPointer) {
        switch phase {
        case .home:
            foot = Joint(home)
            hearth.pull(1, r: 0.2, d: 1, h)
        case .flare:
            foot = Joint(home)
            if !thrown, clock >= 0.42 { thrown = true; throwSparks(pointer) }
            if clock > 1.5 { go(.home) }
        case .dance: dance(h, pointer)
        case .brace:
            foot = Joint(home)
            if clock >= Self.braced { jump(pointer) }
        case .leap: leap(h, pointer)
        case .touch: touch(h, pointer)
        case .miss:
            foot.v = foot.v * CGFloat(1 - 4 * h) + pt(0, Self.gravity) * CGFloat(h)
            foot.p = foot.p + foot.v * CGFloat(h)
            if clock > 0.14 { takeOff(hurry: false) }
        case .fly(let hurry): fly(h, hurry)
        case .land:
            foot = Joint(home)
            hearth.pull(1, r: 0.14, d: 1, h)
            if clock > landing { go(.home) }
        }
        for i in flecks.indices.reversed() {
            flecks[i].age += h
            // Sparks are light: they float more than they fall.
            flecks[i].v = flecks[i].v * CGFloat(1 - 1.2 * h) + pt(0, 260) * CGFloat(h)
            flecks[i].p = flecks[i].p + flecks[i].v * CGFloat(h)
            if flecks[i].age >= flecks[i].life { flecks.remove(at: i) }
        }
    }

    /// From the tip of the licking tongue, at the pointer, never quite the same way.
    private mutating func throwSparks(_ pointer: PlayPointer) {
        let from = home + pt(side * 4, -21)
        for i in 0..<4 {
            let t = Double.random(in: 0.26...0.38, using: &dice)
            let to = pointer.p + pt(CGFloat.random(in: -5...5, using: &dice), CGFloat.random(in: -6...3, using: &dice))
            let v = (to - from) * CGFloat(1 / t) - pt(0, 130 * CGFloat(t))
            flecks.append(Fleck(p: from + pt(0, CGFloat(i) * 0.8), v: v, life: t + 0.12, size: [1.6, 1.1, 1.35, 0.9][i]))
        }
    }

    private mutating func dance(_ h: Double, _ pointer: PlayPointer) {
        let k = Int(clock / Self.hopTime), u = CGFloat((clock - Double(k) * Self.hopTime) / Self.hopTime)
        guard k < Self.hops else {
            foot = Joint(home)
            hearth.pull(1, r: 0.14, d: 1, h)
            if clock > Double(Self.hops) * Self.hopTime + 0.4 { go(.home) }
            return
        }
        if k != hop {
            hop = k
            face.push(.squash, speed: -1.6)
        }
        let last = k == Self.hops - 1, lean: CGFloat = (k % 2 == 0 ? side : -side) * (last ? 5 : 3)
        let up = 4 * u * (1 - u) * (last ? 10 : 6)
        foot = Joint(home + pt(lean * sin(.pi * u), -up))
        hearth.pull(up > 1.5 ? 0.45 : 1, r: 0.08, d: 1, h)
        if last, !thrown, u > 0.45 { thrown = true; throwSparks(pointer) }
    }

    // MARK: out

    private mutating func jump(_ pointer: PlayPointer) {
        if feintTo != nil {
            // Halfway, and up: far enough to be a leap, not so far that it reaches the pointer.
            let to = pointer.p - foot.p
            feintTo = foot.p + to * 0.45 + pt(0, -10)
        }
        let to = (feintTo ?? pointer.p) - foot.p, d = to.size
        flight = Double(clamp(0.2 + d / 650, 0.22, 0.46))
        // Off with a spring, higher than straight at it.
        foot.v = to.unit * (d / CGFloat(flight) * 0.8) + pt(0, -120 - d * 0.35)
        go(.leap)
        express([.wing: 0, .reach: -1.5, .squash: 0.1, .open: 1.15, .wide: 1, .smile: 0.8, .tint: 0.9])
        face.push(.squash, speed: 2.4)
    }

    private mutating func leap(_ h: Double, _ pointer: PlayPointer) {
        // It does not chase a pointer that has gone elsewhere.
        if (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || pointer.speed > 1700 { return takeOff(hurry: false) }
        hearth.pull(0, r: 0.1, d: 1, h)
        if let f = feintTo {
            // Changes its mind at the top: a wink, and home.
            foot.steer(to: f, arriving: pt(0, -40), left: flight - clock, most: 1300, h)
            if clock >= flight { takeOff(hurry: false) }
            return
        }
        foot.steer(to: pointer.p + pt(0, -0.5), arriving: pointer.v * 0.8 + pt(0, 150), left: flight - clock, most: 1300, h)
        if clock >= flight {
            let gap = (foot.p - pointer.p).size
            if gap < 14, pointer.speed < 1500, (pointer.p - home).size < PlayBrain.Limits.reach * 1.08 {
                caught = true
                fast = 0
                wick = Wick(life: Double.random(in: 1.7...2.3, using: &dice))
                go(.touch)
                express([.open: 0, .joy: 1, .smile: 1, .wing: 0.2, .tint: 1])
                face.push(.squash, speed: -2.6)
            } else {
                go(.miss)
                express([.open: 1.25, .wide: 1, .mouth: 0.45, .smile: -0.4])
            }
        }
    }

    /// A kiss on the tip: it lights, and the flame springs off it.
    private mutating func touch(_ h: Double, _ pointer: PlayPointer) {
        foot.pull(pointer.p + pt(0, -1), moving: pointer.v, r: 0.05, d: 0.9, h)
        if clock > 0.15 { takeOff(hurry: false) }
    }

    private mutating func takeOff(hurry: Bool) {
        let to = home - foot.p, d = to.size
        flight = hurry ? Double(clamp(0.13 + d / 1200, 0.14, 0.26)) : Double(clamp(0.28 + d / 540, 0.3, 0.62))
        landing = hurry ? 0.12 : 0.42
        if !hurry { foot.v = foot.v * 0.4 + pt(0, -150) }
        go(.fly(hurry: hurry))
        express([.wing: 0, .reach: -1, .squash: 0.08, .open: feintTo != nil ? 0 : 1.05, .joy: feintTo != nil ? 1 : 0, .wide: 0.4,
                 .smile: caught || feintTo != nil ? 1 : 0.2, .tint: 0.6])
    }

    private mutating func fly(_ h: Double, _ hurry: Bool) {
        hearth.pull(0, r: 0.1, d: 1, h)
        // Comes down onto its hearth from above.
        foot.steer(to: home, arriving: pt(0, hurry ? 60 : 110), left: flight - clock, most: 1400, h)
        if clock >= flight {
            foot = Joint(home)
            go(.land(hurry: hurry))
            express([:])
            face.push(.squash, speed: -2.4)
            face.push(.tail, speed: Double(clamp(-foot.v.x * 0.3, -60, 60)))
        }
    }

    // MARK: the wick

    private mutating func burn(_ h: Double, _ pointer: PlayPointer) {
        guard var w = wick else { return }
        w.age += h
        w.lean.pull(clamp(-pointer.v.x * 0.0018, -1, 1), r: 0.14, d: 0.55, h)
        if let o = w.out {
            w.out = o + h
            if o > w.smoke { wick = nil; return }
        } else {
            // A quick flick is a gust: a little fire needs less than a held catch to let go.
            fast = pointer.speed > 1400 ? fast + h : 0
            if fast > 0.03 || (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 { w.out = 0; w.blown = true } else if w.age >= w.life { w.out = 0 }
        }
        wick = w
    }
}
