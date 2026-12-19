import CoreGraphics
import Foundation
import Testing
@testable import SplitKit

private let a = PaneID("a"), b = PaneID("b"), c = PaneID("c"), d = PaneID("d"), e = PaneID("e")
private let box = CGRect(x: 0, y: 0, width: 1200, height: 800)

/// #expect cannot call a mutating method directly.
private func did(_ result: Bool) -> Bool { result }

/// a | b
private func pair(_ axis: PaneEdge = .right) -> SplitTree {
    var tree = SplitTree(a)
    tree.insert(b, at: .pane(a, axis))
    return tree
}

/// a on the left; b over c on the right
private func trio() -> SplitTree {
    var tree = pair()
    tree.insert(c, at: .pane(b, .bottom))
    return tree
}

private func near(_ x: CGFloat, _ y: CGFloat, _ tolerance: CGFloat = 0.001) -> Bool { abs(x - y) <= tolerance }
private func near(_ x: CGRect, _ y: CGRect) -> Bool { near(x.minX, y.minX) && near(x.minY, y.minY) && near(x.width, y.width) && near(x.height, y.height) }

@Suite struct InsertTests {
    @Test func aNewTreeIsOneFocusedPane() {
        let tree = SplitTree(a)
        #expect(tree.panes == [a])
        #expect(tree.focused == a)
        #expect(tree.zoomed == nil)
        #expect(tree.layout(in: box).tiles == [a: box])
        #expect(tree.layout(in: box).dividers.isEmpty)
    }

    @Test(arguments: PaneEdge.allCases)
    func eachEdgePutsThePaneThere(_ edge: PaneEdge) throws {
        let tree = pair(edge)
        #expect(tree.panes == (edge.isLeading ? [b, a] : [a, b]))
        #expect(tree.focused == b)
        let tile = try #require(tree.layout(in: box).tiles[b])
        switch edge {
        case .left: #expect(tile == CGRect(x: 0, y: 0, width: 600, height: 800))
        case .right: #expect(tile == CGRect(x: 600, y: 0, width: 600, height: 800))
        case .top: #expect(tile == CGRect(x: 0, y: 0, width: 1200, height: 400))
        case .bottom: #expect(tile == CGRect(x: 0, y: 400, width: 1200, height: 400))
        }
    }

    @Test func splitsInsideASplit() {
        var tree = trio()
        tree.insert(d, at: .pane(c, .left))
        tree.insert(e, at: .pane(d, .top))
        #expect(tree.panes == [a, b, e, d, c])
        let tiles = tree.layout(in: box).tiles
        #expect(tiles[a] == CGRect(x: 0, y: 0, width: 600, height: 800))
        #expect(tiles[b] == CGRect(x: 600, y: 0, width: 600, height: 400))
        #expect(tiles[e] == CGRect(x: 600, y: 400, width: 300, height: 200))
        #expect(tiles[d] == CGRect(x: 600, y: 600, width: 300, height: 200))
        #expect(tiles[c] == CGRect(x: 900, y: 400, width: 300, height: 400))
    }

    @Test func aRootEdgeSpansEverything() throws {
        var tree = trio()
        tree.insert(d, at: .root(.bottom))
        let tile = try #require(tree.layout(in: box).tiles[d])
        #expect(near(tile, CGRect(x: 0, y: 800 * 2 / 3, width: 1200, height: 800.0 / 3)), "two rows were there, so the third gets a third: \(tile)")
        tree = trio()
        tree.insert(d, at: .root(.left))
        #expect(near(try #require(tree.layout(in: box).tiles[d]), CGRect(x: 0, y: 0, width: 400, height: 800)))
        #expect(tree.panes == [d, a, b, c])
    }

