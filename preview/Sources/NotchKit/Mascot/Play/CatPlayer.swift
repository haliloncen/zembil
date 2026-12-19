import CoreGraphics
import Foundation

/// Tekir with his whole body: what he does to a pointer that does not leave him alone. He slaps at it, or boxes it with both paws
/// in turn, or crouches and wiggles as if to jump and only bounces up on the spot to see whether it flinches; or he crouches,
/// wiggles, jumps, holds on with both paws and is carried along, then springs back, catches the edge and pulls himself up.
struct CatPlayer: PlayBody {
    static let moves = [PlayMove(name: "swat", range: 0...78), PlayMove(name: "flurry", range: 0...60), PlayMove(name: "feint", range: 0...PlayBrain.Limits.reach),
                        PlayMove(name: "pounce", range: 14...PlayBrain.Limits.reach, leaves: true)]

    enum Phase: Equatable, Sendable {
        case home
        /// `side`: the paw, 1 right. `hits` left to do.
        case swat(side: CGFloat, hits: Int)
        case crouch
        /// After a feint: back into its place, pleased with itself.
        case settle
        case leap
        case hang(seconds: Double)
        /// Draws itself together under the pointer before it springs back.
        case gather
        case miss
        case fly(hurry: Bool)
        case ledge(hurry: Bool)
        case climb(hurry: Bool)
    }

    private(set) var phase = Phase.home
    private(set) var clock = 0.0
    private(set) var caught = false
    var home = CGPoint.zero

    // The body.
    private(set) var chest = Joint(-1.2, -5.4), hip = Joint(8.1, -8.9), head = Joint(0, -8.8)
    private(set) var hands = [Joint(-6.6, 1.1), Joint(6.6, 1.1)], feet = [Joint(4, -3.5), Joint(11.5, -3.5)]
    private(set) var tail: [Joint]
    private(set) var turn = Soft(0)
    private(set) var chestSize = Soft(5), hipSize = Soft(8.3)
    /// It shows its belly (hanging), 0...1.
    private(set) var belly = Soft(0)
    /// The paws are in front of the face.
    private(set) var pawsInFront = [false, false]
    private(set) var feetInFront = false
    /// Where a striking paw has just been.
    private(set) var smear: [CGPoint] = []
    private(set) var face: MascotRig
    private var dice: MascotDice

    private var flight = 0.3
    private var launch = CGPoint.zero
    private var flank: CGFloat = 1
    private var lastSide: CGFloat = 0
    private var fast = 0.0
    private var striking = false
    private var nod = 0.0
    /// The paws take turns (a flurry).
    private var boxing = false
    /// It only pretends to jump.
    private var feinting = false

    static let gravity: CGFloat = 2300
    static let tailLength: CGFloat = 19.4

    init(pose: MascotPose, seed: UInt64) {
        face = MascotRig(base: pose)
        dice = MascotDice(seed: seed)
        tail = []
        let x = CGFloat(pose[.x]), y = CGFloat(pose[.y])
        head = Joint(x, -8.8 + y)
        turn = Soft(CGFloat(pose[.rot]))
        tail = Self.tail(from: hip.p + Self.rump, 78, 4.4, -7.2, floor: 9.5).map { Joint($0) }
    }

    var isHome: Bool { phase == .home }
    var pose: MascotPose { face.pose }
    var doing: String { String("\(phase)".prefix { $0 != "(" }) }

    var bounds: CGRect {
        var b = CGRect(x: head.p.x - 12, y: head.p.y - 14, width: 24, height: 22)
        for j in hands + feet + tail { b = b.union(CGRect(x: j.p.x - 3.6, y: j.p.y - 3.6, width: 7.2, height: 7.2)) }
        b = b.union(CGRect(x: chest.p.x - chestSize.x, y: chest.p.y - chestSize.x, width: 2 * chestSize.x, height: 2 * chestSize.x))
        return b.union(CGRect(x: hip.p.x - hipSize.x, y: hip.p.y - hipSize.x, width: 2 * hipSize.x, height: 2 * hipSize.x))
    }

