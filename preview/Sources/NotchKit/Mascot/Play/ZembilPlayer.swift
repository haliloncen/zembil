import CoreGraphics
import Foundation

/// Zembil and a pointer that will not leave it alone. A basket on a rope fetches things: that is what it does to the pointer.
/// It rummages, comes up with a cherry and throws it at the pointer's tip, and the cherry bounces back into the basket; or it shuts
/// itself like a lid, peeps, lets the rope run in one go, snaps its rim shut on the pointer's tip and is carried along on its rope
/// until it lets go and hauls itself up again, hand over hand. In between it swings on its rope at the pointer and back,
/// laughing, or plays hide-and-seek: shut, the eyes over the rim on one side, shut, the other side, and up with a boo.
///
/// At home and while it throws it is its own drawing in the ear, moved by its channels; out on the long rope it is free: a knot
/// that swings from the rope's anchor above the screen, a tilt, and the rope's length.
struct ZembilPlayer: PlayBody {
    static let moves = [PlayMove(name: "toss", range: 0...130), PlayMove(name: "swing", range: 0...PlayBrain.Limits.reach),
                        PlayMove(name: "peek", range: 0...110), PlayMove(name: "snap", range: 16...PlayBrain.Limits.reach, leaves: true)]

    enum Phase: Equatable, Sendable {
        case home
        /// Rummages, throws the cherry and waits for it to come back. Stays in its ear.
        case toss
        /// A script in its ear (a swing, hide-and-seek) that lasts this long.
        case romp(seconds: Double)
        /// Shuts itself like a lid, then peeps.
        case shut
        /// Down the rope at the pointer, mouth open.
        case drop
        case hold(seconds: Double)
        /// Snapped on nothing.
        case miss
        /// Opens its mouth and lets the pointer go.
        case release
        case haul(hurry: Bool)
        /// Back in its ear: the swing dies away.
        case settle(hurry: Bool)
    }

    struct Cherry: Equatable, Sendable {
        enum Way: Equatable, Sendable { case held, out, back, home }
        var p: CGPoint
        var v = CGPoint.zero
        var way = Way.held
        var clock = 0.0
        var flight = 0.4
        var size: CGFloat = 0
        var opened = false
    }

    /// Where the thrown cherry hit the pointer.
    struct Bonk: Equatable, Sendable { var p: CGPoint; var age = 0.0 }

    private(set) var phase = Phase.home
    private(set) var clock = 0.0
    private(set) var caught = false
    var home = CGPoint.zero

    /// Out on the long rope.
    private(set) var isFree = false
    private(set) var knot = Joint(0, 0)
    /// Radians, as `ZembilArt.Hang` has it: positive turns the rim to the left of the knot.
    private(set) var tilt = Soft(0)
    private(set) var rope = Soft(0)
    private(set) var face: MascotRig
    private(set) var cherry: Cherry?
    private(set) var bonk: Bonk?
    private(set) var tip = CGPoint.zero
    private var gaze: (x: Soft, y: Soft)
    /// It looks into the basket rather than at the pointer.
    private var rummaging = false
    private let rest: MascotPose
    private var dice: MascotDice
    private var side: CGFloat = 1
    private var flight = 0.4
    private var fast = 0.0, still = 0.0
    private var reel: CGFloat = 0
    private var nextPull = 0.0
    private var lastSwing = 0.0
    private var thrown = false

    /// The rope's anchor above the screen's edge, from home: the ear's pivot (y -7 of its drawing).
    static let anchor = CGPoint(x: 0, y: -39)
    static let gravity: CGFloat = 1400
    /// Rope from the anchor to the knot at `reach` 0 (`ZembilArt.rest` plus the 7 points above the edge).
    static let ropeAtZero: CGFloat = 15