    @Test func aWholeTabKeepsItsArrangement() {
        var other = SplitTree(c)
        other.insert(d, at: .pane(c, .bottom))
        other.focus(c)
        var tree = pair()
        #expect(did(tree.insert(other, at: .pane(a, .right))))
        #expect(tree.panes == [a, c, d, b])
        #expect(tree.focused == c)
        let tiles = tree.layout(in: box).tiles
        #expect(tiles[c] == CGRect(x: 300, y: 0, width: 300, height: 400))
        #expect(tiles[d] == CGRect(x: 300, y: 400, width: 300, height: 400))
        var beside = pair()
        beside.insert(other, at: .root(.right))
        #expect(near(beside.layout(in: box).tiles[c]!.width, 400), "two columns were there, the third gets a third")
    }

    @Test func refusesWhatItCannotDo() {
        var tree = pair()
        let before = tree
        #expect(!did(tree.insert(c, at: .pane(PaneID("gone"), .left))))
        #expect(!did(tree.insert(SplitTree(a), at: .root(.left))), "a pane is never in a tree twice")
        #expect(tree == before)
    }

    @Test func insertingAKnownPaneMovesIt() {
        var tree = trio()
        #expect(did(tree.insert(a, at: .pane(c, .right))))
        #expect(tree.panes == [b, c, a])
    }

    @Test func aSwapTargetForANewPaneSplitsInstead() {
        var tree = pair()
        tree.insert(c, at: .swap(a))
        #expect(tree.panes == [a, c, b])
    }

    @Test func insertingEndsZoom() {
        var tree = pair()
        tree.zoom(a)
        tree.insert(c, at: .pane(a, .right))
        #expect(tree.zoomed == nil)
    }
}

@Suite struct RemoveTests {
    @Test func theLastPaneStays() {
        var tree = SplitTree(a)
        #expect(!did(tree.remove(a)))
        #expect(tree.panes == [a])
        #expect(!did(tree.remove(b)))
    }

    @Test func theSiblingTakesTheSpaceAndTheFocus() {
        var tree = pair()
        #expect(did(tree.remove(b)))
        #expect(tree.focused == a)
        #expect(tree.layout(in: box).tiles == [a: box])
    }

    @Test func focusGoesToThePaneNextDoorNotToTheFirstOne() {
        // a | (b over c), then close a: b and c both take its space, the upper one is as good as the lower one.
        var tree = trio()
        tree.setRatio(0.3, at: SplitPath([.second]))
        tree.focus(a)
        tree.remove(a)
        #expect(tree.focused == c, "c shares the longer part of the edge")
        // ((a | b) | c), close c: b was next to it, not a.
        var row = pair()
        row.insert(c, at: .root(.right))
        #expect(row.focused == c)
        row.remove(c)
        #expect(row.focused == b)
    }

    @Test func focusElsewhereIsLeftAlone() {
        var tree = trio()
        tree.focus(a)
        tree.remove(b)
        #expect(tree.focused == a)
        #expect(tree.panes == [a, c])
    }

    @Test func closingTheZoomedPaneOrTheOnlyOtherEndsZoom() {
        var tree = trio()
        tree.zoom(b)
        tree.remove(b)
        #expect(tree.zoomed == nil)
        tree = trio()
        tree.zoom(b)
        tree.remove(c)
        #expect(tree.zoomed == b)
        tree.remove(a)
        #expect(tree.zoomed == nil)
    }
}

@Suite struct MoveTests {
    @Test func movesAcrossLevels() {
        var tree = trio()
        #expect(did(tree.move(c, to: .pane(a, .top))))
        #expect(tree.panes == [c, a, b])
        #expect(tree.focused == c)
        let tiles = tree.layout(in: box).tiles
        #expect(tiles[b] == CGRect(x: 600, y: 0, width: 600, height: 800))
        #expect(tiles[c] == CGRect(x: 0, y: 0, width: 600, height: 400))
    }

    @Test func movesToTheRootEdge() {
        var tree = trio()
        tree.move(b, to: .root(.top))
        #expect(tree.panes == [b, a, c])
        #expect(tree.layout(in: box).tiles[b] == CGRect(x: 0, y: 0, width: 1200, height: 400))
    }

