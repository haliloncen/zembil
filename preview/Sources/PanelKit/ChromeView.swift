import AppKit
import MarkKit
import ToolMarks

// MARK: - Public values

/// What the split button asks for.
public enum SplitRequest: Sendable, Equatable { case right, down }

/// Keys shown in the tips. The app owns the keys themselves.
public struct ChromeShortcuts: Sendable, Equatable {
    public var newTab = "⌘T", splitRight = "⌘D", splitDown = "⇧⌘D", position = "", settings = "⌘,", agents = "⇧⌘A"
    public init() {}
}

// MARK: - Buttons

/// Icon button on glass: a soft pill under the pointer, a springy press, a ring for keyboard focus.
/// Takes the first click on a panel that is not key and never takes the keyboard from the terminal by mouse.
class ChromeButton: NSView {
    var onClick: ((NSEvent.ModifierFlags) -> Void)?
    var onHover: ((Bool) -> Void)?
    let stage = CALayer()
    private let pill = CALayer(), ring = CALayer()
    private(set) var isHovered = false
    private(set) var isPressed = false
    /// The surface that belongs to this button is open.
    var isActive = false { didSet { if isActive != oldValue { refresh() } } }
    private(set) var style: ChromeStyle
    /// The + button is the glass itself and needs no pill.
    private let hasPill: Bool

    init(style: ChromeStyle, label: String, hasPill: Bool = true) {
        self.style = style
        self.hasPill = hasPill
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        pill.cornerCurve = .continuous
        ring.borderWidth = 2
        ring.opacity = 0
        for l in [pill, stage, ring] { layer?.addSublayer(l) }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(label)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func apply(_ style: ChromeStyle) {
        self.style = style
        refresh()
    }

    /// Colours for the current state; subclasses tint their icons.
    func refresh() {
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.16)
        pill.backgroundColor = (isActive ? style.fill2 : style.fill).cgColor
        pill.opacity = hasPill && (isHovered || isPressed || isActive) ? 1 : 0
        ring.borderColor = style.accent.cgColor
        tint((isHovered || isActive ? style.label : style.label2).cgColor)
        CATransaction.commit()
    }

    func tint(_ ink: CGColor) {}

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        pill.frame = bounds
        pill.cornerRadius = bounds.height / 2
        ring.frame = bounds.insetBy(dx: 1, dy: 1)
        ring.cornerRadius = ring.bounds.height / 2
        stage.bounds = CGRect(origin: .zero, size: bounds.size)
        stage.position = CGPoint(x: bounds.midX, y: bounds.midY)
        arrange()
        CATransaction.commit()
    }

    /// Places the icon inside `stage`.
    func arrange() {
        for l in stage.sublayers ?? [] { l.position = CGPoint(x: bounds.midX, y: bounds.midY) }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { !isHidden && alphaValue > 0.3 && frame.contains(point) ? self : nil }

    func setHovered(_ on: Bool) {
        guard on != isHovered else { return }
        isHovered = on
        refresh()
        onHover?(on)
    }

    private func setPressed(_ on: Bool) {
        guard on != isPressed else { return }
        isPressed = on
        stage.spring("transform.scale", to: on ? 0.86 : 1, response: on ? 0.14 : 0.32, bounce: on ? 0 : 0.45)
        refresh()
    }

    override func mouseEntered(with event: NSEvent) { setHovered(true) }
    override func mouseExited(with event: NSEvent) { setHovered(false) }
    override func mouseDown(with event: NSEvent) { setPressed(true) }
    override func mouseDragged(with event: NSEvent) { setPressed(bounds.contains(convert(event.locationInWindow, from: nil))) }
    override func mouseUp(with event: NSEvent) {
        guard isPressed else { return }
        setPressed(false)
        onClick?(event.modifierFlags)
    }

    override func accessibilityPerformPress() -> Bool { onClick?([]); return true }
    override var acceptsFirstResponder: Bool { ChromeFocus.mayTakeFocus }
    override var canBecomeKeyView: Bool { ChromeFocus.mayTakeFocus }
    override func becomeFirstResponder() -> Bool { ring.opacity = 1; return super.becomeFirstResponder() }
    override func resignFirstResponder() -> Bool { ring.opacity = 0; return super.resignFirstResponder() }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49 || event.keyCode == 36 { onClick?(event.modifierFlags) } else { super.keyDown(with: event) }
    }
}

final class PlusButton: ChromeButton {
    private let glyph = GlyphLayer()
    private lazy var mark = glyph.shape(GlyphPath.plus, stroke: 1.7)
    init(style: ChromeStyle) {
        super.init(style: style, label: PanelKitStrings.newTab)
        stage.addSublayer(glyph)
        refresh()
    }
    override func tint(_ ink: CGColor) { mark.strokeColor = ink }
}

/// A screen with a divider; the divider turns while ⌥ asks for a split below.
final class SplitButton: ChromeButton {
    private let glyph = GlyphLayer()
    private lazy var screen = glyph.shape(GlyphPath.screen)
    private let divider = CALayer()
    private(set) var isDown = false

    init(style: ChromeStyle) {
        super.init(style: style, label: PanelKitStrings.split)
        stage.addSublayer(glyph)
        divider.bounds = CGRect(x: 0, y: 0, width: 1.5, height: 11)
        divider.position = CGPoint(x: 9, y: 9)
        glyph.addSublayer(divider)
        refresh()
    }

    override func tint(_ ink: CGColor) {
        screen.strokeColor = ink
        divider.backgroundColor = ink
    }

    func turn(down: Bool) {
        guard down != isDown else { return }
        isDown = down
        divider.spring("transform.rotation.z", to: down ? CGFloat.pi / 2 : 0, response: 0.34, bounce: 0.34)
        divider.spring("bounds.size.height", to: down ? CGFloat(14) : CGFloat(11), response: 0.34, bounce: 0.2)
    }
}

/// A small screen that shows where the panel sits; its inner block glides when the position changes.
final class PositionButton: ChromeButton {
    private let glyph = GlyphLayer()
    private lazy var screen = glyph.shape(GlyphPath.screen)
    private let block = CALayer()

    init(style: ChromeStyle) {
        super.init(style: style, label: PanelKitStrings.position)
        stage.addSublayer(glyph)
        block.cornerRadius = 1.1
        glyph.addSublayer(block)
        show(.ust, animated: false)
        refresh()
    }

    override func tint(_ ink: CGColor) {
        screen.strokeColor = ink
        block.backgroundColor = ink
    }

    func show(_ preset: PanelPreset, animated: Bool) {
        let r: CGRect = switch preset {
        case .ust: CGRect(x: 4, y: 5.5, width: 10, height: 3.8)
        case .orta: CGRect(x: 5, y: 6.3, width: 8, height: 5.4)
        case .tam: CGRect(x: 4, y: 5.5, width: 10, height: 7)
        case .free: CGRect(x: 7.6, y: 7.8, width: 5.8, height: 4) // somewhere of its own
        }
        let size = CGRect(origin: .zero, size: r.size), middle = CGPoint(x: r.midX, y: r.midY)
        if animated {
            block.spring("bounds", to: NSValue(rect: size), response: 0.34, bounce: 0.25)
            block.spring("position", to: NSValue(point: middle), response: 0.34, bounce: 0.25)
        } else {
            block.bounds = size
            block.position = middle
        }
    }
}

/// Three bars of a small chart: the agents dashboard.
final class AgentsButton: ChromeButton {
    private let glyph = GlyphLayer()
    private lazy var bars = glyph.shape(GlyphPath.lines([[CGPoint(x: 4.5, y: 14), CGPoint(x: 4.5, y: 10)],
                                                         [CGPoint(x: 9, y: 14), CGPoint(x: 9, y: 4.5)],
                                                         [CGPoint(x: 13.5, y: 14), CGPoint(x: 13.5, y: 7.5)]]), stroke: 2)

    init(style: ChromeStyle, label: String) {
        super.init(style: style, label: label)
        stage.addSublayer(glyph)
        refresh()
    }

    override func tint(_ ink: CGColor) { bars.strokeColor = ink }
}

/// The gear. While a large surface is open (the demos still show one; Zembil's settings are a window) it is the close
/// mark, in the same place under the pointer.
final class GearButton: ChromeButton {
    private let gear = GlyphLayer(), cross = GlyphLayer()
    private lazy var gearShape = gear.shape(GlyphPath.gear, stroke: 1.45)
    private lazy var crossShape = cross.shape(GlyphPath.cross, stroke: 1.8)

    init(style: ChromeStyle) {
        super.init(style: style, label: PanelKitStrings.settings)
        stage.addSublayer(gear)
        stage.addSublayer(cross)
        cross.opacity = 0
        refresh()
    }

    override func tint(_ ink: CGColor) {
        gearShape.strokeColor = ink
        crossShape.strokeColor = ink
    }

    override func setHovered(_ on: Bool) {
        super.setHovered(on)
        if closing < 0.5 { gear.spring("transform.rotation.z", to: on ? CGFloat.pi / 4 : 0, response: 0.5, bounce: 0.3) }
    }

