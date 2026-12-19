import Foundation

/// One animated value of a character. Units are points of the 36 x 32 ear, degrees, or 0...1 amounts.
enum MascotChannel: Int, CaseIterable, Sendable {
    /// Body offset, tilt in degrees, stretch (+) or squash (-) around the body's support, sideways shear.
    case x, y, rot, squash, lean
    /// Lids: 1 open, 0 closed. The two deltas close one eye alone.
    case open, openL, openR
    /// Gaze, -1...1.
    case lookX, lookY
    /// Closed lids curve up (joy), open lids slant (sad); wide eyes.
    case joy, sad, wide
    case mouth, smile
    case earL, earR
    /// Paws of the cat on the edge, hops of the cursor's typed marks, feet of the bat.
    case armL, armR
    case tail, curl
    /// Wings of the bat: 0 wrapped, 1 spread; flap swings the spread wing, the basket's note and the loose end of its handle, the cat's waving paw.
    /// The cat raises its left paw with `wing` and its right one with `kick`.
    case wing, flap
    /// The bat: head turned around the neck in degrees, the loose foot reaching up, crossed eyes, standing echo (0...1 each).
    case nod, kick, dizzy, echo
    /// Falls into the character's sleeping shape.
    case sleep
    /// 0 burning, 1 blown out: the flame's body goes dark and smokes.
    case ash
    /// Mix towards the colour of the current state.
    case tint
    /// Length of the drop's neck, depth of the paws below the edge, rope let out (+) or pulled in (-) by the basket.
    case reach
    /// 1 where the ear's lower edge is free: paws, tail and drips hang over it. 0 inside a card.
    case ledge
    /// 1 inside a card, where there is room below the character.
    case room
    /// The basket's rope: degrees from the plumb line, a pendulum.
    case swing
    /// The basket's eyes: height over the rim, way to one side.
    case rise, side
    /// What the basket holds: the errand it runs (the cat's ball of wool, too), a note that asks, something shining that it brought. One end of its handle comes loose.
    case goods, note, gift, slip
    /// Effects: each runs 0 -> 1 once and is invisible at both ends.
    case zz, spark, trail, bubble
    /// One turn around the own rope, or of the ball of wool; also the same at both ends.
    case turn
    /// The bat's loop through the air, and its calls to the left and right.
    case flight, echoL, echoR
    /// Followers of x and y: what hangs on the body arrives a little later. Set by the rig, never by a script.
    case lagX, lagY
    /// Followers on a rope: the basket after the rope's swing, the eyes after the basket, the eyes after the rope's length.
    case tip, slosh, heave

    static let effects: Set<MascotChannel> = [.zz, .spark, .trail, .bubble, .turn, .flight, .echoL, .echoR]
    /// Who runs after whom.
    static let followers: [(follower: MascotChannel, leader: MascotChannel)] = [(.lagX, .x), (.lagY, .y)]
    static let ropeFollowers: [(follower: MascotChannel, leader: MascotChannel)] = [(.tip, .swing), (.slosh, .tip), (.heave, .reach)]
}

/// All channels of a character at one moment.
struct MascotPose: Equatable, Sendable {
    private(set) var values: [Double]
    /// It hangs on a rope: the followers of the rope are alive. For the others they stick to their leaders and cost nothing.
    var roped = false

    init(_ changes: [MascotChannel: Double] = [:]) {
        values = [Double](repeating: 0, count: MascotChannel.allCases.count)
        self[.open] = 1
        self[.ledge] = 1
        for (c, v) in changes { self[c] = v }
        catchUp()
    }

    /// Everything that lags has arrived.
    mutating func catchUp() {
        for (f, l) in MascotChannel.followers + MascotChannel.ropeFollowers { self[f] = self[l] }
    }

    subscript(c: MascotChannel) -> Double {
        get { values[c.rawValue] }
        set { values[c.rawValue] = newValue }
    }

    func with(_ changes: [MascotChannel: Double]) -> MascotPose {
        var p = self
        for (c, v) in changes { p[c] = v }
        p.catchUp()
        return p
    }
}

/// How a channel travels to its target.
enum MascotMotion: Equatable, Sendable {
    case spring(response: Double, damping: Double)
    /// Constant speed over `seconds`; effects run on these.
    case linear(seconds: Double)
    case jump
    /// Only adds speed (units per second): the channel's spring brings it back to where it was going.
    case push(Double)