    @Test func refusesItselfAndStrangers() {
        var tree = trio()
        let before = tree
        #expect(!did(tree.move(a, to: .pane(a, .left))))
        #expect(!did(tree.move(a, to: .pane(e, .left))))
        #expect(!did(tree.move(e, to: .root(.left))))
        #expect(tree == before)
        var lone = SplitTree(a)
        #expect(!did(lone.move(a, to: .root(.left))))
    }

    @Test func swapKeepsTheSizesOfThePlaces() {
        var tree = trio()
        tree.setRatio(0.25, at: .root)
        tree.focus(a)
        let before = tree.layout(in: box).tiles
        #expect(did(tree.move(a, to: .swap(c))))
        let after = tree.layout(in: box).tiles
        #expect(after[a] == before[c])
        #expect(after[c] == before[a])
        #expect(after[b] == before[b])
        #expect(tree.focused == a)
        #expect(!did(tree.swap(a, a)))
        #expect(!did(tree.swap(a, e)))
    }
}

@Suite struct SizeTests {
    @Test func equalizeGivesEveryPaneTheSameArea() {
        var tree = trio()
        tree.insert(d, at: .pane(c, .right))
        tree.insert(e, at: .root(.bottom))
        tree.equalize()
        for (pane, tile) in tree.layout(in: box).tiles {
            #expect(near(tile.width * tile.height, 1200 * 800 / 5, 0.01), "\(pane): \(tile)")
        }
    }

    @Test func aRowOfThreeIsThreeThirdsHoweverItWasSplit() {
        for order in [[PaneEdge.right, .right], [.right, .left], [.left, .right]] {
            var tree = SplitTree(a)
            tree.insert(b, at: .pane(a, order[0]))
            tree.insert(c, at: .pane(b, order[1]))
            tree.setRatio(0.8, at: .root)
            tree.equalize()
            #expect(tree.layout(in: box).tiles.values.allSatisfy { near($0.width, 400) })
        }
    }

    @Test func oneDividerEvensOnlyItsOwnRow() throws {
        // a | c | (b over d), the stack is one column: the divider between a and c, with other sizes everywhere.
        var tree = pair()
        tree.insert(d, at: .pane(b, .bottom))
        tree.insert(c, at: .pane(a, .right))
        tree.setRatio(0.7, at: .root)
        tree.setRatio(0.2, at: SplitPath([.first]))
        tree.setRatio(0.9, at: SplitPath([.second]))
        #expect(did(tree.equalize(at: SplitPath([.first]))))
        let tiles = tree.layout(in: box).tiles
        #expect([a, b, c, d].allSatisfy { near(tiles[$0]!.width, 400) })
        #expect(near(tiles[b]!.height, 720), "the column keeps its own sizes")
        #expect(did(tree.equalize(at: SplitPath([.second]))))
        #expect(near(tree.layout(in: box).tiles[b]!.height, 400))
        #expect(!did(tree.equalize(at: SplitPath([.first, .first]))), "a pane is not a divider")
    }

    @Test func ratiosStayInRange() {
        var tree = pair()
        for wild in [-3, 0, 1, 7, .infinity, .nan] as [Double] {
            tree.setRatio(wild, at: .root)
            #expect(SplitTree.ratioRange.contains(tree.ratio(at: .root)!))
        }
        #expect(!did(tree.setRatio(0.5, at: SplitPath([.first]))), "a pane has no ratio")
        #expect(!did(tree.setRatio(0.5, at: SplitPath([.first, .second, .first]))))
    }

    @Test func minimumsWinOverRatiosAndReleaseThem() {
        var tree = pair()
        tree.setRatio(0.1, at: .root)
        let minimum = CGSize(width: 200, height: 100)
        #expect(tree.layout(in: box, minimum: minimum).tiles[a]?.width == 200)
        #expect(tree.ratio(at: .root) == 0.1, "the tree remembers what was asked for")
        #expect(near(tree.layout(in: CGRect(x: 0, y: 0, width: 4000, height: 800), minimum: minimum).tiles[a]!.width, 400))
        // Not enough room for both: shared, never negative, still without gaps.
        let tight = tree.layout(in: CGRect(x: 0, y: 0, width: 300, height: 80), minimum: minimum)
        #expect(tight.tiles[a]?.width == 150)
        #expect(tight.tiles[b]?.width == 150)
    }

