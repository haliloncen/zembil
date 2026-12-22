import AppKit
@testable import PanelKit
import Testing
@testable import SplitKit

/// The split inside the app's own sheet (`PaneRig(sheet: true)`): the tab capsule's `ChromeView` above the grid and the
/// resize grips' `ResizeOverlay` in the margins lie over the controls, which reach into those margins. Wherever the pointer
/// is, the shape a move sets, the rectangles AppKit has and the view a press goes to must agree: a shape of ours where the
/// press goes to another view is a fight between two views that set the shape on every move.
@MainActor @Suite struct PaneChromeSheetTests {
    /// What a move sets, what the rectangles say and where a press goes, at one point of the controls (host coordinates).
    /// The rectangles come from the caller, once for all its points: working them out is the slow part.
    private func look(_ rig: PaneRig, _ point: CGPoint, _ regions: [(rect: CGRect, cursor: NSCursor)]) -> (region: String?, decision: String?, ours: Bool, hit: String) {
        let controls = rig.host.controls
        let region = regions.first { $0.rect.contains(point) }.map { PanePointer.name($0.cursor) }
        let decision = controls.cursorDecision(at: point).map { PanePointer.name($0.cursor) }
        let hit = rig.pointer.hit(at: controls.convert(point, to: nil))
        return (region, decision, hit === controls, hit.map { String(describing: type(of: $0)) } ?? "none")
    }

    /// A divider across the whole sheet, and a junction with panes in the top row and under a divider.
    @Test(arguments: [PaneRig.Layout.stacked, .trio])
    func rectanglesMovesAndPressesAgreeInTheSheet(_ layout: PaneRig.Layout) {
        let rig = PaneRig(layout, sheet: true)
        let regions = rig.host.controls.cursorRegions
        for (i, first) in regions.enumerated() {
            for second in regions[(i + 1)...] { #expect(first.rect.intersection(second.rect).width * first.rect.intersection(second.rect).height < 0.001) }
        }
        var wrong: [String] = []
        for point in PaneRig.probes(regions.map(\.rect), in: rig.host.controls.bounds) {
            let seen = look(rig, point, regions)
            if seen.region != seen.decision || seen.ours != (seen.decision != nil) {
                wrong.append("\(point): rect \(seen.region ?? "-") move \(seen.decision ?? "-") press \(seen.hit)")
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count) points: \(wrong.prefix(6))")
    }

    /// A move down a divider into the bottom grip: the controls set the resize arrows on the grid and nothing in the grip.
    @Test func noFightOverTheBottomGrip() {
        let rig = PaneRig(.pair, sheet: true)
        let area = rig.host.area, x = rig.tile(rig.a).maxX
        var set: [CGFloat: [String]] = [:]
        for up: CGFloat in [40, 20, 12, 10, 6, 2] {
            let before = rig.pointer.cursorLog.count
            rig.host.hover(atWindowPoint: rig.host.convert(CGPoint(x: x, y: area.maxY - up), to: nil))
            set[up] = rig.pointer.cursorLog[before...].filter { $0.hasPrefix("controls") && $0 != "controls arrow" }
        }
        for up: CGFloat in [40, 20, 12] { #expect(set[up] == ["controls columnResize"], "\(up): \(set[up] ?? [])") }
        for up: CGFloat in [10, 6, 2] { #expect(set[up]?.isEmpty == true, "\(up): \(set[up] ?? [])") }
    }

    /// The handle's and the mark's press strip stops at the sheet's inside: above it the tab capsule takes the press.
    @Test func theCapsuleKeepsItsPresses() {
        let rig = PaneRig(.pair, sheet: true)
        let controls = rig.host.controls, regions = controls.cursorRegions
        for pane in [rig.a, rig.b] {
            guard let geometry = controls.geometry(of: pane) else { Issue.record("no chrome"); continue }
            #expect(geometry.strip.minY == rig.host.area.minY)
            #expect(geometry.zone.minY < rig.host.area.minY, "the zone still reaches over the capsule's edge")
            for dx in stride(from: CGFloat(-54), through: 35, by: 4) {
                let seen = look(rig, CGPoint(x: geometry.mid + dx, y: rig.host.area.minY - 1), regions)
                #expect(seen.decision == nil && seen.region == nil && !seen.ours, "\(pane) \(dx): \(seen)")
            }
        }
    }

    /// Something of the window lies over the handle (a surface of the sheet's chrome that reaches down, say): the press goes
    /// to it, and so does the shape. Moves there set nothing of ours.
    @Test func aViewOverTheHandleKeepsTheShape() {
        let rig = PaneRig(.pair)
        rig.pointer.move(to: rig.at(rig.b, 0, 10))
        rig.step(0.4)
        #expect(rig.pointer.cursor == "openHand")
        let cover = NSView(frame: CGRect(origin: rig.at(rig.b, -20, 30), size: CGSize(width: 60, height: 40)))
        rig.root.addSubview(cover)
        let point = rig.host.controls.convert(rig.at(rig.b, 4, 8), from: nil)
        #expect(rig.pointer.hit(at: rig.at(rig.b, 4, 8)) === cover)
        #expect(rig.host.controls.cursorDecision(at: point) == nil)
        let before = rig.pointer.cursorLog.count
        rig.host.hover(atWindowPoint: rig.at(rig.b, 4, 8))
        #expect(!rig.pointer.cursorLog[before...].contains("controls openHand"), "\(rig.pointer.cursorLog.suffix(2))")
        // Beside the cover the handle is the handle.
        #expect(rig.pointer.hit(at: rig.at(rig.b, -25, 12)) === rig.host.controls)
        #expect(rig.host.controls.cursorDecision(at: rig.host.controls.convert(rig.at(rig.b, -25, 12), from: nil)) == .openHand)
    }
}
