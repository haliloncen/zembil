import CoreGraphics

/// Ready-made arrangements. A preset only builds an ordinary tree: afterwards every divider, pane and split is as free as
/// in a tree made by hand.
public enum SplitPreset: String, CaseIterable, Sendable {
    case columns2, columns3, grid4, grid6, leftAnd2, leftAnd3, topAnd2, topAnd3

    public var title: String {
        switch self {
        case .columns2: SplitKitStrings.columns2
        case .columns3: SplitKitStrings.columns3
        case .grid4: SplitKitStrings.grid4
        case .grid6: SplitKitStrings.grid6
        case .leftAnd2: SplitKitStrings.leftAnd2
        case .leftAnd3: SplitKitStrings.leftAnd3
        case .topAnd2: SplitKitStrings.topAnd2
        case .topAnd3: SplitKitStrings.topAnd3
        }
    }

    public var cells: Int {
        switch self {
        case .columns2: 2
        case .columns3, .leftAnd2, .topAnd2: 3
        case .grid4, .leftAnd3, .topAnd3: 4
        case .grid6: 6
        }
    }

    /// The cells as they lie in `rect`, y down, in reading order.
    public func frames(in rect: CGRect, gap: CGFloat = 0) -> [CGRect] {
        var out: [CGRect] = []
        func walk(_ node: SplitTree.Node, _ rect: CGRect) {
            guard case let .split(axis, ratio, first, second) = node else { return out.append(rect) }
            let length = axis.extent(rect) * ratio - gap * (1 - ratio)
            let (a, rest) = rect.divided(atDistance: length, from: axis == .sideBySide ? .minXEdge : .minYEdge)
            walk(first, a)
            walk(second, rest.divided(atDistance: gap, from: axis == .sideBySide ? .minXEdge : .minYEdge).remainder)
        }
        walk(node((0 ..< cells).map { .pane(PaneID(String($0))) }), rect)
        return out
    }

    /// The tree. `placed` keeps its own splits and takes its cell; the others fill the remaining cells in order, and when
    /// there are more of them than cells, the last cell is shared out evenly. There must be at least one for every cell.
    public func tree(placed: (node: SplitTree.Node, cell: Int)? = nil, others: [PaneID], focused: PaneID) -> SplitTree {
        var nodes: [SplitTree.Node?] = Array(repeating: nil, count: cells)
        if let placed { nodes[placed.cell] = placed.node }
        let free = nodes.indices.filter { nodes[$0] == nil }
        precondition(others.count >= free.count, "every cell needs a pane")
        let shapes = frames(in: CGRect(x: 0, y: 0, width: 1600, height: 1000))
        for (i, cell) in free.enumerated() {
            let share = i == free.count - 1 ? Array(others[i...]) : [others[i]]
            nodes[cell] = Self.even(share.map { .pane($0) }, shapes[cell].width > shapes[cell].height ? .sideBySide : .stacked)
        }
        return SplitTree(root: node(nodes.compactMap { $0 }), focused: focused)
    }

    private func node(_ c: [SplitTree.Node]) -> SplitTree.Node {
        switch self {
        case .columns2, .columns3: Self.even(c, .sideBySide)
        case .grid4, .grid6: .split(.stacked, ratio: 0.5, first: Self.even(Array(c.prefix(cells / 2)), .sideBySide), second: Self.even(Array(c.suffix(cells / 2)), .sideBySide))
        case .leftAnd2, .leftAnd3: .split(.sideBySide, ratio: 0.5, first: c[0], second: Self.even(Array(c.dropFirst()), .stacked))
        case .topAnd2, .topAnd3: .split(.stacked, ratio: 0.5, first: c[0], second: Self.even(Array(c.dropFirst()), .sideBySide))
        }
    }

    private static func even(_ nodes: [SplitTree.Node], _ axis: SplitAxis) -> SplitTree.Node {
        nodes.count == 1 ? nodes[0] : .split(axis, ratio: 1 / Double(nodes.count), first: nodes[0], second: even(Array(nodes.dropFirst()), axis))
    }
}

public extension SplitHostView {
    /// Whether every pane of this tree would keep its 20 columns and 4 rows here.
    func hasRoom(for tree: SplitTree) -> Bool {
        let needed = tree.minimumSize(pane: minimumTile)
        return needed.width <= area.width + 0.5 && needed.height <= area.height + 0.5
    }

    /// The same for a preset with one pane in every cell.
    func hasRoom(for preset: SplitPreset) -> Bool {
        let panes = (0 ..< preset.cells).map { PaneID("cell \($0)") }
        return hasRoom(for: preset.tree(others: panes, focused: panes[0]))
    }
}
