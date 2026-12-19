import AppKit
import QuartzCore

/// A small window of our own over the creature while the pointer rests on it at home, so that a click there is ours: it does
/// not reach the menu bar, an app's menu title or a window under the creature, and no second menu opens beside its own
/// (2026-12-18: the creature's windows let every click through; the checker found the right click reaching what lay below).
///
/// Non-activating and never key, like the island's own hit area: a click on it changes neither the frontmost app nor the
/// keyboard focus. Filled with 1 % black, as the island's resting hit area is: WindowServer passes clicks through fully
/// transparent pixels. It is only there while the pointer is on the creature; the rest of the time there is no window.
@MainActor
final class ClickCatcher {
    /// A button went down on it: `right` for the right button or a Control-click.
    var onPress: ((_ right: Bool) -> Void)?
    /// A left click ended on it (down and up inside): the island's own click.
    var onClick: (() -> Void)?
    /// The pointer moved over it or left it: our own window takes those movements, the global watch does not see them.
    var onMoved: (() -> Void)?

    let panel = IslandPanel()
    private let view = CatcherView(frame: .zero)

    init() {
        panel.ignoresMouseEvents = false
        panel.acceptsMouseMovedEvents = true
        panel.setAccessibilityElement(false)
        panel.contentView = view
        view.press = { [weak self] right in self?.onPress?(right) }
        view.click = { [weak self] in self?.onClick?() }
        view.moved = { [weak self] in self?.onMoved?() }
    }

    var isShown: Bool { panel.isVisible }
    var frame: CGRect { panel.frame }

    /// Over `rect` (AppKit global, whole points), at `level`, in front of the island's windows on that level.
    func show(_ rect: CGRect, level: NSWindow.Level) {
        let frame = CGRect(x: floor(rect.minX), y: floor(rect.minY), width: ceil(rect.maxX) - floor(rect.minX), height: ceil(rect.maxY) - floor(rect.minY))
        guard frame.width > 0, frame.height > 0 else { return hide() }
        if panel.level != level { panel.level = level }
        if panel.frame != frame { panel.setFrame(frame, display: false) }
        view.frame = CGRect(origin: .zero, size: frame.size)
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    func hide() {
        guard panel.isVisible else { return }
        view.forget()
        panel.orderOut(nil)
    }

    /// Where it would lie for a creature whose `zone` (points around `home`, y down) is at `home` (AppKit global): the zone
    /// with 4 pt to spare, as a click on its edge is meant for it.
    nonisolated static func rect(home: CGPoint, zone: CGRect) -> CGRect {
        let z = zone.insetBy(dx: -4, dy: -4)
        return CGRect(x: home.x + z.minX, y: home.y - z.maxY, width: z.width, height: z.height)
    }

    // MARK: testing

    var viewForTesting: NSView { view }
}

private final class CatcherView: NSView {
    var press: (Bool) -> Void = { _ in }
    var click: () -> Void = {}
    var moved: () -> Void = {}
    private var leftDown = false
    private let fill = CALayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        fill.backgroundColor = NSColor.black.withAlphaComponent(0.01).cgColor
        layer?.addSublayer(fill)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fill.frame = bounds
        CATransaction.commit()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }

    func forget() { leftDown = false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        // Control-click is a right click, as everywhere on the Mac.
        if event.modifierFlags.contains(.control) { leftDown = false; press(true); return }
        leftDown = true
        press(false)
    }

    override func mouseUp(with event: NSEvent) {
        defer { leftDown = false }
        guard leftDown, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        click()
    }

    override func rightMouseDown(with event: NSEvent) { press(true) }
    // Taken, so that nothing under it hears the rest of the click.
    override func rightMouseUp(with event: NSEvent) {}
    override func otherMouseDown(with event: NSEvent) {}

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) { moved() }
    override func mouseExited(with event: NSEvent) { moved() }
}