    /// 0 the gear, 1 the close mark.
    var closing: CGFloat = 0 {
        didSet {
            guard closing != oldValue else { return }
            let q = clamp01(closing)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            gear.removeAnimation(forKey: "transform.rotation.z")
            gear.opacity = Float(clamp01(1 - q * 2))
            cross.opacity = Float(clamp01(q * 2 - 1))
            gear.setValue(q * .pi / 2, forKeyPath: "transform.rotation.z")
            cross.setValue((q - 1) * .pi / 2, forKeyPath: "transform.rotation.z")
            CATransaction.commit()
            setAccessibilityLabel(q > 0.5 ? PanelKitStrings.close : PanelKitStrings.settings)
        }
    }
}

/// How many tabs there are, when they do not all fit.
final class CounterButton: ChromeButton {
    private let number = CATextLayer(), glyph = GlyphLayer()
    private lazy var chevron = glyph.shape(GlyphPath.chevron, stroke: 1.8)
    private var count = 0

    init(style: ChromeStyle) {
        super.init(style: style, label: PanelKitStrings.allTabs)
        number.font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        number.fontSize = 13
        number.alignmentMode = .right
        stage.addSublayer(number)
        stage.addSublayer(glyph)
        glyph.setValue(14.0 / 18, forKeyPath: "transform.scale")
        refresh()
    }

    override func tint(_ ink: CGColor) {
        number.foregroundColor = ink
        chevron.strokeColor = ink
    }

    func show(count: Int, scale: CGFloat) {
        number.contentsScale = scale
        guard count != self.count else { return }
        self.count = count
        number.string = String(count)
        setAccessibilityValue(String(count))
    }

    override func arrange() {
        let h = bounds.height
        number.frame = CGRect(x: 6, y: (h - 16) / 2, width: bounds.midX - 3, height: 16)
        glyph.position = CGPoint(x: bounds.midX + 12, y: h / 2)
    }

    override func refresh() {
        super.refresh()
        glyph.spring("transform.rotation.z", to: isActive ? CGFloat.pi : 0, response: 0.32, bounce: 0.2)
    }
}

// MARK: - Surfaces

/// Views that only group others let clicks through.
class PassView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        let v = super.hitTest(point)
        return v === self ? nil : v
    }
}

/// Glass that grows out of a control and shrinks back into it. The glass itself changes its frame, so the system keeps
/// bending the light at its edge; the contents stay at their final size and place and only fade.
@MainActor final class MorphSurface {
    let glass = NSGlassEffectView()
    /// The contents, lying over the glass and clipped to its shape. Not inside it: glass in a `contentView` is lifted
    /// above its siblings, so a lens would cover what it should lie under.
    let body = PassView()
    private(set) var content: NSView?
    private(set) var isOpen = false
    private(set) var progress = Spring(0, response: 0.30, damping: 0.84)
    private(set) var width = Spring(100, response: 0.30, damping: 0.84), height = Spring(100, response: 0.30, damping: 0.84)
    /// Closed, the glass is gone; otherwise it stays as a control.
    let vanishes: Bool
    /// Rectangle and corner of the control it grows from, and of the open surface.
    var closedFrame: () -> (CGRect, CGFloat) = { (.zero, 18) }
    var openFrame: (CGSize) -> (CGRect, CGFloat) = { (CGRect(origin: .zero, size: $0), 18) }
    /// The part of the contents that stays where it is while the glass grows sideways: 0 the left edge, 1 the right one.
    var anchor: () -> CGFloat = { 1 }
    /// Called after each change with the progress and the size of the glass.
    var onPaint: ((CGFloat, CGSize) -> Void)?
    var onClosed: (() -> Void)?
    private var tint: NSColor?
    private var tintStep = -1

    init(vanishes: Bool) {
        self.vanishes = vanishes
        glass.style = .regular
        body.wantsLayer = true
        body.layer?.masksToBounds = true
        body.layer?.cornerCurve = .continuous
        glass.contentView = NSView()
        glass.isHidden = vanishes
        body.isHidden = vanishes
    }

    func apply(_ style: ChromeStyle) {
        tint = style.surfaceTint
        tintStep = -1
    }

    func open(_ view: NSView, size: CGSize) {
        if content !== view {
            content?.removeFromSuperview()
            content = view
            view.alphaValue = 0
            body.addSubview(view)
        }
        if progress.value < 0.02 {
            width.jump(to: size.width)
            height.jump(to: size.height)
        } else {
            width.animate(to: size.width)
            height.animate(to: size.height)
        }
        isOpen = true
        glass.isHidden = false
        body.isHidden = false
        progress.animate(to: 1)
        reduced()
    }

    func close() {
        guard isOpen else { return }
        isOpen = false
        progress.animate(to: 0)
        reduced()
    }

    /// Reduce Motion: no growing, the contents fade.
    private func reduced() {
        guard ChromeMotion.isReduced(in: glass.window), let layer = glass.layer else { return }
        let fade = CATransition()
        fade.type = .fade
        fade.duration = 0.18
        (glass.superview?.layer ?? layer).add(fade, forKey: "fade")
    }

    func step(_ dt: Double) -> Bool {
        guard isOpen || progress.isLive || content != nil else { return false }
        let live = [progress.step(dt), width.step(dt), height.step(dt)].contains(true)
        paint()
        // A surface that vanishes is gone once it is back at its control; the tail of the spring would only flicker.
        if !isOpen, progress.value < 0.01, vanishes || !live {
            if vanishes { progress.jump(to: 0); glass.isHidden = true; body.isHidden = true }
            if content != nil { content?.removeFromSuperview(); content = nil; onClosed?() }
            paint()
            return live && !vanishes
        }
        return live
    }

    func paint() {
        let p = CGFloat(progress.value)
        let (a, ra) = closedFrame(), (b, rb) = openFrame(CGSize(width: width.value, height: height.value))
        let free = CGRect(x: lerp(a.minX, b.minX, p), y: lerp(a.minY, b.minY, p),
                          width: max(24, lerp(a.width, b.width, p)), height: max(24, lerp(a.height, b.height, p)))
        // Every edge on a whole pixel: a clip that moves by fractions leaves hairlines behind in what it uncovers.
        let px = glass.window?.backingScaleFactor ?? 2
        func snap(_ v: CGFloat) -> CGFloat { (v * px).rounded() / px }
        let r = CGRect(x: snap(free.minX), y: snap(free.minY), width: snap(free.maxX) - snap(free.minX), height: snap(free.maxY) - snap(free.minY))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glass.frame = r
        glass.cornerRadius = min(min(r.width, r.height) / 2, lerp(ra, rb, clamp01(p)))
        body.frame = r
        body.layer?.cornerRadius = glass.cornerRadius
        if let content {
            // Anchored at the point the surface grows from, so nothing inside moves while the glass does.
            let full = CGSize(width: max(1, width.target), height: max(1, height.target))
            content.frame = CGRect(x: (r.width - full.width) * anchor(), y: r.height - full.height, width: full.width, height: full.height)
            content.alphaValue = clamp01((p - 0.25) / 0.5)
        }
        // Large glass over text needs a darker (or lighter) body than a small control.
        let step = Int((clamp01(p) * 12).rounded())
        if step != tintStep {
            tintStep = step
            glass.tintColor = step == 0 ? nil : tint.map { $0.withAlphaComponent($0.alphaComponent * CGFloat(step) / 12) }
        }
        CATransaction.commit()
        onPaint?(p, r.size)
    }
}

// MARK: - Position menu

/// What the miniature screens show, in global coordinates.
public struct PositionPreview: Sendable, Equatable {
    public var screen: CGRect
    public var menuBarHeight: CGFloat
    public var notch: CGRect?
    public var sheet: CGRect
    public init(screen: CGRect, menuBarHeight: CGFloat, notch: CGRect?, sheet: CGRect) {
        self.screen = screen
        self.menuBarHeight = menuBarHeight
        self.notch = notch
        self.sheet = sheet
    }
}

/// One miniature screen: the real proportions of the display, its notch, and the panel where this position puts it.
/// Under the pointer the small panel drops out of the notch like the real one.
final class MiniScreen: NSView {
    let preset: PanelPreset
    var onClick: (() -> Void)?
    private let display = CALayer(), wallpaper = CAGradientLayer(), menuBar = CALayer(), notch = CALayer()
    private let windows = [CALayer(), CALayer()]
    private let sheet = CALayer(), strip = CALayer(), lines = (0..<4).map { _ in CALayer() }
    private let caption = CATextLayer(), ring = CALayer()
    private var across = Spring(1, response: 0.26, damping: 0.88), down = Spring(1, response: 0.31, damping: 0.80)
    private(set) var isHovered = false
    private var isPressed = false
    private var style: ChromeStyle
    var isSelected = false { didSet { if isSelected != oldValue { recolor() } } }
    var preview: PositionPreview { didSet { paint() } }
    static let screenWidth: CGFloat = 88
    private lazy var motion = Motion("mini", view: self) { [weak self] dt in
        guard let self else { return false }
        let live = [self.across.step(dt), self.down.step(dt)].contains(true)
        self.paint()
        return live
    }

