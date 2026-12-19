import CoreGraphics
import Foundation

/// Where a hanging mascot stays at rest.
public enum MascotPerch: String, CaseIterable, Sendable, Codable {
    /// Under the notch, holding on to its lower edge. It covers at most 24 pt of what lies there, never takes a click and
    /// pulls itself up when the pointer or a window control needs the place.
    case below
    /// In a small black ear on the left of the notch, inside the menu bar.
    case beside

    /// Name for the settings window.
    public var title: String {
        switch self {
        case .below: return NotchKitStrings.below
        case .beside: return NotchKitStrings.beside
        }
    }
}

extension MascotKind {
    /// Can hang under the notch. The others stand or lie in their ear and ignore `NotchIsland.mascotPlace`.
    public var canHangBelow: Bool { self == .bat }
}

/// How big a character is drawn in a place and what is free around it.
struct MascotStance: Equatable {
    var scale: CGFloat = 1
    var room: CGFloat = 60
    var depth: CGFloat = 21.4
    var onBlack = false

    static let below = MascotStance()

    /// In the ear or the capsule, `height` points high; `half` is the free space to each side of its middle.
    static func beside(_ kind: MascotKind, height: CGFloat, half: CGFloat = 18) -> MascotStance {
        guard kind == .bat else { return MascotStance(scale: height / 32) }
        let scale = height / 24.6
        return MascotStance(scale: scale, room: half / scale, depth: 23.2, onBlack: true)
    }

    /// In a card, left of the text.
    static func card(_ kind: MascotKind, scale: CGFloat) -> MascotStance {
        guard kind == .bat else { return MascotStance(scale: scale) }
        return MascotStance(scale: scale * 1.2, room: 33 / (scale * 1.2), depth: 22.5, onBlack: true)
    }
}

/// The place under the notch's edge and who else needs it. Pure; AppKit global coordinates unless it says otherwise.
struct PerchZone: Equatable {
    /// The middle of the island's lower edge.
    var edge: CGPoint
    /// Places along the edge, the middle first. The housing is 185 pt wide, so it can step aside from a window's buttons.
    static let spots: [CGFloat] = [0, -58, 58]
    /// Half of what the resting bat covers, and how far it hangs down.
    static let half: CGFloat = 13
    static let reach: CGFloat = 24
    /// It leaves when the pointer is this close, and comes back only when it is this much farther away.
    static let shy: CGFloat = 34
    static let back: CGFloat = 18
    /// A window's close, minimise and zoom buttons, from its top left corner; also with a tall toolbar.
    static let buttons = CGSize(width: 82, height: 44)

    /// The pointer comes near from below or from the side. On the notch itself it is welcome: that is how the bat is petted.
    func isNear(_ p: CGPoint, spot: CGFloat, away: Bool) -> Bool {
        let d = Self.shy + (away ? Self.back : 0)
        return p.y < edge.y && p.y > edge.y - Self.reach - d && abs(p.x - edge.x - spot) < Self.half + d
    }

    /// Seconds until the next look at a moving pointer: no longer than a fast one (4000 pt/s) needs to come near.
    func pause(_ p: CGPoint, spot: CGFloat) -> Double {
        let dx = max(0, abs(p.x - edge.x - spot) - Self.half - Self.shy)
        let dy = max(0, p.y - edge.y, edge.y - Self.reach - Self.shy - p.y)
        return min(max(hypot(dx, dy) / 4000, Self.quick), Self.slow)
    }
    static let quick = 1.0 / 30
    static let slow = 0.25

    /// The first free spot: no window button under it. Nil: none, the bat stays in the notch.
    /// - Parameters:
    ///   - windows: frames of the visible windows, front to back, y down from the top of the main display
    ///   - mainTop: `NSScreen.screens[0].frame.maxY`
    ///   - first: where it hangs now; kept if it is free
    func freeSpot(windows: [CGRect], mainTop: CGFloat, first: CGFloat? = nil) -> CGFloat? {
        ((first.map { [$0] } ?? []) + Self.spots).first { spot in
            let bat = CGRect(x: edge.x + spot - Self.half, y: mainTop - edge.y, width: 2 * Self.half, height: Self.reach)
            for w in windows {
                if CGRect(origin: w.origin, size: Self.buttons).intersects(bat) { return false }
                // It hides everything behind it. Its top edge is a point or two below the housing.
                if w.insetBy(dx: 0, dy: -3).contains(bat) { return true }
            }
            return true
        }
    }
}
