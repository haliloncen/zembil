import CoreGraphics
import Foundation

/// The bat and a pointer that does not leave it alone. It throws its wings open at it and calls; or it swings on its feet towards
/// it and back like on a trapeze; or it drops off the edge and loops round it once or twice and is home again before the
/// pointer knows; or it drops off, flies around it and hangs itself upside down from it, as from any other good edge, until it
/// is carried too fast or has slept enough.
struct BatPlayer: PlayBody {
    static let moves = [PlayMove(name: "boo", range: 0...95), PlayMove(name: "swing", range: 0...PlayBrain.Limits.reach),
                        PlayMove(name: "loop", range: 20...PlayBrain.Limits.reach, leaves: true),
                        PlayMove(name: "perch", range: 0...PlayBrain.Limits.reach, leaves: true)]

    enum Phase: Equatable, Sendable {
        case home
        case boo
        /// On its feet at home, swinging towards the pointer and back.
        case swing
        /// Lets go and falls until the wings carry.
        case drop
        case circle
        case hang(seconds: Double)
        case fly(hurry: Bool)
        /// The feet have the edge again.
        case land
    }

    private(set) var phase = Phase.home
    private(set) var clock = 0.0
    private(set) var caught = false
    var home = CGPoint.zero

    /// The middle of the body. At home it is where the figure's own drawing has it.
    private(set) var core = Joint(0, rest)
    /// Degrees, not wrapped around: 0 and 360 hang, 180 is upright.
    private(set) var turn = Soft(0)
    private(set) var spread = Soft(0)
    private(set) var tuck = Soft(0)
    /// Where it has just flown.
    private(set) var trail: [CGPoint] = []
    private(set) var face: MascotRig
    /// Units it is pulled up behind the edge; it comes out from there.
    private(set) var lifted = Soft(0)
    private var beat = 0.0
    private var effort = Soft(0)
    private var dice: MascotDice

    private var flight = 0.6
    private var bearing: CGFloat = 0, round: CGFloat = 1, distance: CGFloat = 60
    private var upright: CGFloat = 180
    private var fast = 0.0, still = 0.0, landing = 0.55
    private var booed = false
    /// Only round it, no hanging on.
    private var passing = false
    private var swingSide: CGFloat = 1

    static let rest = BatFigure.middle * 0.95
    static let gravity: CGFloat = 1700
    /// Where the feet go: the lower end of the arrow.
    static let hook = pt(5.5, 12.5)

    init(pose: MascotPose, seed: UInt64) {
        face = MascotRig(base: pose)
        dice = MascotDice(seed: seed)
    }

    var isHome: Bool { phase == .home }
    /// It holds on to its own edge: the figure hangs as always, and what it does are its usual channels.
    var isHooked: Bool { switch phase { case .home, .boo, .swing, .land: return true; default: return false } }
    var doing: String { String("\(phase)".prefix { $0 != "(" }) }

    /// The channels, with the wings as they beat right now.
    var pose: MascotPose {
        var p = face.pose
        guard !isHooked || spread.x > 0.02 else { return p }
        let swing = Double(effort.x) * sin(beat)
        p[.wing] = p[.wing] + Double(spread.x)
        p[.flap] = p[.flap] + swing
        p[.curl] = p[.curl] + Double(effort.x) * 1.25 * sin(beat - 0.95)
        return p
    }

    var bounds: CGRect {
        let r: CGFloat = 10 + 12 * clamp(spread.x)
        return CGRect(x: core.p.x - r, y: core.p.y - max(11, r * 0.8), width: 2 * r, height: 2 * max(11, r * 0.8))
    }

    // MARK: orders

    /// It was pulled up behind the edge when the move began.
    mutating func start(lifted l: CGFloat) { lifted = Soft(l) }

    mutating func begin(_ move: PlayMove, _ pointer: PlayPointer) {
        guard isHome else { return }
        caught = false
        booed = false
        passing = move.name == "loop"
        if move.name == "swing" {
            swingSide = pointer.p.x < home.x ? -1 : 1
            go(.swing)
            look([.open: 0, .joy: 1, .mouth: 0.35, .earL: 10, .earR: 10])
        } else if move.name == "perch" || passing {
            let d = core.p - (pointer.p + Self.hook)
            distance = max(30, d.size)
            bearing = d.degrees
            // The first half turn and the circle go the same way round.
            round = d.x < 0 ? 1 : -1
            // From behind the edge it lets itself fall out.
            core = Joint(home + pt(0, Self.rest - lifted.x))
            lifted = Soft(0)
            go(.drop)
            look([.open: 1, .wide: 0.5, .reach: 0, .earL: 8, .earR: 8])
            face.push(.squash, speed: -1.4)
        } else {
            go(.boo)
            look([.open: 0.55, .reach: -0.9, .earL: -14, .earR: -14, .squash: -0.12])
        }
    }