    @Test func aNestedSideNeedsRoomForAllItsPanes() {
        var tree = pair()
        tree.insert(c, at: .pane(b, .right))
        tree.setRatio(0.95, at: .root)
        let minimum = CGSize(width: 200, height: 100)
        let tiles = tree.layout(in: box, minimum: minimum).tiles
        #expect(tiles[a]?.width == 800)
        #expect(tiles[b]?.width == 200)
        #expect(tiles[c]?.width == 200)
        #expect(tree.minimumSize(pane: minimum) == CGSize(width: 600, height: 100))
    }

    @Test func aDividerMovesOnlyThePanesThatTouchIt() throws {
        // ((a | b) | c) | d in four columns of 300
        var tree = pair()
        tree.insert(c, at: .root(.right))
        tree.insert(d, at: .root(.right))
        tree.equalize()
        let minimum = CGSize(width: 100, height: 100)
        #expect(did(tree.moveDivider(at: SplitPath([.first]), to: 650, in: box, minimum: minimum))) // between b and c
        var tiles = tree.layout(in: box, minimum: minimum).tiles
        #expect(near(tiles[a]!.width, 300))
        #expect(near(tiles[b]!.maxX, 650))
        #expect(near(tiles[c]!.minX, 650))
        #expect(near(tiles[c]!.maxX, 900))
        #expect(near(tiles[d]!.width, 300))
        // Far to the left: b stops at its minimum and a gives way.
        tree.moveDivider(at: SplitPath([.first]), to: 260, in: box, minimum: minimum)
        tiles = tree.layout(in: box, minimum: minimum).tiles
        #expect(near(tiles[b]!.width, 100))
        #expect(near(tiles[a]!.width, 160))
        #expect(near(tiles[d]!.width, 300))
        // Beyond everything: all at their minimum, nothing lost.
        tree.moveDivider(at: SplitPath([.first]), to: -500, in: box, minimum: minimum)
        tiles = tree.layout(in: box, minimum: minimum).tiles
        #expect(near(tiles[a]!.width, 100))
        #expect(near(tiles[b]!.width, 100))
        #expect(near(tiles[c]!.maxX, 900))
    }

    @Test func aDividerBesideACrossSplitKeepsBothRowsTidy() {
        // ((a | b) over (c | d)) | e: moving the long divider changes b and d only.
        var tree = SplitTree(a)
        tree.insert(b, at: .pane(a, .right))
        var lower = SplitTree(c)
        lower.insert(d, at: .pane(c, .right))
        tree.insert(lower, at: .root(.bottom))
        tree.insert(e, at: .root(.right))
        let before = tree.layout(in: box).tiles
        tree.moveDivider(at: .root, to: 900, in: box)
        let after = tree.layout(in: box).tiles
        #expect(near(after[a]!, before[a]!))
        #expect(near(after[c]!, before[c]!))
        #expect(near(after[b]!.maxX, 900))
        #expect(near(after[d]!.maxX, 900))
        #expect(near(after[e]!.minX, 900))
    }

    @Test func dividersLandOnWholePixels() {
        var tree = SplitTree(a)
        tree.insert(b, at: .root(.right))
        tree.insert(c, at: .root(.right))
        let odd = CGRect(x: 0.5, y: 0, width: 1001, height: 700)
        for scale in [1.0, 2.0] as [CGFloat] {
            for divider in tree.layout(in: odd, scale: scale).dividers {
                #expect(near((divider.position * scale).rounded(), divider.position * scale))
            }
        }
    }

    @Test func dividersKnowTheirRange() throws {
        let tree = trio()
        let layout = tree.layout(in: box, minimum: CGSize(width: 200, height: 90))
        let outer = try #require(layout.dividers.first { $0.path == .root })
        #expect(outer.axis == .sideBySide)
        #expect(outer.range == 200 ... 1000)
        #expect(outer.line == CGRect(x: 600, y: 0, width: 0, height: 800))
        let inner = try #require(layout.dividers.first { $0.path == SplitPath([.second]) })
        #expect(inner.range == 90 ... 710)
        #expect(inner.line == CGRect(x: 600, y: 400, width: 600, height: 0))
    }
}

