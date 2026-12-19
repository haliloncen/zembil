import AppKit
@testable import PanelKit
import Testing
@testable import SplitKit

/// Why the handle and its close mark went away under the pointer, and why the pointer was sometimes an arrow over the handle.
/// Each test is the way the owner met it, slowly, frame by frame, with the events the window server and AppKit make
/// (`PanePointer`). They failed before the pane chrome had its zone, its grace and its own cursor.
@MainActor @Suite struct PaneChromeRootCauseTests {
    /// What one sees of a pane's chrome at the moment: both fully there.
    private func fullyShown(_ rig: PaneRig, _ pane: PaneID) -> Bool {
        let shown = rig.chrome(pane)
        return shown.handle > 0.9 && shown.close > 0.9
    }

    /// Top row: the handle and the close mark hang right under the tab capsule, and the pane's own top edge runs 0.5 to 1.5 pt
    /// above them. Coming from the tab strip to the close mark and stopping at its upper edge, a hand that trembles by a point
    /// or two crosses that edge, and everything went at once.
    @Test(arguments: PanePointer.Clip.allCases)
    func aTremblingHandAtTheUpperEdgeKeepsThem(_ clip: PanePointer.Clip) {
        let rig = PaneRig(.pair, clip: clip)
        rig.glide(rig.a, from: CGPoint(x: -41.5, y: -24), to: CGPoint(x: -41.5, y: 2), steps: 14)
        rig.step(0.4)
        #expect(fullyShown(rig, rig.a))
        var lost: [Int] = []
        for index in 0 ..< 40 {
            // ±2 pt around the pane's top edge, on the close mark's middle.
            rig.pointer.move(to: rig.at(rig.a, -41.5 + CGFloat(index % 3), index % 2 == 0 ? 1.5 : -2))
            rig.step(1.0 / 60)
            if !fullyShown(rig, rig.a) { lost.append(index) }
        }
        #expect(lost.isEmpty, "gone in frames \(lost)")
    }

    /// Top row, the grid's own top (where the controls' tracking area ended when it was cut to the view's bounds) runs
    /// through the middle of the handle: its upper 6.5 pt lie in the sheet's margin.
    @Test(arguments: PanePointer.Clip.allCases)
    func upAndDownOnTheHandleKeepsIt(_ clip: PanePointer.Clip) {
        let rig = PaneRig(.pair, clip: clip)
        rig.glide(rig.a, from: CGPoint(x: 0, y: 60), to: CGPoint(x: 0, y: 16), steps: 10)
        rig.step(0.4)
        var lost: [CGFloat] = []
        for y in stride(from: CGFloat(16), through: 2, by: -1) {
            rig.pointer.move(to: rig.at(rig.a, 4, y))
            rig.step(1.0 / 60)
            if rig.chrome(rig.a).handle < 0.9 { lost.append(y) }
        }
        #expect(lost.isEmpty, "gone at \(lost) pt below the pane's top")
    }

    /// Below a divider the handle hangs from the line: a point above its upper edge is on the divider, and that was already
    /// the pane above, which has no handle there.
    @Test func overTheDividerAboveTheHandleItStays() {
        let rig = PaneRig(.stacked)
        rig.glide(rig.b, from: CGPoint(x: 0, y: 70), to: CGPoint(x: 0, y: 10), steps: 10)
        rig.step(0.4)
        #expect(rig.chrome(rig.b).handle > 0.9)
        var lost: [Int] = []
        for index in 0 ..< 20 {
            rig.pointer.move(to: rig.at(rig.b, 2, index % 2 == 0 ? -1.5 : 3))
            rig.step(1.0 / 60)
            if rig.chrome(rig.b).handle < 0.9 { lost.append(index) }
        }
        #expect(lost.isEmpty, "gone in frames \(lost)")
    }

