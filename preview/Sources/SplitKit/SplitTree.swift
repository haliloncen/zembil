import CoreGraphics
import Foundation

/// The panes of one tab: a binary tree of splits, to any depth. A pure value without views or screens.
///
/// Rectangles have their origin at the top left and y grows downwards, like a flipped view.
public struct SplitTree: Equatable, Codable, Sendable {
    public indirect enum Node: Equatable, Sendable {
        case pane(PaneID)
        /// `ratio` is the part of the space that `first` (left or top) gets.
        case split(SplitAxis, ratio: Double, first: Node, second: Node)
    }

    public static let ratioRange: ClosedRange<Double> = 0.001 ... 0.999

    public private(set) var root: Node
    public private(set) var focused: PaneID
    /// This pane fills the tab; the others keep their place in the tree.
    public private(set) var zoomed: PaneID?

    public init(_ only: PaneID) {
        root = .pane(only)
        focused = only
    }

    /// For presets. `focused` must be in the tree.
    init(root: Node, focused: PaneID) {
        self.root = root
        self.focused = root.path(to: focused) == nil ? root.panes[0] : focused
    }

    /// An arrangement saved earlier (restored tabs, docs/v2/tabs.md): as it was, its ratios brought inside `ratioRange`
    /// (one that is no number becomes a half). nil when a pane is in it twice. A focus that is not in it goes to the first
    /// pane.
    public init?(restoring root: Node, focused: PaneID) {
        let panes = root.panes
        guard Set(panes).count == panes.count else { return nil }
        func clamped(_ node: Node) -> Node {
            guard case let .split(axis, ratio, first, second) = node else { return node }
            return .split(axis, ratio: Node.clamp(ratio), first: clamped(first), second: clamped(second))
        }
        self.init(root: clamped(root), focused: focused)
    }

    // MARK: - Reading

    /// Left to right and top to bottom, split by split.
    public var panes: [PaneID] { root.panes }
    public var count: Int { root.count }
    public func contains(_ pane: PaneID) -> Bool { root.path(to: pane) != nil }

    public func node(at path: SplitPath) -> Node? {
        var node = root
        for step in path.steps {
            guard case let .split(_, _, first, second) = node else { return nil }
            node = step == .first ? first : second
        }
        return node
    }

    public func ratio(at path: SplitPath) -> Double? {
        guard case let .split(_, ratio, _, _)? = node(at: path) else { return nil }
        return ratio
    }

    /// The pane of one kind that the focus stands for. In a tree that also holds panes of another kind (the agents
    /// dashboard beside shells), the focus may rest on one of those; then it is `last` (the member the focus came from)
    /// while that is still in the tree, else the nearest member by geometry, else the first member in visual order.
    public func focus(among members: Set<PaneID>, last: PaneID?) -> PaneID? {
        if members.contains(focused) { return focused }
        if let last, members.contains(last), contains(last) { return last }
        for edge in [PaneEdge.left, .right, .top, .bottom] {
            if let near = neighbour(of: focused, toward: edge), members.contains(near) { return near }
        }
        return panes.first { members.contains($0) }
    }

    /// The pane that shares the longest stretch of this edge; the upper or left one when two share it equally.
    public func neighbour(of pane: PaneID, toward edge: PaneEdge) -> PaneID? {
        let tolerance = 1e-3
        let tiles = layout(in: CGRect(x: 0, y: 0, width: 1e6, height: 1e6)).tiles
        guard let own = tiles[pane] else { return nil }
        let cross = edge.axis.other
        var best: (pane: PaneID, shared: CGFloat)?
        for candidate in panes where candidate != pane {
            guard let tile = tiles[candidate] else { continue }
            let gap: CGFloat = switch edge {
            case .left: own.minX - tile.maxX
            case .right: tile.minX - own.maxX
            case .top: own.minY - tile.maxY
            case .bottom: tile.minY - own.maxY
            }
            guard abs(gap) < tolerance else { continue }
            let shared = min(cross.end(own), cross.end(tile)) - max(cross.start(own), cross.start(tile))
            if shared > (best?.shared ?? 0) + tolerance { best = (candidate, shared) }
        }
        return best?.pane
    }

    // MARK: - Growing and shrinking

    /// Puts a pane in and focuses it. A pane that is already here moves. False when nothing could be done.
    @discardableResult
    public mutating func insert(_ pane: PaneID, at target: DropTarget) -> Bool {
        if contains(pane) { return move(pane, to: target) }
        return insert(.pane(pane), focus: pane, at: target)
    }

