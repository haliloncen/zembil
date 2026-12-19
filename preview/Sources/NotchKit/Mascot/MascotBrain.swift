import Foundation

/// Small deterministic generator (SplitMix64), so a test can replay a whole day.
struct MascotDice: RandomNumberGenerator, Sendable {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    /// A pause around `mean`: never shorter than a third, sometimes much longer, so nothing looks like a loop.
    mutating func pause(_ mean: Double) -> Double {
        let u = Double.random(in: 0.0001..<1, using: &self)
        return mean * min(3, 0.35 - 0.65 * log(u))
    }
}

/// Decides what the mascot does and when. Pure: it knows no window and no clock, every call passes the time.
///
/// Between gestures there is exactly one thing pending, `nextWake`; while paused there is nothing at all.
/// Drawn steps are what costs (WindowServer composites each one), so they are the currency: idle life may only spend
/// what has been saved up, reactions may go into debt, and idle life then waits until it is paid back.
struct MascotBrain: Sendable {
    enum Pause: String, CaseIterable, Sendable {
        /// The displays sleep, the session is locked or switched, a full-screen app hides the menu bar, the window cannot be seen.
        case displaysAsleep, sessionAway, menuBarHidden, windowHidden
        /// It has pulled itself up into the notch, out of the way.
        case tucked
        /// It is out playing with the pointer; another drawing stands in for it.
        case out
    }

    enum Event: Equatable, Sendable {
        /// What the island is about now. `fresh`: something happened (a command ended, an agent asks), not just a redraw.
        case status(NotchState, fresh: Bool)
        case panel(open: Bool)
        case pointer(over: Bool)
        /// The creature has just appeared.
        case appeared
    }

    var energy: MascotEnergy = .normal
    var lowPower = false
    var reduceMotion = false

    private(set) var mood: MascotMood = .idle
    private(set) var status: NotchState = .idle
    private(set) var pauses: Set<Pause> = []
    /// When `wake` wants to be called. Nil while a gesture runs or while paused.
    private(set) var nextWake: Double?
    private(set) var running: MascotGesture?
    /// Steps that may still be drawn for idle life.
    private(set) var purse: Double

    private var dice: MascotDice
    private var purseTime: Double
    /// Last moment something happened around the terminal or the pointer came to play.
    private var lastActivity: Double
    private var nextBlink = 0.0
    private var nextMove = 0.0
    /// done and failed show for a moment, then life goes on.
    private var moodEnds: Double?
    private var statusSince = 0.0
    private var nudges = 0
    private var pointerOver = false
    private var pets = 0
    private var gazeHeld = false
    private var followed = (x: 0.0, y: 0.0, at: -10.0)
    private var recent: [String] = []
    private var fallsAsleep = false

    init(now: Double, seed: UInt64, energy: MascotEnergy = .normal) {
        dice = MascotDice(seed: seed)
        self.energy = energy
        lastActivity = now
        purseTime = now
        purse = 0
        purse = capacity * 0.5
        schedule(now)
    }

    // MARK: pace

    /// Steps per second that idle life may spend on average.
    var income: Double {
        let base: Double
        switch energy {
        case .calm: base = 1.2
        case .normal: base = 3.2
        case .playful: base = 5.0
        }
        return lowPower ? base * 0.4 : base
    }

    var capacity: Double { income * 45 }

    private var pace: Double {
        let base: Double
        switch energy {
        case .calm: base = 2.3
        case .normal: base = 1
        case .playful: base = 0.6
        }
        return lowPower ? base * 2 : base
    }

    /// Minutes without activity until it falls asleep.
    var sleepAfter: Double {
        switch energy {
        case .calm: return 150
        case .normal: return 270
        case .playful: return 540
        }
    }

    var isPaused: Bool { !pauses.isEmpty }

    private mutating func settle(_ now: Double) {
        purse = min(capacity, purse + max(0, now - purseTime) * income)
        purseTime = max(purseTime, now)
    }

    // MARK: events

