import CoreGraphics

/// How the creature at home holds itself while it is teased: a pose on top of its mood, a shift of the whole body and, for one
/// that hangs below the edge, how far it peeps out when it has pulled itself up. Pure.
struct MascotAttitude: Equatable, Sendable {
    var pose: [MascotChannel: Double] = [:]
    /// Units, y down.
    var shift = CGPoint.zero
    /// Pulled up behind the edge, it shows this many units less than all of itself (instead of none).
    var peep: CGFloat?

    /// Where the housing is from its middle, if it lives beside one: what goes there cannot be seen.
    static let housing: CGFloat = 18.5

    /// It has noticed: looks at the pointer, makes itself small, ears back, leans or slides away from its side.
    /// - Parameters:
    ///   - side: where the pointer is, -1 left, 1 right
    ///   - look: the pointer from its middle, units, y down
    ///   - tucked: it hangs below the edge and has pulled itself up already
    static func bothered(_ kind: MascotKind, side: CGFloat, look: CGPoint, tucked: Bool = false) -> MascotAttitude {
        var a = MascotAttitude(pose: gaze(look))
        let s = Double(side)
        switch kind {
        case .cat:
            a.pose.merge([.earL: -17, .earR: -17, .squash: -0.12, .y: 2.4, .rot: -7 * s, .wide: 0.45, .open: 1.06, .smile: 0, .tail: -18, .curl: 30]) { $1 }
            a.shift = CGPoint(x: -3 * side, y: 0)
        case .flame:
            // As from a draught: the fire bends away from it, burns lower and cooler, a small worried mouth.
            a.pose.merge([.tail: -15 * s, .rot: -4 * s, .squash: -0.1, .reach: -2.4, .wing: 0, .tint: 0, .wide: 0.8, .open: 1.08, .smile: -0.2, .mouth: 0.18]) { $1 }
            a.shift = CGPoint(x: -2.5 * side, y: 0)
        case .zembil:
            // Down into the basket up to its eyes, up the rope a little, turned away.
            a.pose.merge([.rise: -1.7, .open: 0.85, .wide: 0.5, .rot: -7 * s, .reach: -5.5]) { $1 }
            a.shift = CGPoint(x: -2 * side, y: 0)
        case .bat:
            a.pose.merge([.earL: -14, .earR: -14, .squash: -0.1, .open: 1.06, .wide: 0.6, .rot: -10 * s]) { $1 }
            // Only the face, upside down, under the edge.
            if tucked { a.peep = 20 }
        case .cursor, .drop:
            a.pose.merge([.squash: -0.1, .rot: -5 * s]) { $1 }
            a.shift = CGPoint(x: -2 * side, y: 0)
        }
        return a
    }

    /// It gets away: behind the housing, or pulled up behind the edge at its other side, and peeps out now and then.
    /// - Parameter housing: there is a camera housing beside it to hide behind; on a plain capsule it ducks down instead
    static func away(_ kind: MascotKind, side: CGFloat, look: CGPoint, peeping: Bool, housing: Bool, tucked: Bool = false) -> MascotAttitude {
        var a = bothered(kind, side: side, look: look, tucked: tucked)
        if kind == .bat {
            // Along the edge, away from the pointer, and only the eyes now and then.
            a.shift = CGPoint(x: -26 * side, y: 0)
            a.peep = tucked ? (peeping ? 20 : nil) : nil
            if !tucked { a.pose[.rot] = -18 * Double(side) }
            return a
        }
        guard housing else {
            // Nothing to hide behind: as small and low as it gets. A fire becomes an ember, a basket pulls itself up.
            switch kind {
            case .flame: a.pose.merge([.sleep: 0.65, .open: 1, .wide: 0.6, .tail: 0, .mouth: 0]) { $1 }
            case .zembil: a.pose.merge([.reach: -9, .rise: -2.6]) { $1 }
            default:
                a.pose[.squash] = -0.22
                a.pose[.y] = (a.pose[.y] ?? 0) + 3
            }
            a.shift = CGPoint(x: -4 * side, y: kind == .zembil ? 0 : 3)
            return a
        }
        // Behind the camera, which is on its right; a peeping eye looks out from there.
        // Up a little as well: below the housing the screen begins.
        a.shift = CGPoint(x: peeping ? housing17 : housing27, y: peeping ? -2 : -5)
        a.pose[.rot] = peeping ? 6 : 0
        // Nothing may hang out under the housing.
        a.pose[.ledge] = 0
        switch kind {
        case .flame:
            // Low behind it, its light at the housing's edge; peeping it leans out.
            a.pose.merge([.reach: -3.2, .wing: 0, .tail: peeping ? -12 : 0, .rot: 0]) { $1 }
            a.shift.y = peeping ? 0 : -2
        case .zembil:
            // Up its rope and behind; peeping, the basket leans out with its eyes over the rim.
            a.shift.x = peeping ? 18 : 32
            a.shift.y = 0
            a.pose.merge([.reach: -8, .rise: peeping ? -0.6 : -3, .rot: peeping ? 10 : 0, .open: peeping ? 0.9 : 0.6]) { $1 }
        default: break
        }
        a.pose.merge(gaze(look - a.shift)) { $1 }
        return a
    }

    private static let housing17: CGFloat = 17, housing27: CGFloat = 28

    static func gaze(_ look: CGPoint) -> [MascotChannel: Double] {
        let d = max(30, hypot(look.x, look.y))
        return [.lookX: Double(max(-1, min(1, look.x / d * 1.2))), .lookY: Double(max(-1, min(1, look.y / d * 1.2)))]
    }
}
