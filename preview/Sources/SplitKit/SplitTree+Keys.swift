import CoreGraphics

public extension SplitTree {
    /// Moves the divider nearest to a pane one step towards `edge`. False when nothing is split along that axis.
    @discardableResult
    mutating func nudge(_ pane: PaneID, toward edge: PaneEdge, by step: Double = 0.04) -> Bool {
        guard var steps = root.path(to: pane)?.steps else { return false }
        while !steps.isEmpty {
            steps.removeLast()
            guard case let .split(axis, ratio, _, _)? = node(at: SplitPath(steps)), axis == edge.axis else { continue }
            return setRatio(min(0.9, max(0.1, ratio + (edge.isLeading ? -step : step))), at: SplitPath(steps))
        }
        return false
    }
}

public extension SplitHostView {
    /// Whether a new pane at this place, and everything around it, would keep its 20 columns and 4 rows.
    func hasRoom(for target: DropTarget) -> Bool {
        guard let zones, let result = zones.result(of: target) else { return false }
        let needed = result.minimumSize(pane: zones.minimum)
        return needed.width <= zones.area.width + 0.5 && needed.height <= zones.area.height + 0.5
    }
}