    /// Something happened. Returns the gesture to start right away, if any; `mood` may have changed as well.
    mutating func handle(_ event: Event, now: Double) -> MascotGesture? {
        settle(now)
        var wanted: MascotGesture?
        let slept = mood == .asleep || mood == .drowsy
        switch event {
        case .status(let new, let fresh):
            let changed = new != status
            guard changed || fresh else { return nil }
            status = new
            lastActivity = now
            statusSince = now
            nudges = 0
            moodEnds = nil
            fallsAsleep = false
            switch new {
            case .idle:
                mood = .idle
                wanted = changed ? (slept ? .wake : .blink) : nil
            case .busy:
                mood = .busy
                wanted = changed ? (slept ? .wake : .work) : nil
            case .waiting:
                mood = .waiting
                wanted = .alert
            case .done:
                mood = .done
                moodEnds = now + 4
                wanted = .joy
            case .failed:
                mood = .failed
                moodEnds = now + 7
                wanted = .dismay
            }
        case .panel(let open):
            lastActivity = now
            if slept { mood = resting(now) ; fallsAsleep = false; wanted = .wake } else if open, status != .waiting { wanted = .hello }
        case .pointer(let over):
            pointerOver = over
            lastActivity = now
            pets = 0
            if over {
                // A pointer that only crosses the notch is not a caress: look again in a moment.
                if !isPaused, running == nil { nextWake = now + 0.12 }
                return nil
            }
            schedule(now, soon: true)
            return nil
        case .appeared:
            lastActivity = now
            mood = resting(now)
            wanted = .arrive
        }
        guard !isPaused else { return nil }
        return start(wanted, now: now, force: true)
    }

    /// The moment in `nextWake` has come. `pointer` is the pointer's offset from the creature in points (y down), if known.
    mutating func wake(now: Double, pointer: (dx: Double, dy: Double)? = nil) -> MascotGesture? {
        guard !isPaused, running == nil else { return nil }
        settle(now)
        nextWake = nil
        if let end = moodEnds, now >= end - 1e-6 {
            moodEnds = nil
            mood = resting(now)
            return start(.blink, now: now, force: true)
        }
        if pointerOver {
            if mood == .asleep || mood == .drowsy {
                mood = resting(now)
                return start(.wake, now: now, force: true)
            }
            pets += 1
            switch pets {
            case 1: return start(reduceMotion ? .blink : .pet, now: now, force: true)
            case 2...4: return start(reduceMotion ? .blink : .petMore, now: now, force: true)
            default: break
            }
        }
        let quiet = now - lastActivity
        if mood == .idle, quiet > sleepAfter * 0.75 {
            mood = .drowsy
            return start(.yawn, now: now, force: true)
        }
        if mood == .drowsy, quiet > sleepAfter {
            fallsAsleep = true
            return start(.dozeOff, now: now, force: true)
        }
        let blinkDue = now >= nextBlink - 1e-6, moveDue = now >= nextMove - 1e-6
        guard blinkDue || moveDue else { schedule(now); return nil }
        let gesture = moveDue ? choose(now, pointer) : (Double.random(in: 0..<1, using: &dice) < 0.16 ? .doubleBlink : .blink)
        return start(gesture, now: now, force: false)
    }

    /// The gesture is over and everything rests again. Returns true when the mood changed and its pose must be taken.
    @discardableResult
    mutating func finished(steps: Int, now: Double) -> Bool {
        settle(now)
        purse = max(-capacity, purse - Double(steps))
        let was = running
        running = nil
        var changed = false
        if case .dozeOff = was, fallsAsleep {
            mood = .asleep
            fallsAsleep = false
            changed = true
        }
        if case .glance = was { gazeHeld = true } else if was != nil { gazeHeld = false }
        guard !isPaused else { return changed }
        plan(after: was, now: now)
        return changed
    }

    mutating func pause(_ reason: Pause, now: Double) {
        settle(now)
        pauses.insert(reason)
        nextWake = nil
        running = nil
        fallsAsleep = false
    }

    /// Returns a gesture when the creature should show that it is back.
    mutating func resume(_ reason: Pause, now: Double) -> MascotGesture? {
        guard pauses.remove(reason) != nil, pauses.isEmpty else { return nil }
        settle(now)
        if let end = moodEnds, now >= end { moodEnds = nil; mood = resting(now) }
        if reason == .displaysAsleep || reason == .sessionAway {
            lastActivity = now
            if mood == .asleep || mood == .drowsy || mood == .idle { mood = resting(now); return start(.wake, now: now, force: true) }
        }
        if reason == .tucked, purse > 0 {
            // Down again: a look around, or the question it came with.
            if mood == .waiting { return start(.nudge, now: now, force: true) }
            if mood == .idle || mood == .busy { return start(.hello, now: now, force: true) }
        }
        schedule(now, soon: true)
        return nil
    }

