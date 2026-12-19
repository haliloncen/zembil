import AppKit
@testable import PanelKit

/// A pointer for a window that is never shown, with the events the window server sends for the window's tracking areas.
///
/// Events sent to a window by hand (`sendEvent`, `NSApp.postEvent`) never reach its `NSTrackingArea`s: the window server
/// makes those from the real pointer (tried: a borderless panel at x −30000, synthetic `mouseMoved` both ways, no entered,
/// exited or moved event). This stands in for it, from the real areas of the real views at each step:
/// - an area works on its view's visible rectangle when it asks for `.inVisibleRect`, else on its own rectangle. What that
///   rectangle is cannot be asked of the window server: since macOS 14 views do not clip by default, and `visibleRect` of a
///   view in a chain that does not clip is the whole window, its own bounds not counted (tried). `Clip.asReported` takes
///   `visibleRect` as it is, `Clip.toBounds` cuts it to the view's bounds and those of every view above it, as before
///   macOS 14. Tests that depend on it run with both;
/// - an area that appears (its view joins the window or comes out of hiding) takes the pointer's side at that moment and
///   says nothing: if the pointer is inside, its first event is the exit (`NSTrackingArea.Options.assumeInside`, Apple's
///   documentation, describes the default this way);
/// - areas of hidden views are gone;
/// - a move sends the exits, then the entries, then `mouseMoved` to every `.mouseMoved` area that holds the point.
@MainActor final class TrackingPointer {
    nonisolated enum Clip: String, CaseIterable, Sendable { case asReported, toBounds }

    let window: NSWindow
    let clip: Clip
    /// Window coordinates; nil while the pointer is outside the window.
    private(set) var location: CGPoint?
    /// Which areas the pointer is in, as the window server last saw it.
    private var inside: [ObjectIdentifier: Bool] = [:]
    /// Every event sent, for a test that wants to see them: "exit ResourceCardView", "enter TabStripView", …
    private(set) var log: [String] = []

    init(_ window: NSWindow, clip: Clip = .asReported) {
        self.window = window
        self.clip = clip
    }

    private struct Live {
        let id: ObjectIdentifier
        let area: NSTrackingArea
        let owner: NSResponder
        let rect: CGRect
    }

    /// Every area the window has now, with its rectangle in window coordinates.
    private func areas() -> [Live] {
        var found: [Live] = []
        /// `room`: what the views above leave visible, in window coordinates (`Clip.toBounds`).
        func walk(_ view: NSView, _ room: CGRect) {
            guard !view.isHidden else { return }
            let room = room.intersection(view.convert(view.bounds, to: nil))
            for area in view.trackingAreas {
                guard let owner = area.owner as? NSResponder else { continue }
                let rect = !area.options.contains(.inVisibleRect) ? view.convert(area.rect, to: nil)
                    : clip == .asReported ? view.convert(view.visibleRect, to: nil) : room
                found.append(Live(id: ObjectIdentifier(area), area: area, owner: owner, rect: rect))
            }
            for sub in view.subviews { walk(sub, room) }
        }
        if let content = window.contentView { walk(content, content.convert(content.bounds, to: nil)) }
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
        settle()
        location = p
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
        guard let p else { return }
        for a in live where a.area.options.contains(.mouseMoved) && a.rect.contains(p) {
            a.owner.mouseMoved(with: mouse(.mouseMoved, p))
        }
    }

    /// A click at the pointer, to the view the window finds there (`hitTest`), as the window does with a real click. Not
    /// through `sendEvent`: a click there may make the window key, and the tests never take the keyboard.
    func click(clickCount: Int = 1) {
        guard let p = location, let content = window.contentView,
              let view = content.hitTest(content.superview?.convert(p, from: nil) ?? p) else { return }
        log.append("click \(type(of: view))")
        view.mouseDown(with: mouse(.leftMouseDown, p, clickCount: clickCount))
        view.mouseUp(with: mouse(.leftMouseUp, p, clickCount: clickCount))
    }

    private func enterExit(_ type: NSEvent.EventType, _ p: CGPoint) -> NSEvent {
        NSEvent.enterExitEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)!
    }

    private func mouse(_ type: NSEvent.EventType, _ p: CGPoint, clickCount: Int = 0) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                           context: nil, eventNumber: 0, clickCount: clickCount, pressure: type == .leftMouseDown ? 1 : 0)!
    }
}