    init(pose: MascotPose, seed: UInt64) {
        rest = pose.with([.x: 0, .y: 0, .swing: 0, .rot: 0])
        face = MascotRig(base: pose)
        face.setBase(rest)
        gaze = (Soft(CGFloat(pose[.lookX])), Soft(CGFloat(pose[.lookY])))
        dice = MascotDice(seed: seed)
        rope = Soft(Self.ropeAtZero + CGFloat(rest[.reach]))
    }

    var isHome: Bool { phase == .home && cherry == nil }
    var doing: String { String("\(phase)".prefix { $0 != "(" }) }
    var anchor: CGPoint { home + Self.anchor }
    var homeRope: CGFloat { Self.ropeAtZero + CGFloat(rest[.reach]) }
    var homeKnot: CGPoint { anchor + pt(0, homeRope) }

    var pose: MascotPose {
        var p = face.pose
        p[.lookX] = Double(gaze.x.x)
        p[.lookY] = Double(gaze.y.x)
        return p
    }

    /// The basket as it hangs now, in its own drawing's units (the edge at y 32, home at x 0).
    private var hang: ZembilArt.Hang {
        if isFree {
            let k = knot.p - home
            return ZembilArt.hang(pose, knot: pt(k.x, k.y + 32), tilt: tilt.x)
        }
        return ZembilArt.hang(pose, MascotLook(), closes: ZembilArt.lid)
    }

    /// The middle of the rim, from where it is drawn.
    var rim: CGPoint { let r = hang.rim; return home + pt(r.x, r.y - 32) }

    var bounds: CGRect {
        let c = rim + pt(0, 3)
        return CGRect(x: c.x - 12.5, y: c.y - 11, width: 25, height: 22)
    }

    // MARK: orders

    mutating func begin(_ move: PlayMove, _ pointer: PlayPointer) {
        guard isHome else { return }
        caught = false
        tip = pointer.p
        let x = pointer.p.x - home.x
        side = abs(x) > 3 ? (x < 0 ? -1 : 1) : (Bool.random(using: &dice) ? 1 : -1)
        if move.name == "snap" {
            go(.shut)
            face.play(Self.shut(rope: rest[.reach]))
        } else if move.name == "swing" {
            go(.romp(seconds: 1.75))
            face.play(Self.swing(Double(side)))
        } else if move.name == "peek" {
            go(.romp(seconds: 2.45))
            face.play(Self.peek(Double(side), rope: rest[.reach]))
        } else {
            go(.toss)
            thrown = false
            rummaging = true
            cherry = Cherry(p: rim)
            face.play(Self.toss(Double(side), rope: rest[.reach]))
        }
    }

    mutating func comeHome(hurry: Bool) {
        if var c = cherry, c.way == .out || c.way == .held {
            // Whatever it was doing with it, it is back in the basket at once.
            c.way = .back
            c.clock = 0
            c.flight = 0.14
            cherry = c
        }
        switch phase {
        case .home: return
        case .toss, .shut, .romp:
            express([:])
            go(.settle(hurry: true))
        case .settle(let h): if hurry, !h { phase = .settle(hurry: true) }
        case .haul(let h) where h || !hurry: return
        default: haul(hurry: hurry)
        }
    }

    private mutating func go(_ p: Phase) {
        phase = p
        clock = 0
    }

    private mutating func express(_ changes: [MascotChannel: Double]) {
        face.play(MascotScript(rate: 60))
        face.setBase(rest.with(changes))
    }

    // MARK: scripts on the face

