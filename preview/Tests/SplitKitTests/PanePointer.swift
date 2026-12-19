import AppKit
@testable import SplitKit

/// A window that is never shown and tells the pointer model when its cursor rectangles are thrown away.
final class CursorWindow: NSWindow {
    var onInvalidate: (() -> Void)?
    private(set) var invalidations = 0
    /// Who threw them away: the views' kinds, in order.
    private(set) var invalidated: [String] = []
    override func invalidateCursorRects(for view: NSView) {
        super.invalidateCursorRects(for: view)
        invalidations += 1
        invalidated.append(String(describing: type(of: view)))
        onInvalidate?()
    }
}

/// The pointer over a split, with what the window server and AppKit do around it, for a window that is never shown.
///
/// Tracking areas (as `PanelKitTests/TrackingPointer`, from which this is taken): events sent to a window by hand never reach
/// its `NSTrackingArea`s, so this makes them from the real areas of the real views at each step:
/// - an area works on its view's visible rectangle when it asks for `.inVisibleRect`, else on its own rectangle. What AppKit
///   really uses cannot be asked, and the real pointer is not ours to move. Since macOS 14 views do not clip by default and
///   `visibleRect` of such a view is the whole window (tried in this suite), which the window server does not seem to use
///   (the tips of the tab strip's buttons would stand everywhere, PanelKit's `GaugeHoverArt`). Three readings:
///   `Clip.asReported` takes `visibleRect` as reported; `Clip.ownBounds` stops at the view's own bounds, cut only by the
///   views above it that clip (`clipsToBounds`, none in the app's chain); `Clip.toBounds` cuts it by the bounds of every view
///   above as well, as before macOS 14 (PanelKit's `TrackingPointer.Clip.toBounds`). A view that sticks out of its parent
///   loses that part under `toBounds`. An area with a rectangle of its own is cut the same way under `ownBounds` and
///   `toBounds` (the careful guess) and taken as given under `asReported`. Tests that depend on it run with all three;
/// - an area that appears takes the pointer's side at that moment and says nothing; areas of hidden views are gone;
/// - a move sends the exits, then the entries, then `mouseMoved` to every `.mouseMoved` area that holds the point.
///
/// The cursor. What the person sees is the last shape anybody set. Who sets it:
/// - the split's controls, through `SplitControlsView.setCursor`;
/// - AppKit, for the cursor rectangles the controls hand it (`cursorRegions`): entering one sets its cursor, leaving all of
///   them sets the arrow, and when the rectangles are thrown away (`invalidateCursorRects`) it builds them again at the next
///   turn of the event loop and sets the shape for where the pointer is, the arrow outside all of them;
/// - the content of a pane that sets a shape of its own on its moves (a stand-in for a terminal that does).
/// AppKit's own changes of one move can come before or after the views' `mouseMoved`; `Order` chooses, and tests that
/// depend on it run with both.
@MainActor final class PanePointer {
    nonisolated enum Clip: String, CaseIterable, Sendable { case asReported, ownBounds, toBounds }
    nonisolated enum Order: String, CaseIterable, Sendable { case appKitFirst, appKitLast }

    let window: CursorWindow
    let clip: Clip
    let order: Order
    /// Window coordinates; nil while the pointer is outside the window.
    private(set) var location: CGPoint?
    private var inside: [ObjectIdentifier: Bool] = [:]
    /// Every tracking event sent: "exit SplitControlsView", "enter …", "move …".
    private(set) var log: [String] = []

    /// The shape one sees, by name, and who set it last.
    private(set) var cursor = "arrow"
    private(set) var cursorBy = "start"
    /// Every shape set, in order: "controls openHand", "appkit arrow", "content iBeam".
    private(set) var cursorLog: [String] = []
    private var rectsDirty = false
    /// The rectangle (index into `regions()`) the pointer was in, as AppKit last saw it.
    private var lastRegion: Int?

    init(_ window: CursorWindow, clip: Clip = .asReported, order: Order = .appKitLast) {
        self.window = window
        self.clip = clip
        self.order = order
        window.onInvalidate = { [weak self] in self?.rectsDirty = true }
    }

    // MARK: Cursor

    private static var known: [(NSCursor, String)] {
        [(.arrow, "arrow"), (.openHand, "openHand"), (.closedHand, "closedHand"), (.pointingHand, "pointingHand"),
         (.columnResize, "columnResize"), (.rowResize, "rowResize"), (.iBeam, "iBeam")]
    }

    static func name(_ cursor: NSCursor) -> String { known.first { $0.0 == cursor }?.1 ?? "other" }
    static func cursor(named name: String) -> NSCursor { known.first { $0.1 == name }?.0 ?? .arrow }

    func set(_ cursor: NSCursor, by who: String) {
        self.cursor = Self.name(cursor)
        cursorBy = who
        cursorLog.append("\(who) \(self.cursor)")
    }

    /// Every view in the window that hands AppKit cursor rectangles, with them in window coordinates.
    private func regions() -> [(rect: CGRect, cursor: NSCursor)] {
        var found: [(CGRect, NSCursor)] = []
        func walk(_ view: NSView) {
            guard !view.isHidden else { return }
            if let controls = view as? SplitControlsView {
                found += controls.cursorRegions.map { (controls.convert($0.rect, to: nil), $0.cursor) }
            }
            view.subviews.forEach(walk)
        }
        if let content = window.contentView { walk(content) }
        return found
    }

