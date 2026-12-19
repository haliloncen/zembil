import CoreGraphics
import Foundation

/// Where the island lives on one screen. All rects are AppKit global coordinates (origin bottom-left of the main display).
public struct ScreenGeometry: Equatable, Sendable {
    public enum Kind: String, Sendable {
        /// Built-in display with a camera housing: the island grows out of the notch.
        case notch
        /// Display without a notch: a small glass capsule at the top centre.
        case plain
    }

    public var kind: Kind
    public var screenFrame: CGRect
    /// The camera housing, from safeAreaInsets.top and the auxiliary top areas. Nil on plain displays.
    public var notchRect: CGRect?
    /// Height of this display's menu bar (0 when it has none, e.g. a secondary display with "Displays have separate Spaces" off).
    public var menuBarHeight: CGFloat
    /// Horizontal centre of the island.
    public var centerX: CGFloat

    public var notchWidth: CGFloat { notchRect?.width ?? 0 }
    public var notchHeight: CGFloat { notchRect?.height ?? 0 }
    public var screenTop: CGFloat { screenFrame.maxY }

    public init(kind: Kind, screenFrame: CGRect, notchRect: CGRect?, menuBarHeight: CGFloat, centerX: CGFloat) {
        self.kind = kind
        self.screenFrame = screenFrame
        self.notchRect = notchRect
        self.menuBarHeight = menuBarHeight
        self.centerX = centerX
    }

    /// Builds the geometry from NSScreen values.
    /// - Parameters:
    ///   - frame: `NSScreen.frame`
    ///   - visibleFrame: `NSScreen.visibleFrame` (gives the menu bar height)
    ///   - safeTop: `NSScreen.safeAreaInsets.top`
    ///   - left / right: `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`
    ///   - forcePlain: treat a notched display as plain (testing the capsule on the built-in display)
    public static func make(frame: CGRect, visibleFrame: CGRect, safeTop: CGFloat, left: CGRect?, right: CGRect?, forcePlain: Bool = false) -> ScreenGeometry {
        let menuBar = max(0, frame.maxY - visibleFrame.maxY)
        if !forcePlain, safeTop > 0, let l = left, let r = right, !l.isEmpty, !r.isEmpty, r.minX > l.maxX {
            let notch = CGRect(x: l.maxX, y: frame.maxY - safeTop, width: r.minX - l.maxX, height: safeTop)
            return ScreenGeometry(kind: .notch, screenFrame: frame, notchRect: notch, menuBarHeight: menuBar, centerX: notch.midX)
        }
        return ScreenGeometry(kind: .plain, screenFrame: frame, notchRect: nil, menuBarHeight: menuBar, centerX: frame.midX)
    }
}

/// Size and position of the island shape for one view. Numbers are design B's (`tasarim-raporlari.json`, key b).
public struct IslandLayout: Equatable, Sendable {
    /// Shape width without the top fillets.
    public var width: CGFloat
    public var height: CGFloat
    /// Bottom corner radius (notch) or all-corner radius (capsule / card on a plain display).
    public var radius: CGFloat
    /// Concave transition at the top edge, notch only (5 pt in design B).
    public var fillet: CGFloat
    /// The same on the right side; 0 where the shape ends at the camera housing.
    public var rightFillet: CGFloat
    /// Distance of the shape's centre from the notch's centre: the mascot's ear is on the left only.
    public var shift: CGFloat = 0
    /// A card on a plain display hangs from the capsule: width of that neck, and where the card begins, from the shape's top.
    public var neck: CGFloat = 0
    public var shoulder: CGFloat = 0
    /// Distance from the screen top to the shape top.
    public var top: CGFloat
    /// False when nothing is drawn (idle). The idle notch keeps an invisible hit rect.
    public var visible: Bool

    /// Ear width of the busy state on each side of the notch.
    public static let earWidth: CGFloat = 54
    /// Ear width of the collapsed done / failed state ("dot").
    public static let dotEarWidth: CGFloat = 30
    public static let filletRadius: CGFloat = 5
    /// The mascot's ear on the left of the notch. It is the same in every resting view, so nothing moves under the mascot.
    public static let perchWidth: CGFloat = 38
    /// Right ear next to a mascot: only a mark, or a mark and a percentage.
    public static let markEarWidth: CGFloat = 36
    /// Distance from the notch to the middle of the mascot.
    static let perchInset: CGFloat = 18.5
    /// Between the menu bar and what hangs below it.
    static let cardGap: CGFloat = 3