    /// Puts all panes of another tab in, with their own arrangement. The two must not share a pane.
    @discardableResult
    public mutating func insert(_ other: SplitTree, at target: DropTarget) -> Bool {
        guard Set(panes).isDisjoint(with: other.panes) else { return false }
        return insert(other.root, focus: other.focused, at: target)
    }

    private mutating func insert(_ node: Node, focus: PaneID, at target: DropTarget) -> Bool {
        switch target {
        case let .pane(pane, edge):
            guard let path = root.path(to: pane) else { return false }
            root.replace(at: path.steps[...]) { .joining($0, node, at: edge, share: 0.5) }
        case let .swap(pane):
            return insert(node, focus: focus, at: .pane(pane, .right))
        case let .root(edge):
            // A third column gets a third, not a half.
            let there = Double(root.weight(along: edge.axis)), new = Double(node.weight(along: edge.axis))
            root = .joining(root, node, at: edge, share: new / (there + new))
        }
        focused = focus
        zoomed = nil
        return true
    }

    /// False when it was the last pane: the tree stays as it is and the tab should close. If the pane had the focus,
    /// the neighbour that took its space gets it.
    @discardableResult
    public mutating func remove(_ pane: PaneID) -> Bool {
        guard let path = root.path(to: pane), let side = path.steps.last else { return false }
        let heir = heir(of: pane, side: side, parent: SplitPath(path.steps.dropLast()))
        root.replace(at: path.steps.dropLast()) { parent in
            guard case let .split(_, _, first, second) = parent else { return parent }
            return side == .first ? second : first
        }
        if focused == pane { focused = heir }
        if zoomed == pane || (count == 1) { zoomed = nil }
        return true
    }

    private func heir(of pane: PaneID, side: SplitPath.Side, parent: SplitPath) -> PaneID {
        guard case let .split(axis, _, first, second)? = node(at: parent) else { return focused }
        let sibling = side == .first ? second : first
        let edge: PaneEdge = axis == .sideBySide ? (side == .first ? .right : .left) : (side == .first ? .bottom : .top)
        return neighbour(of: pane, toward: edge).flatMap { sibling.path(to: $0) == nil ? nil : $0 } ?? sibling.panes[0]
    }

    // MARK: - Rearranging

    /// Takes a pane out and puts it in again at the target. Its old place closes first.
    @discardableResult
    public mutating func move(_ pane: PaneID, to target: DropTarget) -> Bool {
        guard count > 1, contains(pane) else { return false }
        switch target {
        case let .pane(other, _) where other == pane: return false
        case let .pane(other, _) where !contains(other): return false
        case let .swap(other): return swap(pane, other)
        default: break
        }
        remove(pane)
        return insert(.pane(pane), focus: pane, at: target)
    }

    /// The two panes change places; the sizes of the places stay, the focus stays with its pane.
    @discardableResult
    public mutating func swap(_ a: PaneID, _ b: PaneID) -> Bool {
        guard a != b, contains(a), contains(b) else { return false }
        root.mapPanes { $0 == a ? b : $0 == b ? a : $0 }
        zoomed = nil
        return true
    }

    @discardableResult
    public mutating func focus(_ pane: PaneID) -> Bool {
        guard contains(pane) else { return false }
        focused = pane
        if zoomed != nil, zoomed != pane { zoomed = nil }
        return true
    }

    /// The zoomed pane has the focus. A lone pane cannot be zoomed.
    public mutating func zoom(_ pane: PaneID?) {
        guard let pane, count > 1, contains(pane) else { zoomed = nil; return }
        zoomed = pane
        focused = pane
    }

    // MARK: - Sizes

    @discardableResult
    public mutating func setRatio(_ ratio: Double, at path: SplitPath) -> Bool {
        guard ratio.isFinite, self.ratio(at: path) != nil else { return false }
        root.replace(at: path.steps[...]) { $0.with(ratio: ratio) }
        return true
    }

    /// Every pane gets the same area: three panes are three thirds, however the splits are nested.
    public mutating func equalize() { root.equalize() }

    /// Divides the one row or column that this divider belongs to evenly: three panes next to each other are three thirds,
    /// and a stack of panes between them counts as one column. Everything else keeps its size.
    @discardableResult
    public mutating func equalize(at path: SplitPath) -> Bool {
        guard case let .split(axis, _, _, _)? = node(at: path) else { return false }
        // Up to where this row begins: a row can be split several times along the same axis.
        var top = path.steps
        while !top.isEmpty, case .split(axis, _, _, _)? = node(at: SplitPath(Array(top.dropLast()))) { top.removeLast() }
        root.replace(at: top[...]) { $0.evened(along: axis) }
        return true
    }

