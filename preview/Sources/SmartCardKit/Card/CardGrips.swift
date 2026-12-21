import AppKit

/// Where the card is taken: its header (to move it) or one of its edges or corners (to resize it). 2026-12-19.
enum CardGrip: String, CaseIterable, Sendable {
    case move, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight

    var movesLeft: Bool { self == .left || self == .topLeft || self == .bottomLeft }
    var movesRight: Bool { self == .right || self == .topRight || self == .bottomRight }
    var movesTop: Bool { self == .top || self == .topLeft || self == .topRight }
    var movesBottom: Bool { self == .bottom || self == .bottomLeft || self == .bottomRight }

    /// The system's resize cursors (the ones a window's edges show).
    var cursor: NSCursor {
        switch self {
        case .move: .arrow
        case .top: .frameResize(position: .top, directions: .all)
        case .bottom: .frameResize(position: .bottom, directions: .all)
        case .left: .frameResize(position: .left, directions: .all)
        case .right: .frameResize(position: .right, directions: .all)
        case .topLeft: .frameResize(position: .topLeft, directions: .all)
        case .topRight: .frameResize(position: .topRight, directions: .all)
        case .bottomLeft: .frameResize(position: .bottomLeft, directions: .all)
        case .bottomRight: .frameResize(position: .bottomRight, directions: .all)
        }
    }
}

enum CardDragPhase: Sendable { case began, changed, ended }

/// Lies over the whole card and takes the pointer only on its rim: a band `band` points wide along each edge; a corner is
/// the band within `reach` of it and a `corner`-point square in it, so the rounded rim is a corner all the way round.
/// Everything else goes through to the header, the body and the note. The band is the card's own margin around the body
/// (`SmartCardView.inset`), so text and scrollers keep every point they had, and the header's buttons stand clear of it.
/// As a window's edge does, the rim also reaches `outside` points beyond the card (the card's hit test hands them here),
/// where `allowsOutside` says so: inside the room, never over the tab strip or the margins.
@MainActor
final class CardGrips: NSView {
    static let band: CGFloat = 6
    static let reach: CGFloat = 20
    static let corner: CGFloat = 12
    static let outside: CGFloat = 4
    /// Window coordinates; the presenter turns them into a frame.
    var onDrag: ((CardGrip, CardDragPhase, NSPoint) -> Void)?
    /// Whether a point beyond the card (window coordinates) may still take its rim; nil: none may.
    var allowsOutside: ((NSPoint) -> Bool)?
    private(set) var dragging: CardGrip?
    /// The pointer moved anywhere over the card: this view lies over all of it, and its area works in an app that is
    /// never active.
    var onMove: (() -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    /// The grip at a point of this view, nil inside. Just beyond the card (`outside`, where allowed) the rim nearest to it.
    func grip(at p: NSPoint) -> CardGrip? {
        var q = p
        if !bounds.contains(p) {
            guard bounds.insetBy(dx: -Self.outside, dy: -Self.outside).contains(p), allowsOutside?(convert(p, to: nil)) == true,
                  bounds.width > 1, bounds.height > 1 else { return nil }
            q = CGPoint(x: min(max(p.x, bounds.minX), bounds.maxX - 0.5), y: min(max(p.y, bounds.minY), bounds.maxY - 0.5))
        }
        for region in regions where region.rect.contains(q) { return region.grip }
        return nil
    }

    /// The zones, as the cursor rectangles have them; none overlap but a corner's own.
    var regions: [(rect: CGRect, grip: CardGrip)] {
        let w = bounds.width, h = bounds.height, band = Self.band
        let reach = min(Self.reach, w / 3, h / 3), c = min(Self.corner, reach)
        guard w > 2 * reach, h > 2 * reach else { return [] }
        func corner(_ x: CGFloat, _ y: CGFloat, _ grip: CardGrip) -> [(CGRect, CardGrip)] {
            // x, y: the corner; the rectangles grow inwards from it.
            let sx: CGFloat = x == 0 ? 0 : -1, sy: CGFloat = y == 0 ? 0 : -1
            return [(CGRect(x: x + sx * reach, y: y + sy * band, width: reach, height: band), grip),
                    (CGRect(x: x + sx * band, y: y + sy * reach, width: band, height: reach), grip),
                    (CGRect(x: x + sx * c, y: y + sy * c, width: c, height: c), grip)]
        }
        return corner(0, 0, .topLeft) + corner(w, 0, .topRight) + corner(0, h, .bottomLeft) + corner(w, h, .bottomRight) + [
            (CGRect(x: reach, y: 0, width: w - 2 * reach, height: band), .top),
            (CGRect(x: reach, y: h - band, width: w - 2 * reach, height: band), .bottom),
            (CGRect(x: 0, y: reach, width: band, height: h - 2 * reach), .left),
            (CGRect(x: w - band, y: reach, width: band, height: h - 2 * reach), .right),
        ]
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        return dragging != nil || grip(at: p) != nil ? self : nil
    }

    override func resetCursorRects() {
        for region in regions { addCursorRect(region.rect, cursor: region.grip.cursor) }
    }

    // The panel is a non-activating one: cursor rectangles work only while it is key, so the moves set the cursor too. The
    // area takes in the points just beyond the card as well (cursor rectangles stop at its edge).
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds.insetBy(dx: -Self.outside, dy: -Self.outside), options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways],
                                       owner: self))
    }

    override func mouseMoved(with event: NSEvent) {
        hover(grip(at: convert(event.locationInWindow, from: nil)))
        onMove?()
    }
    override func mouseExited(with _: NSEvent) { if dragging == nil { hover(nil) } }

    /// The grip under the pointer while nothing is held: its cursor, or the arrow once the pointer leaves the rim.
    private(set) var hovered: CardGrip?

    private func hover(_ grip: CardGrip?) {
        guard dragging == nil, grip != hovered else { return }
        hovered = grip
        (grip?.cursor ?? .arrow).set()
    }

    override func mouseDown(with event: NSEvent) {
        guard let grip = grip(at: convert(event.locationInWindow, from: nil)) else { return }
        dragging = grip
        grip.cursor.set()
        onDrag?(grip, .began, event.locationInWindow)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragging else { return }
        onDrag?(dragging, .changed, event.locationInWindow)
    }

    override func mouseUp(with event: NSEvent) {
        guard let grip = dragging else { return }
        onDrag?(grip, .ended, event.locationInWindow)
        dragging = nil
        // Always set, wherever the release is: off the rim (an edge held past the smallest size or the room's edge, let
        // go over the body or the terminal) the arrow comes back; the cursor rectangles would not do it in a panel that
        // is not key.
        let now = self.grip(at: convert(event.locationInWindow, from: nil))
        hovered = now
        (now?.cursor ?? .arrow).set()
        window?.invalidateCursorRects(for: self)
    }
}
