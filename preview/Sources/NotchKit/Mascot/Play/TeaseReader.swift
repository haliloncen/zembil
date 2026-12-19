import CoreGraphics
import Foundation

/// Reads from the pointer's path whether somebody is teasing the mascot, stroking it, or only passing by. Pure: points and
/// times come in, in whatever coordinates the zones have.
///
/// What counts is contact, not nearness: a quick entry into the creature's own body (a poke) and a quick turn right beside it.
/// Both fade within seconds. A poke only counts when the pointer turns back close by soon after: a hand on its way from a
/// menu to a status item passes through the creature in the menu bar and counts nothing, a teasing one comes back. A menu
/// next to the notch is turns without contact; neither adds up.
struct TeaseReader: Sendable {
    /// What the creature covers: where it lives and, when it has dodged, where it is now.
    var zones: [CGRect] = []

    /// A poke is faster than this when it enters; slower is a caress (points per second).
    static let quick = 140.0
    /// This slow inside the body for `settle` seconds is stroking.
    static let slow = 90.0
    static let settle = 0.35
    /// How far from the body a turn still means it.
    static let beside: CGFloat = 24
    /// A leg of a to and fro: shorter is a hand that corrects its aim, longer or slower goes from one thing to the next.
    static let leg: ClosedRange<CGFloat> = 12...110
    static let legSeconds = 0.6
    /// What a poke counts once the pointer turns back within `comesBack` of the creature, within `backSeconds` of the entry.
    static let poke = 1.0
    static let comesBack: CGFloat = 90
    static let backSeconds = 0.9
    static let turn = 0.35
    /// What was done counts half after this many seconds.
    static let halfLife = 1.8

    /// Pokes and turns so far, and when the last one was.
    private(set) var touches = 0
    private(set) var lastTouch = -Double.infinity
    /// The last look at the pointer, and how fast it was then.
    private(set) var last: (p: CGPoint, t: Double)?
    private(set) var speed = 0.0
    private(set) var lastMove = -Double.infinity
    /// It rests on the creature or moves over it slowly.
    private(set) var isStroking = false

    private var heat = 0.0
    /// When a poke entered that has not turned back yet.
    private var pending: Double?
    private var heatAt = 0.0
    private var armed = true
    private var slowSince: Double?
    private var axes = [Axis(), Axis()]

    /// Finds the turning points of one coordinate.
    private struct Axis {
        var direction = 0
        var start: CGFloat = 0, startAt = 0.0
        var tip: CGFloat = 0, tipAt = 0.0, tipPoint = CGPoint.zero
        var fresh = true

        /// A finished leg: where it turned, how long it was and how long it took.
        mutating func see(_ v: CGFloat, _ p: CGPoint, _ t: Double) -> (at: CGPoint, length: CGFloat, seconds: Double)? {
            if fresh { self = Axis(); fresh = false; start = v; startAt = t; tip = v; tipAt = t; tipPoint = p; return nil }
            let floor = TeaseReader.leg.lowerBound
            if direction == 0 {
                guard abs(v - start) >= floor else { return nil }
                direction = v > start ? 1 : -1
                tip = v; tipAt = t; tipPoint = p
                return nil
            }
            if (v - tip) * CGFloat(direction) >= 0 { tip = v; tipAt = t; tipPoint = p; return nil }
            guard abs(v - tip) >= floor else { return nil }
            let leg = (tipPoint, abs(tip - start), tipAt - startAt)
            start = tip; startAt = tipAt
            direction = -direction
            tip = v; tipAt = t; tipPoint = p
            return leg
        }
    }

    /// How much it has been teased lately.
    func level(at t: Double) -> Double { heat * pow(0.5, max(0, t - heatAt) / Self.halfLife) }

    func distance(_ p: CGPoint) -> CGFloat {
        zones.map { hypot(max(0, $0.minX - p.x, p.x - $0.maxX), max(0, $0.minY - p.y, p.y - $0.maxY)) }.min() ?? .infinity
    }

    mutating func see(_ p: CGPoint, at t: Double) {
        defer { last = (p, t) }
        guard let was = last, t - was.t < 0.4 else {
            // It had been resting: a new journey begins.
            axes = [Axis(), Axis()]
            for i in 0..<2 { _ = axes[i].see(i == 0 ? p.x : p.y, p, t) }
            speed = 0
            armed = distance(p) > 5
            track(p, t)
            return
        }
        let dt = max(1e-3, t - was.t), way = hypot(p.x - was.p.x, p.y - was.p.y)
        speed = Double(way) / dt
        if way > 0.5 { lastMove = t }
        if armed, speed > Self.quick, zones.contains(where: { Self.crosses($0, was.p, p) }) {
            pending = t
            armed = false
        }
        // Out again, or right through it between two looks: the next entry counts.
        let away = distance(p)
        if away > 5 { armed = true }
        if let since = pending, t - since > Self.backSeconds || away > Self.comesBack * 1.5 { pending = nil }
        for i in 0..<2 {
            guard let leg = axes[i].see(i == 0 ? p.x : p.y, p, t) else { continue }
            let near = distance(leg.at)
            if pending != nil, near < Self.comesBack {
                touch(Self.poke, t)
                pending = nil
            }
            if Self.leg.contains(leg.length), leg.seconds < Self.legSeconds, near < Self.beside { touch(Self.turn, t) }
        }
        track(p, t)
    }

    /// Time has passed without a movement: a pointer that rests on the creature strokes it.
    mutating func rest(at t: Double) {
        guard let last else { return }
        if t - last.t > 0.15 { speed = 0 }
        track(last.p, t)
    }

    /// When `rest` should be asked again because stroking may begin.
    var strokeDue: Double? { isStroking ? nil : slowSince.map { $0 + Self.settle } }

    private mutating func track(_ p: CGPoint, _ t: Double) {
        guard zones.contains(where: { $0.contains(p) }), speed < Self.slow, level(at: t) < 1.6 else {
            slowSince = nil
            // A hand that strokes may be a little quicker than one that begins to.
            if isStroking, distance(p) > 4 || speed > Self.quick * 1.6 { isStroking = false }
            return
        }
        slowSince = slowSince ?? t
        if t - slowSince! >= Self.settle - 1e-6 { isStroking = true }
    }

    private mutating func touch(_ amount: Double, _ t: Double) {
        heat = level(at: t) + amount
        heatAt = t
        touches += 1
        lastTouch = t
    }

    /// Asked to play: the pointer counts as moving now (a game with a pointer that rests ends after a while).
    mutating func invited(at t: Double, pointer p: CGPoint) {
        lastMove = t
        last = (p, t)
    }

    /// Nothing of what happened so far counts any more (a button was pressed, a question came up).
    mutating func forget() {
        self = TeaseReader(zones: zones)
    }

    init(zones: [CGRect] = []) { self.zones = zones }

    /// The way from `a` to `b` touches `r` (Liang and Barsky).
    static func crosses(_ r: CGRect, _ a: CGPoint, _ b: CGPoint) -> Bool {
        var t0: CGFloat = 0, t1: CGFloat = 1
        let dx = b.x - a.x, dy = b.y - a.y
        for (p, q) in [(-dx, a.x - r.minX), (dx, r.maxX - a.x), (-dy, a.y - r.minY), (dy, r.maxY - a.y)] {
            if p == 0 { if q < 0 { return false }; continue }
            let u = q / p
            if p < 0 { t0 = max(t0, u) } else { t1 = min(t1, u) }
            if t0 > t1 { return false }
        }
        return true
    }
}