    /// Moves one divider to a position in `bounds`, like a hand does: only the panes that touch it change size, the
    /// other dividers stay where they are. When a pane reaches its minimum, the next one gives way.
    @discardableResult
    public mutating func moveDivider(at path: SplitPath, to position: CGFloat, in bounds: CGRect, minimum: CGSize = .zero) -> Bool {
        guard position.isFinite, let divider = layout(in: bounds, minimum: minimum).dividers.first(where: { $0.path == path }) else { return false }
        let start = divider.axis.start(divider.region), total = divider.axis.extent(divider.region)
        guard total > 0 else { return false }
        let old = divider.position - start
        let new = Swift.min(Swift.max(position, divider.range.lowerBound), divider.range.upperBound) - start
        root.replace(at: path.steps[...]) { node in
            guard case let .split(axis, _, first, second) = node else { return node }
            return .split(
                axis, ratio: Node.clamp(new / total),
                first: first.resized(along: axis, from: old, to: new, fixing: .first, minimum: minimum),
                second: second.resized(along: axis, from: total - old, to: total - new, fixing: .second, minimum: minimum))
        }
        return true
    }

    // MARK: - Coding

    private enum CodingKeys: String, CodingKey { case root, focused, zoomed }

    /// Repairs what can be repaired (focus, ratios) and refuses a tree in which a pane appears twice.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        root = try container.decode(Node.self, forKey: .root)
        let panes = root.panes
        guard Set(panes).count == panes.count else {
            // l10n-scan: off (a decoding error for the logs, not UI)
            throw DecodingError.dataCorruptedError(forKey: .root, in: container, debugDescription: "a pane appears twice")
            // l10n-scan: on
        }
        let focus = try container.decodeIfPresent(PaneID.self, forKey: .focused)
        focused = focus.flatMap { panes.contains($0) ? $0 : nil } ?? panes[0]
        zoomed = nil
        zoom(try container.decodeIfPresent(PaneID.self, forKey: .zoomed))
    }
}

// MARK: - Nodes

extension SplitTree.Node: Codable {
    private enum CodingKeys: String, CodingKey { case pane, axis, ratio, first, second }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let pane = try container.decodeIfPresent(PaneID.self, forKey: .pane) {
            self = .pane(pane)
        } else {
            self = .split(
                try container.decode(SplitAxis.self, forKey: .axis),
                ratio: Self.clamp(try container.decode(Double.self, forKey: .ratio)),
                first: try container.decode(Self.self, forKey: .first),
                second: try container.decode(Self.self, forKey: .second))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .pane(pane): try container.encode(pane, forKey: .pane)
        case let .split(axis, ratio, first, second):
            try container.encode(axis, forKey: .axis)
            try container.encode(ratio, forKey: .ratio)
            try container.encode(first, forKey: .first)
            try container.encode(second, forKey: .second)
        }
    }
}

extension SplitTree.Node {
    static func clamp(_ ratio: Double) -> Double {
        ratio.isFinite ? min(SplitTree.ratioRange.upperBound, max(SplitTree.ratioRange.lowerBound, ratio)) : 0.5
    }

    /// `new` takes `share` of the space at `edge` of `old`.
    static func joining(_ old: Self, _ new: Self, at edge: PaneEdge, share: Double) -> Self {
        edge.isLeading
            ? .split(edge.axis, ratio: clamp(share), first: new, second: old)
            : .split(edge.axis, ratio: clamp(1 - share), first: old, second: new)
    }

    public var panes: [PaneID] {
        switch self {
        case let .pane(pane): [pane]
        case let .split(_, _, first, second): first.panes + second.panes
        }
    }

    public var count: Int {
        switch self {
        case .pane: 1
        case let .split(_, _, first, second): first.count + second.count
        }
    }

    /// How many panes lie next to each other along an axis.
    func weight(along axis: SplitAxis) -> Int {
        switch self {
        case .pane: 1
        case let .split(own, _, first, second):
            own == axis ? first.weight(along: axis) + second.weight(along: axis) : max(first.weight(along: axis), second.weight(along: axis))
        }
    }

