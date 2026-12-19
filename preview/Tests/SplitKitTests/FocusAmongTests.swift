import Testing
@testable import SplitKit

/// The agents dashboard is a pane of the tree but no shell: while it has the focus, the tab's title, tool, card and the
/// folder of the next shell still come from a shell (`SplitTree.focus(among:last:)`).
@Suite struct FocusAmongTests {
    private let a = PaneID("a"), b = PaneID("b"), board = PaneID("agents")

    /// Two shells side by side, the dashboard at the right of the tab.
    private func tree(focus: PaneID) -> SplitTree {
        var t = SplitTree(a)
        _ = t.insert(b, at: .pane(a, .right))
        _ = t.insert(board, at: .root(.right))
        _ = t.focus(focus)
        return t
    }

    @Test func aShellWithTheFocusIsItself() {
        #expect(tree(focus: a).focus(among: [a, b], last: b) == a)
        #expect(tree(focus: b).focus(among: [a, b], last: a) == b)
    }

    @Test func theDashboardStandsForTheShellTheFocusCameFrom() {
        #expect(tree(focus: board).focus(among: [a, b], last: a) == a)
        #expect(tree(focus: board).focus(among: [a, b], last: b) == b)
    }

    @Test func withoutThatShellTheNearestOneCounts() {
        // `last` gone from the tree (moved to another tab): the shell beside the dashboard.
        #expect(tree(focus: board).focus(among: [a, b], last: PaneID("gone")) == b)
        #expect(tree(focus: board).focus(among: [a, b], last: nil) == b)
        // A tree of the dashboard and one shell.
        var t = SplitTree(a)
        _ = t.insert(board, at: .root(.right))
        _ = t.focus(board)
        #expect(t.focus(among: [a], last: nil) == a)
        // No shell at all.
        #expect(SplitTree(board).focus(among: [], last: nil) == nil)
    }
}
