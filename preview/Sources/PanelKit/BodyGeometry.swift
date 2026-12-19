import CoreGraphics

/// The panel's size in percent of the usable area (the screen without the menu bar and the 12 pt margins).
public struct PanelSize: Equatable, Codable, Sendable {
    public static let minimumPercent = 28.0, maximumPercent = 100.0

    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    public var clamped: PanelSize {
        func clamp(_ v: Double) -> Double { v.isFinite ? min(Self.maximumPercent, max(Self.minimumPercent, v)) : Self.maximumPercent }
        return PanelSize(width: clamp(width), height: clamp(height))
    }
}

public extension PanelPreset {
    /// Design B's sizes: what a position has until the user drags it.
    var defaultSize: PanelSize {
        switch self {
        case .ust: PanelSize(width: 100, height: 66.4)
        case .orta: PanelSize(width: 72, height: 70)
        case .tam: PanelSize(width: 100, height: 100)
        }
    }
}

/// The parts of the sheet's outline that can be pulled.
public enum ResizeEdge: CaseIterable, Sendable {
    case left, right, bottom, bottomLeft, bottomRight

    public var movesWidth: Bool { self != .bottom }
    public var movesHeight: Bool { self == .bottom || isCorner }
    public var isCorner: Bool { self == .bottomLeft || self == .bottomRight }
    var isLeft: Bool { self == .left || self == .bottomLeft }
}

/// Where the sheet may be on one display, and how percent, points and whole terminal rows translate.
/// Pure maths in global AppKit coordinates (origin at the bottom left), so it is tested without a screen.
public struct PanelArea: Equatable, Sendable {
    public static let minimumColumns = 40, minimumRows = 6

    /// The whole display.
    public var screen: CGRect
    public var menuBarHeight: CGFloat
    /// One terminal cell in points.
    public var cell: CGSize
    public var gap: CGFloat = PanelMetrics.gap

    public init(screen: CGRect, menuBarHeight: CGFloat, cell: CGSize) {
        self.screen = screen
        self.menuBarHeight = menuBarHeight
        self.cell = cell
    }

    /// What 100 % × 100 % covers.
    public var usable: CGRect {
        CGRect(x: screen.minX + gap, y: screen.minY + gap,
               width: screen.width - 2 * gap, height: screen.height - menuBarHeight - 2 * gap)
    }

    /// Everything of the sheet's height that is not terminal rows.
    public static let fixedHeight = PanelMetrics.gridTop + PanelMetrics.gridBottom
    public static let fixedWidth = 2 * PanelMetrics.sidePad

    // MARK: limits and snapping

    public var minimumSize: CGSize {
        let percent = PanelSize.minimumPercent / 100
        let columns = CGFloat(Self.minimumColumns) * cell.width + Self.fixedWidth
        let rows = CGFloat(Self.minimumRows) * cell.height + Self.fixedHeight
        return CGSize(width: min(usable.width, max(usable.width * percent, columns).rounded(.up)),
                      height: min(usable.height, snappedUp(max(usable.height * percent, rows))))
    }

    /// Nearest height that holds whole rows.
    public func snapped(height: CGFloat) -> CGFloat {
        ((height - Self.fixedHeight) / cell.height).rounded() * cell.height + Self.fixedHeight
    }

    private func snappedUp(_ height: CGFloat) -> CGFloat {
        ((height - Self.fixedHeight) / cell.height - 0.001).rounded(.up) * cell.height + Self.fixedHeight
    }

    /// The tallest height of whole rows that fits.
    var tallestSnapped: CGFloat {
        ((usable.height - Self.fixedHeight) / cell.height + 0.001).rounded(.down) * cell.height + Self.fixedHeight
    }

    /// A size in points as it can be shown: inside the limits, whole rows, an even width (so that both halves mirror).
    /// From 99.5 % on the height is the full one: it fills the display and leaves the rest of a row empty.
    public func fitted(_ size: CGSize) -> CGSize {
        let low = minimumSize
        let width = min(usable.width, max(low.width, (size.width / 2).rounded() * 2))
        let height = max(low.height, min(tallestSnapped, snapped(height: size.height)))
        let isFull = max(size.height, height) >= usable.height * 0.995
        return CGSize(width: width, height: isFull ? usable.height : height)
    }

    // MARK: percent and points

    public func points(_ size: PanelSize) -> CGSize {
        let s = size.clamped
        return fitted(CGSize(width: usable.width * s.width / 100, height: usable.height * s.height / 100))
    }

    public func percent(_ size: CGSize) -> PanelSize {
        PanelSize(width: size.width / usable.width * 100, height: size.height / usable.height * 100).clamped
    }

