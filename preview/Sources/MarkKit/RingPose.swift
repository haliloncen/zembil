import Foundation

/// One look of the ring of light. "Something is running" (a comet with a thinning, fading tail) and a percentage (a solid
/// arc from 12 o'clock on a faint track) are two poses of the same ring, so either can flow into the other.
/// Angles are in turns, clockwise from 12 o'clock.
struct RingPose: Equatable, Sendable {
    /// head, length behind it, comet (1) to solid arc (0), opacity of the track
    var v: SIMD4<Double>

    init(head: Double, length: Double, comet: Double, track: Double) { v = [head, length, comet, track] }
    init(_ v: SIMD4<Double>) { self.v = v }

    var head: Double { v.x }
    var length: Double { min(1, max(0, v.y)) }
    var comet: Double { min(1, max(0, v.z)) }
    var track: Double { min(1, max(0, v.w)) }

    static let trackAlpha = 0.26

    static func progress(_ p: Double) -> RingPose {
        let p = min(1, max(0, p))
        return RingPose(head: p, length: p, comet: 0, track: trackAlpha)
    }

    /// The comet at `phase` (one turn per whole number). It falls faster than it climbs and its tail stretches with its
    /// speed: that is the breathing. `track` is for Increase Contrast.
    static func working(_ phase: Double, track: Double = 0) -> RingPose {
        RingPose(head: phase - breath * sin(2 * .pi * phase) / (2 * .pi), length: 0.35 + 0.33 * speed(phase), comet: 1, track: track)
    }

    /// Of the comet at `phase`, relative to its mean.
    static func speed(_ phase: Double) -> Double { 1 - breath * cos(2 * .pi * phase) }
    static let breath = 0.36

    /// The comet where nothing may move: pictures, and Reduce Motion.
    static let still = RingPose(head: 0.14, length: 0.74, comet: 1, track: 0)
}

/// What the ring is for right now.
enum RingGoal: Equatable, Sendable { case working, progress(Double) }

/// Takes the ring from any pose to any goal without a jump in place or speed, also in the middle of another change:
/// the distance to the goal's own motion dies away like a critically damped spring.
struct RingFlow: Equatable, Sendable {
    private(set) var goal: RingGoal
    private var offset = SIMD4<Double>.zero, velocity = SIMD4<Double>.zero
    private var start = -Double.infinity, omega = 14.0

    init(_ goal: RingGoal) { self.goal = goal }

    /// What is left of the offsets is less than a tenth of a device pixel.
    func isSettled(at time: Double) -> Bool { (time - start) * omega > 9 }
    /// When the last change began.
    var began: Double { start }

    private func left(at time: Double) -> SIMD4<Double> {
        let t = max(0, time - start)
        guard !isSettled(at: time) else { return .zero }
        return (offset + (velocity + omega * offset) * t) * exp(-omega * t)
    }

    private func aim(_ phase: Double, _ track: Double) -> SIMD4<Double> {
        switch goal {
        case .working: RingPose.working(phase, track: track).v
        case let .progress(p): RingPose.progress(p).v
        }
    }

    func pose(at time: Double, phase: Double, track: Double = 0) -> RingPose { RingPose(aim(phase, track) + left(at: time)) }

    /// - Parameter rate: turns of the phase per second, for the speed of the comet.
    /// - Parameter response: about how long it takes to arrive.
    mutating func go(to new: RingGoal, at time: Double, phase: Double, rate: Double, track: Double = 0, response: Double? = nil) {
        guard new != goal else { return }
        let h = 1.0 / 240
        let now = pose(at: time, phase: phase, track: track).v
        let wasMoving = !isSettled(at: time) || goal == .working
        let before = wasMoving ? pose(at: time - h, phase: phase - h * rate, track: track).v : now
        let old = goal
        goal = new
        let there = aim(phase, track)
        var gap = now - there
        // Light only travels forward, except between two percentages.
        switch (old, new) {
        case (.progress, .progress): break
        case (_, .working): gap.x = Self.behind(gap.x, atLeast: -0.05)
        case (.working, .progress): gap.x = Self.behind(gap.x, atLeast: 0.2)
        }
        offset = gap
        velocity = (now - before) / h - (there - aim(phase - h * rate, track)) / h
        start = time
        // A long way takes longer, so that the light never whips round.
        omega = 2 * .pi / (response ?? ((old == .working || new == .working ? 0.36 : 0.26) + 0.24 * min(1.2, abs(gap.x))))
    }

    /// A step too small to glide: the ring is simply there, and a movement under way ends when it would have ended.
    mutating func step(to p: Double) { goal = .progress(p) }

    /// The same angle, seen as a distance still to go: `least`…`least + 1` turns behind.
    private static func behind(_ gap: Double, atLeast least: Double) -> Double {
        let d = (-gap - least).truncatingRemainder(dividingBy: 1)
        return -(least + (d < 0 ? d + 1 : d))
    }

    /// Born as a bead that grows its tail.
    mutating func sprout(at time: Double) {
        guard isSettled(at: time) else { return }
        offset = [0, -0.6, 0, 0]
        velocity = .zero
        start = time
        omega = 2 * .pi / 0.6
    }
}