@Suite struct NeighbourTests {
    @Test func goesByGeometry() {
        let tree = trio() // a | (b over c)
        #expect(tree.neighbour(of: b, toward: .left) == a)
        #expect(tree.neighbour(of: c, toward: .left) == a)
        #expect(tree.neighbour(of: b, toward: .bottom) == c)
        #expect(tree.neighbour(of: c, toward: .top) == b)
        #expect(tree.neighbour(of: a, toward: .right) == b, "b and c share it equally: the upper one")
        #expect(tree.neighbour(of: a, toward: .left) == nil)
        #expect(tree.neighbour(of: a, toward: .top) == nil)
        #expect(tree.neighbour(of: b, toward: .right) == nil)
        #expect(tree.neighbour(of: e, toward: .right) == nil)
    }

    @Test func theLongerSharedEdgeWins() {
        var tree = trio()
        tree.setRatio(0.3, at: SplitPath([.second]))
        #expect(tree.neighbour(of: a, toward: .right) == c)
    }

    @Test func crossesBranches() {
        // (a over b) | (c over d): b's right neighbour is d although they are in different branches.
        var left = SplitTree(a)
        left.insert(b, at: .pane(a, .bottom))
        var right = SplitTree(c)
        right.insert(d, at: .pane(c, .bottom))
        left.insert(right, at: .root(.right))
        #expect(left.neighbour(of: b, toward: .right) == d)
        #expect(left.neighbour(of: c, toward: .left) == a)
    }
}

@Suite struct ZoomTests {
    @Test func theZoomedPaneFillsEverythingAndTheOthersFold() {
        var tree = trio()
        tree.zoom(c)
        #expect(tree.zoomed == c)
        #expect(tree.focused == c)
        let tiles = tree.layout(in: box, minimum: CGSize(width: 200, height: 90), expanding: tree.zoomed).tiles
        #expect(tiles[c] == box)
        #expect(tiles[a]?.width == 0)
        #expect(tiles[b]?.height == 0)
        tree.zoom(nil)
        #expect(tree.layout(in: box).tiles == trio().layout(in: box).tiles)
    }

    @Test func aLonePaneCannotZoomAndFocusingAnotherEndsIt() {
        var lone = SplitTree(a)
        lone.zoom(a)
        #expect(lone.zoomed == nil)
        var tree = trio()
        tree.zoom(b)
        tree.focus(b)
        #expect(tree.zoomed == b)
        tree.focus(a)
        #expect(tree.zoomed == nil)
        tree.zoom(e)
        #expect(tree.zoomed == nil)
    }
}

@Suite struct CodingTests {
    @Test func roundTrip() throws {
        var tree = trio()
        tree.insert(d, at: .root(.top))
        tree.setRatio(0.37, at: .root)
        tree.zoom(b)
        let data = try JSONEncoder().encode(tree)
        #expect(try JSONDecoder().decode(SplitTree.self, from: data) == tree)
    }

    @Test func repairsWhatItCan() throws {
        let json = #"{"root":{"axis":"stacked","ratio":9,"first":{"pane":"a"},"second":{"pane":"b"}},"focused":"z","zoomed":"q"}"#
        let tree = try JSONDecoder().decode(SplitTree.self, from: Data(json.utf8))
        #expect(tree.panes == [a, b])
        #expect(tree.focused == a)
        #expect(tree.zoomed == nil)
        #expect(SplitTree.ratioRange.contains(tree.ratio(at: .root)!))
    }

    @Test func refusesAPaneThatAppearsTwice() {
        let json = #"{"root":{"axis":"stacked","ratio":0.5,"first":{"pane":"a"},"second":{"pane":"a"}},"focused":"a"}"#
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(SplitTree.self, from: Data(json.utf8)) }
    }
}

/// SplitMix64: the same run every time.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

