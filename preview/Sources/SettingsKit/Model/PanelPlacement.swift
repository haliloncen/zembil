import CoreGraphics
import PanelKit

/// Where the panel sits on a screen, and what a drag on its miniature means. Top-left origin, in points of the
/// screen; the same rules as `PanelKit.PanelArea`, without snapping to rows.
public struct PanelPlacement: Equatable, Sendable {
    public var screen: CGSize
    public var menuBar: CGFloat
    public var dock: DockRoom
    public var gap: CGFloat

    public init(screen: CGSize, menuBar: CGFloat, dock: DockRoom = .none, gap: CGFloat = PanelMetrics.gap) {
        self.screen = screen
        self.menuBar = menuBar
        self.dock = dock
        self.gap = gap
    }

    public init(_ screen: SettingsScreen) { self.init(screen: screen.size, menuBar: screen.menuBarHeight, dock: screen.dock) }

    public enum Edge: Equatable, Sendable {
        case left, right, top, bottom, bottomLeft, bottomRight

        var movesWidth: Bool { self != .top && self != .bottom }
        var movesHeight: Bool { self != .left && self != .right }
    }

    /// What 100 % × 100 % covers.
    var usable: CGRect {
        CGRect(x: dock.left + gap, y: menuBar + gap, width: max(1, ((screen.width - dock.left - dock.right) / 2).rounded(.down) * 2 - 2 * gap),
               height: max(1, screen.height - menuBar - dock.bottom - 2 * gap))
    }

    public func frame(_ position: PanelPreset, _ size: SettingsSize) -> CGRect {
        let area = usable
        let w = (area.width * size.width / 200).rounded() * 2, h = (area.height * size.height / 100).rounded()
        let y = position == .orta ? area.minY + (area.height - h) / 2 : area.minY
        return CGRect(x: (area.minX + (area.width - w) * size.place / 100).rounded(), y: y.rounded(), width: w, height: h)
    }

    /// The size and the place after an edge has been pulled to `point`: the other side stays where it is; with `bothSides`
    /// (⌥) the panel's middle does. The height of a centred panel is mirrored around the middle, the others hang from the top.
    /// `catches`: the middle of the screen catches the edge. false at the start of a drag, so that a centred panel leaves the
    /// middle without a jerk; true from the moment the edge is away from it.
    public func resized(_ position: PanelPreset, from size: SettingsSize, edge: Edge, to point: CGPoint, bothSides: Bool = false,
                        catches: inout Bool) -> SettingsSize {
        var out = size
        let area = usable
        if edge.movesWidth {
            let now = frame(position, size), isLeft = edge == .left || edge == .bottomLeft
            let asked: CGFloat, room: CGFloat
            if bothSides {
                asked = 2 * (isLeft ? now.midX - point.x : point.x - now.midX)
                room = 2 * min(now.midX - area.minX, area.maxX - now.midX)
            } else {
                asked = isLeft ? now.maxX - point.x : point.x - now.minX
                room = isLeft ? now.maxX - area.minX : area.maxX - now.minX
            }
            let centred = 2 * (isLeft ? now.maxX - area.midX : area.midX - now.minX)
            let least = SettingsLimits.size.lowerBound
            func percent(_ width: CGFloat) -> Double { Double(width / area.width * 100) }
            func isNear(_ width: CGFloat) -> Bool { abs(percent(width) - percent(centred)) <= Self.reach }
            if !isNear(asked) || !isNear(now.width) { catches = true }
            // The full width is in the middle whatever the pointer does: there the panel keeps its place.
            if catches, !bothSides, percent(centred) >= least, centred <= room, centred < area.width, isNear(asked) {
                (out.width, out.place) = (percent(centred), PanelSize.centred)
            } else {
                out.width = max(least, min(percent(room), Self.magnet(percent(asked), at: [50, 100])))
                // From the width as it is drawn, so that what is held does not creep.
                let width = frame(position, out).width
                out.place = PanelSize.place(x: bothSides ? now.midX - width / 2 : isLeft ? now.maxX - width : now.minX, width: width, in: area, before: size.place)
            }
        }
        if edge.movesHeight {
            let height: CGFloat = if position == .orta {
                (edge == .top ? area.midY - point.y : point.y - area.midY) * 2
            } else {
                point.y - area.minY
            }
            out.height = Self.magnet(Double(height / area.height * 100), at: [50, 100])
        }
        return out.clamped
    }

    /// One step of a drag that is already on its way.
    func resized(_ position: PanelPreset, from size: SettingsSize, edge: Edge, to point: CGPoint, bothSides: Bool = false) -> SettingsSize {
        var catches = true
        return resized(position, from: size, edge: edge, to: point, bothSides: bothSides, catches: &catches)
    }

    /// How near a magnet catches, in percent.
    static let reach = 1.6

    /// Half and full are easy to hit; everything else moves in tenths of a percent.
    static func magnet(_ value: Double, at stops: [Double], reach: Double = PanelPlacement.reach) -> Double {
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
