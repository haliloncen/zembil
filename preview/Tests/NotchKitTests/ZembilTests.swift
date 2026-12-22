import AppKit
import Testing
@testable import NotchKit

/// The basket: what may never happen while it hangs beside the camera. `CastTests` tells its moods apart.
@MainActor
@Suite struct ZembilTests {
    static let gestures: [MascotGesture] = [.blink, .doubleBlink, .glance(x: 1, y: -1), .glance(x: -1, y: 1), .lookAround, .fidget, .stretch, .yawn, .trick(0), .trick(1),
                                            .trick(2), .trick(3), .dozeOff, .breathe, .dream, .wake, .pet, .petMore, .work, .alert, .nudge, .joy, .dismay, .hello, .arrive]

    /// Every pose of every gesture in every mood, with the changes in `place` (ear, capsule or card).
    private func everyPose(_ place: [MascotChannel: Double], _ look: (MascotPose, String) -> Void) {
        for mood in MascotMood.allCases {
            for g in Self.gestures {
                var rig = MascotRig(base: ZembilMoves.pose(mood).with(place))
                rig.play(ZembilMoves.script(g, mood: mood))
                look(rig.pose, "\(mood) \(g.name)")
                while rig.step(1.0 / 60) { look(rig.pose, "\(mood) \(g.name)") }
            }
        }
    }

    @Test func neverReachesBelowTheRoomThereIs() {
        // Beside the notch the window ends 13 pt under the edge, the capsule and the list end with the ear's height, a card leaves 7 units more.
        for (place, overhang, floor) in [([.ledge: 1], 12, 44), ([.ledge: 1], 6.2, 38.2), ([.ledge: 0], 12, 32), ([.ledge: 0, .room: 1], 12, 39)] as [([MascotChannel: Double], CGFloat, CGFloat)] {
            var deepest: (CGFloat, String) = (0, "")
            everyPose(place) { pose, name in
                let b = ZembilArt.hang(pose, MascotLook(overhang: overhang)).bottom
                if b > deepest.0 { deepest = (b, name) }
            }
            #expect(deepest.0 <= floor + 0.8, "\(deepest.1) ends at \(deepest.0), the room at \(floor)")
        }
    }

    @Test func staysInsideItsEar() {
        // The ear is 38 pt wide and the housing begins right of it; the bowl never gets there.
        everyPose([.ledge: 1]) { pose, name in
            let g = ZembilArt.hang(pose, MascotLook())
            for x in [-g.w, g.w] {
                let q = CGPoint(x: x, y: 0).applying(g.basket)
                #expect(abs(q.x) < 18.5, "\(name): the rim is at \(q.x)")
            }
        }
    }

    @Test func everyPoseHasANumberForAnAnswer() {
        // The drawing itself, at extremes a spring can reach.
        let art = MascotArt.make(.zembil, unit: 1, origin: .zero, backing: 2)
        everyPose([:]) { pose, _ in art.draw(pose, MascotLook()) }
        for c in MascotChannel.allCases {
            for v in [-60.0, -1.5, 0, 1.5, 60] { art.draw(ZembilMoves.pose(.busy).with([c: v]), MascotLook()) }
        }
        func check(_ l: CALayer) {
            if let p = (l as? CAShapeLayer)?.path, !p.isEmpty { #expect(p.boundingBoxOfPath.width.isFinite && p.boundingBoxOfPath.height.isFinite) }
            l.sublayers?.forEach(check)
        }
        check(art.root)
    }
}
