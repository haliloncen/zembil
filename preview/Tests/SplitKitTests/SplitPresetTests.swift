import CoreGraphics
@testable import SplitKit
import Testing

struct SplitPresetTests {
    private func ids(_ n: Int) -> [PaneID] { (0 ..< n).map { PaneID("p\($0)") } }

    @Test(arguments: SplitPreset.allCases) func cellsFillTheTabInOrder(_ preset: SplitPreset) {
        let panes = ids(preset.cells), bounds = CGRect(x: 0, y: 0, width: 1200, height: 900)
        let tree = preset.tree(others: panes, focused: panes[1])
        #expect(tree.panes == panes && tree.focused == panes[1] && tree.zoomed == nil)
        let frames = preset.frames(in: bounds), tiles = tree.layout(in: bounds).tiles
        #expect(abs(frames.reduce(0) { $0 + $1.width * $1.height } - 1200 * 900) < 1)
        for (pane, frame) in zip(panes, frames) {
            let tile = tiles[pane]!
            #expect(abs(tile.midX - frame.midX) < 2 && abs(tile.midY - frame.midY) < 2 && abs(tile.width - frame.width) < 3)
        }
        // The cells of one row or column have the same size, also with gaps.
        let spaced = preset.frames(in: bounds, gap: 10)
        #expect(Set(spaced.map { Int(($0.width * $0.height / 100).rounded()) }).count <= 2)
        #expect(spaced.allSatisfy { bounds.insetBy(dx: -0.01, dy: -0.01).contains($0) })
    }

    @Test func theDraggedPartKeepsItsSplitsAndItsCell() {
        var dragged = SplitTree(PaneID("a"))
        dragged.insert(PaneID("b"), at: .pane(PaneID("a"), .right))
        let tree = SplitPreset.grid4.tree(placed: (dragged.root, 2), others: ids(3), focused: PaneID("b"))
        #expect(tree.panes.map(\.raw) == ["p0", "p1", "a", "b", "p2"])
        #expect(tree.focused == PaneID("b"))
    }

    @Test func morePanesThanCellsShareTheLastOne() {
        let tree = SplitPreset.columns3.tree(others: ids(5), focused: PaneID("p4"))
        let tiles = tree.layout(in: CGRect(x: 0, y: 0, width: 1200, height: 900)).tiles
        #expect(tree.panes == ids(5))
        #expect(abs(tiles[PaneID("p0")]!.width - 400) < 2)
        #expect(abs(tiles[PaneID("p3")]!.height - 300) < 2 && tiles[PaneID("p3")]!.minX == tiles[PaneID("p2")]!.minX)
        // Everything stays free afterwards.
        var free = tree
        #expect(free.remove(PaneID("p0")) != nil && free.insert(PaneID("x"), at: .root(.bottom)))
    }
}