@Suite struct RandomisedTests {
    /// What must hold after every operation. Returns what is broken.
    private func problems(_ tree: SplitTree, expected: Set<PaneID>, bounds: CGRect, minimum: CGSize) -> [String] {
        var found: [String] = []
        let panes = tree.panes
        if Set(panes).count != panes.count { found.append("a pane is doubled") }
        if Set(panes) != expected { found.append("lost \(expected.subtracting(panes)), gained \(Set(panes).subtracting(expected))") }
        if !panes.contains(tree.focused) { found.append("focus on \(tree.focused), which is not there") }
        if let zoomed = tree.zoomed, zoomed != tree.focused || panes.count < 2 { found.append("zoom on \(zoomed)") }
        let layout = tree.layout(in: bounds, minimum: minimum)
        for divider in layout.dividers {
            guard let ratio = tree.ratio(at: divider.path) else { found.append("divider without a split"); continue }
            if !SplitTree.ratioRange.contains(ratio) { found.append("ratio \(ratio)") }
        }
        if layout.dividers.count != panes.count - 1 { found.append("\(layout.dividers.count) dividers for \(panes.count) panes") }
        let tiles = panes.compactMap { layout.tiles[$0] }
        if tiles.count != panes.count { found.append("a pane has no tile") }
        let area = tiles.reduce(0) { $0 + $1.width * $1.height }
        if abs(area - bounds.width * bounds.height) > 0.5 { found.append("tiles cover \(area) of \(bounds.width * bounds.height)") }
        for (index, tile) in tiles.enumerated() {
            if !bounds.insetBy(dx: -0.001, dy: -0.001).contains(tile) { found.append("tile outside: \(tile)") }
            for other in tiles[(index + 1)...] {
                let shared = tile.intersection(other)
                if !shared.isNull, shared.width > 0.001, shared.height > 0.001 { found.append("tiles overlap: \(shared)") }
            }
        }
        let needed = tree.minimumSize(pane: minimum)
        if needed.width <= bounds.width, needed.height <= bounds.height {
            for tile in tiles where tile.width < minimum.width - 0.001 || tile.height < minimum.height - 0.001 { found.append("too small: \(tile)") }
        }
        return found
    }

