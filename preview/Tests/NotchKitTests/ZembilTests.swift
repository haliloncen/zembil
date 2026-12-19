import AppKit
import Testing
@testable import NotchKit

/// The basket: what may never happen while it hangs beside the camera, and that its moods can be told apart.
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

    @Test func comesFromAboveTheScreen() {
        for mood in MascotMood.allCases where mood != .failed {
            #expect(ZembilArt.hang(MascotMoves.entrance(mood, .zembil), MascotLook()).bottom < 0)
        }
        // The others still come out from behind the camera.
        #expect(MascotMoves.entrance(.idle, .cat)[.x] == 32)
    }

    @Test func theRopeTellsTheMood() {
        func bottom(_ m: MascotMood) -> CGFloat { ZembilArt.hang(ZembilMoves.pose(m), MascotLook()).bottom }
        #expect(bottom(.idle) < 28)
        #expect(bottom(.busy) > bottom(.idle) + 7)
        #expect(bottom(.waiting) > bottom(.busy) + 4)
        // Each thing belongs to one mood only.
        for m in MascotMood.allCases {
            let p = ZembilMoves.pose(m)
            #expect((p[.goods] > 0) == (m == .busy) && (p[.note] > 0) == (m == .waiting) && (p[.gift] > 0) == (m == .done) && (p[.slip] > 0) == (m == .failed))
            // Shut eyes mean sleep, or laughing: those curve the other way, as in the drawing the owner saw.
            #expect((p[.open] == 0) == (m == .asleep || m == .done))
            #expect((p[.joy] == 1) == (m == .done))
        }
    }

    @Test func swingsLikeSomethingHeavy() {
        var rig = MascotRig(base: ZembilMoves.pose(.idle))
        rig.push(.swing, speed: 40)
        var swing: [Double] = [], lag = 0.0
        while rig.step(1.0 / 60) {
            swing.append(rig.pose[.swing])
            lag = max(lag, abs(rig.pose[.tip] - rig.pose[.swing]))
        }
        let turns = zip(swing, swing.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count
        #expect(turns >= 3, "it goes to and fro")
        #expect(swing.max()! > 2 && -swing.min()! < swing.max()! * 0.75, "every swing is smaller than the last")
        #expect(lag > 0.5, "the basket follows the rope")
        #expect(swing.count < 60 * 4 && !rig.isMoving)
        // Characters without a rope pay nothing for it.
        var cat = MascotRig(base: MascotMoves.pose(.idle, .cat))
        cat.play(MascotMoves.script(.stretch, .cat))
        while cat.step(1.0 / 60) { #expect(cat.pose[.heave] == cat.pose[.reach] && cat.pose[.tip] == 0) }
    }

    /// Share of the ear's pixels that differ clearly between two moods, at real size on a Retina display.
    private func difference(_ a: CGImage, _ b: CGImage) -> Double {
        func bytes(_ i: CGImage) -> [UInt8] { [UInt8](i.dataProvider!.data! as Data) }
        let x = bytes(a), y = bytes(b)
        var n = 0
        for i in stride(from: 0, to: min(x.count, y.count), by: 4) where (0..<3).contains(where: { abs(Int(x[i + $0]) - Int(y[i + $0])) > 60 }) { n += 1 }
        return Double(n) / Double(x.count / 4)
    }

    @Test func moodsCanBeToldApartAtRealSize() {
        func still(_ m: MascotMood) -> CGImage {
            let c = MascotSheet.cell(.zembil, .init(title: "", mood: m, gesture: nil, at: 0), unit: 1, backing: 2, wallpaper: RGB(hex: 0x2B3A52))
            return MascotSheet.image(c, size: c.frame.size, backing: 2)!
        }
        let shown: [MascotMood] = [.idle, .asleep, .busy, .waiting, .done, .failed]
        let stills = shown.map(still)
        for i in shown.indices {
            for j in shown.indices where j > i {
                let d = difference(stills[i], stills[j])
                #expect(d > (shown[i] == .idle && shown[j] == .asleep ? 0.05 : 0.15), "\(shown[i]) and \(shown[j]): \(d)")
                print("zembil \(shown[i]) / \(shown[j]): \((d * 1000).rounded() / 10) %")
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