    // MARK: orders

    mutating func begin(_ move: PlayMove, _ pointer: PlayPointer) {
        guard isHome else { return }
        caught = false
        let x = pointer.p.x - home.x
        boxing = move.name == "flurry"
        feinting = move.name == "feint"
        if move.name == "pounce" || feinting {
            flank = x > 6 ? -1 : 1
            go(.crouch)
            look([.wide: 1, .open: 1.16, .earL: -9, .earR: -9, .smile: 0.5])
        } else {
            // The paw on the pointer's side; from below, the other one than last time.
            let side: CGFloat = abs(x) > 5 ? (x < 0 ? -1 : 1) : (lastSide < 0 ? 1 : -1)
            lastSide = side
            go(.swat(side: side, hits: boxing ? 4 + Int.random(in: 0...1, using: &dice) : Bool.random(using: &dice) ? 3 : 1))
            look([.wide: 1, .open: 1.14, .earL: boxing ? -10 : -6, .earR: boxing ? -10 : -6, .smile: boxing ? 0.8 : 0.5])
        }
    }

    mutating func comeHome(hurry: Bool) {
        switch phase {
        case .home: return
        case .swat, .crouch, .settle:
            go(.climb(hurry: hurry))
        case .fly(let h) where h || !hurry, .ledge(let h) where h || !hurry, .climb(let h) where h || !hurry: return
        case .ledge: phase = .ledge(hurry: true)
        case .climb: phase = .climb(hurry: true)
        default:
            takeOff(hurry: hurry)
        }
    }

    private mutating func go(_ p: Phase) {
        phase = p
        clock = 0
        striking = false
    }

    private mutating func look(_ changes: [MascotChannel: Double]) {
        face.setBase(MascotMoves.pose(.idle, .cat).with([.x: 0, .y: 0, .rot: 0]).with(changes))
    }

    // MARK: time

    mutating func step(_ dt: Double, _ pointer: PlayPointer) {
        gaze(pointer)
        var left = min(dt, 0.05)
        while left > 1e-6 {
            let h = min(1.0 / 240, left)
            left -= h
            clock += h
            tick(h, pointer)
        }
        face.step(dt)
        if striking { smear.append(hands[lastSide < 0 ? 0 : 1].p); if smear.count > 5 { smear.removeFirst() } } else if !smear.isEmpty { smear.removeFirst() }
    }

    /// The eyes never leave it.
    private mutating func gaze(_ pointer: PlayPointer) {
        var d = pointer.p - head.p
        switch phase {
        case .gather, .fly, .ledge: d = home - head.p
        // Nearly home it looks ahead, as the creature at home does: the eyes it hands over are its own.
        case .climb: if clock > 0.18 { d = .zero }
        default: break
        }
        let n = max(26, d.size)
        var b = face.base
        let x = Double(clamp(d.x / n * 1.2, -1, 1)), y = Double(clamp(d.y / n * 1.2, -1, 1))
        guard abs(b[.lookX] - x) + abs(b[.lookY] - y) > 0.03 else { return }
        b[.lookX] = x
        b[.lookY] = y
        face.setBase(b)
    }

    private mutating func tick(_ h: Double, _ pointer: PlayPointer) {
        switch phase {
        case .home:
            rest(h, pointer, up: 1)
        case .swat(let side, let hits):
            swat(h, pointer, side, hits)
        case .crouch:
            crouch(h, pointer)
        case .settle:
            rest(h, pointer, up: 1, r: 0.2, d: 0.6)
            if clock > 0.42, face.base[.joy] > 0.5 { look([.smile: 0.6, .earL: 4, .earR: 4]) }
            if clock > 0.7 { go(.home) }
        case .leap:
            leap(h, pointer)
        case .hang(let seconds):
            hang(h, pointer, seconds)
        case .gather:
            gather(h, pointer)
        case .miss:
            miss(h)
        case .fly(let hurry):
            fly(h, hurry)
        case .ledge(let hurry):
            ledge(h, hurry)
        case .climb(let hurry):
            climb(h, pointer, hurry)
        }
        for i in 0..<tail.count where i > 0 {
            // It stays as long as it is, whatever pulls at it.
            let d = tail[i].p - tail[i - 1].p
            tail[i].p = tail[i - 1].p + d.unit * (Self.tailLength / CGFloat(tail.count - 1))
        }
    }

