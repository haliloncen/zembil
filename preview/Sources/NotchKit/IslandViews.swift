import AppKit
import QuartzCore

/// Borderless, non-activating, never key: clicking it does not change the frontmost app or keyboard focus.
final class IslandPanel: NSPanel {
    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: 10, height: 10), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        animationBehavior = .none
        isMovable = false
        isReleasedWhenClosed = false
        worksWhenModal = true
        isExcludedFromWindowsMenu = true
        acceptsMouseMovedEvents = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // Borderless windows are not constrained by default; keep it that way above the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Marker for views that handle their own clicks (buttons, list rows).
protocol IslandControl: AnyObject {}

@MainActor
protocol IslandHitTarget: AnyObject {
    var onHover: ((Bool) -> Void)? { get set }
    var onClick: (() -> Void)? { get set }
}

/// The resting hit area. WindowServer passes clicks through fully transparent pixels, so the rect is filled with
/// 1 % black: invisible under the camera housing, but enough to receive clicks and hover.
final class HitView: NSView, IslandHitTarget {
    var onHover: ((Bool) -> Void)?
    var onClick: (() -> Void)?
    /// A right click or a Control-click on the resting island: the creature that lives there answers (its menu). False: there
    /// is none, a Control-click is a click then.
    var onRightClick: (() -> Bool)?
    private let area = CALayer()
    private var tracking: NSTrackingArea?
    private var pressed = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.addSublayer(area)
    }

    required init?(coder: NSCoder) { fatalError() }

    func fill(_ rect: CGRect, alpha: CGFloat, radius: CGFloat, bottomOnly: Bool) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        area.frame = rect
        area.cornerRadius = radius
        area.maskedCorners = bottomOnly ? [.layerMinXMinYCorner, .layerMaxXMinYCorner] : [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        area.backgroundColor = NSColor.black.withAlphaComponent(alpha).cgColor
        CATransaction.commit()
    }

    func setAlpha(_ a: CGFloat) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        area.backgroundColor = NSColor.black.withAlphaComponent(a).cgColor
        CATransaction.commit()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control), onRightClick?() == true { pressed = false; return }
        pressed = true
    }
    override func mouseUp(with event: NSEvent) {
        defer { pressed = false }
        if pressed, bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
    }
    override func rightMouseDown(with event: NSEvent) {
        if onRightClick?() != true { super.rightMouseDown(with: event) }
    }
}

/// Content view of the panel. Keeps a fixed-size stage pinned to the screen top and centred, so changing the window
/// frame (the hit area) never moves what is drawn.
final class IslandRootView: NSView, IslandHitTarget {
    let stage: NSView
    /// Screen anchor of the stage: horizontal centre and top edge of the island in AppKit global coordinates.
    /// The stage is placed from the actual window frame, so AppKit's rounding of window frames never shifts the drawing.
    var anchor = CGPoint.zero { didSet { placeStage() } }
    var onHover: ((Bool) -> Void)?
    var onClick: (() -> Void)?
    /// What VoiceOver reads; asked when it does, because it may tell the time.
    var spoken: (() -> String)?
    private var tracking: NSTrackingArea?
    private var pressed = false

    static let stageSize = CGSize(width: 720, height: 260)

