import AppKit

/// Where a pane's chrome is: the handle at the top centre, its close mark to the left, and around them the zone in which the
/// pointer keeps them open. One set of rectangles answers every question, the press, the pointer's shape, what a terminal
/// under them may take and when they show, so those can never disagree. Host coordinates (flipped, the sheet's margins are
/// negative).
struct PaneChromeGeometry: Equatable {
    /// The pane's tile.
    let tile: CGRect
    /// The strip goes no higher: the sheet's inside starts here, and above it the tab capsule takes its own presses. Only a
    /// top-row pane's strip reaches it (2 pt above its top); the zone, which takes no press, still reaches 4 pt over it.
    var ceiling: CGFloat = -.greatestFiniteMagnitude

    init(tile: CGRect, ceiling: CGFloat = -.greatestFiniteMagnitude) {
        self.tile = tile
        self.ceiling = ceiling
    }

    /// Grabs the pane: the open capsule (54 × 17, 1.5 pt below the top) with room around it.
    static let handleReach = (left: 29.5, right: 36.0)
    /// Closes the pane: the mark (19 pt, its middle 41.5 pt left of the handle's) with room to its left.
    static let closeLeft = 54.5
    /// From the pane's top: the handle's and the mark's upper and lower ends, with a little room.
    static let strip = (top: -2.0, bottom: 22.0)
    /// The zone: the strip and a margin. Half its width from the middle, and how far above and below the top it reaches.
    static let zone = (half: 68.5, top: -4.0, bottom: 34.0)

    var top: CGFloat { tile.minY }
    var mid: CGFloat { tile.midX }
    /// The strip's upper and lower ends.
    private var stripTop: CGFloat { max(top + Self.strip.top, ceiling) }
    private var stripHeight: CGFloat { top + Self.strip.bottom - stripTop }

    /// Where a press takes the pane in hand. Its left edge is the middle of the 5 pt gap between mark and handle.
    var handle: CGRect {
        CGRect(x: mid - Self.handleReach.left, y: stripTop, width: Self.handleReach.left + Self.handleReach.right, height: stripHeight)
    }

    /// Where a press closes the pane.
    var close: CGRect {
        CGRect(x: mid - Self.closeLeft, y: stripTop, width: Self.closeLeft - Self.handleReach.left, height: stripHeight)
    }

    /// The handle, the mark and the gap between them: what the chrome owns. Moves here are not the terminal's.
    var strip: CGRect { handle.union(close) }

    /// Inside it the chrome never goes. Entering it opens the chrome; it goes a moment after the pointer left.
    var zone: CGRect {
        CGRect(x: mid - Self.zone.half, y: top + Self.zone.top, width: 2 * Self.zone.half, height: Self.zone.bottom - Self.zone.top)
    }

    /// A tile folded away by a zoom has no chrome.
    var exists: Bool { tile.width >= 1 && tile.height >= 1 }
}

/// Which pane's chrome is open, and until when. Pure; the controls feed it the pointer, the hand and the clock.
///
/// - the pointer in a pane's zone opens that pane's chrome (and closes another's at once: the pointer is elsewhere now);
/// - leaving the zone starts the grace; coming back within it cancels the closing;
/// - a hand on the handle or on the mark holds it open until it is let go, wherever the pointer goes meanwhile.
struct PaneChromeHover: Equatable {
    /// How long the chrome waits after the pointer left its zone. Long enough for a hand that overshoots by a few points and
    /// comes back, short enough that it does not linger over text one went on to read.
    static let grace: TimeInterval = 0.5

    private(set) var open: PaneID?
    /// When the open chrome closes; nil while the pointer is in its zone or a hand holds it.
    private(set) var closesAt: TimeInterval?
    private(set) var held: PaneID?

    /// The pointer is in the zone of `zone`, or in none (nil, also outside the window).
    mutating func pointer(inZoneOf zone: PaneID?, now: TimeInterval) {
        guard held == nil else { return }
        if let zone {
            open = zone
            closesAt = nil
        } else if open != nil, closesAt == nil {
            closesAt = now + Self.grace
        }
    }

    mutating func hold(_ pane: PaneID) {
        held = pane
        open = pane
        closesAt = nil
    }

    /// The hand let go; the pointer is in the zone of `zone`.
    mutating func release(inZoneOf zone: PaneID?, now: TimeInterval) {
        held = nil
        pointer(inZoneOf: zone, now: now)
    }

    /// The grace ran out: true when the chrome closed.
    mutating func tick(now: TimeInterval) -> Bool {
        guard let closesAt, now >= closesAt - 1e-6 else { return false }
        self.closesAt = nil
        open = nil
        return true
    }

    /// The pane left the tab.
    mutating func forget(_ pane: PaneID) {
        if held == pane { held = nil }
        if open == pane {
            open = nil
            closesAt = nil
        }
    }
}

/// Springs of the chrome (responses in seconds; Reduce Motion: none, everything at its end at once).
enum PaneChromeMotion {
    /// The short fade in: there in about 0.15 s.
    static let fadeIn = 0.14
    /// Going, after the grace: a little slower than coming.
    static let fadeOut = 0.22
    /// The bar opening into the capsule, the mark coming out of it.
    static let open = 0.2
}

/// The pointer's shape over the chrome, by name for the logs and the pictures.
enum PaneCursor: String, Equatable, Sendable {
    case columnResize, rowResize, openHand, closedHand, arrow, pointingHand

    var cursor: NSCursor {
        switch self {
        case .columnResize: .columnResize
        case .rowResize: .rowResize
        case .openHand: .openHand
        case .closedHand: .closedHand
        // The close mark is a button among the window's own controls: macOS keeps the arrow there (the window's close
        // button, a tab's close mark); the pointing hand is for links.
        case .arrow: .arrow
        case .pointingHand: .pointingHand
        }
    }
}

extension CGRect {
    /// What is left of this rectangle without `other`: at most four pieces, none overlapping.
    func subtracting(_ other: CGRect) -> [CGRect] {
        let cut = intersection(other)
        guard !cut.isNull, cut.width > 0, cut.height > 0 else { return [self] }
        var pieces: [CGRect] = []
        if cut.minY > minY { pieces.append(CGRect(x: minX, y: minY, width: width, height: cut.minY - minY)) }
        if cut.maxY < maxY { pieces.append(CGRect(x: minX, y: cut.maxY, width: width, height: maxY - cut.maxY)) }
        if cut.minX > minX { pieces.append(CGRect(x: minX, y: cut.minY, width: cut.minX - minX, height: cut.height)) }
        if cut.maxX < maxX { pieces.append(CGRect(x: cut.maxX, y: cut.minY, width: maxX - cut.maxX, height: cut.height)) }
        return pieces
    }
}