    // MARK: at home

    private func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { home + pt(x, y) }

    /// Lying with the chin on the edge; `up` 1: raised a little, leaning towards the pointer.
    private mutating func rest(_ h: Double, _ pointer: PlayPointer, up: CGFloat, r: Double = 0.24, d: Double = 0.72) {
        let lean = clamp((pointer.p.x - home.x) * 0.045, -2.6, 2.6) * up
        chest.pull(at(-1.2 + lean * 0.5, -5.4 - 0.5 * up), r: r, d: d, h)
        hip.pull(at(8.1, -8.9), r: r * 1.15, d: d, h)
        head.pull(at(lean, -8.8 - 1.5 * up), r: r * 0.9, d: d, h)
        turn.pull(lean * 1.8, r: 0.3, d: 0.6, h)
        for (i, side) in [CGFloat(-1), 1].enumerated() { hands[i].pull(at(side * 6.6 + lean * 0.2, 1.1), r: r, d: d, h) }
        for (i, x) in [CGFloat(4), 11.5].enumerated() { feet[i].pull(at(x, -3.5), r: r, d: d, h) }
        sizes(5, 8.3, belly: 0, h)
        curl(78, 4.4, -7.2, floor: home.y + 9.5, h)
    }

    private mutating func sizes(_ c: CGFloat, _ p: CGFloat, belly b: CGFloat, _ h: Double) {
        chestSize.pull(c, r: 0.16, d: 0.8, h)
        hipSize.pull(p, r: 0.18, d: 0.7, h)
        belly.pull(b, r: 0.18, d: 1, h)
    }

    // MARK: a paw

    private static let cock = 0.16, strike = 0.085, through = 0.10, again = 0.11

