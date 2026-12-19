import CoreGraphics
import PanelKit

/// Where the panel sits on a screen, and what a drag on its miniature means. Top-left origin, in points of the
/// screen; the same rules as `PanelKit.ScreenGeometry.sheetFrame`, without snapping to rows.
public struct PanelPlacement: Equatable, Sendable {
    public var screen: CGSize
    public var menuBar: CGFloat
    public var gap: CGFloat

    public init(screen: CGSize, menuBar: CGFloat, gap: CGFloat = PanelMetrics.gap) {
        self.screen = screen
        self.menuBar = menuBar
        self.gap = gap
    }

    public enum Edge: Equatable, Sendable {
        case left, right, top, bottom, bottomLeft, bottomRight

        var movesWidth: Bool { self != .top && self != .bottom }
        var movesHeight: Bool { self != .left && self != .right }
    }

    var usable: CGSize { CGSize(width: max(1, screen.width - 2 * gap), height: max(1, screen.height - menuBar - 2 * gap)) }

    public func frame(_ position: PanelPreset, _ size: SettingsSize) -> CGRect {
        let w = (usable.width * size.width / 200).rounded() * 2, h = (usable.height * size.height / 100).rounded()
        let y = position == .orta ? menuBar + gap + (usable.height - h) / 2 : menuBar + gap
        return CGRect(x: ((screen.width - w) / 2).rounded(), y: y.rounded(), width: w, height: h)
    }

    /// The size after an edge has been pulled to `point`. Width is mirrored around the centre, and so is the height of a
    /// centred panel; the others hang from the top.
    public func resized(_ position: PanelPreset, from size: SettingsSize, edge: Edge, to point: CGPoint) -> SettingsSize {
        var out = size
        if edge.movesWidth {
            let half = edge == .left || edge == .bottomLeft ? screen.width / 2 - point.x : point.x - screen.width / 2
            out.width = Self.magnet(Double(half * 2 / usable.width * 100), at: [50, 100])
        }
        if edge.movesHeight {
            let height: CGFloat
            if position == .orta {
                let middle = menuBar + gap + usable.height / 2
                height = (edge == .top ? middle - point.y : point.y - middle) * 2
            } else {
                height = point.y - menuBar - gap
            }
            out.height = Self.magnet(Double(height / usable.height * 100), at: [50, 100])
        }
        return out.clamped
    }

    /// Half and full are easy to hit; everything else moves in tenths of a percent.
    static func magnet(_ value: Double, at stops: [Double], reach: Double = 1.6) -> Double {
        stops.first { abs($0 - value) <= reach } ?? (value * 10).rounded() / 10
    }

    /// Which edge is under the pointer. Corners first; the outside counts too, the inside only a little.
    public static func edge(at point: CGPoint, of frame: CGRect, position: PanelPreset, grab: CGFloat = 7) -> Edge? {
        guard frame.insetBy(dx: -grab, dy: -grab).contains(point) else { return nil }
        let left = abs(point.x - frame.minX) <= grab, right = abs(point.x - frame.maxX) <= grab
        if abs(point.y - frame.maxY) <= grab { return left ? .bottomLeft : right ? .bottomRight : .bottom }
        if left { return .left }
        if right { return .right }
        if position == .orta, abs(point.y - frame.minY) <= grab { return .top }
        return nil
    }

    /// The position a carried panel would take: the screen has three bands, Üst, Orta and Tam.
    public func position(at point: CGPoint) -> PanelPreset {
        let t = (point.y - menuBar) / max(1, screen.height - menuBar)
        return t < 0.36 ? .ust : t < 0.68 ? .orta : .tam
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
