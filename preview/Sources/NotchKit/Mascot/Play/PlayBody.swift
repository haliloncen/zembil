import CoreGraphics
import Foundation

// A creature that is out moves as a body, not as a pose: joints with weight that follow, swing and settle. Units are the
// drawing's own (points at scale 1), the origin is the middle of the edge it lives on, y goes down.

func + (a: CGPoint, b: CGPoint) -> CGPoint { pt(a.x + b.x, a.y + b.y) }
func - (a: CGPoint, b: CGPoint) -> CGPoint { pt(a.x - b.x, a.y - b.y) }
func * (a: CGPoint, k: CGFloat) -> CGPoint { pt(a.x * k, a.y * k) }

extension CGPoint {
    var size: CGFloat { hypot(x, y) }
    /// Straight down when there is no direction.
    var unit: CGPoint { size > 1e-6 ? self * (1 / size) : pt(0, 1) }
    /// A quarter turn.
    var across: CGPoint { pt(-y, x) }
    func dot(_ o: CGPoint) -> CGFloat { x * o.x + y * o.y }
    func limited(_ most: CGFloat) -> CGPoint { size > most ? unit * most : self }
    /// Degrees, 0 to the right, 90 down.
    var degrees: CGFloat { atan2(y, x) * 180 / .pi }
    static func direction(_ degrees: CGFloat) -> CGPoint { pt(cos(degrees * .pi / 180), sin(degrees * .pi / 180)) }
}

/// A point with speed. Everything moves it by forces, so whatever happens next starts from where it is and how fast it goes.
struct Joint: Equatable, Sendable {
    var p: CGPoint
    var v = CGPoint.zero

    init(_ p: CGPoint) { self.p = p }
    init(_ x: CGFloat, _ y: CGFloat) { p = pt(x, y) }

    /// A spring to `to`, which itself moves with `moving`.
    mutating func pull(_ to: CGPoint, moving: CGPoint = .zero, r: Double, d: Double, _ h: Double) {
        let w = CGFloat(2 * .pi / r)
        v = v + ((to - p) * (w * w) + (moving - v) * (2 * CGFloat(d) * w)) * CGFloat(h)
        p = p + v * CGFloat(h)
    }

    /// Hangs from `from` on something `length` long: swings freely across it, gives a little along it.
    mutating func hang(from: CGPoint, moving: CGPoint, length: CGFloat, gravity: CGFloat, drag: CGFloat, r: Double = 0.09, d: Double = 0.75, _ h: Double) {
        let along = (p - from).unit, across = along.across, w = CGFloat(2 * .pi / r), rel = v - moving
        let stretch = (p - from).size - length
        let radial = -w * w * stretch - 2 * CGFloat(d) * w * rel.dot(along)
        // It may swing wide, but not over the top: it is holding on, not tied to it.
        let high = max(0, 0.35 - along.y) * 4 * (across.y < 0 ? -1 : 1)
        let swing = gravity * (across.y + high) - drag * rel.dot(across)
        v = v + (along * radial + across * swing) * CGFloat(h)
        p = p + v * CGFloat(h)
    }

    /// Flies so that it arrives at `to` in `left` seconds with `arriving`, along a smooth curve from its present course.
    mutating func steer(to: CGPoint, arriving: CGPoint, left: Double, most: CGFloat, _ h: Double) {
        let t = CGFloat(max(left, 0.03))
        v = (v + ((to - p) * (6 / (t * t)) - (v * 4 + arriving * 2) * (1 / t)) * CGFloat(h)).limited(most)
        p = p + v * CGFloat(h)
    }
}

/// The same for one number.
struct Soft: Equatable, Sendable {
    var x: CGFloat
    var v: CGFloat = 0
    init(_ x: CGFloat) { self.x = x }
    mutating func pull(_ to: CGFloat, r: Double, d: Double, _ h: Double) {
        let w = CGFloat(2 * .pi / r)
        v += (w * w * (to - x) - 2 * CGFloat(d) * w * v) * CGFloat(h)
        x += v * CGFloat(h)
    }
}