    mutating func comeHome(hurry: Bool) {
        switch phase {
        case .home, .land: return
        case .boo, .swing: landing = hurry ? 0.2 : 0.55; go(.land); look([:])
        case .fly(let h) where h || !hurry: return
        default: takeOff(hurry: hurry)
        }
    }

    private mutating func go(_ p: Phase) {
        phase = p
        clock = 0
    }

    private static let awake: [MascotChannel: Double] = [.open: 1, .earL: 2, .earR: 2]

    private mutating func look(_ changes: [MascotChannel: Double]) {
        var b = MascotMoves.pose(.idle, .bat).with(Self.awake).with(changes)
        b[.lookX] = face.base[.lookX]
        b[.lookY] = face.base[.lookY]
        face.setBase(b)
    }

    // MARK: time

    mutating func step(_ dt: Double, _ pointer: PlayPointer) {
        gaze(pointer)
        var left = min(dt, 0.05)
        while left > 1e-6 {
            let h = min(1.0 / 240, left)
            left -= h
            clock += h
            beat += h * 2 * .pi * 9.5
            tick(h, pointer)
        }
        face.step(dt)
        if isFlying { trail.append(core.p); if trail.count > 13 { trail.removeFirst() } } else if !trail.isEmpty { trail.removeFirst(min(2, trail.count)) }
    }

    private var isFlying: Bool { switch phase { case .circle, .fly: return true; default: return false } }