    static func standard(_ c: MascotChannel) -> MascotMotion {
        switch c {
        case .x, .y: return .spring(response: 0.24, damping: 0.70)
        case .rot: return .spring(response: 0.30, damping: 0.58)
        case .squash: return .spring(response: 0.20, damping: 0.46)
        case .lean: return .spring(response: 0.26, damping: 0.60)
        case .open, .openL, .openR: return .spring(response: 0.085, damping: 1)
        case .lookX, .lookY: return .spring(response: 0.12, damping: 0.92)
        case .joy, .sad, .wide, .smile: return .spring(response: 0.14, damping: 1)
        case .mouth: return .spring(response: 0.18, damping: 0.85)
        case .earL, .earR: return .spring(response: 0.16, damping: 0.45)
        case .armL, .armR: return .spring(response: 0.18, damping: 0.62)
        case .tail, .curl: return .spring(response: 0.40, damping: 0.48)
        case .wing: return .spring(response: 0.26, damping: 0.62)
        case .flap: return .spring(response: 0.12, damping: 0.80)
        case .sleep: return .spring(response: 0.50, damping: 0.86)
        case .tint: return .spring(response: 0.30, damping: 1)
        case .ash: return .spring(response: 0.38, damping: 1)
        case .reach: return .spring(response: 0.34, damping: 0.50)
        case .ledge, .room: return .spring(response: 0.30, damping: 0.80)
        case .lagX, .lagY: return .spring(response: 0.34, damping: 0.42)
        case .swing: return .spring(response: 0.92, damping: 0.22)
        case .tip: return .spring(response: 0.44, damping: 0.40)
        case .slosh: return .spring(response: 0.32, damping: 0.42)
        case .heave: return .spring(response: 0.26, damping: 0.46)
        case .rise, .side: return .spring(response: 0.24, damping: 0.60)
        case .goods: return .spring(response: 0.30, damping: 0.48)
        case .note: return .spring(response: 0.32, damping: 0.52)
        case .gift: return .spring(response: 0.36, damping: 0.46)
        case .slip: return .spring(response: 0.44, damping: 0.36)
        case .nod: return .spring(response: 0.40, damping: 0.70)
        case .kick, .dizzy, .echo: return .spring(response: 0.30, damping: 0.90)
        case .zz, .spark, .trail, .bubble, .turn, .flight, .echoL, .echoR: return .linear(seconds: 1)
        }
    }

    /// Below these the eye cannot see the rest of a movement: the rig snaps and stops.
    static func tolerance(_ c: MascotChannel) -> (value: Double, speed: Double) {
        switch c {
        case .x, .y, .reach: return (0.10, 1.6)
        case .lagX, .lagY: return (0.22, 3)
        case .rot, .nod, .lean, .tail, .curl, .earL, .earR, .flap: return (0.02 * 45, 14)
        case .swing: return (0.35, 3.2)
        case .tip: return (0.5, 6)
        case .slosh: return (0.9, 12)
        case .heave: return (0.2, 3)
        default: return (0.025, 0.4)
        }
    }
}

/// A movement: at given moments, channels get new targets. `to == nil` returns a channel to the mood's pose.
struct MascotScript: Equatable, Sendable {
    struct Key: Equatable, Sendable {
        var at: Double
        var channel: MascotChannel
        var to: Double?
        var motion: MascotMotion
        /// For `.push`: the spring that takes over.
        var spring: MascotMotion?
    }

    private(set) var keys: [Key] = []
    /// Steps per second. Idle life runs on 30, slow breathing on 12, a reaction to the user or an event on 60.
    var rate: Double = 30

    init(rate: Double = 30) { self.rate = rate }

    /// New targets at `t` seconds, travelling on springs (the channel's own spring unless given).
    mutating func at(_ t: Double, _ changes: [MascotChannel: Double?], r response: Double? = nil, d damping: Double? = nil) {
        for c in MascotChannel.allCases {
            guard let to = changes[c] else { continue }
            var motion = MascotMotion.standard(c)
            if case .spring(let r, let d) = motion { motion = .spring(response: response ?? r, damping: damping ?? d) }
            insert(Key(at: t, channel: c, to: to, motion: motion))
        }
    }

    /// Runs an effect once from `t`.
    mutating func effect(_ t: Double, _ c: MascotChannel, seconds: Double) {
        insert(Key(at: t, channel: c, to: 0, motion: .jump))
        insert(Key(at: t, channel: c, to: 1, motion: .linear(seconds: seconds)))
    }