    private func region(at p: CGPoint?) -> (index: Int, cursor: NSCursor)? {
        guard let p else { return nil }
        return regions().enumerated().first { $0.element.rect.contains(p) }.map { ($0.offset, $0.element.cursor) }
    }

    /// AppKit's part of one move: a rectangle entered or left.
    private func appKitMove(to p: CGPoint?) {
        let now = region(at: p)
        defer { lastRegion = now?.index }
        guard now?.index != lastRegion else { return }
        set(now?.cursor ?? .arrow, by: "appkit")
    }

    /// The event loop turned: rectangles thrown away are built again, and the shape follows the pointer's place.
    func turn() {
        guard rectsDirty else { return }
        rectsDirty = false
        let now = region(at: location)
        lastRegion = now?.index
        set(now?.cursor ?? .arrow, by: "appkit")
    }

    // MARK: Tracking areas

    private struct Live {
        let id: ObjectIdentifier
        let area: NSTrackingArea
        let owner: NSResponder
        let rect: CGRect
    }

    private func areas() -> [Live] {
        var found: [Live] = []
        /// `clipped`: what the clipping views above leave; `chain`: what all views above leave. Window coordinates.
        func walk(_ view: NSView, _ clipped: CGRect, _ chain: CGRect) {
            guard !view.isHidden else { return }
            let own = view.convert(view.bounds, to: nil)
            let room = own.intersection(clip == .toBounds ? chain : clipped)
            for area in view.trackingAreas {
                guard let owner = area.owner as? NSResponder else { continue }
                let rect: CGRect
                if area.options.contains(.inVisibleRect) {
                    rect = clip == .asReported ? view.convert(view.visibleRect, to: nil) : room
                } else {
                    let given = view.convert(area.rect, to: nil)
                    rect = clip == .asReported ? given : given.intersection(room)
                }
                found.append(Live(id: ObjectIdentifier(area), area: area, owner: owner, rect: rect))
            }
            let inner = view.clipsToBounds ? clipped.intersection(own) : clipped
            for sub in view.subviews { walk(sub, inner, chain.intersection(own)) }
        }
        if let content = window.contentView {
            let whole = content.convert(content.bounds, to: nil)
            walk(content, whole, whole)
        }
        return found
    }

    /// Where the areas of views of this kind are now, in window coordinates: for pictures.
    func rects<T: NSResponder>(of kind: T.Type) -> [CGRect] { areas().filter { $0.owner is T }.map(\.rect) }

    /// The display caught up: areas that appeared since the last look take the pointer's side, without an event.
    func settle() {
        let live = areas()
        let ids = Set(live.map(\.id))
        inside = inside.filter { ids.contains($0.key) }
        for a in live where inside[a.id] == nil {
            inside[a.id] = a.area.options.contains(.assumeInside) || location.map { a.rect.contains($0) } ?? false
        }
    }

    /// The pointer moves to `p` (window coordinates), or out of the window with nil.
    func move(to p: CGPoint?) {
        turn()
        settle()
        location = p
        if order == .appKitFirst { appKitMove(to: p) }
        let live = areas()
        var exits: [Live] = [], entries: [Live] = []
        for a in live {
            let now = p.map { a.rect.contains($0) } ?? false
            if now != inside[a.id] { if now { entries.append(a) } else { exits.append(a) } }
            inside[a.id] = now
        }
        let at = p ?? CGPoint(x: -10_000, y: -10_000)
        for a in exits {
            log.append("exit \(type(of: a.owner))")
            a.owner.mouseExited(with: enterExit(.mouseExited, at))
        }
        for a in entries {
            log.append("enter \(type(of: a.owner))")
            a.owner.mouseEntered(with: enterExit(.mouseEntered, at))
        }
        if let p {
            for a in live where a.area.options.contains(.mouseMoved) && a.rect.contains(p) {
                a.owner.mouseMoved(with: mouse(.mouseMoved, p))
            }
        }
        if order == .appKitLast { appKitMove(to: p) }
    }

    /// The view a press here goes to, as the window finds it (`hitTest`).
    func hit(at p: CGPoint) -> NSView? {
        guard let content = window.contentView else { return nil }
        return content.hitTest(content.superview?.convert(p, from: nil) ?? p)
    }

    /// A press at the pointer, to the view the window finds there. Not through `sendEvent`: that may make the window key.
    func press(clickCount: Int = 1) -> NSView? {
        guard let p = location, let view = hit(at: p) else { return nil }
        log.append("down \(type(of: view))")
        view.mouseDown(with: mouse(.leftMouseDown, p, clickCount: clickCount))
        return view
    }

    func drag(_ view: NSView, to p: CGPoint) {
        location = p
        view.mouseDragged(with: mouse(.leftMouseDragged, p))
    }

    func release(_ view: NSView) {
        guard let p = location else { return }
        view.mouseUp(with: mouse(.leftMouseUp, p))
    }

    private func enterExit(_ type: NSEvent.EventType, _ p: CGPoint) -> NSEvent {
        NSEvent.enterExitEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)!
    }

    func mouse(_ type: NSEvent.EventType, _ p: CGPoint, clickCount: Int = 0) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                           context: nil, eventNumber: 0, clickCount: clickCount, pressure: type == .leftMouseDown || type == .leftMouseDragged ? 1 : 0)!
    }
}
