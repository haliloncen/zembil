import AppKit
import PanelKit

/// Sizes and colours of everything that is not a terminal.
public struct SplitStyle {
    /// From the hairline to the text, on both sides. The same 18 pt that the sheet keeps at its edges (design B).
    public var padding = CGSize(width: 18, height: 10)
    /// Text of a pane without the focus.
    public var dimmedAlpha: CGFloat = 0.74
    public var isDark = true
    /// The terminal's own background; drawn below a pane only while it is lifted above others.
    public var background = NSColor(hex: 0x171717)
    public var increaseContrast = false

    public init() {}

    static let grabWidth: CGFloat = 11
    static let grip = CGSize(width: 10, height: 46)
    static let plateInset: CGFloat = 6
    static let plateRadius: CGFloat = 20
    static let liftedRadius: CGFloat = 14

    var line: NSColor {
        isDark ? NSColor(white: 1, alpha: increaseContrast ? 0.42 : 0.15) : NSColor(white: 0, alpha: increaseContrast ? 0.42 : 0.13)
    }
    var lineLit: NSColor { isDark ? NSColor(white: 1, alpha: 0.62) : NSColor(white: 0, alpha: 0.46) }
    var label: NSColor { isDark ? NSColor(white: 1, alpha: 0.95) : NSColor(white: 0, alpha: 0.88) }
    var label2: NSColor { isDark ? NSColor(white: 1, alpha: 0.74) : NSColor(white: 0, alpha: 0.66) }
    var mark: NSColor { isDark ? NSColor(white: 1, alpha: 0.80) : NSColor(white: 0, alpha: 0.55) }
    var rest: NSColor { isDark ? NSColor(white: 1, alpha: 0.28) : NSColor(white: 0, alpha: 0.22) }
}

public extension DropTarget {
    /// What the preview says, one whole phrase for each place, in the language shown.
    func label(moving: Bool = false) -> String {
        switch self {
        case let .pane(_, edge): moving ? SplitKitStrings.move(edge) : SplitKitStrings.split(edge)
        case let .root(edge): moving ? SplitKitStrings.moveToEdge(edge) : SplitKitStrings.splitAtEdge(edge)
        case .swap: SplitKitStrings.swap
        }
    }

    internal var symbolName: String {
        switch self {
        case .pane(_, .left): "rectangle.lefthalf.inset.filled"
        case .pane(_, .right): "rectangle.righthalf.inset.filled"
        case .pane(_, .top): "rectangle.tophalf.inset.filled"
        case .pane(_, .bottom): "rectangle.bottomhalf.inset.filled"
        case .root(.left): "rectangle.leadingthird.inset.filled"
        case .root(.right): "rectangle.trailingthird.inset.filled"
        case .root(.top): "rectangle.topthird.inset.filled"
        case .root(.bottom): "rectangle.bottomthird.inset.filled"
        case .swap: "rectangle.2.swap"
        }
    }
}
