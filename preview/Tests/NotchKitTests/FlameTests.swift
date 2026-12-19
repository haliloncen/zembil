import AppKit
import Testing
@testable import NotchKit

/// Alev, judged by its pixels at the size it has beside the notch.
@MainActor
@Suite struct FlameTests {
    /// What is seen of the creature above the edge: rows of the 36 x 32 ear at 2x, the dark background left out.
    private struct Look {
        var lit: [[Bool]] = []
        /// Bright enough to be body, not glow.
        var top = 64, left = 80, right = 0, count = 0
        var hue = (r: 0.0, g: 0.0, b: 0.0)
        var bytes: [Double] = []

        /// Height over the edge and width in points.
        var height: Double { Double(64 - top) / 2 }
        var width: Double { Double(right - left + 1) / 2 }
    }

    private func look(_ pose: MascotPose, backing: CGFloat = 2) throws -> Look {
        let cell = MascotSheet.cell(.flame, MascotSheet.Shot(title: "", mood: .idle, gesture: nil, at: 0), unit: 1, backing: backing, wallpaper: RGB(0, 0, 0), pose: pose)
        let image = try #require(MascotSheet.image(cell, size: cell.bounds.size, backing: backing))
        let data = try #require(image.dataProvider?.data) as Data
        var out = Look(), sum = (0.0, 0.0, 0.0)
        for y in 0..<Int(32 * backing) {
            for x in 0..<image.width {
                let i = y * image.bytesPerRow + x * 4
                let r = Double(data[i]), g = Double(data[i + 1]), b = Double(data[i + 2])
                out.bytes.append(0.3 * r + 0.6 * g + 0.1 * b)
                guard max(r, g, b) > 90 else { continue }
                out.top = min(out.top, y); out.left = min(out.left, x); out.right = max(out.right, x); out.count += 1
                sum = (sum.0 + r, sum.1 + g, sum.2 + b)
            }
        }
        let n = Double(max(1, out.count))
        out.hue = (sum.0 / n, sum.1 / n, sum.2 / n)
        return out
    }

    private func mood(_ m: MascotMood) throws -> Look { try look(FlameMoves.pose(m)) }

    @Test func burnsHigherTheMoreThereIsToDo() throws {
        let asleep = try mood(.asleep), drowsy = try mood(.drowsy), idle = try mood(.idle), busy = try mood(.busy), waiting = try mood(.waiting)
        #expect(asleep.height < drowsy.height - 2)
        #expect(drowsy.height < idle.height - 1)
        // The pair that matters most, from a still picture: a third taller.
        #expect(busy.height > idle.height * 1.3, "\(busy.height) \(idle.height)")
        #expect(waiting.height >= busy.height - 0.5)
        // The raised tongue makes it wider than work does.
        #expect(waiting.width > busy.width + 4, "\(waiting.width) \(busy.width)")
        #expect(try mood(.done).width > waiting.width)
    }

    @Test func noTwoMoodsLookAlike() throws {
        for backing in [1.0, 2.0] as [CGFloat] {
            let all = try MascotMood.allCases.map { ($0, try look(FlameMoves.pose($0), backing: backing)) }
            for (i, a) in all.enumerated() {
                for b in all[(i + 1)...] {
                    let changed = zip(a.1.bytes, b.1.bytes).filter { abs($0 - $1) > 40 }.count
                    #expect(Double(changed) > 0.18 * Double(max(a.1.count, b.1.count)), "\(a.0) and \(b.0) at \(backing)x: \(changed) of \(a.1.count), \(b.1.count)")
                }
            }
        }
    }

    @Test func sleepIsAmberAndFailureIsGrey() throws {
        // Red means an error elsewhere in the island: nobody may take the sleeping ember for one.
        let ember = try mood(.asleep).hue
        #expect(ember.g > ember.r * 0.42 && ember.g > ember.b * 1.5, "\(ember)")
        let idle = try mood(.idle).hue
        #expect(idle.r + idle.g > (ember.r + ember.g) * 1.2)
        let failed = try mood(.failed).hue
        #expect(failed.r < idle.r * 0.75 && failed.b > failed.r * 0.6, "\(failed)")
    }

    @Test func staysInsideItsEarAndUnderTheEdge() throws {
        let gestures: [MascotGesture] = [.fidget, .stretch, .yawn, .trick(0), .trick(1), .trick(2), .trick(3), .wake, .pet, .work, .alert, .nudge, .joy, .dismay, .hello]
        for g in gestures {
            for m in [MascotMood.idle, .busy, .waiting, .done] {
                var rig = MascotRig(base: FlameMoves.pose(m))
                rig.play(FlameMoves.script(g, mood: m))
                var i = 0
                while rig.step(1.0 / 30) {
                    i += 1
                    guard i % 5 == 0 else { continue }
                    // Not one lit row of the body is cut off at the screen's edge.
                    #expect(try look(rig.pose, backing: 1).top >= 1, "\(g.name) in \(m) after \(i) steps")
                }
            }
        }
    }

    @Test func blownOutThenCatchesAgain() {
        var rig = MascotRig(base: FlameMoves.pose(.busy))
        rig.setBase(FlameMoves.pose(.failed))
        rig.play(FlameMoves.script(.dismay, mood: .failed))
        var dark: Double?, caught: Double?, t = 0.0
        while rig.step(1.0 / 60) {
            t += 1.0 / 60
            if dark == nil, rig.pose[.ash] > 0.95, abs(rig.pose[.wing]) < 0.1 { dark = t }
            if dark != nil, caught == nil, rig.pose[.wing] > 0.4 { caught = t }
        }
        #expect(dark! < 0.6 && caught! - dark! > 0.8 && caught! < 2.2)
        // Life goes on: the mood ends and the whole body burns.
        rig.setBase(FlameMoves.pose(.idle))
        while rig.step(1.0 / 60) {}
        #expect(rig.pose[.ash] == 0)
    }

    @Test func aStillFlameHasNothingRunning() {
        for m in MascotMood.allCases {
            let p = FlameMoves.pose(m)
            #expect(MascotChannel.effects.allSatisfy { p[$0] == 0 })
            #expect(p[.flap] == 0 && p[.curl] == 0 && p[.reach] <= 0)
        }
        // Bursts: no idle flicker lasts longer than a second and a half, the working rhythm not longer than two.
        for g in [MascotGesture.fidget, .trick(1), .glance(x: 1, y: 0)] { #expect(FlameMoves.script(g, mood: .idle).length < 1.5) }
        #expect(FlameMoves.script(.work, mood: .busy).length < 2)
    }
}