    init(width: CGFloat, height: CGFloat, radius: CGFloat, fillet: CGFloat, top: CGFloat, visible: Bool, rightFillet: CGFloat? = nil, shift: CGFloat = 0) {
        self.width = width
        self.height = height
        self.radius = radius
        self.fillet = fillet
        self.rightFillet = rightFillet ?? fillet
        self.top = top
        self.visible = visible
        self.shift = shift
    }

    /// A notch shape with ears of different width.
    private static func ears(_ left: CGFloat, _ right: CGFloat, _ g: ScreenGeometry, height: CGFloat, radius: CGFloat) -> IslandLayout {
        .init(width: g.notchWidth + left + right, height: height, radius: radius, fillet: filletRadius, top: 0, visible: true,
              rightFillet: right > 0 ? filletRadius : 0, shift: (right - left) / 2)
    }

    /// - Parameter foot: the height of a line under the hover list that is about no tab (`NotchIsland.listFoot`), 0 without one.
    public static func make(_ view: IslandView, geometry g: ScreenGeometry, focus: NotchItem?, listCount: Int, mascot: Bool = false, foot: CGFloat = 0) -> IslandLayout {
        make(view, geometry: g, focus: focus, listCount: listCount, mascot: mascot, capsule: nil, foot: foot)
    }

    /// - Parameter capsule: what stands in the menu bar of a plain display. Nil: nothing does, a card is on its own.
    static func make(_ view: IslandView, geometry g: ScreenGeometry, focus: NotchItem?, listCount: Int, mascot: Bool = false, capsule: CapsuleFit?, foot: CGFloat = 0) -> IslandLayout {
        switch g.kind {
        case .notch:
            let nw = g.notchWidth, n = g.notchHeight, f = filletRadius
            let cardMin = nw + 2 * earWidth + 40
            if mascot {
                switch view {
                case .perch: return ears(perchWidth, 0, g, height: n, radius: 11)
                case .nudge: return ears(perchWidth + 5, 5, g, height: n + 5, radius: 13)
                case .mini: return ears(perchWidth, focus?.progress != nil ? earWidth : markEarWidth, g, height: n, radius: 11)
                case .dot: return ears(perchWidth, markEarWidth - 4, g, height: n, radius: 11)
                default: break
                }
            }
            switch view {
            case .none, .perch: return .init(width: nw, height: n, radius: 10, fillet: 0, top: 0, visible: false)
            case .nudge: return .init(width: nw + 12, height: n + 5, radius: 12, fillet: f, top: 0, visible: true)
            case .mini: return .init(width: nw + 2 * earWidth, height: n, radius: 11, fillet: f, top: 0, visible: true)
            case .dot: return .init(width: nw + 2 * dotEarWidth, height: n, radius: 11, fillet: f, top: 0, visible: true)
            case .toast: return .init(width: max(440, cardMin), height: n + 66, radius: 26, fillet: f, top: 0, visible: true)
            case .ask: return .init(width: max(480, cardMin), height: n + 122, radius: 28, fillet: f, top: 0, visible: true)
            case .list:
                return .init(width: max(440, cardMin), height: n + 46 * CGFloat(max(1, listCount)) + 10 + foot, radius: 26, fillet: f, top: 0, visible: true)
            }
        case .plain:
            let bar = g.menuBarHeight
            let card: CGFloat?
            switch view {
            case .toast: card = 66
            case .ask: card = 112
            case .list: card = 46 * CGFloat(max(1, listCount)) + 10 + foot
            default: card = nil
            }
            if let c = capsule ?? (mascot && card == nil ? CapsuleFit.make(CapsuleContent(), height: CapsuleRoom.height(menuBar: bar), room: 0, mascot: true) : nil) {
                let top: CGFloat = bar >= c.height ? ((bar - c.height) / 2).rounded(.down) : 2
                let shoulder = max(bar, top + c.height) + cardGap - top
                var l = IslandLayout(width: c.width, height: c.height, radius: c.height / 2, fillet: 0, top: top, visible: view != .none)
                l.shoulder = shoulder
                if let card {
                    l.width = cardWidth
                    l.height = shoulder + card
                    l.radius = CapsuleShape.cardRadius
                    l.neck = c.width
                }
                return l
            }
            let spot: CGFloat = bar >= 20 ? ((bar - 20) / 2).rounded(.down) : 2
            if let card { return .init(width: cardWidth, height: card, radius: CapsuleShape.cardRadius, fillet: 0, top: bar > 0 ? max(bar, spot + 20) + 8 : 10, visible: true) }
            // Nobody is there: the spot the body panel grows from.
            return .init(width: 84, height: 20, radius: 10, fillet: 0, top: spot, visible: view == .mini || view == .dot)
        }
    }