    /// Out of the zone for a moment and back, as a hand overshoots: nothing goes. Away for good, everything goes after the
    /// grace and not before.
    @Test func aShortTripOutIsForgiven() {
        let rig = PaneRig(.pair)
        rig.glide(rig.a, from: CGPoint(x: 0, y: 80), to: PaneRig.handle, steps: 10)
        rig.step(0.4)
        rig.glide(rig.a, from: PaneRig.handle, to: PaneRig.close, steps: 12)
        // Up over the tab capsule, 20 pt above the pane, for a quarter of a second.
        rig.glide(rig.a, from: PaneRig.close, to: CGPoint(x: -41.5, y: -20), steps: 4)
        var lost = 0
        for _ in 0 ..< 15 {
            rig.step(1.0 / 60)
            if !fullyShown(rig, rig.a) { lost += 1 }
        }
        rig.glide(rig.a, from: CGPoint(x: -41.5, y: -20), to: PaneRig.close, steps: 4) { _ in if !self.fullyShown(rig, rig.a) { lost += 1 } }
        #expect(lost == 0, "\(lost) frames without them during a trip of 0.4 s")
    }

    /// The handle in the hand: the chrome stays until the drag ends, also while the pane travels.
    @Test func aDragByTheHandleKeepsItUntilTheEnd() throws {
        let rig = PaneRig(.pair)
        rig.glide(rig.a, from: CGPoint(x: 0, y: 80), to: PaneRig.handle, steps: 10)
        rig.step(0.4)
        let view = try #require(rig.pointer.press())
        #expect(view === rig.host.controls)
        var lost = 0
        for index in 1 ... 30 {
            rig.pointer.drag(view, to: rig.at(rig.a, CGFloat(index) * 4, 10 + CGFloat(index) * 6))
            rig.step(1.0 / 60)
            if rig.chrome(rig.a).handle < 0.9 { lost += 1 }
        }
        #expect(lost == 0, "\(lost) of 30 frames of the drag without the handle")
        rig.host.cancelDrag()
    }

    // MARK: - Every reading of a tracking area

    /// Top row: the pointer comes up onto the upper part of the handle, which hangs in the sheet's margin above the grid, and
    /// rests there. Read as AppKit did before macOS 14 (an area cut by the bounds of every view above, `Clip.toBounds`), the
    /// controls' own area ended at the grid's top, because the controls stick out of the host: they heard the pointer leave,
    /// put the arrow back and closed after the grace. With the plain rig and with the app's own sheet around the grid.
    @Test(arguments: PanePointer.Clip.allCases, [false, true])
    func restingOnTheUpperPartOfATopRowHandle(_ clip: PanePointer.Clip, _ inSheet: Bool) {
        let rig = PaneRig(.pair, clip: clip, sheet: inSheet)
        rig.glide(rig.a, from: CGPoint(x: 2, y: 90), to: CGPoint(x: 2, y: 10), steps: 8)
        rig.step(0.4)
        for y in stride(from: CGFloat(9), through: 1, by: -1) {
            rig.pointer.move(to: rig.at(rig.a, 2, y))
            rig.step(1.0 / 60)
        }
        rig.step(1.0)
        rig.pointer.turn()
        #expect(fullyShown(rig, rig.a), "\(clip): \(rig.chrome(rig.a)), \(rig.pointer.log.suffix(4))")
        #expect(rig.pointer.cursor == "openHand", "\(clip): \(rig.pointer.cursorLog.suffix(4))")
    }

    /// The same on the upper part of the close mark.
    @Test(arguments: PanePointer.Clip.allCases, [false, true])
    func restingOnTheUpperPartOfATopRowMark(_ clip: PanePointer.Clip, _ inSheet: Bool) {
        let rig = PaneRig(.pair, clip: clip, sheet: inSheet)
        rig.glide(rig.a, from: CGPoint(x: -41.5, y: 90), to: CGPoint(x: -41.5, y: 10), steps: 8)
        rig.step(0.4)
        rig.pointer.move(to: rig.at(rig.a, -41.5, 4))
        rig.step(1.0)
        rig.pointer.turn()
        #expect(fullyShown(rig, rig.a), "\(clip): \(rig.chrome(rig.a)), \(rig.pointer.log.suffix(4))")
        #expect(rig.pointer.cursor == "arrow")
    }

