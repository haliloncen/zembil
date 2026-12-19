import Foundation
import Testing
@testable import SplitKit

/// A tree saved at the quit and brought back at the next launch (docs/v2/tabs.md, "Restoring tabs").
@Suite struct RestoringTreeTests {
    let a = PaneID("1"), b = PaneID("2"), c = PaneID("3"), agents = PaneID("agents")

    @Test func theArrangementComesBackAsItWas() throws {
        let root = SplitTree.Node.split(.sideBySide, ratio: 0.3, first: .pane(a),
                                        second: .split(.stacked, ratio: 0.72, first: .pane(b), second: .pane(agents)))
        let tree = try #require(SplitTree(restoring: root, focused: b))
        #expect(tree.root == root)
        #expect(tree.focused == b && tree.zoomed == nil)
        #expect(tree.panes == [a, b, agents])
    }

    @Test func ratiosComeInsideTheirRange() throws {
        let root = SplitTree.Node.split(.stacked, ratio: 5, first: .pane(a), second: .split(.sideBySide, ratio: .nan, first: .pane(b), second: .pane(c)))
        let tree = try #require(SplitTree(restoring: root, focused: c))
        guard case let .split(_, outer, _, second) = tree.root, case let .split(_, inner, _, _) = second else {
            Issue.record("not a split")
            return
        }
        #expect(outer == SplitTree.ratioRange.upperBound && inner == 0.5)
    }

    @Test func aPaneTwiceIsRefusedAndAMissingFocusGoesToTheFirst() {
        #expect(SplitTree(restoring: .split(.stacked, ratio: 0.5, first: .pane(a), second: .pane(a)), focused: a) == nil)
        let tree = SplitTree(restoring: .split(.stacked, ratio: 0.5, first: .pane(a), second: .pane(b)), focused: c)
        #expect(tree?.focused == a)
    }
}
