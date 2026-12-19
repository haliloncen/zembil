import CoreGraphics

/// Which target a pointer means, and the space that the drop would take. Pure geometry.
///
/// A thin band along the outside means the whole tab. Inside a pane the nearest edge counts, measured in shares of the
/// pane, so the four zones meet on its diagonals. A pane that is being moved can also trade places: that is the centre.
public struct DropZones: Sendable {
    public static let rootBand: CGFloat = 26
    /// The centre begins this far from every edge, in shares of the pane.
    public static let centre: CGFloat = 0.30
    /// The target under the pointer holds on a little, so that it does not flicker on a border.
    static let stickiness: CGFloat = 0.04
    // l10n-scan: off (an id, not UI)
    static let placeholder = PaneID("\u{0}drop")
    // l10n-scan: on

    public var tree: SplitTree
    public var area: CGRect
    /// The smallest tile.
    public var minimum: CGSize

    public init(tree: SplitTree, area: CGRect, minimum: CGSize) {
        self.tree = tree
        self.area = area
        self.minimum = minimum
    }

    /// - Parameters:
    ///   - moving: the pane in hand when it comes from this tree; nil for something from outside.
    ///   - current: the target shown until now.
    public func target(at point: CGPoint, moving: PaneID? = nil, current: DropTarget? = nil) -> DropTarget? {
        guard area.contains(point) else { return nil }
        if tree.count > 1 {
            let gaps: [(PaneEdge, CGFloat)] = [(.left, point.x - area.minX), (.right, area.maxX - point.x), (.top, point.y - area.minY), (.bottom, area.maxY - point.y)]
            let nearest = gaps.min { $0.1 < $1.1 }!
            let band = Self.rootBand + (current == .root(nearest.0) ? 8 : 0)
            if nearest.1 < band, isUseful(.root(nearest.0), moving: moving) { return .root(nearest.0) }
        }
        let tiles = tree.layout(in: area, minimum: minimum).tiles
        guard let pane = tree.panes.first(where: { tiles[$0]?.contains(point) == true }), pane != moving, let tile = tiles[pane] else { return nil }
        let u = (point.x - tile.minX) / tile.width, v = (point.y - tile.minY) / tile.height
        var gaps: [(PaneEdge, CGFloat)] = [(.left, u), (.right, 1 - u), (.top, v), (.bottom, 1 - v)]
        if moving != nil, tree.count > 1 {
            let hold = current == .swap(pane) ? -Self.stickiness : 0
            if gaps.map(\.1).min()! > Self.centre + hold { return .swap(pane) }
        }
        for index in gaps.indices where current == .pane(pane, gaps[index].0) { gaps[index].1 -= Self.stickiness }
        return gaps.sorted { $0.1 < $1.1 }.lazy.map { DropTarget.pane(pane, $0.0) }.first { isUseful($0, moving: moving) }
    }

    /// What the tab looks like after the drop. nil when it is not possible.
    public func result(of target: DropTarget, moving: PaneID? = nil) -> SplitTree? {
        var tree = tree
        let done = moving.map { tree.move($0, to: target) } ?? tree.insert(Self.placeholder, at: target)
        return done ? tree : nil
    }

    /// The space to show for the drop. Next to a pane it is the half of that pane as it is now, under the pointer: when the
    /// moved pane leaves its old place everything closes up, and the true tile may end up somewhere else.
    public func preview(of target: DropTarget, moving: PaneID? = nil) -> CGRect? {
        guard let after = result(of: target, moving: moving) else { return nil }
        guard moving != nil, case let .pane(pane, edge) = target, let tile = tree.layout(in: area, minimum: minimum).tiles[pane] else {
            return after.layout(in: area, minimum: minimum).tiles[moving ?? Self.placeholder]
        }
        let (slice, rest) = tile.divided(atDistance: (edge.axis == .sideBySide ? tile.width : tile.height) / 2, from: edge.rectEdge)
        return slice.isEmpty ? rest : slice
    }

    /// There is room for everybody, and something changes.
    private func isUseful(_ target: DropTarget, moving: PaneID?) -> Bool {
        guard let after = result(of: target, moving: moving) else { return false }
        let needed = after.minimumSize(pane: minimum)
        guard needed.width <= area.width + 0.5, needed.height <= area.height + 0.5 else { return false }
        return moving == nil || after.arrangement != tree.arrangement
    }
}

private extension PaneEdge {
    /// In coordinates that grow downwards.
    var rectEdge: CGRectEdge { self == .left ? .minXEdge : self == .right ? .maxXEdge : self == .top ? .minYEdge : .maxYEdge }
}

extension SplitTree {
    /// Who sits where, without sizes: a row of three is the same however it was split.
    indirect enum Arrangement: Equatable {
        case pane(PaneID)
        case line(SplitAxis, [Arrangement])
    }

    var arrangement: Arrangement { root.arrangement }
}

extension SplitTree.Node {
    var arrangement: SplitTree.Arrangement {
        guard case let .split(axis, _, first, second) = self else { return .pane(panes[0]) }
        let parts = [first.arrangement, second.arrangement].flatMap { part -> [SplitTree.Arrangement] in
            if case .line(axis, let inner) = part { return inner }
            return [part]
        }
        return .line(axis, parts)
    }
}