    init(preset: PanelPreset, preview: PositionPreview, style: ChromeStyle) {
        self.preset = preset
        self.preview = preview
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        display.masksToBounds = true
        display.cornerCurve = .continuous
        wallpaper.startPoint = CGPoint(x: 0.2, y: 1)
        wallpaper.endPoint = CGPoint(x: 0.9, y: 0)
        sheet.cornerCurve = .continuous
        sheet.masksToBounds = true
        layer?.addSublayer(display)
        for l in [wallpaper] + windows + [menuBar, sheet, notch] as [CALayer] { display.addSublayer(l) }
        for l in [strip] + lines { sheet.addSublayer(l) }
        layer?.addSublayer(caption)
        layer?.addSublayer(ring)
        ring.borderWidth = 2
        ring.opacity = 0
        ring.cornerRadius = 12
        caption.string = preset.label
        caption.fontSize = 12
        caption.alignmentMode = .center
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.radioButton)
        setAccessibilityLabel(preset.label)
        recolor()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func apply(_ style: ChromeStyle) { self.style = style; recolor() }

    private func recolor() {
        setAccessibilityValue(isSelected ? 1 : 0)
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.2)
        let d = style.dark
        wallpaper.colors = d
            ? [NSColor(hex: 0x3E5C78).cgColor, NSColor(hex: 0x23384C).cgColor, NSColor(hex: 0x5A4A4F).cgColor]
            : [NSColor(hex: 0x9CC3E6).cgColor, NSColor(hex: 0xCFE2F0).cgColor, NSColor(hex: 0xE9DCCB).cgColor]
        display.borderColor = (isSelected ? style.label : style.label2).withAlphaComponent(isSelected ? 0.7 : 0.34).cgColor
        display.borderWidth = 1.25
        menuBar.backgroundColor = NSColor(white: d ? 0 : 1, alpha: 0.32).cgColor
        notch.backgroundColor = NSColor.black.cgColor
        windows[0].backgroundColor = NSColor(white: d ? 0.13 : 1, alpha: d ? 0.62 : 0.6).cgColor
        windows[1].backgroundColor = NSColor(white: d ? 0.2 : 1, alpha: d ? 0.62 : 0.75).cgColor
        sheet.backgroundColor = NSColor(white: d ? 0.085 : 0.985, alpha: 0.94).cgColor
        sheet.borderColor = NSColor(white: d ? 1 : 0, alpha: d ? 0.34 : 0.16).cgColor
        sheet.borderWidth = 0.5
        strip.backgroundColor = NSColor(white: d ? 1 : 0, alpha: d ? 0.34 : 0.16).cgColor
        let inks: [UInt32] = d ? [0x5DA9F6, 0xB1E969, 0xCACACA, 0xFF615A] : [0x0054BD, 0x16702F, 0x6E6E73, 0xC4001A]
        for (l, ink) in zip(lines, inks) { l.backgroundColor = NSColor(hex: ink, alpha: 0.9).cgColor }
        caption.font = NSFont.systemFont(ofSize: 12, weight: isSelected ? .semibold : .medium)
        caption.foregroundColor = (isSelected || isHovered ? style.label : style.label2).cgColor
        ring.borderColor = style.accent.cgColor
        CATransaction.commit()
    }

    private var scale: CGFloat { Self.screenWidth / max(1, preview.screen.width) }
    /// Height of the miniature for a display's proportions.
    static func screenHeight(_ p: PositionPreview) -> CGFloat { (screenWidth * p.screen.height / max(1, p.screen.width)).rounded() }

    override func layout() {
        super.layout()
        caption.contentsScale = window?.backingScaleFactor ?? 2
        paint()
    }

    private func paint() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let k = scale, s = preview.screen, h = Self.screenHeight(preview)
        // From global coordinates (y up) to the miniature.
        func map(_ r: CGRect) -> CGRect { CGRect(x: (r.minX - s.minX) * k, y: (r.minY - s.minY) * k, width: r.width * k, height: r.height * k) }
        display.frame = CGRect(x: (bounds.width - Self.screenWidth) / 2, y: bounds.height - 9 - h, width: Self.screenWidth, height: h)
        display.cornerRadius = 6
        wallpaper.frame = display.bounds
        menuBar.frame = CGRect(x: 0, y: h - max(2, preview.menuBarHeight * k), width: Self.screenWidth, height: max(2, preview.menuBarHeight * k))
        windows[0].frame = CGRect(x: 6, y: 7, width: 42, height: h * 0.52)
        windows[1].frame = CGRect(x: 40, y: 4, width: 38, height: h * 0.50)
        windows.forEach { $0.cornerRadius = 2.5 }
        let born = preview.notch ?? CGRect(x: s.midX - 60, y: s.maxY - 22, width: 120, height: 20)
        notch.isHidden = preview.notch == nil
        let n = map(born)
        notch.frame = CGRect(x: n.minX - 1, y: h - 3.2, width: n.width + 2, height: 6)
        notch.cornerRadius = 1.8
        let end = map(preview.sheet), a = CGFloat(across.value), b = CGFloat(down.value)
        let w = max(n.width, lerp(n.width, end.width, a)), sh = max(1, lerp(1, end.height, b))
        let x = lerp(n.midX, end.midX, a) - w / 2, top = lerp(h, end.maxY, b)
        sheet.frame = CGRect(x: x, y: top - sh, width: w, height: sh)
        sheet.cornerRadius = min(4, sh / 2)
        strip.frame = CGRect(x: 3, y: sh - 5.5, width: min(26, w * 0.4), height: 3)
        strip.cornerRadius = 1.5
        for (i, l) in lines.enumerated() {
            l.frame = CGRect(x: 4, y: sh - 10.5 - CGFloat(i) * 4, width: [22, 30, 16, 24][i] * min(1, w / 60), height: 1.4)
            l.cornerRadius = 0.7
            l.opacity = Float(clamp01((b - 0.4) / 0.4))
        }
        caption.frame = CGRect(x: 0, y: 7, width: bounds.width, height: 15)
        ring.frame = bounds
        CATransaction.commit()
    }

    /// The small panel folds into the notch and drops out again.
    func replay() {
        guard !ChromeMotion.isReduced(in: window) else { return }
        across.jump(to: 0)
        down.jump(to: 0)
        across.animate(to: 1)
        down.animate(to: 1)
        motion.start()
    }

    func setHovered(_ on: Bool) {
        guard on != isHovered else { return }
        isHovered = on
        recolor()
        if on { replay() }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func mouseEntered(with event: NSEvent) { setHovered(true) }
    override func mouseExited(with event: NSEvent) { setHovered(false) }
    override func mouseDown(with event: NSEvent) { isPressed = true; display.spring("transform.scale", to: 0.95, response: 0.14, bounce: 0) }
    override func mouseUp(with event: NSEvent) {
        display.spring("transform.scale", to: 1, response: 0.3, bounce: 0.4)
        if isPressed, bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
        isPressed = false
    }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }
    override var acceptsFirstResponder: Bool { ChromeFocus.mayTakeFocus }
    override func becomeFirstResponder() -> Bool { ring.opacity = 1; return super.becomeFirstResponder() }
    override func resignFirstResponder() -> Bool { ring.opacity = 0; return super.resignFirstResponder() }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49 || event.keyCode == 36 { onClick?() } else { super.keyDown(with: event) }
    }
}

/// Üst, Orta, Tam as three live miniature screens with one lens that glides to the chosen one. A free panel is none of them:
/// the lens is away.
final class PositionPicker: NSView {
    var onPick: ((PanelPreset) -> Void)?
    private var tiles: [MiniScreen] = []
    private let lens = NSGlassEffectView(), lensFill = ColorView(cornerRadius: 12)
    private var x = Spring(0, response: 0.32, damping: 0.78), presence = Spring(1, response: 0.22, damping: 1)
    private static let pad: CGFloat = 8
    private lazy var motion = Motion("konum", view: self) { [weak self] dt in
        guard let self else { return false }
        let live = [self.x.step(dt), self.presence.step(dt)].contains(true)
        self.paintLens()
        return live
    }
    private(set) var selected: PanelPreset

