import CoreGraphics
import PanelKit

/// The panel on a small picture of a screen: PanelKit's own rules (`PanelArea`, `PanelPull`), without whole rows and with the
/// origin at the top left, in points of the screen.
public struct PanelPlacement: Equatable, Sendable {
    let area: PanelArea

    public init(screen: CGSize, menuBar: CGFloat, dock: DockRoom = .none) {
        area = PanelArea(screen: CGRect(origin: .zero, size: screen), menuBarHeight: menuBar, dock: dock, cell: CGSize(width: 1, height: 1))
    }

    public init(_ screen: SettingsScreen) { self.init(screen: screen.size, menuBar: screen.menuBarHeight, dock: screen.dock) }

    /// What 100 % × 100 % covers.
    var usable: CGSize { area.usable.size }

    private func flipped(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x, y: area.screen.maxY - point.y) }

    public func frame(_ position: PanelPreset, _ size: SettingsSize) -> CGRect {
        let r = area.frame(size, preset: position)
        return CGRect(x: r.minX, y: area.screen.maxY - r.maxY, width: r.width, height: r.height)
    }

    /// A hand on the small panel, as on the real one. Here a point of the pointer is several of the screen: the middle catches
    /// from further away, and so do half the width and half the height.
    func pull(_ grip: PanelGrip, at point: CGPoint, _ position: PanelPreset, _ size: SettingsSize) -> PanelPull {
        PanelPull(grip, at: flipped(point), sheet: area.frame(size, preset: position), before: size, preset: position,
                  reach: area.usable.width * 0.016, stops: [0.5])
    }

    /// What the panel is once `pull` has followed the pointer to `point`; nil while it has not really moved.
    func follow(_ pull: inout PanelPull, to point: CGPoint, bothSides: Bool) -> (preset: PanelPreset, size: SettingsSize)? {
        pull.follow(flipped(point), bothSides: bothSides, in: area) ? pull.result(in: area) : nil
    }

    /// What is under the pointer. Corners first; the outside counts too, the inside only a little.
    static func grip(at point: CGPoint, of frame: CGRect, grab: CGFloat = 7) -> PanelGrip? {
        guard frame.insetBy(dx: -grab, dy: -grab).contains(point) else { return nil }
        let left = abs(point.x - frame.minX) <= grab, right = abs(point.x - frame.maxX) <= grab
        if abs(point.y - frame.maxY) <= grab { return .edge(left ? .bottomLeft : right ? .bottomRight : .bottom) }
        if abs(point.y - frame.minY) <= grab { return .edge(left ? .topLeft : right ? .topRight : .top) }
        return left ? .edge(.left) : right ? .edge(.right) : .body
    }
}

/// Columns and rows that fit into the panel, from the font's own metrics.
public struct GridEstimate: Equatable, Sendable {
    public var columns: Int
    public var rows: Int

    public init(columns: Int, rows: Int) {
        self.columns = columns
        self.rows = rows
    }

    public init(panel: CGSize, cellWidth: CGFloat, fontSize: Double, lineHeight: Double) {
        let row = max(1, (fontSize * lineHeight).rounded())
        columns = max(1, Int((panel.width - 2 * PanelMetrics.sidePad) / max(1, cellWidth)))
        rows = max(1, Int(((panel.height - PanelMetrics.gridTop - PanelMetrics.gridBottom) / row).rounded()))
    }
}