    /// Somebody is around: the pointer stays near it for a moment, or a stroll is due while somebody works at the Mac. The
    /// time until it falls asleep starts again, and a drowsy or sleeping one wakes up (the gesture to play then). Only the
    /// terminal, the panel and a click counted before (2026-12-18), so one who worked in other apps found it asleep.
    mutating func company(now: Double) -> MascotGesture? {
        guard !isPaused else { return nil }
        settle(now)
        lastActivity = now
        guard mood == .asleep || mood == .drowsy else { return nil }
        if let g = running, Self.rank(g) >= 3 { return nil }
        mood = resting(now)
        fallsAsleep = false
        return start(.wake, now: now, force: true)
    }

    /// The pointer rests on it: what it does then is petting, and its face belongs to that.
    var isPetted: Bool { pointerOver }

    /// What it does about a small answer to the pointer.
    enum Answer: Equatable, Sendable {
        /// Not now: asleep for a start, a status gesture runs, paused, or it can no longer afford a start.
        case none
        /// The reaction itself.
        case react
        /// This gesture instead (a click wakes it up).
        case play(MascotGesture)
    }

    /// A small answer to the pointer (`MascotReaction`). A click counts as company: the time until it falls asleep starts again.
    mutating func answer(_ r: MascotReaction, now: Double) -> Answer {
        guard !isPaused else { return .none }
        if let g = running, Self.rank(g) >= 3 { return .none }
        settle(now)
        let slept = mood == .asleep || mood == .drowsy
        switch r {
        case .flinch:
            // A start is idle life: only while it can afford it, and not from its sleep.
            guard !slept, purse > -capacity * 0.5 else { return .none }
        case .boop, .perk:
            lastActivity = now
            if slept {
                mood = resting(now)
                fallsAsleep = false
                return start(.wake, now: now, force: true).map { .play($0) } ?? .none
            }
        }
        return .react
    }

    /// The pointer moves somewhere near. The eyes go along, as far as the purse allows; never at the cost of a reaction.
    mutating func follow(dx: Double, dy: Double, now: Double) -> MascotGesture? {
        guard !isPaused, running == nil, !pointerOver, !reduceMotion, mood == .idle || mood == .busy, now - followed.at > 0.35 else { return nil }
        let d = max(40, hypot(dx, dy)), x = max(-1, min(1, dx / d * 1.15)), y = max(-1, min(1, dy / d * 1.15))
        guard !gazeHeld || hypot(x - followed.x, y - followed.y) > 0.3 else { return nil }
        settle(now)
        guard purse > 12 else { return nil }
        followed = (x, y, now)
        return start(.glance(x: x, y: y), now: now, force: true)
    }

    // MARK: planning

    /// The mood when nothing special goes on.
    private func resting(_ now: Double) -> MascotMood {
        switch status {
        case .busy: return .busy
        case .waiting: return .waiting
        default: return .idle
        }
    }

    private static func rank(_ g: MascotGesture) -> Int {
        switch g {
        case .alert: return 5
        case .joy, .dismay: return 4
        case .wake, .arrive: return 3
        case .pet, .petMore, .hello: return 2
        default: return 1
        }
    }

    private mutating func start(_ g: MascotGesture?, now: Double, force: Bool) -> MascotGesture? {
        guard var g else {
            if running == nil { schedule(now, soon: true) }
            return nil
        }
        if reduceMotion {
            // Moods cross-fade by themselves; the only movement left is a blink.
            guard !g.isReaction, case .blink = reduced(g) else {
                if running == nil { plan(after: nil, now: now) }
                return nil
            }
            g = .blink
        }
        if let r = running, Self.rank(r) > Self.rank(g) { return nil }
        if !force {
            let cost = MascotMoves.script(g, .cursor).expectedSteps
            if purse < cost {
                // Not enough saved: stay still until it is.
                var t = now + (cost - purse) / income + 0.05
                // A mood that is over ends in time, whatever the purse says.
                if let end = moodEnds { t = min(t, max(now + 0.05, end)) }
                nextWake = t
                return nil
            }
        }
        running = g
        nextWake = nil
        return g
    }

    private func reduced(_ g: MascotGesture) -> MascotGesture { mood == .asleep ? .breathe : .blink }