    init(selected: PanelPreset, previews: [PanelPreset: PositionPreview], style: ChromeStyle) {
        self.selected = selected
        super.init(frame: .zero)
        wantsLayer = true
        lens.style = .clear
        lens.cornerRadius = 12
        lens.contentView = lensFill
        addSubview(lens)
        for p in PanelPreset.arrangements {
            guard let preview = previews[p] else { continue }
            let t = MiniScreen(preset: p, preview: preview, style: style)
            t.isSelected = p == selected
            t.onClick = { [weak self] in self?.onPick?(p) }
            tiles.append(t)
            addSubview(t)
        }
        apply(style)
        x.jump(to: Double(tileX(index(of: selected) ?? 0)))
        presence.jump(to: index(of: selected) == nil ? 0 : 1)
        setAccessibilityRole(.radioGroup)
        setAccessibilityLabel(PanelKitStrings.position)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    static func size(for p: PositionPreview?) -> CGSize {
        let h = p.map { MiniScreen.screenHeight($0) } ?? 57
        return CGSize(width: 3 * tileWidth + 2 * pad, height: 2 * pad + 9 + h + 6 + 15 + 7)
    }
    private static let tileWidth: CGFloat = MiniScreen.screenWidth + 18
    private func index(of p: PanelPreset) -> Int? { tiles.firstIndex { $0.preset == p } }
    private func tileX(_ i: Int) -> CGFloat { Self.pad + CGFloat(i) * Self.tileWidth }

    func apply(_ style: ChromeStyle) {
        lensFill.color = style.tileFill
        tiles.forEach { $0.apply(style) }
    }

    func select(_ p: PanelPreset, previews: [PanelPreset: PositionPreview]) {
        for t in tiles {
            t.isSelected = t.preset == p
            if let preview = previews[t.preset] { t.preview = preview }
        }
        guard p != selected else { return }
        selected = p
        if let i = index(of: p) {
            if presence.value < 0.02 { x.jump(to: Double(tileX(i))) } // it comes back where it is wanted
            x.animate(to: Double(tileX(i)))
        }
        presence.animate(to: index(of: p) == nil ? 0 : 1)
        motion.start()
    }

    func hover(at p: CGPoint?) { for t in tiles { t.setHovered(p.map { t.frame.contains($0) } ?? false) } }

    /// ← and → move the choice; from a free panel to the first or the last.
    func step(_ by: Int) {
        let i = index(of: selected).map { $0 + by } ?? (by > 0 ? 0 : tiles.count - 1)
        if tiles.indices.contains(i) { onPick?(tiles[i].preset) }
    }

    override func layout() {
        super.layout()
        for (i, t) in tiles.enumerated() {
            t.frame = CGRect(x: tileX(i), y: Self.pad, width: Self.tileWidth, height: bounds.height - 2 * Self.pad)
        }
        paintLens()
    }

    private func paintLens() {
        lens.frame = CGRect(x: x.value, y: Double(Self.pad), width: Double(Self.tileWidth), height: Double(max(0, bounds.height - 2 * Self.pad)))
        lensFill.frame = lens.bounds
        lens.alphaValue = clamp01(presence.value)
    }
}

// MARK: - All tabs

/// Every tab in one glass list, the ones that need the user first (design `#pList`).
final class TabListView: NSView {
    struct Row: Equatable { let index: Int; let item: TabItem }
    struct Group: Equatable { let title: String; let rows: [Row] }

    static let width: CGFloat = 320
    private static let rowHeight: CGFloat = 32, captionHeight: CGFloat = 31, pad: CGFloat = 8

    static func groups(_ tabs: [TabItem]) -> [Group] {
        let rows = tabs.enumerated().map { Row(index: $0.offset, item: $0.element) }
        func group(_ title: String, _ match: (TabStatus) -> Bool) -> Group { Group(title: title, rows: rows.filter { match($0.item.status) }) }
        return [
            group(PanelKitStrings.waitingForYou) { $0 == .waiting },
            group(PanelKitStrings.running) { if case .running = $0 { true } else { false } },
            group(PanelKitStrings.done) { $0 == .done || $0 == .failed },
            group(PanelKitStrings.other) { $0 == .idle },
        ].filter { !$0.rows.isEmpty }
    }

    static func height(_ tabs: [TabItem]) -> CGFloat {
        2 * pad + groups(tabs).reduce(0) { $0 + captionHeight + CGFloat($1.rows.count) * rowHeight }
    }

    var onPick: ((Int) -> Void)?
    private let scrollView = NSScrollView(), document = FlippedView(), fades = CAGradientLayer()
    private var rows: [RowView] = []
    private var captions: [NSTextField] = []
    private var style: ChromeStyle
    private(set) var highlighted: Int?

    private final class FlippedView: NSView { override var isFlipped: Bool { true } }

    init(style: ChromeStyle) {
        self.style = style
        super.init(frame: .zero)
        scrollView.drawsBackground = false
        scrollView.contentView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.documentView = document
        scrollView.wantsLayer = true
        addSubview(scrollView)
        scrollView.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: scrollView.contentView)
        setAccessibilityLabel(PanelKitStrings.allTabs)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func show(_ tabs: [TabItem], selected: Int) {
        rows.forEach { $0.removeFromSuperview() }
        captions.forEach { $0.removeFromSuperview() }
        rows = []
        captions = []
        for g in Self.groups(tabs) {
            let c = NSTextField(labelWithString: g.title)
            c.font = .systemFont(ofSize: 11.5, weight: .semibold)
            c.textColor = style.label2
            document.addSubview(c)
            captions.append(c)
            for (n, r) in g.rows.enumerated() {
                let v = RowView(row: r, isSelected: r.index == selected, style: style)
                v.startsGroup = n == 0
                v.onClick = { [weak self] in self?.onPick?(r.index) }
                document.addSubview(v)
                rows.append(v)
            }
        }
        highlight(highlighted)
        needsLayout = true
    }

    func hover(at p: CGPoint?) {
        for r in rows { r.setHovered(p.map { r.frame.contains(document.convert($0, from: self)) } ?? false) }
    }

    /// ↑ and ↓.
    func step(_ by: Int) {
        guard !rows.isEmpty else { return }
        let now = rows.firstIndex { $0.row.index == highlighted } ?? rows.firstIndex { $0.isSelected }.map { $0 - (by > 0 ? 0 : 0) } ?? -1
        let next = min(rows.count - 1, max(0, now + by))
        highlight(rows[next].row.index)
        rows[next].scrollToVisible(rows[next].bounds)
    }

    func pickHighlighted() -> Bool {
        guard let highlighted else { return false }
        onPick?(highlighted)
        return true
    }

    private func highlight(_ index: Int?) {
        highlighted = index
        rows.forEach { $0.isHighlighted = $0.row.index == index }
    }

    /// Rows fade out at an edge that hides more of them.
    private func paintFades() {
        guard let layer = scrollView.layer, bounds.height > 60 else { return }
        let y = scrollView.contentView.bounds.minY, more = document.frame.height - bounds.height - y
        guard document.frame.height > bounds.height + 1 else { layer.mask = nil; return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fades.frame = layer.bounds
        let top = 1 - clamp01(y / 20), bottom = 1 - clamp01(more / 20), solid = NSColor.black.cgColor
        let edges = [NSColor.black.withAlphaComponent(top).cgColor, solid, solid, NSColor.black.withAlphaComponent(bottom).cgColor]
        let part = Double(26 / bounds.height)
        fades.colors = layer.isGeometryFlipped || scrollView.isFlipped ? edges : edges.reversed()
        fades.locations = [0, NSNumber(value: part), NSNumber(value: 1 - part), 1]
        layer.mask = fades
        CATransaction.commit()
    }

    @objc private func scrolled() {
        paintFades()
        MarkClock.shared.look()
    }

    override func layout() {
        super.layout()
        defer { paintFades() }
        scrollView.frame = bounds
        let w = bounds.width
        var y = Self.pad, c = 0
        for r in rows {
            if r.startsGroup {
                captions[c].frame = CGRect(x: Self.pad + 10, y: y + 10, width: w - 2 * Self.pad - 20, height: 16)
                c += 1
                y += Self.captionHeight
            }
            r.frame = CGRect(x: Self.pad, y: y, width: w - 2 * Self.pad, height: Self.rowHeight)
            y += Self.rowHeight
        }
        document.frame = CGRect(x: 0, y: 0, width: w, height: max(bounds.height, y + Self.pad))
    }

    final class RowView: NSView {
        let row: Row
        let isSelected: Bool
        var startsGroup = false
        var onClick: (() -> Void)?
        let glyph = MarkLayer(side: 18)
        /// In the prompt's place, as on the tab: a topic does not say which agent works on it.
        let toolMark = ToolMarkLayer(side: 18)
        private let fill = CALayer(), dot = CALayer()
        private let title: NSTextField, detail: NSTextField
        private let style: ChromeStyle
        private var isHovered = false
        var isHighlighted = false { didSet { refresh() } }

        init(row: Row, isSelected: Bool, style: ChromeStyle) {
            self.row = row
            self.isSelected = isSelected
            self.style = style
            title = NSTextField(labelWithString: row.item.title)
            let words = row.item.trailing.isEmpty ? (row.item.detail ?? (row.item.status == .idle && row.index < 9 ? "⌘\(row.index + 1)" : "")) : row.item.trailing
            detail = NSTextField(labelWithString: words)
            super.init(frame: .zero)
            wantsLayer = true
            fill.cornerRadius = 10
            fill.cornerCurve = .continuous
            dot.cornerRadius = 3.5
            dot.backgroundColor = style.accent.cgColor
            dot.isHidden = !row.item.isUnread
            for l in [fill, glyph, toolMark, dot] { layer?.addSublayer(l) }
            glyph.view = self
            title.font = .systemFont(ofSize: 13, weight: isSelected ? .semibold : .regular)
            title.textColor = style.label
            title.lineBreakMode = .byTruncatingTail
            detail.font = .monospacedDigitSystemFont(ofSize: 12, weight: row.item.status == .waiting ? .semibold : .regular)
            detail.textColor = row.item.status == .waiting ? style.orangeText : style.label2
            detail.alignment = .right
            addSubview(title)
            addSubview(detail)
            glyph.show(row.item.status, style: style, ink: style.label)
            if row.item.status == .idle { toolMark.show(row.item.tool, ink: style.label, animated: false) }
            glyph.opacity = toolMark.mark == nil ? 1 : 0
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
            setAccessibilityElement(true)
            setAccessibilityRole(.button)
            setAccessibilityLabel("\(row.item.spokenTitle) \(words)")
            refresh()
        }

        @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            glyph.placed()
            toolMark.setScale(window?.backingScaleFactor ?? 2)
        }

        private func refresh() {
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.12)
            fill.backgroundColor = (isSelected || isHighlighted ? style.fill2 : style.fill).cgColor
            fill.opacity = isSelected || isHighlighted || isHovered ? 1 : 0
            CATransaction.commit()
        }