    /// Its eyes sit in a head that may be upside down either way.
    private mutating func gaze(_ pointer: PlayPointer) {
        var d = pointer.p + pt(4, 8) - (core.p + pt(0, 3))
        if case .fly = phase { d = home - core.p }
        let a = -(turn.x + CGFloat(face.pose[.rot] + face.pose[.nod])) * .pi / 180, n = max(26, d.size)
        let q = pt(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)) * (1.2 / n)
        var b = face.base
        let x = Double(clamp(q.x, -1, 1)), y = Double(clamp(q.y, -1, 1))
        guard abs(b[.lookX] - x) + abs(b[.lookY] - y) > 0.05 else { return }
        b[.lookX] = x
        b[.lookY] = y
        face.setBase(b)
    }

    private mutating func tick(_ h: Double, _ pointer: PlayPointer) {
        switch phase {
        case .home:
            lifted.pull(0, r: 0.2, d: 0.9, h)
            spread.pull(0, r: 0.3, d: 0.8, h); effort.pull(0, r: 0.1, d: 1, h)
            core = Joint(home + pt(0, Self.rest))
            turn = Soft(0)
            tuck = Soft(0)
        case .boo: boo(h, pointer)
        case .swing: swing(h)
        case .drop: drop(h, pointer)
        case .circle: circle(h, pointer)
        case .hang(let seconds): hang(h, pointer, seconds)
        case .fly(let hurry): fly(h, hurry)
        case .land: land(h)
        }
    }

    // MARK: wings at it

    private mutating func boo(_ h: Double, _ pointer: PlayPointer) {
        // Out from behind the edge in one go.
        lifted.pull(0, r: 0.13, d: 0.75, h)
        let side = clamp((pointer.p.x + 4 - home.x) / 24, -1, 1)
        if clock < 0.24 {
            // Smaller first, and a little away.
            spread.pull(-0.1, r: 0.16, d: 0.8, h)
        } else if clock < 0.92 {
            spread.pull(1.12, r: 0.13, d: 0.55, h)
            effort.pull(clock > 0.34 ? 24 : 0, r: 0.10, d: 1, h)
            if !booed {
                booed = true
                // Towards it, as large as it gets, with everything it has in its mouth.
                look([.open: 1.12, .wide: 1.2, .mouth: 1, .y: 3.5, .rot: -Double(side) * 15, .nod: -Double(side) * 6, .earL: 14, .earR: 14, .reach: 1.4])
                face.push(.squash, speed: 2.6)
                face.run(side < 0 ? .echoL : .echoR, seconds: 1.0)
                if abs(side) < 0.4 { face.run(side < 0 ? .echoR : .echoL, seconds: 1.0) }
            }
        } else {
            spread.pull(clock < 1.15 ? 0.3 : 0, r: 0.26, d: 0.7, h)
            effort.pull(0, r: 0.12, d: 1, h)
            if booed { booed = false; look([.open: 0.75, .earL: -4, .earR: -4]); face.push(.rot, speed: Double(side) * 60) }
            if clock > 1.5 { go(.home) }
        }
        core = Joint(home + pt(0, Self.rest))
    }

    // MARK: a swing

    private static let pushes = [0.04, 0.4, 0.76, 1.12]

    /// Four pushes, each a little bigger, towards the pointer and back; the wings help at the top of each.
    private mutating func swing(_ h: Double) {
        lifted.pull(0, r: 0.13, d: 0.75, h)
        core = Joint(home + pt(0, Self.rest))
        for (k, t) in Self.pushes.enumerated() where clock - h < t && clock >= t {
            let toward = k % 2 == 0 ? swingSide : -swingSide
            face.push(.rot, speed: -Double(toward) * (130 + 40 * Double(k)))
        }
        let top = Self.pushes.contains { clock > $0 + 0.12 && clock < $0 + 0.26 }
        spread.pull(top ? 0.5 : 0.08, r: 0.18, d: 0.7, h)
        effort.pull(top ? 16 : 0, r: 0.12, d: 1, h)
        if clock > 1.5, face.base[.joy] > 0.5 { look([.open: 0.8, .earL: 4, .earR: 4]) }
        if clock > 1.9 { go(.home) }
    }

    // MARK: out

    private mutating func drop(_ h: Double, _ pointer: PlayPointer) {
        if clock < 0.10 {
            // A short crouch against the edge.
            spread.pull(0.12, r: 0.1, d: 0.8, h)
            return
        }
        core.v = core.v + pt(round * 160, 1100) * CGFloat(h)
        core.p = core.p + core.v * CGFloat(h)
        spread.pull(0.95, r: 0.15, d: 0.7, h)
        tuck.pull(1, r: 0.16, d: 1, h)
        turn.pull(round * 120, r: 0.36, d: 0.9, h)
        effort.pull(18, r: 0.1, d: 1, h)
        if clock >= 0.24 {
            let d = core.p - (pointer.p + Self.hook)
            bearing = d.degrees
            distance = d.size
            upright = round * 180
            flight = passing ? 1.7 : 1.25
            go(.circle)
            look([.open: 1, .wide: 0.7, .earL: 10, .earR: 10])
        }
    }

    /// Once around it, closer and closer, and in from below.
    private mutating func circle(_ h: Double, _ pointer: PlayPointer) {
        // It does not follow a pointer that has gone elsewhere.
        if (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || pointer.speed > 1700 { return takeOff(hurry: false) }
        let u = CGFloat(min(1, clock / flight)), s = u * u * (3 - 2 * u)
        // Ends straight below, where a bat has to be to hang from something.
        var way = (90 - bearing).truncatingRemainder(dividingBy: 360)
        // Only passing, once round it at the least and out again at a little distance.
        let least: CGFloat = passing ? 400 : 250
        if round > 0 { while way < least { way += 360 } } else { while way > -least { way -= 360 } }
        let near: CGFloat = passing ? 30 : 25, end = passing ? 30 : Self.rest + 2
        func place(_ u: CGFloat) -> CGPoint {
            let s = u * u * (3 - 2 * u), r = u < 0.3 ? lerp(min(distance, 40), near, sin(u / 0.3 * .pi / 2)) : lerp(near, end, pow((u - 0.3) / 0.7, 3))
            let q = CGPoint.direction(bearing + way * s)
            return pt(q.x * r * 1.15, q.y * r * 0.8)
        }
        var goal = pointer.p + Self.hook + place(u)
        // The top of the screen is the end of the sky.
        goal.y = max(goal.y, home.y - 24)
        let along = (place(min(1, u + 0.01)) - place(u)) * CGFloat(1 / (0.01 * flight))
        core.pull(goal, moving: pointer.v * 0.8 + along, r: 0.15, d: 0.85, h)
        core.v = core.v.limited(1000)
        // Wingbeats lift it a little each time.
        core.p.y -= CGFloat(cos(beat)) * 0.10 * (1 - u)
        let hooking = u > 0.80 && !passing
        turn.pull(hooking ? round * 360 : upright + clamp(core.v.x * 0.07, -32, 32), r: hooking ? 0.24 : 0.22, d: 0.85, h)
        spread.pull(hooking ? 0.7 : 1, r: 0.16, d: 0.7, h)
        effort.pull(hooking ? 16 : 30 - 12 * s, r: 0.12, d: 1, h)
        tuck.pull(u > 0.86 && !passing ? 0 : 1, r: 0.12, d: 1, h)
        if clock >= flight, passing { return takeOff(hurry: false) }
        if clock >= flight {
            let gap = (core.p - pt(0, Self.rest) - pointer.p - Self.hook).size
            if gap < 20, pointer.speed < 1400, (pointer.p - home).size < PlayBrain.Limits.reach * 1.08 {
                caught = true
                fast = 0
                still = 0
                core.v = core.v * 0.5
                go(.hang(seconds: Double.random(in: 1.8...2.6, using: &dice)))
                look([.open: 1, .joy: 1, .earL: -6, .earR: -6, .reach: 0.3])
                face.push(.squash, speed: 1.6)
            } else { takeOff(hurry: false) }
        }
    }

    /// Its own little edge, which moves.
    private mutating func hang(_ h: Double, _ pointer: PlayPointer, _ seconds: Double) {
        let hold = pointer.p + Self.hook
        core.hang(from: hold, moving: pointer.v, length: Self.rest, gravity: Self.gravity, drag: 4.5, r: 0.07, d: 0.8, h)
        let d = core.p - hold
        turn.pull(round * 360 + d.degrees - 90, r: 0.07, d: 0.9, h)
        // In a draught the wings come loose; otherwise it wraps itself up.
        let wind = clamp((pointer.speed - 260) / 900, 0, 0.8)
        spread.pull(clock < 0.16 ? 0.4 : wind, r: 0.28, d: 0.6, h)
        effort.pull(wind * 22, r: 0.14, d: 1, h)
        tuck.pull(0, r: 0.1, d: 1, h)
        fast = pointer.speed > 1700 ? fast + h : 0
        still = pointer.speed < 30 ? still + h : 0
        // On a pointer that rests it dozes off for a moment, then it has had that.
        if still > 0.5, face.base[.joy] > 0.5 { look([.open: 0, .joy: 0, .earL: -10, .earR: -10, .reach: 0.3]) }
        if fast > 0.05 || d.size > 30 || (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 || clock >= seconds || still > 1.3 { takeOff(hurry: false) }
    }

    private mutating func takeOff(hurry: Bool) {
        let to = home + pt(0, Self.rest) - core.p, d = to.size
        // What the pointer gave it stays with the pointer.
        core.v = core.v.limited(hurry ? 600 : 260)
        landing = hurry ? 0.2 : 0.55
        flight = hurry ? Double(clamp(0.14 + d / 1000, 0.16, 0.30)) : Double(clamp(0.46 + d / 420, 0.5, 0.85))
        // Half a turn to be upright in the air; the second half is for the edge.
        upright = (turn.x / 360).rounded() * 360 + (to.x < 0 ? -180 : 180)
        go(.fly(hurry: hurry))
        look([.open: 1, .wide: 0.4, .earL: 8, .earR: 8])
    }

    private mutating func fly(_ h: Double, _ hurry: Bool) {
        let left = flight - clock, end = home + pt(0, Self.rest + 1)
        let side: CGFloat = upright > turn.x ? 1 : -1
        if !hurry, clock < 0.11 {
            // Lets go: it falls before the wings have air.
            core.v = core.v + pt(0, 1000) * CGFloat(h)
            core.p = core.p + core.v * CGFloat(h)
        } else {
            // Comes up from below.
            core.steer(to: end, arriving: pt(0, -110), left: left, most: 1300, h)
        }
        if !hurry { core.p.y -= CGFloat(cos(beat)) * 0.10 }
        let turnsOver = left < (hurry ? 0.12 : 0.24)
        turn.pull(hurry ? (turn.x / 360).rounded() * 360 : turnsOver ? upright + (upright > 0 ? 180 : -180) : upright + clamp(core.v.x * 0.06, -30, 30), r: turnsOver ? 0.20 : 0.26, d: 0.88, h)
        _ = side
        spread.pull(turnsOver ? 0.6 : 1, r: 0.14, d: 0.7, h)
        effort.pull(turnsOver ? 14 : 32, r: 0.10, d: 1, h)
        tuck.pull(turnsOver ? 0 : 1, r: 0.12, d: 1, h)
        if clock >= flight {
            // The feet have it; what is left of the speed goes into the swing.
            let tilt = turn.x - (turn.x / 360).rounded() * 360
            let carry = Double(clamp(-core.v.x * 0.5, -150, 150))
            go(.land)
            look([.joy: 0])
            face.shift(.rot, by: Double(clamp(tilt, -60, 60)))
            face.push(.rot, speed: carry)
            face.push(.squash, speed: 1.8)
            core = Joint(home + pt(0, Self.rest))
            turn = Soft(0)
        }
    }

    private mutating func land(_ h: Double) {
        lifted.pull(0, r: 0.2, d: 0.9, h)
        core = Joint(home + pt(0, Self.rest))
        turn = Soft(0)
        tuck.pull(0, r: 0.1, d: 1, h)
        spread.pull(clock < 0.12 ? 0.5 : 0, r: 0.26, d: 0.7, h)
        effort.pull(0, r: 0.14, d: 1, h)
        if clock > landing { go(.home) }
    }
}