    private mutating func swat(_ h: Double, _ pointer: PlayPointer, _ side: CGFloat, _ hits: Int) {
        let i = side < 0 ? 0 : 1, other = 1 - i
        let first = clock < Self.cock, hit = clock >= Self.cock && clock < Self.cock + Self.strike
        let past = !first && !hit && clock < Self.cock + Self.strike + Self.through
        striking = hit || (past && clock < Self.cock + Self.strike + 0.05)
        // The whole cat goes after it; the arm only does the rest.
        let prey = pointer.p + pt(3, 6), from = at(side * 4, -5), far = (prey - from).limited(40)
        let lean = pt(clamp(far.x * 0.20, -6, 6), clamp(far.y * 0.12, -2, 3.6))
        let shoulder = chest.p + pt(side * 4.6, -1), to = prey - shoulder
        // It comes round from outside and goes through where the pointer is.
        func sweep(_ u: CGFloat) -> CGPoint {
            let a = to.degrees + side * lerp(-58, 44, u), long = min(24, max(9, to.size + 2)) * (1 - 0.18 * abs(2 * u - 1.1))
            return shoulder + .direction(a) * long
        }
        pawsInFront[i] = first && clock > 0.04 || !first && !hit && !past && clock < Self.cock + Self.strike + Self.through + 0.26
        if first {
            // Away from it first: the paw goes up beside the ear, the weight to the other side.
            hands[i].pull(head.p + pt(side * 12.5, -5), moving: head.v, r: 0.12, d: 0.8, h)
            body(h, chest: pt(-side * 1.8, -6.2), head: pt(-side * 2.6, -10.8), hip: pt(8.1 - side * 0.8, -9.4), turn: -side * 9, r: 0.16)
        } else if hit {
            let u = CGFloat((clock - Self.cock) / Self.strike)
            hands[i].pull(sweep(u), moving: chest.v, r: 0.035, d: 0.95, h)
            body(h, chest: pt(0, -5) + lean, head: pt(side * 0.6, -8.6) + lean * 1.1, hip: pt(8.1 + side * 0.6, -10.4) + lean * 0.3, turn: side * 10, r: 0.10)
        } else if past {
            if hits > 1 {
                // Not finished with it: back up at once.
                hands[i].pull(sweep(-0.1), moving: chest.v, r: 0.11, d: 0.75, h)
            } else {
                hands[i].pull(sweep(1.25), moving: chest.v, r: 0.10, d: 0.8, h)
            }
            body(h, chest: pt(0, -5) + lean, head: pt(0, -8.8) + lean, hip: pt(8.1, -10) + lean * 0.3, turn: side * 6, r: 0.14)
            if hits > 1, clock >= Self.cock + Self.strike + Self.again {
                // Boxing, the other paw comes in: a short wind-up of its own, then the strike.
                let next = boxing ? -side : side
                lastSide = next
                if boxing { pawsInFront[i] = false }
                phase = .swat(side: next, hits: hits - 1)
                clock = boxing ? Self.cock * 0.45 : Self.cock
            }
        } else {
            // A moment to see what it did, the paw still in the air, then down.
            let t = clock - Self.cock - Self.strike - Self.through
            if t < 0.26 { hands[i].pull(at(side * 12.5, -5), r: 0.22, d: 0.75, h) } else { hands[i].pull(at(side * 6.6, 1.1), r: 0.2, d: 0.7, h) }
            body(h, chest: pt(-1.2, -5.9), head: pt(side * 0.8, -10.3), hip: pt(8.1, -8.9), turn: -side * 6, r: 0.24)
            if t > 0.55 { go(.home) }
        }
        hands[other].pull(at(-side * 6.8, 1.1), r: 0.2, d: 0.8, h)
        for (k, x) in [CGFloat(4), 11.5].enumerated() { feet[k].pull(at(x, -3.5), r: 0.2, d: 0.8, h) }
        sizes(5, 8.0, belly: 0, h)
        curl(78 - side * 6, 4.4 - side * 2, -7.2 + 10 * sin(clock * 16), floor: home.y + 9.5, h)
    }

    private mutating func body(_ h: Double, chest c: CGPoint, head n: CGPoint, hip q: CGPoint, turn a: CGFloat, r: Double) {
        chest.pull(home + c, r: r, d: 0.72, h)
        head.pull(home + n, r: r * 0.95, d: 0.68, h)
        hip.pull(home + q, r: r * 1.3, d: 0.7, h)
        turn.pull(a, r: r * 1.3, d: 0.6, h)
    }

    // MARK: the jump

    private static let sink = 0.24, wiggle = 0.80, still = 0.10