        func setHovered(_ on: Bool) { if on != isHovered { isHovered = on; refresh() } }

        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            fill.frame = bounds
            glyph.position = CGPoint(x: 19, y: bounds.midY)
            toolMark.position = glyph.position
            let dw = min(120, ceil(detail.intrinsicContentSize.width) + 4)
            detail.frame = CGRect(x: bounds.width - 8 - dw, y: (bounds.height - 16) / 2, width: dw, height: 16)
            dot.frame = CGRect(x: detail.frame.minX - (dw > 0 ? 14 : 9), y: bounds.midY - 3.5, width: 7, height: 7)
            let end = row.item.isUnread ? dot.frame.minX - 8 : detail.frame.minX - 8
            title.frame = CGRect(x: 38, y: (bounds.height - 17) / 2, width: max(10, end - 38), height: 17)
            if !row.item.shorter.isEmpty, let font = title.font { // a label draws 2 pt inside its frame, on both sides
                title.stringValue = TabTitleFit.choose([row.item.title] + row.item.shorter, room: title.frame.width - 4, font: font)
            }
            CATransaction.commit()
        }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
        override func mouseEntered(with event: NSEvent) { setHovered(true) }
        override func mouseExited(with event: NSEvent) { setHovered(false) }
        override func mouseDown(with event: NSEvent) { fill.opacity = 0.7 }
        override func mouseUp(with event: NSEvent) {
            refresh()
            if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
        }
        override func accessibilityPerformPress() -> Bool { onClick?(); return true }
    }
}

// MARK: - Tips

/// One small glass tip for the whole chrome. It waits before it shows, then glides from control to control.
final class ChromeTip: NSView {
    /// Laid out from the top: while the glass grows or shrinks to the next tip, the first line stays under its upper edge.
    private final class Body: NSView { override var isFlipped: Bool { true } }
    let glass = NSGlassEffectView(), body: NSView = Body()
    let text = NSTextField(labelWithString: "")
    private let keys = NSTextField(labelWithString: ""), rest = NSTextField(wrappingLabelWithString: "")
    private let keycap = ColorView(cornerRadius: 5)
    private var x = Spring(0, response: 0.26, damping: 0.86), w = Spring(80, response: 0.26, damping: 0.86)
    private var h = Spring(26, response: 0.26, damping: 0.86)
    private var shown = Spring(0, response: 0.2, damping: 0.9)
    private var top: CGFloat = 0
    private var pending: Task<Void, Never>?
    private var lastSeen: TimeInterval = 0
    static let delay = 0.55
    private lazy var motion = Motion("ipucu", view: self) { [weak self] in self?.step($0) ?? false }

    init() {
        super.init(frame: .zero)
        glass.contentView = body
        glass.cornerRadius = 13
        addSubview(glass)
        glass.isHidden = true
        for v in [keycap, text, keys, rest] as [NSView] { body.addSubview(v) }
        text.font = .systemFont(ofSize: 12, weight: .medium)
        keys.font = .systemFont(ofSize: 11.5, weight: .medium)
        text.lineBreakMode = .byTruncatingTail
        rest.isSelectable = false
        rest.font = .systemFont(ofSize: 12)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: ChromeStyle) {
        text.textColor = style.label
        keys.textColor = style.label2
        rest.textColor = style.label2
        keycap.color = style.fill
        glass.tintColor = style.surfaceTint
    }

    /// `anchor` is the control, in this view's coordinates.
    func schedule(_ words: String, more: [String] = [], keys shortcut: String, under anchor: CGRect) {
        pending?.cancel()
        let soon = shown.value > 0.1 || CACurrentMediaTime() - lastSeen < 0.5
        pending = Task { [weak self] in
            if !soon { try? await Task.sleep(for: .seconds(ChromeTip.delay)) }
            guard !Task.isCancelled else { return }
            self?.show(words, more: more, keys: shortcut, under: anchor)
        }
    }

    func show(_ words: String, more: [String], keys shortcut: String, under anchor: CGRect) {
        guard !words.isEmpty else { return hide() }
        text.stringValue = words
        keys.stringValue = shortcut
        // "Claude Code · " and a topic of 40 letters fit.
        let tw = min(420, ceil(text.intrinsicContentSize.width) + 4), kw = shortcut.isEmpty ? 0 : ceil(keys.intrinsicContentSize.width) + 2
        let tail = kw > 0 ? 5 + kw + 10 + 4 : 8
        // Below the first line everything is written out, on as many lines as it takes.
        rest.isHidden = more.isEmpty
        rest.stringValue = more.joined(separator: "\n")
        let block = more.isEmpty ? .zero : rest.sizeThatFits(NSSize(width: min(420, bounds.width - 40), height: .greatestFiniteMagnitude))
        let below = more.isEmpty ? 0 : ceil(block.height) + 5
        let width = max(10 + tw + tail, 10 + ceil(block.width) + 10)
        text.frame = CGRect(x: 10, y: 5, width: tw, height: 16)
        keycap.isHidden = kw == 0
        keycap.frame = CGRect(x: width - tail + 5, y: 4, width: kw + 10, height: 18)
        keycap.cornerRadius = 9
        keys.frame = CGRect(x: keycap.frame.minX + 5, y: 5, width: kw, height: 16)
        rest.frame = CGRect(x: 10, y: 25, width: ceil(block.width), height: ceil(block.height))
        let middle = min(bounds.width - 10 - width / 2, max(10 + width / 2, anchor.midX))
        top = anchor.minY - 8
        if shown.value < 0.1 { x.jump(to: middle); w.jump(to: width); h.jump(to: 26 + below) } else { x.animate(to: middle); w.animate(to: width); h.animate(to: 26 + below) }
        shown.animate(to: 1)
        glass.isHidden = false
        motion.start()
    }

    func hide() {
        pending?.cancel()
        pending = nil
        guard shown.target > 0 else { return }
        lastSeen = CACurrentMediaTime()
        shown.animate(to: 0)
        motion.start()
    }

    private func step(_ dt: Double) -> Bool {
        let live = [x.step(dt), w.step(dt), h.step(dt), shown.step(dt)].contains(true)
        let q = clamp01(shown.value), width = CGFloat(w.value), height = CGFloat(h.value)
        glass.frame = CGRect(x: CGFloat(x.value) - width / 2, y: top - height + (1 - q) * 5, width: width, height: height)
        body.frame = glass.bounds
        glass.alphaValue = q
        if shown.target == 0, shown.value < 0.02 { glass.isHidden = true }
        return live
    }

    /// Visible text, for tests.
    var current: String? { glass.isHidden || shown.target == 0 ? nil : "\(text.stringValue) \(keys.stringValue)".trimmingCharacters(in: .whitespaces) + (rest.isHidden ? "" : "\n" + rest.stringValue) }
}

// MARK: - The chrome

/// The floating Liquid Glass controls of design B: tab capsule with its lens, counter, +, and the tools group (split,
/// position, settings), plus everything that grows out of them. Glass only here; the terminal itself sits on the theme
/// background.
public final class ChromeView: NSView {
    public let tabStrip: TabStripView
    public var onNewTab: (() -> Void)?
    /// The settings button (the gear). Zembil answers with its settings window (docs/v2/settingswindow.md), never with a
    /// surface: the panel stays as it is. A host that still shows a surface of its own (the demos) gets the gear as its close
    /// mark while it is open. The view is the button.
    public var onSettings: ((NSView) -> Void)?
    /// Click on the split button, `.down` with ⌥ held. The button is only there while someone listens.
    public var onSplit: ((SplitRequest) -> Void)? { didSet { if (onSplit == nil) != (oldValue == nil) { needsLayout = true } } }
    public var onPreset: ((PanelPreset) -> Void)?
    /// The agents button, left of the split button; only there while someone listens.
    public var onAgents: (() -> Void)? { didSet { if (onAgents == nil) != (oldValue == nil) { needsLayout = true } } }
    /// Words of the agents button's tip and its VoiceOver name, in the app's language.
    public var agentsLabel = PanelKitStrings.agents { didSet { agentsButton.setAccessibilityLabel(agentsLabel) } }
    /// The dashboard is open in the tab on screen: the button shows it like an open surface.
    public var isAgentsOpen = false { didSet { agentsButton.isActive = isAgentsOpen } }
    /// Once for every surface that was closed, whoever closed it.
    public var onSurfaceDismissed: (() -> Void)?
    /// Asked before Esc or a click outside closes the surface; return false to keep it, for example while a key is being recorded.
    public var mayDismissSurface: (() -> Bool)?
    public var shortcuts = ChromeShortcuts()
    /// Corner of the sheet around us; the large surface is concentric with it.
    public var sheetCornerRadius: CGFloat = PanelMetrics.sheetRadius { didSet { if sheetCornerRadius != oldValue { needsLayout = true } } }
    /// Where a position would put the panel. nil uses `ScreenGeometry.sheetFrame`.
    public var positionPreview: ((PanelPreset) -> PositionPreview?)?
    public var preset: PanelPreset = .ust {
        didSet {
            guard preset != oldValue else { return }
            positionButton.show(preset, animated: window?.isVisible == true)
            picker?.select(preset, previews: previews())
        }
    }

