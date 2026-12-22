import CoreGraphics

/// The panel's size in percent of the usable area (the screen without the menu bar, a visible Dock and the 12 pt margins),
/// and where it stands from side to side.
public struct PanelSize: Equatable, Codable, Sendable {
    public static let minimumPercent = 28.0, maximumPercent = 100.0
    public static let centred = 50.0

    public var width: Double
    public var height: Double
    /// Of the room the width leaves free, the percent that lies left of the panel: 0 at the left, 50 centred, 100 at the
    /// right. A panel at a side stays there at any width and on any display.
    public var place: Double

    public init(width: Double, height: Double, place: Double = PanelSize.centred) {
        self.width = width
        self.height = height
        self.place = place
    }

    public var clamped: PanelSize {
        func clamp(_ v: Double) -> Double { v.isFinite ? min(Self.maximumPercent, max(Self.minimumPercent, v)) : Self.maximumPercent }
        return PanelSize(width: clamp(width), height: clamp(height), place: place.isFinite ? min(100, max(0, place)) : Self.centred)
    }

    /// The place of a panel that begins at `x`. One that fills the width stands nowhere: it keeps what it had. A point off the
    /// middle or off a side is the rounding of the width, not a place.
    public static func place(x: CGFloat, width: CGFloat, in usable: CGRect, before: Double) -> Double {
        let free = usable.width - width
        guard free >= 1 else { return before }
        if abs(x + width / 2 - usable.midX) <= 1 { return centred }
        if x - usable.minX <= 1 { return 0 }
        if usable.maxX - (x + width) <= 1 { return 100 }
        return Double((x - usable.minX) / free * 100)
    }
}

/// What the Dock takes from a display. Nothing while it hides by itself: the few points at the edge that call it back are
/// no Dock, and the panel covers them.
public struct DockRoom: Equatable, Sendable {
    public static let none = DockRoom()
    private static let leastThickness: CGFloat = 10

    public var left: CGFloat
    public var right: CGFloat
    public var bottom: CGFloat

    public init(left: CGFloat = 0, right: CGFloat = 0, bottom: CGFloat = 0) {
        self.left = left
        self.right = right
        self.bottom = bottom
    }