    /// Down in front, up behind; the head stays on its prey while the hips find their footing, then everything is still.
    private mutating func crouch(_ h: Double, _ pointer: PlayPointer) {
        let t = clock - Self.sink, shaking = t > 0 && t < Self.wiggle
        let x = clamp((pointer.p.x - home.x) * 0.04, -2.4, 2.4)
        let sway = shaking ? CGFloat(sin(t * 2 * .pi * 4.3)) * lerp(1.6, 3.9, CGFloat(t / Self.wiggle)) : 0
        let hold = t >= Self.wiggle
        chest.pull(at(x * 0.6 - flank * 0.6, hold ? -3.6 : -4.3), r: 0.16, d: 0.85, h)
        head.pull(at(x, hold ? -5.6 : -6.6), r: 0.16, d: 0.9, h)
        turn.pull(x * 1.2, r: 0.24, d: 0.8, h)
        hip.pull(at(flank * 6.6 + sway, hold ? -9.6 : -13.0 + abs(sway) * 0.28), r: hold ? 0.10 : 0.085, d: 0.78, h)
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            // The front paws tread a little with the hips.
            hands[i].pull(at(side * 7.4, 0.9 - (shaking ? max(0, sway * side) * 0.25 : 0)), r: 0.12, d: 0.8, h)
            feet[i].pull(at(flank * 6.6 + side * 4.2 + sway * 0.4, -3), r: 0.12, d: 0.8, h)
        }
        sizes(5, hold ? 7.6 : 7.0, belly: 0, h)
        curl(flank > 0 ? 70 : 110, flank * (3 + 2 * sway), -flank * 8 + 26 * CGFloat(sin(clock * 2 * .pi * 5.2)), floor: home.y + 9.5, h)
        if t >= Self.wiggle + Self.still { feinting ? hop() : jump(pointer) }
    }

    /// The jump that was not: a bounce on the spot, ears up, and a look whether the pointer fell for it.
    private mutating func hop() {
        chest.v = chest.v + pt(0, -230)
        head.v = head.v + pt(flank * -20, -300)
        hip.v = hip.v + pt(0, -120)
        for i in 0..<2 { hands[i].v = hands[i].v + pt(0, -160) }
        go(.settle)
        look([.wide: 0.6, .open: 0, .joy: 1, .smile: 1, .earL: 18, .earR: 18])
    }

    private mutating func jump(_ pointer: PlayPointer) {
        let to = pointer.p + PlayPointer.grip - chest.p, d = to.size
        flight = Double(clamp(0.19 + d / 620, 0.2, 0.42))
        launch = chest.p
        // Off with a kick, higher than straight at it: a jump is an arc.
        chest.v = to.unit * (d / CGFloat(flight) * 0.8) + pt(0, -110 - d * 0.5)
        go(.leap)
        look([.wide: 1, .open: 1.2, .earL: 14, .earR: 14, .mouth: 0, .smile: 0.8])
    }

    private mutating func leap(_ h: Double, _ pointer: PlayPointer) {
        let left = flight - clock
        let goal = pointer.p + PlayPointer.grip
        let aim = (goal - launch).unit
        // The chest arrives an arm's length short of it, a little below.
        chest.steer(to: goal - aim * 12 + pt(0, 3), arriving: pointer.v * 0.8 + aim * 170, left: left, most: 1250, h)
        let u = chest.v.unit, t = clock / flight, far = CGFloat(min(1, t * 1.6))
        stretched(h, u, length: 9 + 5 * sin(.pi * far * 0.8))
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            if t < 0.35 { hands[i].pull(chest.p + u * 15 + u.across * (side * -5.5), moving: chest.v, r: 0.08, d: 0.8, h) } else {
                // Wide open, then it closes on it.
                let reach = goal + pt(side * lerp(9, 6, CGFloat((t - 0.35) / 0.65)), 0) - chest.p
                hands[i].pull(chest.p + reach.limited(21), moving: chest.v, r: 0.075, d: 0.85, h)
            }
            // The hind feet push off and are left behind.
            if clock < 0.07 { feet[i].pull(home + pt(side * 4, -0.5), r: 0.06, d: 1, h) } else {
                feet[i].pull(hip.p - u * 8 + u.across * (side * 3), moving: hip.v, r: 0.12, d: 0.7, h)
            }
        }
        if clock >= flight {
            let holds = (goal - (hands[0].p + hands[1].p) * 0.5).size
            if holds < 17, pointer.speed < 1500, (pointer.p - home).size < PlayBrain.Limits.reach * 1.08 {
                caught = true
                fast = 0
                // The paws take most of the leap: what is left swings, not round the pointer.
                chest.v = chest.v * 0.45 + pointer.v * 0.3
                hip.v = hip.v * 0.45 + pointer.v * 0.3
                go(.hang(seconds: Double.random(in: 1.4...2.1, using: &dice)))
                look([.open: 0, .joy: 1, .smile: 1, .earL: 30, .earR: 30])
            } else {
                go(.miss)
                look([.wide: 1, .open: 1.25, .earL: 20, .earR: 20, .smile: -0.6])
            }
        }
    }

    /// In the air: the head leads, the hips are dragged behind, the tail last.
    private mutating func stretched(_ h: Double, _ u: CGPoint, length: CGFloat) {
        head.pull(chest.p + u * 6 + pt(0, -2.2), moving: chest.v, r: 0.09, d: 0.8, h)
        turn.pull(clamp(u.x * 16 * (u.y < 0.4 ? 1 : 0.6), -18, 18), r: 0.16, d: 0.8, h)
        hip.pull(chest.p - u * length + pt(0, 1.5), moving: chest.v, r: 0.10, d: 0.72, h)
        sizes(4.9, 5.9, belly: 0.35, h)
        curl((u * -1).degrees, 5 * (u.x < 0 ? 1 : -1), 16 * CGFloat(sin(clock * 18)), floor: .infinity, h)
    }

    // MARK: holding on

    private mutating func hang(_ h: Double, _ pointer: PlayPointer, _ seconds: Double) {
        let grip = pointer.p + PlayPointer.grip, t = clock
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            hands[i].pull(grip + pt(side * 6.2, side * 0.9), moving: pointer.v, r: 0.05, d: 0.9, h)
            pawsInFront[i] = false
        }
        let held = (hands[0].p + hands[1].p) * 0.5, speed = (hands[0].v + hands[1].v) * 0.5
        // Right after the catch the body is braked harder, so it swings under the pointer instead of round it.
        dangle(h, from: held, moving: speed, length: 20, drag: 6 + 5 * CGFloat(max(0, 1 - t / 0.5)))
        let a = (hip.p - chest.p).unit
        // The hind feet kick at it, as cats do with everything they hold.
        let kicking = t > 0.5 && t < min(1.25, seconds - 0.2)
        feetInFront = kicking
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let k = kicking ? max(0, sin((t - 0.5) * 2 * .pi * 4.6 + (i == 0 ? 0 : .pi))) : 0
            let to = hip.p + a * (8 - 11 * k) + a.across * (-side * (3.4 + 1.2 * k))
            feet[i].pull(to, moving: hip.v, r: kicking ? 0.06 : 0.15, d: 0.6, h)
        }
        curl(a.degrees, 3, -14 + 12 * CGFloat(sin(t * 7)), floor: .infinity, h)
        bite(t, kicking)
        // Too fast for it, or too far from home: it lets go.
        fast = pointer.speed > 1700 ? fast + h : 0
        if fast > 0.05 || (grip - held).size > 26 || (pointer.p - home).size > PlayBrain.Limits.reach * 1.1 { return takeOff(hurry: false) }
        // A pointer that rests is no fun for long; a pull with the hind legs keeps it swinging meanwhile.
        if t > 0.4, !kicking, pointer.speed < 30 { hip.v = hip.v + pt(CGFloat(sin(t * 2 * .pi * 1.9)) * 900, 0) * CGFloat(h) }
        if t >= (pointer.speed < 30 ? min(seconds, 1.5) : seconds) { feetInFront = false; go(.gather); look([.open: 1.1, .wide: 0.6, .earL: -8, .earR: -8]) }
    }

    /// Everything below the paws swings on its own weight.
    private mutating func dangle(_ h: Double, from: CGPoint, moving: CGPoint, length: CGFloat, drag: CGFloat = 6) {
        chest.hang(from: from, moving: moving, length: length, gravity: Self.gravity, drag: drag, h)
        let up = (from - chest.p).unit
        hip.hang(from: chest.p, moving: chest.v, length: 12, gravity: Self.gravity, drag: drag + 1, h)
        head.pull(chest.p + up * 6.6, moving: chest.v, r: 0.10, d: 0.7, h)
        turn.pull(clamp(90 + up.degrees, -50, 50) * 0.75, r: 0.18, d: 0.6, h)
        sizes(5.1, 5.9, belly: 1, h)
    }

    private mutating func bite(_ t: Double, _ kicking: Bool) {
        let open = kicking && sin((t - 0.5) * 2 * .pi * 3.4) > 0 ? 0.55 : 0
        guard abs(face.base[.mouth] - open) > 0.1 else { return }
        var b = face.base
        b[.mouth] = open
        face.setBase(b)
    }

    private static let gathering = 0.17

    private mutating func gather(_ h: Double, _ pointer: PlayPointer) {
        let grip = pointer.p + PlayPointer.grip
        for (i, side) in [CGFloat(-1), 1].enumerated() { hands[i].pull(grip + pt(side * 6.2, side * 0.9), moving: pointer.v, r: 0.05, d: 0.9, h) }
        let held = (hands[0].p + hands[1].p) * 0.5, speed = (hands[0].v + hands[1].v) * 0.5
        let away = (held - home).unit
        chest.pull(held + pt(0, 11) + away * 2, moving: speed, r: 0.16, d: 0.8, h)
        head.pull(chest.p + pt(0, -5), moving: chest.v, r: 0.12, d: 0.8, h)
        hip.pull(chest.p + pt(away.x * 5, 7), moving: chest.v, r: 0.14, d: 0.8, h)
        for (i, side) in [CGFloat(-1), 1].enumerated() { feet[i].pull(held + pt(side * 4.5 + away.x * 4, 10), moving: speed, r: 0.12, d: 0.8, h) }
        turn.pull(0, r: 0.2, d: 0.8, h)
        sizes(5.3, 6.6, belly: 0.8, h)
        curl(90 + away.x * 30, 6, 8, floor: .infinity, h)
        if clock >= Self.gathering { takeOff(hurry: false) }
    }

    // MARK: the way home

    private mutating func miss(_ h: Double) {
        // Two paws close on nothing.
        chest.v = chest.v * CGFloat(1 - 5 * h) + pt(0, 420) * CGFloat(h)
        chest.p = chest.p + chest.v * CGFloat(h)
        let u = chest.v.unit
        stretched(h, u, length: 10)
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            hands[i].pull(chest.p + u * 14 + u.across * (-side * 2.4), moving: chest.v, r: 0.07, d: 0.7, h)
            feet[i].pull(hip.p - u * 6 + u.across * (side * 5), moving: hip.v, r: 0.12, d: 0.7, h)
        }
        if clock > 0.12 { takeOff(hurry: false) }
    }

    private mutating func takeOff(hurry: Bool) {
        feetInFront = false
        let to = home + pt(-0.5, 12) - chest.p, d = to.size
        flight = hurry ? Double(clamp(0.12 + d / 1100, 0.14, 0.26)) : Double(clamp(0.22 + d / 560, 0.24, 0.50))
        launch = chest.p
        if phase == .gather { chest.v = chest.v * 0.3 + to.unit * (d / CGFloat(flight) * 0.9) + pt(0, -90) }
        go(.fly(hurry: hurry))
        look([.open: 1.12, .wide: 0.8, .earL: 12, .earR: 12, .smile: 0.5])
    }

    private mutating func fly(_ h: Double, _ hurry: Bool) {
        let left = flight - clock, end = home + pt(-0.5, 12)
        chest.steer(to: end, arriving: pt(0, -60), left: left, most: 1400, h)
        let u = (chest.v + (end - chest.p) * 3).unit, t = clock / flight
        stretched(h, u, length: 11)
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let hold = home + pt(side * 6.4, 0.3)
            if t < 0.5 { hands[i].pull(chest.p + u * 8 + u.across * (side * -4.4), moving: chest.v, r: 0.10, d: 0.8, h) } else {
                hands[i].pull(chest.p + (hold - chest.p).limited(20), moving: chest.v * 0.4, r: 0.07, d: 0.85, h)
            }
            // It runs, even where there is nothing to run on.
            let run = CGFloat(sin(clock * 2 * .pi * 6 + (i == 0 ? 0 : .pi)))
            feet[i].pull(hip.p - u * (6 + 3 * run) + u.across * (side * 2.6 + run * 2), moving: hip.v, r: 0.09, d: 0.7, h)
        }
        if clock >= flight { go(.ledge(hurry: hurry)); look([.open: 0.5, .wide: 0, .earL: 16, .earR: 16, .smile: 0.4]) }
    }

    /// Two paws on the edge, the rest still swinging.
    private mutating func ledge(_ h: Double, _ hurry: Bool) {
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            hands[i].pull(home + pt(side * 6.4, 0.3), r: 0.05, d: 0.95, h)
            feet[i].pull(hip.p + (hip.p - chest.p).unit * 7 + pt(side * 3, 0), moving: hip.v, r: 0.12, d: 0.6, h)
        }
        dangle(h, from: home + pt(0, 0.3), moving: .zero, length: 13)
        curl(90, 3, -12, floor: .infinity, h)
        if clock > (hurry ? 0.03 : 0.17) { go(.climb(hurry: hurry)); look([.open: 0.2, .joy: 0.2, .earL: 6, .earR: 6, .smile: 0.3]) }
    }

    /// Pulls itself up: head first, then a hind foot finds the edge, then the rest.
    private mutating func climb(_ h: Double, _ pointer: PlayPointer, _ hurry: Bool) {
        let k = hurry ? 1.9 : 1.0, t = clock * k
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            hands[i].pull(at(side * 6.6, 1.1), r: 0.14, d: 0.85, h)
            pawsInFront[i] = false
        }
        chest.pull(at(-1.2, t < 0.14 ? -3.0 : -5.6), r: 0.17 / k, d: 0.74, h)
        head.pull(at(t < 0.14 ? -1.6 : 0, t < 0.14 ? -8.5 : -9.6), r: 0.15 / k, d: 0.7, h)
        turn.pull(t < 0.14 ? -6 : 0, r: 0.2, d: 0.6, h)
        hip.pull(t < 0.15 ? at(6.5, 5.5) : at(8.1, -9.4), r: 0.20 / k, d: 0.72, h)
        for (i, x) in [CGFloat(4), 11.5].enumerated() {
            let scrabble = t < 0.30 ? CGFloat(sin(t * 2 * .pi * 9 + (i == 0 ? 0 : .pi))) : 0
            feet[i].pull(t < 0.30 ? at(x * 0.8, 1.5 + 3 * scrabble) : at(x, -3.5), r: 0.10, d: 0.75, h)
        }
        sizes(5, t < 0.2 ? 6.6 : 8.3, belly: 0, h)
        curl(78, 4.4, -7.2, floor: home.y + 9.5, h)
        if t > 0.22, face.base[.open] < 0.5 { look([.smile: 0.8]) }
        if t > 0.60 { go(.home) }
    }

    // MARK: the tail

    private static let rump = pt(4.5, 2.4)

    /// A chain from `from` that starts at `angle` and bends by `bend` each link and by `tip` more towards its end.
    private static func tail(from: CGPoint, _ angle: CGFloat, _ bend: CGFloat, _ tip: CGFloat, floor: CGFloat) -> [CGPoint] {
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

    /// Each link a little later than the one before.
    private mutating func curl(_ angle: CGFloat, _ bend: CGFloat, _ tip: CGFloat, floor: CGFloat, _ h: Double) {
        // It grows out of the back of the hips, which is where they are farthest from the chest.
        let back = (hip.p - chest.p).unit, low = clamp(belly.x)
        let root = hip.p + mix(Self.rump, back * (hipSize.x * 0.62), max(low, clamp((8.3 - hipSize.x) / 1.6)))
        let goal = Self.tail(from: root, angle, bend, tip, floor: floor)
        tail[0].p = goal[0]
        tail[0].v = hip.v
        for i in 1..<tail.count { tail[i].pull(goal[i], moving: hip.v * CGFloat(1 - Double(i) * 0.07), r: 0.09 + 0.022 * Double(i), d: 0.5, h) }
    }
}