    public var isPositionMenuOpen: Bool { positions.isOpen }
    public var isTabListOpen: Bool { list.isOpen }
    public var isSurfaceOpen: Bool { tools.isOpen }

    public private(set) var isDark: Bool
    private var style: ChromeStyle

    private let leftGroup = NSGlassEffectContainerView(), middleGroup = NSGlassEffectContainerView(), rightGroup = NSGlassEffectContainerView()
    private let capsule = NSGlassEffectView(), plusGlass = NSGlassEffectView(), counterGlass = NSGlassEffectView()
    private let tools = MorphSurface(vanishes: false), positions = MorphSurface(vanishes: true), list = MorphSurface(vanishes: true)
    private let plusButton: PlusButton, splitButton: SplitButton, positionButton: PositionButton, settingsButton: GearButton
    private let counterButton: CounterButton
    private let agentsButton: AgentsButton
    private let badge = ColorView(cornerRadius: 5)
    private let tip = ChromeTip()
    let card = ResourceCardHost()
    private let overlay = PassView()
    private var picker: PositionPicker?
    private var tabList: TabListView?
    private var monitor: Any?
    /// The Esc being held began on something of the chrome (it closed it, or went to the settings' own content, or to a tab's
    /// name): its repeats are swallowed, all of them, until it is released or another key is pressed.
    private var escapeSpent = false
    private var optionTimer: Task<Void, Never>?
    private weak var focusBefore: NSResponder?
    private var lastSize = CGSize.zero
    private lazy var motion = Motion("surface", view: self) { [weak self] dt in
        guard let self else { return false }
        let live = [self.tools.step(dt), self.positions.step(dt), self.list.step(dt)].contains(true)
        self.paintSpacing()
        return live
    }

    private static let inset = PanelMetrics.chromeInset, bar = PanelMetrics.chromeHeight
    static let buttonWidth: CGFloat = 36
    static let surfaceWidth: CGFloat = 372

    init(dark: Bool) {
        isDark = dark
        style = ChromeStyle(dark: dark)
        tabStrip = TabStripView(style: style)
        plusButton = PlusButton(style: style)
        splitButton = SplitButton(style: style)
        positionButton = PositionButton(style: style)
        settingsButton = GearButton(style: style)
        counterButton = CounterButton(style: style)
        agentsButton = AgentsButton(style: style, label: PanelKitStrings.agents)
        super.init(frame: .zero)
        wantsLayer = true

        for g in [capsule, plusGlass, counterGlass] {
            g.cornerRadius = PanelMetrics.capsuleRadius
            g.style = .regular
        }
        if #available(macOS 27.0, *) {
            plusGlass.effectIsInteractive = true
            counterGlass.effectIsInteractive = true
        }
        capsule.contentView = NSView()
        plusGlass.contentView = plusButton
        counterGlass.contentView = counterButton
        for b in [agentsButton, splitButton, positionButton, settingsButton] as [NSView] { tools.body.addSubview(b) }
        let groups: [(NSGlassEffectContainerView, [NSView])] = [
            (leftGroup, [capsule, plusGlass]), (middleGroup, [counterGlass, list.glass]), (rightGroup, [tools.glass, positions.glass]),
        ]
        for (group, members) in groups {
            let content = NSView()
            members.forEach { content.addSubview($0) }
            group.contentView = content
            group.spacing = 0
        }
        // From back to front. The strip lies over its capsule, an open surface over the strip.
        for v in [leftGroup, tabStrip, middleGroup, list.body, rightGroup, tools.body, positions.body] as [NSView] { addSubview(v) }
        badge.isHidden = true
        for v in [card.surface.glass, card.surface.body] as [NSView] { addSubview(v) }
        for v in [badge, tip, overlay] as [NSView] { addSubview(v) }
        tabStrip.overlay = overlay

        wire()
        applyStyle()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    @objc private func displayOptionsChanged() { refreshStyle() }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    isolated deinit { if let monitor { NSEvent.removeMonitor(monitor) } }

    // MARK: wiring

    private func wire() {
        card.attach(to: self)
        tabStrip.onGeometry = { [weak self] in self?.layoutLeft() }
        tabStrip.onContent = { [weak self] in self?.tabsChanged() }
        tabStrip.onHover = { [weak self] index, rect in
            guard let self, let item = self.tabStrip.tabs.indices.contains(index) ? self.tabStrip.tabs[index] : nil else { return }
            self.showTip(item.tip.title, more: item.tip.more, keys: index < 9 ? "⌘\(index + 1)" : "", under: self.convert(rect, from: self.tabStrip))
        }
        tabStrip.onHoverEnd = { [weak self] in self?.tip.hide() }
        tabStrip.onPress = { [weak self] in self?.tip.hide(); self?.closeMenus() }

        plusButton.onClick = { [weak self] _ in self?.closeMenus(); self?.onNewTab?() }
        counterButton.onClick = { [weak self] _ in self.map { $0.setTabList(open: !$0.isTabListOpen) } }
        splitButton.onClick = { [weak self] flags in
            guard let self else { return }
            self.closeMenus()
            self.onSplit?(flags.contains(.option) ? .down : .right)
        }
        positionButton.onClick = { [weak self] _ in self.map { $0.setPositionMenu(open: !$0.isPositionMenuOpen) } }
        agentsButton.onClick = { [weak self] _ in
            guard let self else { return }
            self.closeMenus()
            self.onAgents?()
        }
        settingsButton.onClick = { [weak self] _ in
            guard let self else { return }
            if self.isSurfaceOpen { self.dismissSurface(animated: true); return }
            self.closeMenus()
            self.onSettings?(self.settingsButton)
        }
        hook(plusButton) { (PanelKitStrings.newTab, $0.shortcuts.newTab) }
        hook(counterButton) { _ in (PanelKitStrings.allTabs, "") }
        hook(splitButton) { $0.splitButton.isDown ? (PanelKitStrings.splitDown, $0.shortcuts.splitDown) : (PanelKitStrings.splitRight, $0.shortcuts.splitRight) }
        hook(positionButton) { (PanelKitStrings.positionAndSize, $0.shortcuts.position) }
        hook(agentsButton) { ($0.agentsLabel, $0.shortcuts.agents) }
        hook(settingsButton) { $0.isSurfaceOpen ? (PanelKitStrings.close, "esc") : (PanelKitStrings.settings, $0.shortcuts.settings) }

        tools.closedFrame = { [weak self] in
            guard let self else { return (.zero, 18) }
            return (self.fromTop(x: self.bounds.width - Self.inset - self.toolsWidth, y: Self.inset, width: self.toolsWidth, height: Self.bar), PanelMetrics.capsuleRadius)
        }
        tools.openFrame = { [weak self] size in
            guard let self else { return (.zero, 18) }
            return (self.fromTop(x: self.bounds.width - Self.inset - size.width, y: Self.inset, width: size.width, height: size.height),
                    max(8, self.sheetCornerRadius - Self.inset))
        }
        tools.onPaint = { [weak self] p, size in self?.layoutTools(p, size) }
        tools.onClosed = { [weak self] in self?.settingsButton.isActive = false }
        positions.closedFrame = { [weak self] in
            guard let self else { return (.zero, 15) }
            return (self.fromTop(x: self.bounds.width - Self.inset - 3 - 2 * Self.buttonWidth, y: Self.inset + 3, width: Self.buttonWidth, height: 30), 15)
        }
        positions.openFrame = { [weak self] size in
            guard let self else { return (.zero, 20) }
            return (self.fromTop(x: self.bounds.width - Self.inset - size.width, y: Self.inset + Self.bar + PanelMetrics.chromeGap, width: size.width, height: size.height), 20)
        }
        positions.onClosed = { [weak self] in self?.picker = nil }
        list.closedFrame = { [weak self] in (self?.counterGlass.frame ?? .zero, 18) }
        list.openFrame = { [weak self] size in
            guard let self else { return (.zero, 18) }
            let right = max(Self.inset + size.width, self.counterGlass.frame.maxX)
            return (self.fromTop(x: right - size.width, y: Self.inset + Self.bar + PanelMetrics.chromeGap, width: size.width, height: size.height), 18)
        }
        list.onClosed = { [weak self] in self?.tabList = nil }
    }

    private func hook(_ button: ChromeButton, _ tip: @escaping (ChromeView) -> (String, String)) {
        button.onHover = { [weak self, weak button] on in
            // ⌥ was already down when the pointer arrived at the tools.
            if on, let self, button !== self.plusButton, button !== self.counterButton, NSEvent.modifierFlags.contains(.option), self.onSplit != nil {
                self.optionTimer?.cancel()
                if !self.splitButton.isDown { self.splitButton.turn(down: true) }
            }
            guard let self, let button else { return }
            guard on else { self.tip.hide(); return }
            let (words, keys) = tip(self)
            self.showTip(words, keys: keys, under: self.convert(button.bounds, from: button))
        }
    }

    func hideTip() { tip.hide() }

    private func showTip(_ words: String, more: [String] = [], keys: String, under rect: CGRect) {
        // Under an open surface there is no room for a tip, and nothing to explain.
        guard !positions.isOpen, !list.isOpen, !card.isOpen, !tabStrip.isDragging else { return tip.hide() }
        tip.schedule(words, more: more, keys: keys, under: CGRect(x: rect.minX, y: bounds.height - Self.inset - Self.bar, width: rect.width, height: Self.bar))
    }