    /// What a pull stores. The side that was not pulled keeps its percent as it was: rounding it to the rows of this display
    /// would take a row away on another one.
    public func percent(_ size: CGSize, pulledBy edge: ResizeEdge, before: PanelSize) -> PanelSize {
        let now = percent(size)
        return PanelSize(width: edge.movesWidth ? now.width : before.width, height: edge.movesHeight ? now.height : before.height)
    }

    // MARK: placing

    /// Üst and Tam hang under the menu bar, Orta sits in the middle of the usable area. All are centred.
    public func frame(_ size: CGSize, preset: PanelPreset) -> CGRect {
        let top = preset == .orta ? usable.midY + size.height / 2 : usable.maxY
        // Whole points: text stays sharp on a 1x display.
        return CGRect(x: (usable.midX - size.width / 2).rounded(), y: (top - size.height).rounded(), width: size.width, height: size.height)
    }

    public func frame(_ size: PanelSize, preset: PanelPreset) -> CGRect { frame(points(size), preset: preset) }

    /// Columns and rows that fit a sheet of this size.
    public func grid(_ size: CGSize) -> (columns: Int, rows: Int) {
        (max(1, Int((size.width - Self.fixedWidth) / cell.width + 0.001)), max(1, Int((size.height - Self.fixedHeight) / cell.height + 0.001)))
    }

    // MARK: pulling

    /// The size the pointer asks for. `grab` is the distance from the pointer to the pulled edge at the start, so the
    /// edge stays under the pointer. Both sides move together around the centre; in Orta top and bottom do, too.
    public func pulled(_ edge: ResizeEdge, to pointer: CGPoint, grab: CGSize, from start: CGSize, preset: PanelPreset) -> CGSize {
        var size = start
        if edge.movesWidth {
            let x = pointer.x + grab.width
            size.width = 2 * (edge.isLeft ? usable.midX - x : x - usable.midX)
        }
        if edge.movesHeight {
            let y = pointer.y + grab.height
            size.height = preset == .orta ? 2 * (usable.midY - y) : usable.maxY - y
        }
        return size
    }

    public func grabOffset(_ edge: ResizeEdge, pointer: CGPoint, sheet: CGRect) -> CGSize {
        CGSize(width: edge.movesWidth ? (edge.isLeft ? sheet.minX : sheet.maxX) - pointer.x : 0,
               height: edge.movesHeight ? sheet.minY - pointer.y : 0)
    }

    /// Past a limit the sheet gives a little and holds: at most `give` points, however far the pointer goes.
    public static func rubber(_ value: CGFloat, _ range: ClosedRange<CGFloat>, give: CGFloat = 10) -> CGFloat {
        func bend(_ over: CGFloat) -> CGFloat { give * (1 - 1 / (over * 0.5 / give + 1)) }
        if value < range.lowerBound { return range.lowerBound - bend(range.lowerBound - value) }
        if value > range.upperBound { return range.upperBound + bend(value - range.upperBound) }
        return value
    }

    /// What is drawn while the pointer pulls: the width follows it exactly, the height goes from row to row, and both
    /// give a little past the limits.
    public func drawn(_ asked: CGSize, edge: ResizeEdge) -> CGSize {
        let low = minimumSize
        var size = fitted(asked)
        if edge.movesWidth { size.width = Self.rubber(asked.width, low.width ... usable.width) }
        if edge.movesHeight, asked.height < low.height || asked.height > usable.height {
            size.height = Self.rubber(asked.height, low.height ... usable.height)
        }
        return size
    }

    // MARK: hit zones

    /// The edge at a point inside the sheet. The zones lie in the margins around the grid, never on text,
    /// and stay clear of the tab capsule and the tools at the top.
    public static func edge(at p: CGPoint, sheet: CGRect) -> ResizeEdge? {
        guard sheet.contains(p) else { return nil }
        let bottom = p.y - sheet.minY, left = p.x - sheet.minX, right = sheet.maxX - p.x
        let nearBottom = bottom <= PanelMetrics.resizeBand
        let nearSide = min(left, right) <= PanelMetrics.resizeBand && sheet.maxY - p.y > PanelMetrics.resizeTopClear
        guard nearBottom || nearSide else { return nil }
        if bottom <= PanelMetrics.resizeCorner {
            if left <= PanelMetrics.resizeCorner { return .bottomLeft }
            if right <= PanelMetrics.resizeCorner { return .bottomRight }
        }
        return nearBottom ? .bottom : (left < right ? .left : .right)
    }
}