    private mutating func plan(after g: MascotGesture?, now: Double) {
        if pointerOver, pets < 4 {
            nextWake = now + Double.random(in: 0.35...0.9, using: &dice)
            return
        }
        if gazeHeld {
            // Eyes do not stay on one point for long.
            nextBlink = now + Double.random(in: 0.7...2.2, using: &dice)
            nextMove = max(nextMove, nextBlink + 2)
            commit(now)
            return
        }
        switch g {
        case .blink, .doubleBlink: nextBlink = now + blinkPause()
        case .none: if nextBlink <= now { nextBlink = now + blinkPause() }; if nextMove <= now { nextMove = now + movePause(now) }
        default:
            nextMove = now + movePause(now)
            nextBlink = max(nextBlink, now + Double.random(in: 1.2...3.5, using: &dice))
        }
        commit(now)
    }

    /// (Re)builds both appointments, for example after an event.
    private mutating func schedule(_ now: Double, soon: Bool = false) {
        if nextBlink <= now { nextBlink = now + (soon ? Double.random(in: 0.8...2, using: &dice) : blinkPause()) }
        if nextMove <= now { nextMove = now + movePause(now) * (soon ? 0.5 : 1) }
        guard !isPaused, running == nil else { return }
        commit(now)
    }

    private mutating func commit(_ now: Double) {
        var t = min(nextMove, mood == .asleep ? .infinity : nextBlink)
        if let end = moodEnds { t = min(t, end) }
        if mood == .idle { t = min(t, max(now + 1, lastActivity + sleepAfter * 0.75 + 0.1)) }
        if mood == .drowsy { t = min(t, max(now + 1, lastActivity + sleepAfter + 0.1)) }
        nextWake = max(now + 0.05, t)
    }

    private mutating func blinkPause() -> Double {
        switch mood {
        case .drowsy: return dice.pause(6 * pace)
        case .waiting: return dice.pause(7 * pace)
        default: return dice.pause(4.8 * pace)
        }
    }

    private mutating func movePause(_ now: Double) -> Double {
        let long = max(0, now - statusSince)
        switch mood {
        case .idle: return dice.pause(13 * pace)
        case .drowsy: return dice.pause(20 * pace)
        case .asleep: return dice.pause(9 * pace) * min(4, 1 + max(0, now - lastActivity - sleepAfter) / 600)
        case .busy: return dice.pause(11 * pace) * min(3, 1 + long / 300)
        // Asks again after 20 s, then less and less often.
        case .waiting: return (nudges < 5 ? 18 + 14 * Double(nudges) : 150) * Double.random(in: 0.85...1.25, using: &dice) * max(1, pace)
        case .done, .failed: return dice.pause(6)
        }
    }

    private mutating func choose(_ now: Double, _ pointer: (dx: Double, dy: Double)?) -> MascotGesture {
        func roll(_ options: [(MascotGesture, Double)], _ dice: inout MascotDice) -> MascotGesture {
            let open = options.filter { !recent.contains($0.0.name.prefix(8).description) }
            let list = open.isEmpty ? options : open
            var x = Double.random(in: 0..<list.reduce(0) { $0 + $1.1 }, using: &dice)
            for (g, w) in list { x -= w; if x < 0 { return g } }
            return list[0].0
        }
        let g: MascotGesture
        switch mood {
        case .asleep:
            g = roll([(.breathe, 4), (.dream, 1.6)], &dice)
            return g
        case .drowsy:
            g = roll([(.yawn, 2), (.fidget, 1), (.blink, 2)], &dice)
        case .busy:
            g = roll([(.work, 5), (.fidget, 1.5), (.lookAround, 0.6), (aimlessGlance(), 1.2)], &dice)
        case .waiting:
            nudges += 1
            return .nudge
        case .idle, .done, .failed:
            var options: [(MascotGesture, Double)] = [(.fidget, 2.4), (aimlessGlance(), 3), (.lookAround, 1.3), (.stretch, 0.9), (.yawn, 0.4)]
            options += (0..<MascotMoves.trickCount).map { (.trick($0), 1.1) }
            if let p = pointer, hypot(p.dx, p.dy) < 340 {
                let d = max(40, hypot(p.dx, p.dy))
                options.append((.glance(x: max(-1, min(1, p.dx / d * 1.15)), y: max(-1, min(1, p.dy / d * 1.15))), 6))
            }
            g = roll(options, &dice)
        }
        recent.append(String(g.name.prefix(8)))
        if recent.count > 3 { recent.removeFirst() }
        return g
    }

    private mutating func aimlessGlance() -> MascotGesture {
        let side = Bool.random(using: &dice) ? 1.0 : -1
        return .glance(x: side * Double.random(in: 0.5...1, using: &dice), y: Double.random(in: -0.5...0.8, using: &dice))
    }
}