    // MARK: theme

    /// Light and dark, live.
    public func apply(dark: Bool) {
        isDark = dark
        refreshStyle()
    }

    /// Reads the accessibility settings again.
    public func refreshStyle() {
        style = ChromeStyle(dark: isDark)
        applyStyle()
    }

    private func applyStyle() {
        appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
        tabStrip.apply(style)
        for b in [plusButton, splitButton, positionButton, settingsButton, counterButton, agentsButton] as [ChromeButton] { b.apply(style) }
        for s in [tools, positions, list] { s.apply(style); s.paint() }
        tip.apply(style)
        card.apply(style)
        picker?.apply(style)
        if let tabList {
            self.tabList = nil
            let fresh = TabListView(style: style)
            fresh.onPick = tabList.onPick
            fresh.show(tabStrip.tabs, selected: tabStrip.selected)
            self.tabList = fresh
            if list.isOpen { list.open(fresh, size: CGSize(width: list.width.target, height: list.height.target)); motion.start() }
        }
        updateBadge()
    }

    // MARK: layout

    private var toolsWidth: CGFloat { 6 + CGFloat(2 + (onSplit == nil ? 0 : 1) + (onAgents == nil ? 0 : 1)) * Self.buttonWidth }

    /// A rectangle given from the top left corner, as the design counts.
    private func fromTop(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> CGRect {
        CGRect(x: x, y: bounds.height - y - height, width: width, height: height)
    }

    /// Room between the capsule's left edge and whatever is at the right.
    private var room: CGFloat {
        let free = bounds.width - Self.inset - PanelMetrics.chromeGap - Self.inset
        let beside = free - CGFloat(tools.width.target)
        // On a narrow panel the surface lies over the strip.
        return tools.isOpen && beside >= TabStripLayout.minimumRoom ? beside : free - toolsWidth
    }

    public override func layout() {
        super.layout()
        for g in [leftGroup, middleGroup, rightGroup] { g.frame = bounds; g.contentView?.frame = bounds }
        tip.frame = bounds
        overlay.frame = bounds
        let resized = bounds.size != lastSize
        lastSize = bounds.size
        if resized { fitSurfaces() }
        tabStrip.setRoom(room, animated: !resized)
        layoutLeft()
        for s in [tools, positions, list] { s.paint() }
        card.tabsMoved()
        paintSpacing()
    }

    private func layoutLeft() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let gap = PanelMetrics.chromeGap, width = CGFloat(tabStrip.capsuleWidth.value), c = CGFloat(tabStrip.counter.value)
        capsule.frame = fromTop(x: Self.inset, y: Self.inset, width: max(Self.bar, width), height: Self.bar)
        tabStrip.frame = capsule.frame
        let x = capsule.frame.maxX + gap, cw = lerp(36, TabStripLayout.counterWidth, clamp01(c))
        counterGlass.frame = fromTop(x: x, y: Self.inset, width: cw, height: Self.bar)
        counterGlass.alphaValue = clamp01(c * 1.4 - 0.2)
        counterGlass.isHidden = c < 0.02
        counterButton.frame = counterGlass.bounds
        plusGlass.frame = fromTop(x: x + c * (TabStripLayout.counterWidth + gap), y: Self.inset, width: Self.bar, height: Self.bar)
        plusButton.frame = plusGlass.bounds
        badge.frame = CGRect(x: counterGlass.frame.maxX - 12, y: counterGlass.frame.maxY - 12, width: 10, height: 10)
        badge.alphaValue = clamp01(c)
        CATransaction.commit()
        if list.isOpen, !motion.isRunning { list.paint() }
        card.tabsMoved()
    }

    private func layoutTools(_ p: CGFloat, _ size: CGSize) {
        let q = clamp01(p), y = size.height - Self.bar + 3, w = Self.buttonWidth
        settingsButton.frame = CGRect(x: size.width - lerp(3, 8, q) - w, y: size.height - lerp(33, 41, q), width: w, height: 30)
        positionButton.frame = CGRect(x: size.width - 3 - 2 * w, y: y, width: w, height: 30)
        splitButton.frame = CGRect(x: size.width - 3 - 3 * w, y: y, width: w, height: 30)
        splitButton.isHidden = onSplit == nil
        agentsButton.frame = CGRect(x: size.width - 3 - CGFloat(onSplit == nil ? 3 : 4) * w, y: y, width: w, height: 30)
        agentsButton.isHidden = onAgents == nil
        for b in [agentsButton, splitButton, positionButton] { b.alphaValue = clamp01(1 - q / 0.35) }
        settingsButton.closing = q
        // The close mark stays above the contents.
        if let content = tools.content, let top = tools.body.subviews.last, top !== settingsButton, content.superview === tools.body {
            tools.body.addSubview(settingsButton)
        }
    }

    /// While something grows out of a group, its glass still hangs on to the control like a drop; then it lets go.
    private func paintSpacing() {
        func pull(_ p: Double) -> CGFloat { p <= 0.001 || p >= 0.999 ? 0 : 26 * CGFloat(max(0, 1 - p)) }
        let right = pull(positions.progress.value), middle = pull(list.progress.value)
        if abs(rightGroup.spacing - right) > 0.2 || (right == 0 && rightGroup.spacing != 0) { rightGroup.spacing = right }
        if abs(middleGroup.spacing - middle) > 0.2 || (middle == 0 && middleGroup.spacing != 0) { middleGroup.spacing = middle }
    }