/// The pointer's tip as the creature sees it, in its own units.
struct PlayPointer: Equatable, Sendable {
    var p: CGPoint
    var v = CGPoint.zero
    var speed: CGFloat { v.size }
    /// Where it can be held: the arrow hangs to the lower right of its tip.
    static let grip = pt(3.8, 9)
}

/// A creature that plays. Pure: the stage gives it time and the pointer and draws what it has become.
protocol PlayBody: Sendable {
    /// Takes over from the figure at home, in exactly the pose it has there.
    init(pose: MascotPose, seed: UInt64)
    mutating func begin(_ move: PlayMove, _ pointer: PlayPointer)
    /// Whatever it does, it goes home now. `hurry`: something important is waiting.
    mutating func comeHome(hurry: Bool)
    mutating func step(_ dt: Double, _ pointer: PlayPointer)
    /// In its place, nothing under way.
    var isHome: Bool { get }
    /// The last move got hold of the pointer.
    var caught: Bool { get }
    /// Its place may shift while it is out (the island grows).
    var home: CGPoint { get set }
    /// What it covers right now.
    var bounds: CGRect { get }
    /// The face and everything else the figure at home knows, for going back.
    var pose: MascotPose { get }
    /// For the log.
    var doing: String { get }
}

enum PlayCast {
    /// How far below its drawing's origin the edge is that it rests on (units): the bat hangs from the origin.
    static func edge(_ kind: MascotKind) -> CGFloat { kind == .bat ? 0 : 32 }

    /// What it covers at home, around the body's origin (units, y down).
    static func zone(_ kind: MascotKind) -> CGRect {
        kind == .bat ? CGRect(x: -13, y: 0, width: 26, height: 24) : CGRect(x: -18, y: -24, width: 36, height: 30)
    }

    /// Its eyes, from the body's origin, for looking at the pointer: the flame's are low in its core, the basket's look over its rim.
    static func eyes(_ kind: MascotKind) -> CGPoint {
        switch kind {
        case .bat: return CGPoint(x: 0, y: 13)
        case .flame: return CGPoint(x: 0, y: -7)
        case .zembil: return CGPoint(x: 0, y: -20)
        default: return CGPoint(x: 0, y: -12)
        }
    }

    /// What each creature can do. None: it only gets bothered and away.
    static func moves(_ kind: MascotKind) -> [PlayMove] {
        switch kind {
        case .cat: return CatPlayer.moves
        case .bat: return BatPlayer.moves
        case .flame: return FlamePlayer.moves
        case .zembil: return ZembilPlayer.moves
        case .cursor, .drop: return []
        }
    }

    /// A body for `kind` that takes over from the figure at home in `pose`.
    static func body(_ kind: MascotKind, pose: MascotPose, seed: UInt64) -> (any PlayBody)? {
        switch kind {
        case .cat: return CatPlayer(pose: pose, seed: seed)
        case .bat: return BatPlayer(pose: pose, seed: seed)
        case .flame: return FlamePlayer(pose: pose, seed: seed)
        case .zembil: return ZembilPlayer(pose: pose, seed: seed)
        case .cursor, .drop: return nil
        }
    }
}

@MainActor
extension PlayCast {
    /// The drawing of a body that is out. `origin`: where home is in the host, y down.
    static func art(_ kind: MascotKind, unit: CGFloat, origin: CGPoint, backing: CGFloat) -> MascotArt {
        switch kind {
        case .cat: return CatBodyArt(unit: unit, origin: origin, backing: backing)
        case .flame: return FlameBodyArt(unit: unit, origin: origin, backing: backing)
        case .zembil: return ZembilBodyArt(unit: unit, origin: origin, backing: backing)
        default: return BatArt(unit: unit, origin: origin, backing: backing)
        }
    }

    static func draw(_ body: any PlayBody, _ art: MascotArt, _ look: MascotLook) {
        if let c = body as? CatPlayer, let a = art as? CatBodyArt { a.draw(c) }
        if let c = body as? BatPlayer, let a = art as? BatArt { a.draw(c, look) }
        if let c = body as? FlamePlayer, let a = art as? FlameBodyArt { a.draw(c, look) }
        if let c = body as? ZembilPlayer, let a = art as? ZembilBodyArt { a.draw(c, look) }
    }
}
