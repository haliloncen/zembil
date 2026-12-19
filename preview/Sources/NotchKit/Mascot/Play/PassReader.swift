import CoreGraphics
import Foundation

/// Finds the pointer shooting past the creature close by, for a start (`MascotReaction.flinch`). Pure: points around the
/// creature's home, y down, and the times of the looks. It is no teasing and counts nothing for the game; it only keeps
/// the starts apart, so that a busy hand in the menu bar gets one now and then, not one each time.
struct PassReader: Sendable {
    /// Faster than this between two looks (points per second).
    static let speed = 900.0
    /// The way between two looks comes this close to the creature's body (points).
    static let near: CGFloat = 16
    /// Two looks further apart than this are no movement: the pointer rested in between.
    static let gap = 0.3

    /// Seconds between two starts: Sakin rarer, Oyuncu more often.
    static func quiet(_ energy: MascotEnergy) -> Double {
        switch energy {
        case .calm: return 6
        case .normal: return 4
        case .playful: return 2.5
        }
    }

    private var last: (p: CGPoint, t: Double)?
    private var quietUntil = -Double.infinity
    /// Starts so far, for the tests.
    private(set) var count = 0

    /// The pointer is at `p` now. Returns the side it passed on (-1 left, 1 right) when that was a quick pass close by.
    mutating func see(_ p: CGPoint, at t: Double, zone: CGRect, energy: MascotEnergy) -> CGFloat? {
        defer { last = (p, t) }
        guard let was = last, t - was.t < Self.gap, t - was.t > 1e-4 else { return nil }
        let way = hypot(p.x - was.p.x, p.y - was.p.y)
        guard Double(way) / (t - was.t) > Self.speed, t >= quietUntil else { return nil }
        let around = zone.insetBy(dx: -Self.near, dy: -Self.near)
        guard TeaseReader.crosses(around, was.p, p) else { return nil }
        quietUntil = t + Self.quiet(energy)
        count += 1
        // The side of its middle the pointer went by; straight through, the side it came from.
        let closest = Self.closest(to: CGPoint(x: zone.midX, y: zone.midY), from: was.p, to: p)
        if abs(closest.x - zone.midX) > 4 { return closest.x < zone.midX ? -1 : 1 }
        return p.x > was.p.x ? -1 : 1
    }

    /// Something else is going on: the next look starts afresh.
    mutating func forget() { last = nil }

    static func closest(to c: CGPoint, from a: CGPoint, to b: CGPoint) -> CGPoint {
        let dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy
        guard l > 0 else { return a }
        let u = max(0, min(1, ((c.x - a.x) * dx + (c.y - a.y) * dy) / l))
        return CGPoint(x: a.x + u * dx, y: a.y + u * dy)
    }
}