    /// Only the glass controls take clicks; everything else goes to the terminal below.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard !isHidden, alphaValue > 0 else { return nil }
        let p = convert(point, from: superview)
        for s in [card.surface, positions, tools, list] where !s.glass.isHidden && s.glass.frame.contains(p) { return s.body.hitTest(p) ?? s.glass }
        for g in [plusGlass, counterGlass] where !g.isHidden && g.alphaValue > 0.3 && g.frame.contains(p) { return g.hitTest(p) ?? g }
        return tabStrip.hitTest(p)
    }

    // MARK: tabs

    private func tabsChanged() {
        card.tabsMoved()
        counterButton.show(count: tabStrip.tabs.count, scale: window?.backingScaleFactor ?? 2)
        updateBadge()
        guard list.isOpen, let tabList else { return }
        if !tabStrip.layoutInfo.overflows { return setTabList(open: false) }
        tabList.show(tabStrip.tabs, selected: tabStrip.selected)
        list.open(tabList, size: listSize)
        motion.start()
    }

    private func updateBadge() {
        let state = tabStrip.hiddenAttention
        badge.isHidden = state == nil
        badge.color = state == .waiting ? style.orange : style.red
        badge.borderColor = NSColor(white: style.dark ? 0.12 : 0.97, alpha: 1)
        badge.borderWidth = 1.25
    }

    private var listSize: CGSize {
        CGSize(width: min(TabListView.width, bounds.width - 2 * Self.inset), height: min(bounds.height - 70, TabListView.height(tabStrip.tabs)))
    }

    /// The glass list of all tabs that grows out of the counter.
    public func setTabList(open: Bool) {
        tip.hide()
        guard open != list.isOpen else { return }
        counterButton.isActive = open
        if open {
            card.close()
            setPositionMenu(open: false)
            let view = tabList ?? TabListView(style: style)
            tabList = view
            view.onPick = { [weak self] index in
                self?.setTabList(open: false)
                self?.tabStrip.onSelect?(index)
            }
            view.show(tabStrip.tabs, selected: tabStrip.selected)
            list.open(view, size: listSize)
        } else {
            list.close()
        }
        motion.start()
    }

    // MARK: position

    private func previews() -> [PanelPreset: PositionPreview] {
        var out: [PanelPreset: PositionPreview] = [:]
        let screen = window?.screen ?? NSScreen.screens.first
        let g = screen.map { ScreenGeometry(screen: $0) }
        for p in PanelPreset.arrangements {
            out[p] = positionPreview?(p) ?? g.map {
                PositionPreview(screen: $0.frame, menuBarHeight: $0.menuBarHeight, notch: $0.notchRect, sheet: $0.sheetFrame(preset: p))
            }
        }
        return out
    }

    /// Three miniature screens that grow out of the position button. The menu stays open while positions are tried.
    public func setPositionMenu(open: Bool) {
        tip.hide()
        guard open != positions.isOpen else { return }
        positionButton.isActive = open
        if open {
            card.close()
            setTabList(open: false)
            let previews = previews()
            let view = PositionPicker(selected: preset, previews: previews, style: style)
            view.onPick = { [weak self] p in
                guard let self else { return }
                self.onPreset?(p)
                // Without an owner that moves the panel the choice still shows.
                if self.preset != p { self.preset = p }
            }
            picker = view
            positions.open(view, size: PositionPicker.size(for: previews[.ust]))
        } else {
            positions.close()
        }
        motion.start()
    }

    // MARK: the large surface

    /// The tools group grows into a large glass surface that shows `content` (settings). Calling it again with another
    /// size resizes it. Esc, the close mark or a click outside closes it.
    /// - Parameter size: wanted size; limited to the panel minus 8 pt on every side.
    public func presentSurface(_ content: NSView, size: CGSize, animated: Bool = true) {
        tip.hide()
        closeMenus()
        card.close()
        if !tools.isOpen { focusBefore = window?.firstResponder }
        wantedSize = size
        content.appearance = nil
        tools.open(content, size: fit(size))
        settingsButton.isActive = false
        tabStrip.setRoom(room, animated: animated)
        settle(animated)
    }

    public func dismissSurface(animated: Bool = true) {
        guard tools.isOpen else { return }
        tip.hide()
        // The keyboard goes back to where it was, unless it has already moved on.
        if let window, let now = window.firstResponder as? NSView, let content = tools.content, now.isDescendant(of: content) {
            window.makeFirstResponder(focusBefore)
        }
        focusBefore = nil
        tools.close()
        tabStrip.setRoom(room, animated: animated)
        settle(animated)
        onSurfaceDismissed?()
    }

    /// Where the open surface rests (or is headed), in this view's coordinates; nil while it is closed.
    public var surfaceFrame: CGRect? { tools.isOpen ? tools.openFrame(fit(wantedSize)).0 : nil }

    private var wantedSize = CGSize(width: ChromeView.surfaceWidth, height: 600)
    private func fit(_ size: CGSize) -> CGSize {
        CGSize(width: max(60, min(size.width, bounds.width - 2 * Self.inset)), height: max(60, min(size.height, bounds.height - 2 * Self.inset)))
    }

    private func fitSurfaces() {
        if tools.isOpen, let content = tools.content { tools.open(content, size: fit(wantedSize)); motion.start() }
        if list.isOpen, let tabList { list.open(tabList, size: listSize); motion.start() }
        if positions.isOpen { picker?.select(preset, previews: previews()) }
    }

    private func settle(_ animated: Bool) { if animated { motion.start() } else { motion.finish() } }

    /// Closes the position menu and the list, not the large surface.
    public func closeMenus() {
        tabStrip.endRename(keep: true)
        setPositionMenu(open: false)
        setTabList(open: false)
    }

    // MARK: keys and clicks outside

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
        }
    }

    /// true when the event was used up.
    private func handle(_ event: NSEvent) -> Bool {
        guard let window, event.window === window, window.isVisible else { return false }
        switch event.type {
        case .flagsChanged: optionChanged(event.modifierFlags); return false
        case .keyDown: optionTimer?.cancel(); return handleKey(event)
        case .keyUp: releaseKey(event); return false // the release goes on as before
        default:
            closeFor(click: convert(event.locationInWindow, from: nil))
            return false // the click still does what it was meant for
        }
    }

    private func closeFor(click p: CGPoint) {
        tip.hide()
        func inside(_ s: MorphSurface) -> Bool { s.glass.frame.contains(p) }
        func on(_ b: NSView) -> Bool { b.alphaValue > 0.3 && convert(b.bounds, from: b).contains(p) }
        if tabStrip.isRenaming, !tabStrip.isInName(convert(p, to: nil)) { tabStrip.endRename(keep: true) }
        card.closeFor(click: p)
        if positions.isOpen, !inside(positions), !on(positionButton) { setPositionMenu(open: false) }
        if list.isOpen, !inside(list), !on(counterButton) { setTabList(open: false) }
        if tools.isOpen, !inside(tools), mayDismissSurface?() ?? true { dismissSurface(animated: true) }
    }

    /// Esc closes what is open; the arrows and Return work in an open menu. Everything else stays with the terminal.
    public func handleKey(_ event: NSEvent) -> Bool {
        let plain = event.modifierFlags.intersection([.command, .control, .option]).isEmpty
        // A held Esc closes only what was on top at its first press (the owner, 2026-12-18: the language list, then the
        // settings went too as the key repeated). Its repeats close nothing. When that press found something of the chrome
        // open (it closed it, or the settings' own content or a tab's name took it), every repeat stays here, also after
        // nothing is open any more: the program never saw the press begin and gets none of its tail. A press that found
        // nothing open is the terminal's, repeats and all, as before.
        if event.keyCode == 53, event.isARepeat {
            if escapeSpent { return true }
            if plain { return holdsEscape }
        }
        if !event.isARepeat { escapeSpent = plain && event.keyCode == 53 && (holdsEscape || tabStrip.isRenaming) }
        // While a tab is being named, Esc belongs to the name field, also with a card open.
        if plain, event.keyCode == 53, !tabStrip.isRenaming, card.takeEscape() { return true }
        guard plain, isPositionMenuOpen || isTabListOpen || isSurfaceOpen else { return false }
        switch event.keyCode {
        case 53:
            if isPositionMenuOpen || isTabListOpen { closeMenus(); return true }
            guard mayDismissSurface?() ?? true else { return false }
            dismissSurface(animated: true)
            return true
        case 126, 125:
            guard isTabListOpen else { return false }
            tabList?.step(event.keyCode == 125 ? 1 : -1)
            return true
        case 123, 124:
            guard isPositionMenuOpen else { return false }
            picker?.step(event.keyCode == 124 ? 1 : -1)
            return true
        case 36, 76:
            if isTabListOpen { return tabList?.pickHighlighted() ?? false }
            if isPositionMenuOpen { setPositionMenu(open: false); return true }
            return false
        default: return false
        }
    }

    /// Something Esc would close is open: the pinned resource card, the position menu, the tab list or the large surface.
    /// A tab being named keeps its Esc.
    public var holdsEscape: Bool {
        !tabStrip.isRenaming && (card.holdsEscape || isPositionMenuOpen || isTabListOpen || isSurfaceOpen)
    }

    /// The key monitor's key-up side: Esc's release ends the press that `escapeSpent` belongs to. Nothing is taken.
    func releaseKey(_ event: NSEvent) {
        if event.keyCode == 53 { escapeSpent = false }
    }

    /// For tests: the Esc being held is swallowed to its end.
    var isEscapeSpent: Bool { escapeSpent }

    /// ⌥ turns the split icon: at once when the pointer is on the tools, otherwise only when ⌥ is held on its own for a
    /// moment. On a Turkish keyboard ⌥ is part of typing @ # { }, and the icon must not twitch along.
    private func optionChanged(_ flags: NSEvent.ModifierFlags) {
        optionTimer?.cancel()
        let on = flags.contains(.option)
        guard on, onSplit != nil else { setSplit(down: false); return }
        if splitButton.isHovered || positionButton.isHovered || settingsButton.isHovered { setSplit(down: true); return }
        optionTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(0.3))
            if !Task.isCancelled, NSEvent.modifierFlags.contains(.option) { self?.setSplit(down: true) }
        }
    }

    private func setSplit(down: Bool) {
        guard splitButton.isDown != down else { return }
        splitButton.turn(down: down)
        if splitButton.isHovered { splitButton.onHover?(true) }
    }

    // MARK: for tools

    /// Moves the hover of the chrome to a window point without a pointer, for captures. nil ends it.
    public func simulateHover(atWindowPoint point: CGPoint?, option: Bool = false) {
        let p = point.map { convert($0, from: nil) }
        func on(_ b: NSView) -> Bool { p.map { b.alphaValue > 0.3 && !b.isHiddenOrHasHiddenAncestor && convert(b.bounds, from: b).contains($0) } ?? false }
        for b in [plusButton, counterButton, agentsButton, splitButton, positionButton, settingsButton] as [ChromeButton] { b.setHovered(on(b)) }
        setSplit(down: option)
        picker?.hover(at: p.flatMap { self.picker?.convert($0, from: self) })
        tabList?.hover(at: p.flatMap { self.tabList?.convert($0, from: self) })
        let inStrip = p.map { capsule.frame.contains($0) } ?? false
        if let point, inStrip, let e = NSEvent.mouseEvent(with: .mouseMoved, location: point, modifierFlags: [], timestamp: 0, windowNumber: window?.windowNumber ?? 0,
                                                         context: nil, eventNumber: 0, clickCount: 0, pressure: 0) {
            tabStrip.mouseMoved(with: e)
        } else if let e = NSEvent.enterExitEvent(with: .mouseExited, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window?.windowNumber ?? 0,
                                                 context: nil, eventNumber: 0, trackingNumber: 0, userData: nil) {
            tabStrip.mouseExited(with: e)
        }
        card.simulateHover(at: p)
    }

    /// Shows the keyboard focus ring without a keyboard, for captures.
    public func simulateFocus(_ on: Bool) { ChromeFocus.override = on ? true : nil }

    public var debugState: [String: Any] {
        func r(_ f: CGRect) -> [Double] { [f.minX, bounds.height - f.maxY, f.width, f.height].map { (Double($0) * 10).rounded() / 10 } }
        return ["strip": tabStrip.debugState, "capsule": r(capsule.frame), "plus": r(plusGlass.frame), "counter": counterGlass.isHidden ? [] : r(counterGlass.frame),
                "tools": r(tools.glass.frame), "menu": positions.glass.isHidden ? [] : r(positions.glass.frame), "list": list.glass.isHidden ? [] : r(list.glass.frame),
                "surfaceOpen": isSurfaceOpen, "menuOpen": isPositionMenuOpen, "listOpen": isTabListOpen, "tip": tip.current ?? "-",
                "splitDown": splitButton.isDown, "agents": onAgents == nil ? "-" : isAgentsOpen ? "open" : "closed", "preset": preset.rawValue, "dark": isDark, "moving": motion.isRunning, "badge": !badge.isHidden, "card": card.debugState]
    }
}