    /// From `NSScreen.frame` and `NSScreen.visibleFrame`.
    public init(screen: CGRect, visible: CGRect) {
        func room(_ v: CGFloat) -> CGFloat { v >= Self.leastThickness ? v : 0 }
        self.init(left: room(visible.minX - screen.minX), right: room(screen.maxX - visible.maxX), bottom: room(visible.minY - screen.minY))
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

/// What stays where it is while the width changes.
public enum WidthHold: Equatable, Sendable {
    case left(CGFloat), right(CGFloat), middle(CGFloat)
}

/// Where the sheet may be on one display, and how percent, points and whole terminal rows translate.
/// Pure maths in global AppKit coordinates (origin at the bottom left), so it is tested without a screen.
public struct PanelArea: Equatable, Sendable {
    public static let minimumColumns = 40, minimumRows = 6

    /// The whole display.
    public var screen: CGRect
    public var menuBarHeight: CGFloat
    public var dock: DockRoom
    /// One terminal cell in points.
    public var cell: CGSize
    public var gap: CGFloat = PanelMetrics.gap

    public init(screen: CGRect, menuBarHeight: CGFloat, dock: DockRoom = .none, cell: CGSize) {
        self.screen = screen
        self.menuBarHeight = menuBarHeight
        self.dock = dock
        self.cell = cell
    }

    /// What 100 % × 100 % covers. The Dock lies above the panel, so the panel ends beside it. An even width, whatever the
    /// Dock's: a centred sheet then stands on whole points.
    public var usable: CGRect {
        CGRect(x: screen.minX + dock.left + gap, y: screen.minY + dock.bottom + gap,
               width: ((screen.width - dock.left - dock.right) / 2).rounded(.down) * 2 - 2 * gap, height: screen.height - menuBarHeight - dock.bottom - 2 * gap)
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
    /// `widest`: the room there is while one side is held (`widest(_:)`).
    public func fitted(_ size: CGSize, widest: CGFloat? = nil) -> CGSize {
        let low = minimumSize
        let room = widest.map { $0 >= usable.width ? usable.width : ($0 / 2).rounded(.down) * 2 } ?? usable.width
        let width = min(room, max(low.width, (size.width / 2).rounded() * 2))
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
        return PanelSize(width: edge.movesWidth ? now.width : before.width, height: edge.movesHeight ? now.height : before.height, place: before.place)
    }

    // MARK: placing

    /// Üst and Tam hang under the menu bar, Orta sits in the middle of the usable area's height.
    public func frame(_ size: CGSize, preset: PanelPreset, place: Double = PanelSize.centred) -> CGRect {
        // Whole points: text stays sharp on a 1x display.
        CGRect(x: (usable.minX + (usable.width - size.width) * place / 100).rounded(), y: bottom(size.height, preset), width: size.width, height: size.height)
    }

    public func frame(_ size: PanelSize, preset: PanelPreset) -> CGRect { frame(points(size), preset: preset, place: size.clamped.place) }

    /// While an edge is pulled: exactly at what is held.
    public func frame(_ size: CGSize, preset: PanelPreset, hold: WidthHold) -> CGRect {
        let x = switch hold {
        case let .left(x): x
        case let .right(x): x - size.width
        case let .middle(x): x - size.width / 2
        }
        return CGRect(x: x, y: bottom(size.height, preset), width: size.width, height: size.height)
    }

    private func bottom(_ height: CGFloat, _ preset: PanelPreset) -> CGFloat {
        ((preset == .orta ? usable.midY + height / 2 : usable.maxY) - height).rounded()
    }

    /// Columns and rows that fit a sheet of this size.
    public func grid(_ size: CGSize) -> (columns: Int, rows: Int) {
        (max(1, Int((size.width - Self.fixedWidth) / cell.width + 0.001)), max(1, Int((size.height - Self.fixedHeight) / cell.height + 0.001)))
    }

    // MARK: pulling

    /// What a pull of `edge` leaves in its place: the other side, or with `bothSides` the sheet's own middle.
    public func hold(_ edge: ResizeEdge, sheet: CGRect, bothSides: Bool) -> WidthHold {
        // The sheet may still swing past its place when it is taken.
        let left = min(max(usable.minX, sheet.minX.rounded()), usable.maxX), right = max(min(usable.maxX, sheet.maxX.rounded()), usable.minX)
        guard edge.movesWidth, !bothSides else { return .middle((left + right) / 2) }
        return edge.isLeft ? .right(right) : .left(left)
    }

    /// The width there is room for.
    public func widest(_ hold: WidthHold) -> CGFloat {
        switch hold {
        case let .left(x): usable.maxX - x
        case let .right(x): x - usable.minX
        case let .middle(x): 2 * min(x - usable.minX, usable.maxX - x)
        }
    }

    /// The width that puts the sheet in the middle of the usable area while one side is held. nil: no such width, or
    /// the full one, which is in the middle whatever the pointer does.
    public func centredWidth(_ hold: WidthHold) -> CGFloat? {
        let width: CGFloat
        switch hold {
        case let .left(x): width = 2 * (usable.midX - x)
        case let .right(x): width = 2 * (x - usable.midX)
        case .middle: return nil
        }
        return width >= minimumSize.width && width <= widest(hold) && width < usable.width ? width : nil
    }

    /// The size the pointer asks for. `grab` is the distance from the pointer to the pulled edge at the start, so the
    /// edge stays under the pointer. In Orta top and bottom move together around the middle.
    public func pulled(_ edge: ResizeEdge, to pointer: CGPoint, grab: CGSize, from start: CGSize, preset: PanelPreset, hold: WidthHold) -> CGSize {
        var size = start
        if edge.movesWidth {
            let x = pointer.x + grab.width
            size.width = switch hold {
            case let .left(held): x - held
            case let .right(held): held - x
            case let .middle(held): 2 * (edge.isLeft ? held - x : x - held)
            }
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
    public func drawn(_ asked: CGSize, edge: ResizeEdge, widest: CGFloat? = nil) -> CGSize {
        let low = minimumSize
        var size = fitted(asked, widest: widest)
        if edge.movesWidth { size.width = Self.rubber(asked.width, low.width ... max(low.width, widest ?? usable.width)) }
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

/// One pull of an edge, from the press on: the controller hands it the pointer and draws what it says. Only the pulled side
/// moves, both with ⌥, as in a macOS window. Pure, so it is tested without a window.
struct PanelPull {
    /// So near the pointer catches the width that centres the sheet.
    static let reach: CGFloat = 10

    let edge: ResizeEdge
    let grab: CGSize
    /// The sheet when the edge was taken.
    let start: CGRect
    /// The stored size then.
    let before: PanelSize
    private(set) var preset: PanelPreset
    private(set) var asked: CGSize
    private(set) var bothSides = false
    private(set) var moved = false
    /// The sheet stands centred because the pointer is near that place.
    private(set) var isCaught = false
    /// A sheet that begins centred leaves without a jerk: the middle catches it only on the way back.
    private var catches = false

    init(_ edge: ResizeEdge, at pointer: CGPoint, sheet: CGRect, before: PanelSize, preset: PanelPreset, in area: PanelArea) {
        self.edge = edge
        self.before = before
        self.preset = preset
        start = sheet
        asked = sheet.size
        grab = area.grabOffset(edge, pointer: pointer, sheet: sheet)
    }

    /// false while the pointer has not really moved yet.
    @discardableResult
    mutating func follow(_ pointer: CGPoint, bothSides: Bool, in area: PanelArea) -> Bool {
        let hold = area.hold(edge, sheet: start, bothSides: bothSides)
        var size = area.pulled(edge, to: pointer, grab: grab, from: start.size, preset: preset, hold: hold)
        if !moved {
            guard abs(size.width - start.width) > 2 || abs(size.height - start.height) > 2 else { return false }
            moved = true
            // Tam always fills the height: pulling its bottom edge makes it an Üst of the same width, which hangs at the
            // same place (design B).
            if edge.movesHeight, preset == .tam { preset = .ust }
        }
        isCaught = false
        if edge.movesWidth, let centred = area.centredWidth(hold) {
            if abs(size.width - centred) > Self.reach {
                catches = true
            } else if catches || abs(start.width - centred) > Self.reach {
                size.width = centred
                isCaught = true
            }
        }
        self.bothSides = bothSides
        asked = size
        return true
    }

    private func hold(in area: PanelArea) -> WidthHold { area.hold(edge, sheet: start, bothSides: bothSides) }

    /// The size it would have if the edge were let go now.
    func size(in area: PanelArea) -> CGSize { area.fitted(asked, widest: area.widest(hold(in: area))) }

    /// The sheet while the edge is held: past a limit it gives a little.
    func drawn(in area: PanelArea) -> CGRect {
        let hold = hold(in: area)
        return area.frame(area.drawn(asked, edge: edge, widest: area.widest(hold)), preset: preset, hold: hold)
    }

    /// What is stored.
    func stored(in area: PanelArea) -> PanelSize {
        let size = size(in: area)
        var stored = area.percent(size, pulledBy: edge, before: before)
        if edge.movesWidth {
            stored.place = PanelSize.place(x: area.frame(size, preset: preset, hold: hold(in: area)).minX, width: size.width, in: area.usable, before: before.place)
        }
        return stored
    }
}