    static let cardWidth: CGFloat = 440

    /// The window frame (= the only area that takes clicks) in AppKit global coordinates.
    /// For the idle notch this is exactly the camera housing.
    public func hitRect(in g: ScreenGeometry) -> CGRect {
        CGRect(x: g.centerX + shift - width / 2 - fillet, y: g.screenTop - top - height, width: width + fillet + rightFillet, height: height)
    }

    /// The drawn shape without its fillets, in AppKit global coordinates.
    func shapeFrame(in g: ScreenGeometry) -> CGRect {
        CGRect(x: g.centerX + shift - width / 2, y: g.screenTop - top - height, width: width, height: height)
    }
}

/// The black notch shape of design B: straight sides, continuous bottom corners and a small concave fillet
/// where it meets the top edge (`npath()` in the mock). Coordinates are y-down, x spans `-fillet ... width + fillet`.
public enum NotchShape {
    public static func path(width w: CGFloat, height h: CGFloat, radius r: CGFloat, fillet f: CGFloat, rightFillet: CGFloat? = nil) -> CGPath {
        let k: CGFloat = 0.5523, fr = rightFillet ?? f
        let e = max(0, min(r * 1.22, h - f, w / 2))
        let q = k * 1.08
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -f, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: f), control1: CGPoint(x: -f + f * k, y: 0), control2: CGPoint(x: 0, y: f - f * k))
        p.addLine(to: CGPoint(x: 0, y: h - e))
        p.addCurve(to: CGPoint(x: e, y: h), control1: CGPoint(x: 0, y: h - e + e * q), control2: CGPoint(x: e - e * q, y: h))
        p.addLine(to: CGPoint(x: w - e, y: h))
        p.addCurve(to: CGPoint(x: w, y: h - e), control1: CGPoint(x: w - e + e * q, y: h), control2: CGPoint(x: w, y: h - e + e * q))
        p.addLine(to: CGPoint(x: w, y: fr))
        p.addCurve(to: CGPoint(x: w + fr, y: 0), control1: CGPoint(x: w, y: fr - fr * k), control2: CGPoint(x: w + fr - fr * k, y: 0))
        p.closeSubpath()
        return p
    }
}

/// What the body panel needs to start its drop animation from the notch (or from the capsule).
public struct NotchMorph: Equatable, Sendable {
    public var kind: ScreenGeometry.Kind
    /// The shape the island shows right now (or the bare notch when idle), AppKit global coordinates, fillets excluded.
    public var frame: CGRect
    /// Bottom corner radius (notch) or corner radius (capsule).
    public var bottomRadius: CGFloat
    /// Concave fillet radius at the top edge (0 on plain displays).
    public var topFillet: CGFloat
    /// The screen frame the morph belongs to.
    public var screenFrame: CGRect
    /// The camera housing, nil on plain displays.
    public var notchRect: CGRect?

    /// The same shape for any size, in y-down coordinates with x from `-topFillet`; feed it to a CAShapeLayer mask.
    public func path(width: CGFloat, height: CGFloat, radius: CGFloat) -> CGPath {
        NotchShape.path(width: width, height: height, radius: radius, fillet: topFillet)
    }
}