    /// Straight down from the tab capsule onto the upper part of the handle, never into the grid: the chrome opens there too,
    /// after the grid moved inside the sheet (the sheet grows around its middle while the text stands where it will stay),
    /// which moves the host in the window without a layout of its own.
    @Test(arguments: PanePointer.Clip.allCases)
    func fromTheCapsuleAfterTheGridMoved(_ clip: PanePointer.Clip) throws {
        let rig = PaneRig(.pair, clip: clip, sheet: true)
        let sheet = try #require(rig.sheet)
        sheet.place(grid: PaneRig.grid, shift: 40, progress: 1, cut: false, inkTop: nil)
        rig.step(0.2)
        rig.glide(rig.a, from: CGPoint(x: 2, y: -24), to: CGPoint(x: 2, y: 4), steps: 10)
        rig.step(0.4)
        #expect(fullyShown(rig, rig.a), "\(clip): \(rig.chrome(rig.a)), \(rig.pointer.log.suffix(4))")
        #expect(rig.pointer.cursor == "openHand", "\(clip): \(rig.pointer.cursorLog.suffix(4))")
    }

    /// A tab that is not shown hears nothing, also above its grid.
    @Test func aHiddenTabHearsNothingAboveItsGrid() {
        let rig = PaneRig(.pair, clip: .toBounds, sheet: true)
        rig.host.isHidden = true
        rig.pointer.move(to: rig.at(rig.b, 2, 4))
        rig.step(0.4)
        #expect(rig.chrome(rig.b) == (0, 0))
        #expect(rig.pointer.rects(of: SplitControlsView.self).isEmpty)
        let heard = rig.pointer.log.filter { $0.hasSuffix("SplitControlsView") }
        #expect(heard.isEmpty, "\(heard)")
        rig.host.isHidden = false
        rig.pointer.move(to: rig.at(rig.b, 2, 3))
        rig.step(0.4)
        #expect(fullyShown(rig, rig.b))
    }

    // MARK: - The pointer's shape

    /// The open hand was set once, when the pointer came onto the handle. The handle's own fade ended a moment later, the
    /// host threw the cursor rectangles away at the end of every movement, AppKit set the arrow for a place without one, and
    /// moving on over the handle set nothing again.
    @Test(arguments: PanePointer.Order.allCases)
    func theHandStaysAfterTheFade(_ order: PanePointer.Order) {
        let rig = PaneRig(.pair, order: order)
        rig.glide(rig.a, from: CGPoint(x: 0, y: 60), to: PaneRig.handle, steps: 8)
        rig.step(0.8)
        rig.pointer.move(to: rig.at(rig.a, 1, 10))
        rig.step(1.0 / 60)
        rig.pointer.move(to: rig.at(rig.a, 3, 11))
        rig.pointer.turn()
        #expect(rig.pointer.cursor == "openHand", "\(rig.pointer.cursorLog)")
    }

    /// Below a divider the divider's cursor rectangle (11 pt across the line) reached 5.5 pt into the handle while the handle
    /// took over 3.5 pt below the line: AppKit set the arrow on leaving the rectangle, after the hand was set.
    @Test(arguments: PanePointer.Order.allCases)
    func comingDownOffADividerGivesTheHand(_ order: PanePointer.Order) {
        let rig = PaneRig(.stacked, order: order)
        for y: CGFloat in [-12, -6, -2, 0, 2, 4.5, 7, 10, 12] {
            rig.pointer.move(to: rig.at(rig.b, 6, y))
            rig.step(1.0 / 60)
        }
        rig.pointer.turn()
        #expect(rig.pointer.cursor == "openHand", "\(rig.pointer.cursorLog)")
    }
}
