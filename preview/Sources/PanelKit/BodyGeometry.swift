import CoreGraphics

/// The panel's size in percent of the usable area (the screen without the menu bar, a visible Dock and the 12 pt margins),
/// and where it stands there.
public struct PanelSize: Equatable, Codable, Sendable {
    public static let minimumPercent = 28.0, maximumPercent = 100.0
    public static let centred = 50.0

    public var width: Double
    public var height: Double
    /// Of the room the width leaves free, the percent that lies left of the panel: 0 at the left, 50 centred, 100 at the
    /// right. A panel at a side stays there at any width and on any display.
    public var place: Double
    /// The same from top to bottom: 0 under the menu bar, 100 at the bottom.
    public var drop: Double

    public init(width: Double, height: Double, place: Double = PanelSize.centred, drop: Double = 0) {
        self.width = width
        self.height = height
        self.place = place
        self.drop = drop
    }

    public var clamped: PanelSize {
        func clamp(_ v: Double) -> Double { v.isFinite ? min(Self.maximumPercent, max(Self.minimumPercent, v)) : Self.maximumPercent }
        func share(_ v: Double, _ other: Double) -> Double { v.isFinite ? min(100, max(0, v)) : other }
        return PanelSize(width: clamp(width), height: clamp(height), place: share(place, Self.centred), drop: share(drop, 0))
    }

    /// `place` or `drop` of a panel with `before` points of the `free` ones on its left or above it. One that fills the display
    /// stands nowhere: it keeps what it had. A point off the middle or off a side is the rounding of the size, not a place.
    static func share(_ before: CGFloat, of free: CGFloat, was: Double) -> Double {
        guard free >= 1 else { return was }
        if abs(before - free / 2) <= 1 { return centred }
        if before <= 1 { return 0 }
        if free - before <= 1 { return 100 }
        return Double(before / free * 100)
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
    /// Design B's sizes: what an arrangement has until the user sets another one. A free panel has the size it was left with;
    /// this is for one that was never left anywhere.
    var defaultSize: PanelSize {
        switch self {
        case .ust: PanelSize(width: 100, height: 66.4)
        case .orta, .free: PanelSize(width: 72, height: 70, drop: PanelSize.centred)
        case .tam: PanelSize(width: 100, height: 100)
        }
    }

    /// Üst and Tam hang under the menu bar, Orta stands in the middle of the display. Only a free panel has a place of its own.
    func placed(_ size: PanelSize) -> PanelSize {
        guard self != .free else { return size }
        return PanelSize(width: size.width, height: size.height, place: defaultSize.place, drop: defaultSize.drop)
    }
}

/// The parts of the sheet's outline that can be pulled.
public enum ResizeEdge: CaseIterable, Sendable {
    case left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight

    public var movesWidth: Bool { self != .top && self != .bottom }
    public var movesHeight: Bool { self != .left && self != .right }
    public var isLeft: Bool { self == .left || self == .topLeft || self == .bottomLeft }
    public var isTop: Bool { self == .top || self == .topLeft || self == .topRight }
}

/// Where a hand holds the panel: at an edge, which changes its size, or at the panel itself, which carries it.
public enum PanelGrip: Equatable, Sendable {
    case edge(ResizeEdge), body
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

    /// The width that can be shown for `asked`: inside the limits and even, so that both halves mirror.
    /// `room`: what there is while something is held in its place.
    func width(_ asked: CGFloat, room: CGFloat? = nil) -> CGFloat {
        let room = room ?? usable.width
        return min(room >= usable.width ? usable.width : (room / 2).rounded(.down) * 2, max(minimumSize.width, (asked / 2).rounded() * 2))
    }

    /// The height that can be shown: inside the limits, whole rows. From 99.5 % on it is the full one: it fills the display and
    /// leaves the rest of a row empty.
    func height(_ asked: CGFloat, room: CGFloat? = nil) -> CGFloat {
        let room = room ?? usable.height
        let tallest = ((room - Self.fixedHeight) / cell.height + 0.001).rounded(.down) * cell.height + Self.fixedHeight
        let height = max(minimumSize.height, min(tallest, snapped(height: asked)))
        return room >= usable.height && max(asked, height) >= usable.height * 0.995 ? usable.height : height
    }

    public func fitted(_ size: CGSize) -> CGSize { CGSize(width: width(size.width), height: height(size.height)) }

    // MARK: percent and points

    public func points(_ size: PanelSize) -> CGSize {
        let s = size.clamped
        return fitted(CGSize(width: usable.width * s.width / 100, height: usable.height * s.height / 100))
    }

    public func percent(_ size: CGSize) -> PanelSize {
        PanelSize(width: size.width / usable.width * 100, height: size.height / usable.height * 100).clamped
    }

    // MARK: placing

    public func frame(_ size: PanelSize) -> CGRect {
        let s = size.clamped, points = points(s), usable = usable
        // Whole points: text stays sharp on a 1x display.
        return CGRect(x: (usable.minX + (usable.width - points.width) * s.place / 100).rounded(),
                      y: (usable.maxY - (usable.height - points.height) * s.drop / 100 - points.height).rounded(), width: points.width, height: points.height)
    }

    public func frame(_ size: PanelSize, preset: PanelPreset) -> CGRect { frame(preset.placed(size)) }

    /// Columns and rows that fit a sheet of this size.
    public func grid(_ size: CGSize) -> (columns: Int, rows: Int) {
        (max(1, Int((size.width - Self.fixedWidth) / cell.width + 0.001)), max(1, Int((size.height - Self.fixedHeight) / cell.height + 0.001)))
    }

    // MARK: hit zones

    /// What a hand holds at a point inside the sheet. The edges lie in the margins around the grid, never on text. The top bar
    /// carries the panel; the tab capsule and the tools in it go first (`ResizeOverlay`).
    public static func grip(at p: CGPoint, sheet: CGRect) -> PanelGrip? {
        guard sheet.contains(p) else { return nil }
        let left = p.x - sheet.minX, right = sheet.maxX - p.x, bottom = p.y - sheet.minY, top = sheet.maxY - p.y
        let side = min(left, right), band = PanelMetrics.resizeBand, corner = PanelMetrics.resizeCorner
        let atTop = top <= PanelMetrics.resizeTop, atBottom = bottom <= band
        guard atTop || atBottom || side <= band else { return top < PanelMetrics.gridTop ? .body : nil }
        if side <= corner, top <= corner { return .edge(left < right ? .topLeft : .topRight) }
        if side <= corner, bottom <= corner { return .edge(left < right ? .bottomLeft : .bottomRight) }
        return .edge(atTop ? .top : atBottom ? .bottom : left < right ? .left : .right)
    }
}
