import CoreGraphics

/// Names a pane for as long as its shell lives, whichever tab it is in.
public struct PaneID: Hashable, Codable, Sendable, CustomStringConvertible {
    public let raw: String

    public init(_ raw: String) { self.raw = raw }
    public init(raw: String) { self.raw = raw }

    public init(from decoder: any Decoder) throws { raw = try decoder.singleValueContainer().decode(String.self) }
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(raw)
    }

    public var description: String { raw }
}

public enum SplitAxis: String, Codable, Sendable, CaseIterable {
    /// Panes next to each other, the divider stands.
    case sideBySide
    /// Panes above each other, the divider lies.
    case stacked

    public var other: SplitAxis { self == .sideBySide ? .stacked : .sideBySide }

    func extent(_ rect: CGRect) -> CGFloat { self == .sideBySide ? rect.width : rect.height }
    func extent(_ size: CGSize) -> CGFloat { self == .sideBySide ? size.width : size.height }
    func start(_ rect: CGRect) -> CGFloat { self == .sideBySide ? rect.minX : rect.minY }
    func end(_ rect: CGRect) -> CGFloat { self == .sideBySide ? rect.maxX : rect.maxY }
}

public enum PaneEdge: String, CaseIterable, Codable, Sendable {
    case left, right, top, bottom

    /// The axis of the split that a drop on this edge makes.
    public var axis: SplitAxis { self == .left || self == .right ? .sideBySide : .stacked }
    /// Left and top come first in their split.
    public var isLeading: Bool { self == .left || self == .top }
    public var opposite: PaneEdge {
        switch self {
        case .left: .right
        case .right: .left
        case .top: .bottom
        case .bottom: .top
        }
    }
}

public enum DropTarget: Hashable, Codable, Sendable {
    /// Splits this pane; what is dropped takes the named half.
    case pane(PaneID, PaneEdge)
    /// Splits the whole tab; what is dropped spans it from side to side.
    case root(PaneEdge)
    /// Changes places with this pane. Only a pane that is already in the tab can do that; for anything
    /// coming from outside it means the same as `.pane(id, .right)`.
    case swap(PaneID)
}

/// Where a split sits in the tree: the way down from the root.
public struct SplitPath: Hashable, Codable, Sendable {
    public enum Side: String, Codable, Sendable { case first, second }
    public var steps: [Side]

    public init(_ steps: [Side] = []) { self.steps = steps }
    public static let root = SplitPath()

    public func appending(_ side: Side) -> SplitPath { SplitPath(steps + [side]) }
}