    /// Pushes a channel at `t`; it swings back on the given spring.
    mutating func push(_ t: Double, _ c: MascotChannel, _ speed: Double, r response: Double? = nil, d damping: Double? = nil) {
        guard case .spring(let r, let d) = MascotMotion.standard(c) else { return }
        insert(Key(at: t, channel: c, to: nil, motion: .push(speed), spring: .spring(response: response ?? r, damping: damping ?? d)))
    }

    mutating func append(_ other: MascotScript, at t: Double) {
        for k in other.keys { insert(Key(at: k.at + t, channel: k.channel, to: k.to, motion: k.motion, spring: k.spring)) }
        rate = max(rate, other.rate)
    }

    private mutating func insert(_ k: Key) {
        let i = keys.firstIndex { $0.at > k.at } ?? keys.count
        keys.insert(k, at: i)
    }

    /// When the last target is set; the springs settle a moment later.
    var length: Double {
        keys.map { k in if case .linear(let s) = k.motion { return k.at + s } else { return k.at } }.max() ?? 0
    }

    /// Expected number of drawn steps, for the budget.
    var expectedSteps: Double { (length + 0.45) * rate }
}

/// Where the eyes are drawn on top of whatever the character plays: the gaze, -1...1 each way (y down), and how far the head
/// goes along, as amounts added to a few channels of its own (the cat's tilt, the bat's turn around its neck …).
struct MascotGaze: Equatable, Sendable {
    var x: Double
    var y: Double
    var head: [MascotChannel: Double] = [:]
}

/// Moves a character. Everything is a spring from wherever it is now, so a new script or mood can start at any moment
/// without a jump. Pure: the view feeds it time and draws the pose.
struct MascotRig: Sendable {
    private(set) var pose: MascotPose
    private var speed: [Double]
    private var target: [Double]
    private var motion: [MascotMotion]
    /// What the character returns to: the pose of its mood.
    private(set) var base: MascotPose
    private var keys: ArraySlice<MascotScript.Key> = []
    private var clock = 0.0
    private(set) var isMoving = false
    private(set) var rate = 30.0
    /// The pointer it watches: the gaze wins over every script's eyes, the head adds a little on top. Nil: free.
    private(set) var gaze: MascotGaze?
    /// The same, as one amount per channel: what is added to the target, and the eyes' own target.
    private var added: [Double]

    init(base: MascotPose = MascotPose()) {
        self.base = base
        pose = base
        speed = base.values.map { _ in 0 }
        target = base.values
        motion = MascotChannel.allCases.map { MascotMotion.standard($0) }
        added = base.values.map { _ in 0 }
    }

    /// Watches the pointer (or lets go of it, nil). Springs take the eyes there from wherever they are; a script that plays
    /// meanwhile keeps everything else.
    mutating func look(_ g: MascotGaze?) {
        guard g != gaze else { return }
        gaze = g
        added = added.map { _ in 0 }
        for (c, v) in g?.head ?? [:] where c != .lookX && c != .lookY { added[c.rawValue] = v }
        isMoving = true
    }

    /// Steps per second while only the gaze moves (no script plays): the last script's pace may be slower or quicker.
    mutating func pace(_ r: Double) {
        guard keys.isEmpty else { return }
        rate = r
    }

    /// Where a channel is going: its target, the gaze's eyes, plus what the gaze adds to the head.
    private func goal(_ c: MascotChannel) -> Double {
        guard let gaze else { return target[c.rawValue] }
        switch c {
        case .lookX: return gaze.x
        case .lookY: return gaze.y
        default: return target[c.rawValue] + added[c.rawValue]
        }
    }