    func path(to pane: PaneID) -> SplitPath? {
        switch self {
        case let .pane(own): return own == pane ? .root : nil
        case let .split(_, _, first, second):
            if let path = first.path(to: pane) { return SplitPath([.first] + path.steps) }
            if let path = second.path(to: pane) { return SplitPath([.second] + path.steps) }
            return nil
        }
    }

    mutating func replace(at steps: ArraySlice<SplitPath.Side>, with change: (Self) -> Self) {
        guard let step = steps.first else { self = change(self); return }
        guard case .split(let axis, let ratio, var first, var second) = self else { return }
        if step == .first { first.replace(at: steps.dropFirst(), with: change) } else { second.replace(at: steps.dropFirst(), with: change) }
        self = .split(axis, ratio: ratio, first: first, second: second)
    }

    mutating func mapPanes(_ change: (PaneID) -> PaneID) {
        switch self {
        case let .pane(pane): self = .pane(change(pane))
        case .split(let axis, let ratio, var first, var second):
            first.mapPanes(change)
            second.mapPanes(change)
            self = .split(axis, ratio: ratio, first: first, second: second)
        }
    }

    func with(ratio new: Double) -> Self {
        guard case let .split(axis, _, first, second) = self else { return self }
        return .split(axis, ratio: Self.clamp(new), first: first, second: second)
    }

    mutating func equalize() {
        guard case .split(let axis, _, var first, var second) = self else { return }
        first.equalize()
        second.equalize()
        self = .split(axis, ratio: Self.clamp(Double(first.count) / Double(first.count + second.count)), first: first, second: second)
    }

    func evened(along axis: SplitAxis) -> Self {
        guard case let .split(own, _, first, second) = self, own == axis else { return self }
        return .split(axis, ratio: Self.share(first, second, axis), first: first.evened(along: axis), second: second.evened(along: axis))
    }

    private static func share(_ first: Self, _ second: Self, _ axis: SplitAxis) -> Double {
        clamp(Double(first.lanes(along: axis)) / Double(first.lanes(along: axis) + second.lanes(along: axis)))
    }

    /// How many panes or stacks of panes stand next to each other along an axis.
    private func lanes(along axis: SplitAxis) -> Int {
        guard case let .split(own, _, first, second) = self, own == axis else { return 1 }
        return first.lanes(along: axis) + second.lanes(along: axis)
    }

    // MARK: lengths

    /// The least this part of the tree needs along an axis.
    func minimum(along axis: SplitAxis, pane: CGSize) -> CGFloat {
        switch self {
        case .pane: axis.extent(pane)
        case let .split(own, _, first, second):
            own == axis
                ? first.minimum(along: axis, pane: pane) + second.minimum(along: axis, pane: pane)
                : max(first.minimum(along: axis, pane: pane), second.minimum(along: axis, pane: pane))
        }
    }

    /// The length `first` gets. Minimums win over the ratio; without room for both, the space is shared in their proportion.
    static func firstLength(total: CGFloat, ratio: Double, minimums: (first: CGFloat, second: CGFloat)) -> CGFloat {
        let sum = minimums.first + minimums.second
        guard sum <= total else { return sum > 0 ? total * minimums.first / sum : total * ratio }
        return min(max(total * ratio, minimums.first), total - minimums.second)
    }

    /// This part after its length along `axis` changed. The half away from the moving divider (`fixing`) keeps its
    /// length as long as the other one has room.
    func resized(along axis: SplitAxis, from old: CGFloat, to new: CGFloat, fixing: SplitPath.Side, minimum: CGSize) -> Self {
        guard old != new, new > 0, case let .split(own, ratio, first, second) = self else { return self }
        guard own == axis else {
            return .split(own, ratio: ratio,
                          first: first.resized(along: axis, from: old, to: new, fixing: fixing, minimum: minimum),
                          second: second.resized(along: axis, from: old, to: new, fixing: fixing, minimum: minimum))
        }
        let minimums = (first: first.minimum(along: axis, pane: minimum), second: second.minimum(along: axis, pane: minimum))
        let a = Self.firstLength(total: old, ratio: ratio, minimums: minimums), b = old - a
        var newA = fixing == .first ? a : new - b
        newA = min(max(newA, minimums.first), max(minimums.first, new - minimums.second))
        return .split(own, ratio: Self.clamp(newA / new),
                      first: first.resized(along: axis, from: a, to: newA, fixing: fixing, minimum: minimum),
                      second: second.resized(along: axis, from: b, to: new - newA, fixing: fixing, minimum: minimum))
    }
}