    /// Rummages in the basket, comes up with something, swings back away from the pointer and flings it.
    static func toss(_ s: Double, rope: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.rise: -4.8, .open: 0.7, .squash: -0.05], r: 0.16, d: 0.8)
        for (i, a) in [3.2, -3.2, 2.6, -1.8].enumerated() { k.at(0.1 + Double(i) * 0.09, [.rot: a], r: 0.08, d: 0.7) }
        k.at(0.46, [.rise: 1.4, .open: 1.1, .wide: 0.8, .rot: 0, .squash: 0.06], r: 0.15, d: 0.6)
        // Back, away from it...
        k.at(0.7, [.rot: -15 * s, .squash: -0.08, .reach: rope - 1.6, .open: 1.15], r: 0.16, d: 0.75)
        k.push(0.7, .swing, 32 * s)
        // ...and at it.
        k.at(throwAt, [.rot: 18 * s, .squash: 0.12, .reach: rope + 1.6, .mouth: 0.5, .wide: 1], r: 0.07, d: 0.55)
        k.push(throwAt, .swing, -78 * s)
        k.at(1.16, [.rot: 4 * s, .squash: nil, .mouth: nil], r: 0.2, d: 0.6)
        k.at(1.45, [.rot: nil, .reach: nil, .rise: 1.0], r: 0.3, d: 0.6)
        return k
    }

    static let throwAt = 0.96

    /// Shuts itself like a lid and is nothing but a basket; then the eyes come up over the pinched rim.
    static func shut(rope: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.rise: -6.8, .open: 0.35, .mouth: -0.55, .squash: -0.06, .reach: rope - 1.4], r: 0.18, d: 0.85)
        // Lids low, pupils on the pointer: is it still there?
        k.at(0.6, [.rise: -1.5, .open: 0.72, .wide: 0.3, .mouth: -0.42], r: 0.12, d: 0.8)
        return k
    }

    static let peeped = 0.92

    /// Laughing, it swings at the pointer and back, higher each time.
    static func swing(_ s: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.open: 0, .joy: 1, .rise: 1.2, .mouth: 0.4], r: 0.12)
        for (i, t) in [0.0, 0.36, 0.72, 1.08].enumerated() {
            let d = i % 2 == 0 ? s : -s
            k.push(t, .swing, -(34 + 10 * Double(i)) * d)
            k.at(t, [.rot: 7 * d], r: 0.16, d: 0.6)
        }
        k.at(1.4, [.rot: nil, .mouth: nil], r: 0.3, d: 0.6)
        k.at(1.7, [.open: nil, .joy: nil, .rise: nil])
        return k
    }

    /// Hide-and-seek: shut, the eyes over the rim away from the pointer, shut, the eyes on its side, and up: boo.
    static func peek(_ s: Double, rope: Double) -> MascotScript {
        var k = MascotScript(rate: 60)
        k.at(0, [.rise: -6.8, .open: 0.35, .mouth: -0.55, .squash: -0.06, .reach: rope - 1.4], r: 0.16, d: 0.85)
        k.at(0.55, [.rise: -1.6, .open: 0.75, .rot: -8 * s, .mouth: -0.42], r: 0.12, d: 0.8)
        k.at(0.95, [.rise: -6.8, .open: 0.35, .rot: 0], r: 0.12, d: 0.85)
        k.at(1.35, [.rise: -1.6, .open: 0.75, .rot: 8 * s], r: 0.12, d: 0.8)
        k.at(1.7, [.rise: 1.6, .open: 1.15, .wide: 1, .mouth: 0.7, .rot: 0, .squash: 0.1, .reach: rope + 1.5], r: 0.1, d: 0.55)
        k.push(1.7, .swing, -30 * s)
        k.at(2.0, [.open: 0, .joy: 1, .mouth: 0.3, .squash: nil, .reach: nil], r: 0.15)
        k.at(2.35, [.rise: nil, .mouth: nil, .wide: nil, .open: nil, .joy: nil])
        return k
    }

    // MARK: time

    mutating func step(_ dt: Double, _ pointer: PlayPointer) {
        tip = pointer.p
        var left = min(dt, 0.05)
        while left > 1e-6 {
            let h = min(1.0 / 240, left)
            left -= h
            clock += h
            tick(h, pointer)
            fling(h, pointer)
            look(h, pointer)
        }
        face.step(dt)
    }

    private mutating func look(_ h: Double, _ pointer: PlayPointer) {
        var to = CGPoint(x: 0, y: 1)
        if !rummaging {
            let target = cherry.map { $0.way == .out || $0.way == .back ? $0.p : pointer.p } ?? pointer.p
            let d = target - (rim + pt(0, -3)), n = max(24, d.size)
            to = pt(clamp(d.x / n * 1.2, -1, 1), clamp(d.y / n * 1.2, -1, 1))
        }
        gaze.x.pull(to.x, r: 0.11, d: 0.95, h)
        gaze.y.pull(to.y, r: 0.11, d: 0.95, h)
    }

    private mutating func tick(_ h: Double, _ pointer: PlayPointer) {
        switch phase {
        case .home: break
        case .toss:
            if clock > 0.5 { rummaging = false }
            if cherry == nil, clock > 1.5 { express([:]); go(.settle(hurry: false)) }
        case .romp(let seconds):
            if clock > seconds { express([:]); go(.settle(hurry: false)) }
        case .shut:
            if clock >= Self.peeped { drop(pointer) }
        case .drop: dropping(h, pointer)
        case .hold(let seconds): hold(h, pointer, seconds)
        case .miss, .release:
            swingFree(h, length: rope.x, drag: 2)
            if clock > (phase == .miss ? 0.42 : 0.16) { haul(hurry: false) }
        case .haul(let hurry): hauling(h, hurry)
        case .settle(let hurry): settle(h, hurry)
        }
    }

    // MARK: the cherry

    private mutating func fling(_ h: Double, _ pointer: PlayPointer) {
        if var b = bonk { b.age += h; bonk = b.age > 0.3 ? nil : b }
        guard var c = cherry else { return }
        c.clock += h
        switch c.way {
        case .held:
            // Comes up with the eyes and sits on the rim, on the side it will be thrown to.
            c.size = clamp(CGFloat((clock - 0.42) / 0.14))
            let t = hang.tilt, o = pt(side * 3.6, -1.9)
            c.p = rim + pt(o.x * cos(t) - o.y * sin(t), o.x * sin(t) + o.y * cos(t))
            if phase == .toss, clock >= Self.throwAt + 0.02 {
                let to = pointer.p - c.p, d = to.size
                c.way = .out
                c.clock = 0
                c.flight = Double(clamp(0.34 + d / 520, 0.34, 0.62))
                c.v = to.unit * (d / CGFloat(c.flight) * 0.7) + pt(0, -150 - d * 0.3)
            }
        case .out:
            let gone = (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || pointer.speed > 1700
            if gone { comeBack(&c, bounced: false); break }
            var j = Joint(c.p); j.v = c.v
            j.steer(to: pointer.p, arriving: pointer.v * 0.6 + pt(0, 170), left: c.flight - c.clock, most: 1200, h)
            c.p = j.p; c.v = j.v
            if c.clock >= c.flight {
                let hit = (c.p - pointer.p).size < 9
                if hit { bonk = Bonk(p: pointer.p) }
                comeBack(&c, bounced: hit)
            }
        case .back:
            var j = Joint(c.p); j.v = c.v
            j.steer(to: rim + pt(0, -0.5), arriving: pt(0, 150), left: c.flight - c.clock, most: 1300, h)
            c.p = j.p; c.v = j.v
            if !c.opened, c.clock > c.flight - 0.26, phase == .toss {
                // Mouth open to catch it.
                c.opened = true
                express([.mouth: 0.95, .open: 1.18, .wide: 1, .rise: 1.6])
            }
            if c.clock >= c.flight {
                c.way = .home
                c.clock = 0
                if phase == .toss {
                    express([.open: 0, .joy: 1, .rise: 0.9, .mouth: -0.15])
                    face.push(.squash, speed: -1.8)
                    face.push(.swing, speed: Double(clamp(c.v.x * 0.12, -40, 40)))
                }
            }
        case .home:
            c.p = rim
            c.size = max(0, 1 - CGFloat(c.clock / 0.09))
            if c.clock > 0.09 {
                cherry = nil
                if phase == .toss { clock = min(clock, 1.0) }
                return
            }
        }
        cherry = c
    }

    /// Back up into the basket: off the pointer in a little bounce, or straight back when it was not there to be hit.
    private mutating func comeBack(_ c: inout Cherry, bounced: Bool) {
        let d = (rim - c.p).size
        c.way = .back
        c.clock = 0
        c.flight = Double(clamp(0.36 + d / 600, 0.38, 0.62))
        c.v = bounced ? pt(-c.v.x * 0.3, -240 - d * 0.6) : c.v * 0.3 + pt(0, -180)
    }

    // MARK: out on the rope

    /// The angle of the rope from the plumb line, positive when the knot is right of the anchor.
    private func swingAngle(_ k: CGPoint) -> CGFloat { atan2(k.x - anchor.x, k.y - anchor.y) }

    /// From the knot to the rim at `t`, out of the ear.
    private func reachOfRim(_ t: CGFloat) -> CGPoint { pt(-sin(t), cos(t)) * (ZembilArt.arch * CGFloat(1 + face.pose[.squash])) }

    private mutating func drop(_ pointer: PlayPointer) {
        // From the ear's drawing to the free basket, exactly where it hangs now.
        let g = hang
        knot = Joint(home + pt(g.knot.x, g.knot.y - 32))
        tilt = Soft(g.tilt)
        rope = Soft((knot.p - anchor).size)
        isFree = true
        let to = pointer.p - knot.p, d = to.size
        flight = Double(clamp(0.26 + d / 700, 0.28, 0.52))
        go(.drop)
        express([.mouth: 1.25, .rise: 1.4, .open: 1.2, .wide: 1, .squash: 0.08])
    }

    private mutating func dropping(_ h: Double, _ pointer: PlayPointer) {
        if (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || pointer.speed > 1700 { return haul(hurry: false) }
        let goal = pointer.p - reachOfRim(-swingAngle(pointer.p)) + pt(0, -0.5)
        knot.steer(to: goal, arriving: pointer.v * 0.8 + pt(0, 60), left: flight - clock, most: 1500, h)
        lean(h, r: 0.13)
        rope = Soft((knot.p - anchor).size)
        if clock >= flight {
            let gap = (knot.p + reachOfRim(tilt.x) - pointer.p).size
            var snap = MascotScript(rate: 60)
            snap.at(0, [.mouth: -0.32, .rise: 0.5], r: 0.05, d: 0.9)
            if gap < 14, pointer.speed < 1500, (pointer.p - home).size < PlayBrain.Limits.reach * 1.08 {
                caught = true
                fast = 0
                still = 0
                snap.at(0, [.open: 0, .joy: 1, .wide: 0, .squash: -0.12], r: 0.08)
                snap.at(0.12, [.squash: 0.02], r: 0.14, d: 0.6)
                go(.hold(seconds: Double.random(in: 1.6...2.4, using: &dice)))
            } else {
                snap.at(0.1, [.open: 1.25, .wide: 1, .squash: 0], r: 0.1)
                go(.miss)
            }
            face.setBase(rest.with([.mouth: -0.32, .rise: 0.5]))
            face.play(snap)
        }
    }

    /// The basket hangs from its knot and leans after it.
    private mutating func lean(_ h: Double, r: Double) {
        tilt.pull(-swingAngle(knot.p) + clamp(knot.v.x * 0.0011, -0.45, 0.45), r: r, d: 0.6, h)
    }

    private mutating func hold(_ h: Double, _ pointer: PlayPointer, _ seconds: Double) {
        // A shake of the head, as a dog does with what it has got.
        let shake = clock < 0.5 ? 0.24 * sin(clock * 2 * .pi * 5.5) * (1 - clock / 0.5) : 0
        tilt.pull(-swingAngle(knot.p) + clamp(knot.v.x * 0.0011, -0.45, 0.45) + CGFloat(shake), r: 0.1, d: 0.6, h)
        knot.pull(pointer.p - reachOfRim(tilt.x) + pt(0, -0.5), moving: pointer.v, r: 0.09, d: 0.74, h)
        rope = Soft((knot.p - anchor).size)
        fast = pointer.speed > 1700 ? fast + h : 0
        still = pointer.speed < 30 ? still + h : 0
        let gap = (knot.p + reachOfRim(tilt.x) - pointer.p).size
        if fast > 0.05 || gap > 26 || (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || clock >= seconds || still > 1.3 {
            go(.release)
            express([.mouth: 0.9, .open: 1.1, .wide: 0.6, .rise: 1.2])
        }
    }

    private mutating func swingFree(_ h: Double, length: CGFloat, drag: CGFloat) {
        knot.hang(from: anchor, moving: .zero, length: length, gravity: Self.gravity, drag: drag, r: 0.05, d: 0.8, h)
        lean(h, r: 0.12)
    }

    private mutating func haul(hurry: Bool) {
        reel = rope.x
        nextPull = 0.05
        flight = Double(clamp(0.16 + (knot.p - homeKnot).size / 1400, 0.16, 0.3))
        go(.haul(hurry: hurry))
        express([.open: 1.05, .rise: 0.8, .mouth: caught ? -0.1 : 0, .joy: 0, .smile: 0])
    }

    private mutating func hauling(_ h: Double, _ hurry: Bool) {
        if hurry {
            // Straight up, no swinging about.
            knot.steer(to: homeKnot, arriving: .zero, left: flight - clock, most: 1800, h)
            lean(h, r: 0.08)
            rope = Soft((knot.p - anchor).size)
            if clock >= flight { settleIn(hurry: true) }
            return
        }
        // Hand over hand: a pull, a rest while it swings.
        if clock >= nextPull, reel > homeRope {
            reel = max(homeRope, reel - 22)
            nextPull = clock + 0.2
        }
        rope.pull(reel, r: 0.12, d: 0.9, h)
        let near = clamp(1 - (rope.x - homeRope) / 45)
        swingFree(h, length: rope.x, drag: 2 + 26 * near)
        if near > 0.9 {
            // The last bit: into its place.
            knot.pull(homeKnot, moving: .zero, r: 0.16, d: 0.8, h)
        }
        if reel <= homeRope, (knot.p - homeKnot).size < 1.6, knot.v.size < 40 { settleIn(hurry: false) }
        if clock > 4 { haul(hurry: true) }
    }

    /// From the free basket back to the ear's drawing, swing and all.
    private mutating func settleIn(hurry: Bool) {
        let d = knot.p - anchor, r = max(1, d.size), s = asin(clamp(-d.x / r, -1, 1))
        let speed = knot.v.dot(pt(-cos(s), -sin(s))) / r * 180 / .pi
        var p = face.pose
        p[.swing] = Double(s * 180 / .pi)
        p[.tip] = Double(tilt.x * 180 / .pi) - p[.rot]
        p[.slosh] = p[.tip]
        p[.reach] = Double(r - Self.ropeAtZero) - p[.y]
        p[.heave] = p[.reach]
        face = MascotRig(base: p)
        face.setBase(rest)
        face.push(.swing, speed: Double(speed))
        isFree = false
        lastSwing = p[.swing]
        go(.settle(hurry: hurry))
    }

    private mutating func settle(_ h: Double, _ hurry: Bool) {
        let s = face.pose[.swing], v = (s - lastSwing) / h
        lastSwing = s
        if (hurry && clock > 0.1) || clock > 1.7 || (clock > 0.25 && abs(s) < 1.5 && abs(v) < 20 && cherry == nil) {
            if cherry == nil || hurry { go(.home) }
        }
    }
}
