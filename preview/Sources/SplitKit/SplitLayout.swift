import CoreGraphics

/// One divider of a laid-out tree.
public struct SplitDivider: Equatable, Sendable {
    public let path: SplitPath
    public let axis: SplitAxis
    /// Along the axis: x for panes side by side, y for stacked ones.
    public let position: CGFloat
    /// The space of the two sides together.
    public let region: CGRect
    /// How far it can go before a pane falls below the minimum.
    public let range: ClosedRange<CGFloat>

    /// The line across the region, without thickness.
    public var line: CGRect {
        axis == .sideBySide
            ? CGRect(x: position, y: region.minY, width: 0, height: region.height)
            : CGRect(x: region.minX, y: position, width: region.width, height: 0)
    }
}

/// Tiles fill the bounds without gaps or overlaps; the view keeps its own margins inside them.
public struct SplitLayout: Equatable, Sendable {
    public var tiles: [PaneID: CGRect] = [:]
    public var dividers: [SplitDivider] = []
}

extension SplitTree {
    /// - Parameters:
    ///   - minimum: the smallest tile. Ratios in the tree are not touched, so a pane gets its share back when there is
    ///     room again.
    ///   - scale: pixels per point; dividers land on whole pixels so that text stays sharp. nil leaves them unrounded.
    ///   - expanding: this pane's tile takes everything and the others fold to nothing (zoom).
    public func layout(in bounds: CGRect, minimum: CGSize = .zero, scale: CGFloat? = nil, expanding: PaneID? = nil) -> SplitLayout {
        var result = SplitLayout()
        place(root, path: .root, in: bounds, minimum: minimum, scale: scale, expanding: expanding.flatMap { root.path(to: $0) }?.steps[...], into: &result)
        return result
    }

    private func place(
        _ node: Node, path: SplitPath, in rect: CGRect, minimum: CGSize, scale: CGFloat?, expanding: ArraySlice<SplitPath.Side>?,
        into result: inout SplitLayout
    ) {
        guard case let .split(axis, ratio, first, second) = node else {
            if case let .pane(pane) = node { result.tiles[pane] = rect }
            return
        }
        let total = axis.extent(rect), start = axis.start(rect)
        let minimums = (first: first.minimum(along: axis, pane: minimum), second: second.minimum(along: axis, pane: minimum))
        let fits = minimums.first + minimums.second <= total
        var length = Node.firstLength(total: total, ratio: ratio, minimums: minimums)
        if let scale, scale > 0 { length = ((start + length) * scale).rounded() / scale - start }
        length = min(total, max(0, length))
        if let side = expanding?.first { length = side == .first ? total : 0 }
        let cut = start + length
        let (a, b) = axis == .sideBySide
            ? (CGRect(x: rect.minX, y: rect.minY, width: length, height: rect.height), CGRect(x: cut, y: rect.minY, width: total - length, height: rect.height))
            : (CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: length), CGRect(x: rect.minX, y: cut, width: rect.width, height: total - length))
        let range = fits && expanding == nil ? (start + minimums.first) ... max(start + minimums.first, start + total - minimums.second) : cut ... cut
        result.dividers.append(SplitDivider(path: path, axis: axis, position: cut, region: rect, range: range))
        let deeper = expanding?.dropFirst()
        place(first, path: path.appending(.first), in: a, minimum: minimum, scale: scale, expanding: expanding?.first == .first ? deeper : nil, into: &result)
        place(second, path: path.appending(.second), in: b, minimum: minimum, scale: scale, expanding: expanding?.first == .second ? deeper : nil, into: &result)
    }

    /// The smallest bounds in which every pane has its minimum.
    public func minimumSize(pane: CGSize) -> CGSize {
        CGSize(width: root.minimum(along: .sideBySide, pane: pane), height: root.minimum(along: .stacked, pane: pane))
    }
}