    @Test(arguments: [1, 20_261_217, 0xDEAD_BEEF] as [UInt64])
    func thousandsOfOperationsKeepTheTreeSound(seed: UInt64) throws {
        var random = SeededGenerator(state: seed)
        var tree = SplitTree(PaneID("p0")), expected: Set<PaneID> = [PaneID("p0")], next = 1
        let minimum = CGSize(width: 60, height: 40)
        var done: [String: Int] = [:]

        func anyPane() -> PaneID { tree.panes.randomElement(using: &random)! }
        func anyTarget() -> DropTarget {
            let edge = PaneEdge.allCases.randomElement(using: &random)!
            switch Int.random(in: 0 ..< 10, using: &random) {
            case 0 ..< 3: return .root(edge)
            case 3: return .swap(anyPane())
            default: return .pane(anyPane(), edge)
            }
        }
        func newPane() -> PaneID { defer { next += 1 }; return PaneID("p\(next)") }

        for step in 0 ..< 4000 {
            let bounds = CGRect(x: .random(in: -50 ... 50, using: &random), y: .random(in: -50 ... 50, using: &random),
                                width: .random(in: 100 ... 3000, using: &random), height: .random(in: 60 ... 2000, using: &random))
            // Keeps the number of panes between 1 and about 40.
            let growing = Double.random(in: 0 ..< 1, using: &random) > Double(tree.count) / 40
            let name: String
            switch Int.random(in: 0 ..< 12, using: &random) {
            case 0 ..< 3 where growing:
                name = "insert"
                let pane = newPane()
                #expect(did(tree.insert(pane, at: anyTarget())))
                #expect(tree.focused == pane)
                expected.insert(pane)
            case 3 where growing:
                name = "insert a tab"
                var other = SplitTree(newPane())
                for _ in 0 ..< Int.random(in: 0 ... 4, using: &random) { other.insert(newPane(), at: .pane(other.panes.randomElement(using: &random)!, .bottom)) }
                #expect(did(tree.insert(other, at: anyTarget())))
                expected.formUnion(other.panes)
            case 0 ..< 4:
                name = "remove"
                let pane = anyPane(), focus = tree.focused, was = tree.count
                let removed = tree.remove(pane)
                #expect(removed == (was > 1))
                if was > 1 { expected.remove(pane) }
                if pane != focus { #expect(tree.focused == focus) }
            case 4, 5:
                name = "move"
                tree.move(anyPane(), to: anyTarget())
            case 6:
                name = "swap"
                tree.swap(anyPane(), anyPane())
            case 7, 8:
                name = "divider"
                let layout = tree.layout(in: bounds, minimum: minimum)
                if let divider = layout.dividers.randomElement(using: &random) {
                    let wish = divider.axis.start(divider.region) + divider.axis.extent(divider.region) * .random(in: -0.2 ... 1.2, using: &random)
                    let before = layout.tiles
                    tree.moveDivider(at: divider.path, to: wish, in: bounds, minimum: minimum)
                    let after = tree.layout(in: bounds, minimum: minimum)
                    let outside = before.filter { !divider.region.insetBy(dx: -0.01, dy: -0.01).contains($0.value) }
                    for (pane, tile) in outside { #expect(near(after.tiles[pane]!, tile), "step \(step): a pane outside the split moved") }
                    if divider.range.lowerBound < divider.range.upperBound {
                        let moved = try #require(after.dividers.first { $0.path == divider.path }).position
                        #expect(near(moved, min(max(wish, divider.range.lowerBound), divider.range.upperBound), bounds.width * 0.002), "step \(step)")
                    }
                }
            case 9:
                name = "equalize"
                tree.equalize()
            case 10:
                name = "zoom"
                tree.zoom(Bool.random(using: &random) ? anyPane() : nil)
                let tiles = tree.layout(in: bounds, expanding: tree.zoomed).tiles
                if let zoomed = tree.zoomed { #expect(tiles[zoomed] == bounds) }
            default:
                name = "focus, code, neighbours"
                tree.focus(anyPane())
                let data = try JSONEncoder().encode(tree)
                #expect(try JSONDecoder().decode(SplitTree.self, from: data) == tree)
                for edge in PaneEdge.allCases {
                    let pane = anyPane()
                    if let neighbour = tree.neighbour(of: pane, toward: edge) { #expect(neighbour != pane && expected.contains(neighbour)) }
                }
            }
            done[name, default: 0] += 1
            let broken = problems(tree, expected: expected, bounds: bounds, minimum: minimum)
            #expect(broken.isEmpty, "seed \(seed), step \(step), \(name): \(broken.joined(separator: "; "))")
            if !broken.isEmpty { return }
        }
        #expect(done.values.allSatisfy { $0 > 100 }, "every operation ran often enough: \(done)")
    }

    @Test func sixtyLevelsSurviveCoding() throws {
        var tree = SplitTree(PaneID("0"))
        for index in 1 ... 60 { tree.insert(PaneID("\(index)"), at: .pane(tree.focused, PaneEdge.allCases[index % 4])) }
        #expect(try JSONDecoder().decode(SplitTree.self, from: JSONEncoder().encode(tree)) == tree)
    }

    @Test func aHundredLevelsDeep() {
        var tree = SplitTree(PaneID("0"))
        for index in 1 ... 100 { tree.insert(PaneID("\(index)"), at: .pane(tree.focused, PaneEdge.allCases[index % 4])) }
        #expect(tree.count == 101)
        #expect(Set(tree.panes).count == 101)
        tree.equalize()
        let tiles = tree.layout(in: CGRect(x: 0, y: 0, width: 1010, height: 1010)).tiles
        #expect(tiles.values.allSatisfy { near($0.width * $0.height, 1010 * 10, 1) })
        for index in 0 ..< 100 { #expect(did(tree.remove(PaneID("\(index)")))) }
        #expect(tree.panes == [PaneID("100")])
    }
}