    /// Changes the mood's pose. Channels that no script holds glide there.
    mutating func setBase(_ new: MascotPose) {
        guard new != base else { return }
        base = new
        for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
            motion[c.rawValue] = .standard(c)
            target[c.rawValue] = new[c]
        }
        isMoving = true
    }

    /// Jumps to a pose (Reduce Motion, first appearance).
    mutating func snap(to new: MascotPose) {
        let watching = gaze
        self = MascotRig(base: new)
        // The eyes stay where they look.
        if let watching {
            look(watching)
            for c in MascotChannel.allCases where c == .lookX || c == .lookY || added[c.rawValue] != 0 { pose[c] = goal(c) }
            isMoving = false
        }
    }

    /// A shove from outside, for example when the island carries the character somewhere else.
    mutating func push(_ c: MascotChannel, speed v: Double) {
        speed[c.rawValue] += v
        isMoving = true
    }

    /// Puts a channel somewhere else at once (the drawing changes its frame of reference there, not its picture).
    mutating func shift(_ c: MascotChannel, by d: Double) {
        pose[c] += d
        isMoving = true
    }

    /// Runs an effect once from now, next to whatever else goes on.
    mutating func run(_ c: MascotChannel, seconds: Double) {
        pose[c] = 0
        speed[c.rawValue] = 1 / max(0.01, seconds)
        target[c.rawValue] = 1
        motion[c.rawValue] = .linear(seconds: seconds)
        isMoving = true
    }

    mutating func play(_ script: MascotScript) {
        // Whatever the last script was doing lets go first; springs carry the speed over.
        for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
            motion[c.rawValue] = .standard(c)
            target[c.rawValue] = base[c]
        }
        // Typed marks, hearts and sparks belong to the gesture that made them. A turn of the whole body is finished: cut off
        // half way, the character would jump.
        for c in MascotChannel.effects where c != .flight && c != .turn {
            pose[c] = 0
            speed[c.rawValue] = 0
            target[c.rawValue] = 0
            motion[c.rawValue] = .jump
        }
        keys = script.keys[...]
        clock = 0
        rate = script.rate
        isMoving = true
        fire()
    }

    private mutating func fire() {
        while let k = keys.first, k.at <= clock + 1e-9 {
            keys.removeFirst()
            let i = k.channel.rawValue
            let to = k.to ?? base[k.channel]
            // A loop in the air is flown to its end: a second one that comes meanwhile must not tear the bat back to the edge.
            if k.channel == .flight, case .linear = motion[i], pose[.flight] < 1 { continue }
            switch k.motion {
            case .push(let by):
                if let spring = k.spring { motion[i] = spring }
                speed[i] += by
            case .jump:
                pose[k.channel] = to
                speed[i] = 0
                target[i] = to
                motion[i] = .jump
            case .linear(let seconds):
                speed[i] = (to - pose[k.channel]) / max(0.01, seconds)
                target[i] = to
                motion[i] = k.motion
            case .spring:
                if case .linear = motion[i] { speed[i] = 0 }
                target[i] = to
                motion[i] = k.motion
            }
        }
    }

    /// Advances by `dt` seconds. Returns false once everything rests.
    @discardableResult
    mutating func step(_ dt: Double) -> Bool {
        guard isMoving else { return false }
        let h = 1.0 / 240
        var left = min(dt, 0.1)
        while left > 1e-6 {
            let s = min(h, left)
            left -= s
            clock += s
            fire()
            for (f, l) in MascotChannel.followers { target[f.rawValue] = pose[l] }
            for (f, l) in MascotChannel.ropeFollowers {
                target[f.rawValue] = pose[l]
                if !base.roped { pose[f] = pose[l]; speed[f.rawValue] = 0 }
            }
            for c in MascotChannel.allCases {
                let i = c.rawValue
                switch motion[i] {
                case .jump, .push: break
                case .linear:
                    let next = pose[c] + speed[i] * s
                    if (speed[i] >= 0 && next >= target[i]) || (speed[i] < 0 && next <= target[i]) {
                        pose[c] = target[i]
                        speed[i] = 0
                        motion[i] = .jump
                    } else {
                        pose[c] = next
                    }
                case .spring(let response, let damping):
                    let w = 2 * Double.pi / response
                    let a = w * w * (goal(c) - pose[c]) - 2 * damping * w * speed[i]
                    speed[i] += a * s
                    pose[c] += speed[i] * s
                }
            }
        }
        if keys.isEmpty, settled {
            for c in MascotChannel.allCases {
                pose[c] = goal(c)
                speed[c.rawValue] = 0
            }
            pose.catchUp()
            isMoving = false
        }
        return isMoving
    }

    /// Seconds until the next key while nothing moves: a held pose needs no steps at all.
    var hold: Double? {
        guard isMoving, let k = keys.first, settled else { return nil }
        return k.at - clock
    }

    /// Lets time pass during a hold.
    mutating func skip(_ dt: Double) {
        clock += min(dt, max(0, hold ?? 0))
    }

    /// True when the eye can tell `a` from `b`; everything below is not worth a redraw.
    static func differs(_ a: MascotPose, _ b: MascotPose) -> Bool {
        MascotChannel.allCases.contains { abs(a[$0] - b[$0]) > MascotMotion.tolerance($0).value * 0.5 }
    }

    private var settled: Bool {
        MascotChannel.allCases.allSatisfy { c in
            let i = c.rawValue, t = MascotMotion.tolerance(c)
            if case .linear = motion[i] { return false }
            return abs(pose[c] - goal(c)) < t.value && abs(speed[i]) < t.speed
        }
    }
}