    override init(frame: NSRect) {
        stage = FlippedView(frame: CGRect(origin: .zero, size: Self.stageSize))
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        addSubview(stage)
        placeStage()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func resizeSubviews(withOldSize oldSize: NSSize) { placeStage() }
    override func accessibilityLabel() -> String? { spoken?() ?? super.accessibilityLabel() }
    override func accessibilityPerformPress() -> Bool { onClick?(); return onClick != nil }

    func placeStage() {
        // Stage y = 0 is the screen top, stage x = width / 2 is the island centre. Root is not flipped.
        guard let w = window else { return }
        let s = Self.stageSize
        let f = w.frame
        stage.frame = CGRect(x: anchor.x - f.minX - s.width / 2, y: bounds.maxY + (anchor.y - f.maxY) - s.height, width: s.width, height: s.height)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { pressed = true }
    override func mouseUp(with event: NSEvent) {
        defer { pressed = false }
        guard pressed, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        onClick?()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let v = super.hitTest(point) else { return nil }
        var cur: NSView? = v
        while let c = cur, c !== self {
            if c is IslandControl { return c }
            cur = c.superview
        }
        return self
    }
}

class FlippedView: NSView {
    override var isFlipped: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// Layer-hosting view with a y-down root layer for the black notch shape.
final class ShapeHostView: NSView {
    let shape = CAShapeLayer()
    private let host = CALayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        host.isGeometryFlipped = true
        layer = host
        wantsLayer = true
        shape.frame = CGRect(origin: .zero, size: frame.size)
        shape.fillColor = NSColor.black.cgColor
        shape.contentsScale = 2
        shape.actions = ["path": NSNull(), "fillColor": NSNull(), "position": NSNull(), "bounds": NSNull()]
        host.addSublayer(shape)
    }

    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

enum IslandFont {
    static func title() -> NSFont { .systemFont(ofSize: 14, weight: .semibold) }
    static func sub() -> NSFont { .systemFont(ofSize: 12.5, weight: .regular) }
    static func mono() -> NSFont { NSFont(name: "FiraCode-Regular", size: 12) ?? .monospacedSystemFont(ofSize: 12, weight: .regular) }
    static func value() -> NSFont { .monospacedDigitSystemFont(ofSize: 12.5, weight: .semibold) }
}

@MainActor
func makeLabel(_ text: NSAttributedString) -> NSTextField {
    let l = NSTextField(labelWithAttributedString: text)
    l.lineBreakMode = .byTruncatingTail
    l.maximumNumberOfLines = 1
    l.cell?.truncatesLastVisibleLine = true
    l.isSelectable = false
    l.allowsDefaultTighteningForTruncation = false
    l.drawsBackground = false
    l.isBezeled = false
    return l
}

func attr(_ s: String, _ font: NSFont, _ color: NSColor, align: NSTextAlignment = .natural) -> NSAttributedString {
    let p = NSMutableParagraphStyle()
    p.alignment = align
    p.lineBreakMode = .byTruncatingTail
    return NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: p])
}

/// Key cap ("F1") on the cards: 24 high, radius 8, 1 pt inner ring at 24 % white.
final class KeyCapView: NSView {
    init(label: String) {
        let font = NSFont.systemFont(ofSize: 12, weight: .semibold)
        let text = makeLabel(attr(label, font, NSColor.white.withAlphaComponent(0.78), align: .center))
        let w = max(30, ceil(text.intrinsicContentSize.width) + 16)
        super.init(frame: CGRect(x: 0, y: 0, width: w, height: 24))
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.24).cgColor
        text.frame = CGRect(x: 0, y: (24 - text.intrinsicContentSize.height) / 2, width: w, height: text.intrinsicContentSize.height)
        addSubview(text)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Evet / Hayır: 32 high pills. Acts on mouse-up inside; never makes the window key.
final class PillButton: NSView, IslandControl {
    private let primary: Bool
    private let label: NSTextField
    private var hovering = false { didSet { paint() } }
    private var down = false { didSet { paint() } }
    var action: (() -> Void)?
    private var tracking: NSTrackingArea?

    init(title: String, primary: Bool) {
        self.primary = primary
        label = makeLabel(attr(title, .systemFont(ofSize: 13, weight: .semibold), primary ? .black : .white, align: .center))
        super.init(frame: CGRect(x: 0, y: 0, width: 100, height: 32))
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.cornerCurve = .continuous
        addSubview(label)
        paint()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let h = label.intrinsicContentSize.height
        label.frame = CGRect(x: 0, y: (bounds.height - h) / 2, width: bounds.width, height: h)
    }

    private func paint() {
        let c: NSColor
        if primary {
            c = (hovering || down) ? NSColor(srgbRed: 0xde / 255, green: 0xde / 255, blue: 0xe2 / 255, alpha: 1) : .white
        } else {
            c = NSColor.white.withAlphaComponent((hovering || down) ? 0.24 : 0.16)
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        layer?.backgroundColor = c.cgColor
        CATransaction.commit()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { down = true }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        down = false
        if inside { action?() }
    }

    /// For tests and the ctl channel: same path as a real click.
    func performClick() { action?() }
}

/// One row of the hover list: glyph, tab name, value. Clicking it opens that tab.
final class ListRowView: FlippedView, IslandControl {
    var action: (() -> Void)?
    private var tracking: NSTrackingArea?
    private var hovering = false {
        didSet {
            CATransaction.begin(); CATransaction.setDisableActions(true)
            layer?.backgroundColor = hovering ? NSColor.white.withAlphaComponent(0.10).cgColor : nil
            CATransaction.commit()
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        layer?.cornerRadius = 14
        layer?.cornerCurve = .continuous
    }

    required init?(coder: NSCoder) { fatalError() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { action?() }
    }
}
