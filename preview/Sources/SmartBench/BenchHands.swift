// A person's hands for pictures and small checks: synthetic events straight to the view, never posted.
import AppKit
import GhosttyTerminalFixed

@MainActor
extension BenchHost {
    private func event(_ type: NSEvent.EventType, _ point: NSPoint, _ flags: NSEvent.ModifierFlags, clicks: Int = 1) -> NSEvent? {
        NSEvent.mouseEvent(with: type, location: view.convert(point, to: nil), modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                           windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: type == .mouseMoved ? 0 : clicks,
                           pressure: type == .leftMouseUp || type == .rightMouseUp ? 0 : 1)
    }

    public func move(to point: NSPoint, flags: NSEvent.ModifierFlags = []) {
        if let e = event(.mouseMoved, point, flags) { view.mouseMoved(with: e) }
        pump(0.05)
    }

    public func drag(from a: NSPoint, to b: NSPoint) {
        if let e = event(.leftMouseDown, a, []) { view.mouseDown(with: e) }
        if let e = event(.leftMouseDragged, b, []) { view.mouseDragged(with: e) }
        if let e = event(.leftMouseUp, b, []) { view.mouseUp(with: e) }
        pump(0.05)
    }

    public func rightClick(at point: NSPoint, flags: NSEvent.ModifierFlags) {
        move(to: point, flags: flags)
        if let e = event(.rightMouseDown, point, flags) { view.rightMouseDown(with: e) }
        if let e = event(.rightMouseUp, point, flags) { view.rightMouseUp(with: e) }
        pump(0.05)
    }

    /// Cell rectangle of a found text, in view points.
    public func rect(of needle: String) -> NSRect? {
        guard let cell = find(needle) else { return nil }
        return view.frame(of: cell, columns: needle.count)
    }
}
