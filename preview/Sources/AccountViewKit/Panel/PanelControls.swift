import AccountKit
import AppKit

/// The panel's own glass: the system's Liquid Glass on screen, a solid body with Reduce Transparency, and a drawn stand-in
/// with the same light and rim for pictures made without a screen (the system draws glass only on screen).
@MainActor
final class PanelGlass: NSView {
    enum Mode: Equatable { case glass, solid, still }
    private var glass: NSGlassEffectView?
    private let body = CALayer(), shine = CAGradientLayer()
    private(set) var mode: Mode = .still
    /// The panels' corner radius (Zembil's own menu bar panel reads it through `PanelLook.radius`).
    static let standardRadius: CGFloat = 22
    var radius: CGFloat = PanelGlass.standardRadius { didSet { needsLayout = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for l in [body, shine] as [CALayer] {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull(), "cornerRadius": NSNull()]
            l.cornerCurve = .continuous
            layer?.addSublayer(l)
        }
        shine.startPoint = CGPoint(x: 0.5, y: 0)
        shine.endPoint = CGPoint(x: 0.5, y: 0.35)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    func apply(_ style: AccountStyle, still: Bool) {
        let m: Mode = still ? .still : style.reducedTransparency ? .solid : .glass
        if m != mode || (m == .glass && glass == nil) {
            mode = m
            glass?.removeFromSuperview()
            glass = nil
            if m == .glass {
                let g = NSGlassEffectView()
                g.style = .regular
                g.cornerRadius = radius
                g.frame = bounds
                g.autoresizingMask = [.width, .height]
                addSubview(g, positioned: .below, relativeTo: nil)
                glass = g
            }
        }
        let bg = NSColor(hex: style.theme.background)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        switch mode {
        case .glass:
            glass?.tintColor = bg.withAlphaComponent(style.dark ? 0.42 : 0.3)
            body.backgroundColor = nil
            body.borderWidth = 0
            shine.isHidden = true
        case .solid:
            body.backgroundColor = (bg.blended(withFraction: style.dark ? 0.06 : 0.02, of: style.dark ? .white : .black) ?? bg).cgColor
            body.borderWidth = style.increasedContrast ? 1.5 : 1
            body.borderColor = style.rim.cgColor
            shine.isHidden = true
        case .still:
            body.backgroundColor = (style.dark ? NSColor(srgbRed: 0.13, green: 0.135, blue: 0.15, alpha: 0.96)
                : NSColor(srgbRed: 0.975, green: 0.975, blue: 0.98, alpha: 0.95)).cgColor
            body.borderWidth = style.increasedContrast ? 1.5 : 1
            body.borderColor = style.rim.cgColor
            shine.isHidden = style.increasedContrast
            shine.colors = [NSColor(white: 1, alpha: style.dark ? 0.08 : 0.5).cgColor, NSColor(white: 1, alpha: 0).cgColor]
        }
        CATransaction.commit()
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body.frame = bounds
        body.cornerRadius = radius
        shine.frame = bounds
        shine.cornerRadius = radius
        CATransaction.commit()
        glass?.cornerRadius = radius
    }
}

/// A small word in a capsule: a card's state, a plan.
@MainActor
final class Chip: NSView {
    enum Tone: Equatable { case quiet, accent, warning, full }
    private let plate = CALayer()
    private let label = Label(font: AccountStyle.chip)
    private(set) var tone = Tone.quiet
    var style: AccountStyle { didSet { restyle() } }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate)
        addSubview(label)
        label.alignment = .center
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    var text: String { label.stringValue }

    func set(_ text: String, tone: Tone) {
        label.stringValue = text
        self.tone = tone
        isHidden = text.isEmpty
        restyle()
        invalidateIntrinsicContentSize()
    }

    override var intrinsicContentSize: NSSize { NSSize(width: ceil(label.fittingWidth + 10), height: 17) }

    /// A chip's width for a text, as `intrinsicContentSize` gives it.
    static func width(of text: String) -> CGFloat {
        ceil(ceil((text as NSString).size(withAttributes: [.font: AccountStyle.chip]).width) + 5 + 10)
    }

    private func restyle() {
        let s = style
        let tint: NSColor? = switch tone {
        case .quiet: nil
        case .accent: s.accent
        case .warning: s.warning
        case .full: s.dark ? NSColor(hex: 0xFF7A6B) : NSColor(hex: 0xC23A2C)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.backgroundColor = (tint?.withAlphaComponent(s.dark ? 0.18 : 0.13) ?? s.track).cgColor
        plate.borderColor = (tint?.withAlphaComponent(s.increasedContrast ? 0.9 : 0.35) ?? s.hairline).cgColor
        plate.borderWidth = s.increasedContrast ? 1 : 0.5
        CATransaction.commit()
        label.textColor = tint ?? s.label2
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.frame = bounds
        plate.cornerRadius = bounds.height / 2
        CATransaction.commit()
        let h = ceil(label.intrinsicContentSize.height)
        label.frame = CGRect(x: 2, y: (bounds.height - h) / 2, width: bounds.width - 4, height: h)
    }
}

/// A row that opens and closes a part: a word and a chevron that turns. Tab reaches it and Return or Space presses it;
/// a click never gives it the focus.
@MainActor
final class Disclosure: FocusableControl {
    private let label: Label
    private let chevron = CAShapeLayer()
    private(set) var isOpen = false
    var onToggle: ((Bool) -> Void)?
    var style: AccountStyle { didSet { restyle() } }
    /// Leads to another page instead of opening a part: the chevron stays pointing on, and a press says `onToggle(true)`.
    var navigates = false { didSet { setAccessibilityRole(navigates ? .button : .disclosureTriangle) } }

    init(_ text: String, style: AccountStyle) {
        self.style = style
        label = Label(text, font: AccountStyle.small)
        super.init(frame: .zero)
        wantsLayer = true
        addSubview(label)
        layer?.addSublayer(chevron)
        chevron.fillColor = nil
        chevron.lineWidth = 1.6
        chevron.lineCap = .round
        chevron.lineJoin = .round
        setAccessibilityElement(true)
        setAccessibilityRole(.disclosureTriangle)
        setAccessibilityLabel(text)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { !KeyboardFocus.isClicking }
    override var focusRingShape: NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: -3, y: 0, width: min(bounds.width, fittingWidth) + 4, height: bounds.height), xRadius: 6, yRadius: 6)
    }

    var fittingWidth: CGFloat { label.fittingWidth + 18 }

    func set(open: Bool, animated: Bool) {
        isOpen = open
        setAccessibilityValue(open ? 1 : 0)
        Spring.set(chevron, "transform.rotation.z", to: open ? CGFloat.pi / 2 : 0, animated: animated, reduced: style.reducedMotion, damping: 22, stiffness: 320)
    }

    private func restyle() {
        label.textColor = style.accent
        chevron.strokeColor = style.accent.cgColor
    }

    override func layout() {
        super.layout()
        let h = ceil(label.intrinsicContentSize.height)
        label.frame = CGRect(x: 0, y: (bounds.height - h) / 2, width: label.fittingWidth, height: h)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        chevron.bounds = CGRect(x: 0, y: 0, width: 8, height: 8)
        chevron.position = CGPoint(x: label.frame.maxX + 6, y: bounds.midY)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 2.5, y: 1))
        p.addLine(to: CGPoint(x: 5.5, y: 4))
        p.addLine(to: CGPoint(x: 2.5, y: 7))
        chevron.path = p
        CATransaction.commit()
    }

    override func mouseDown(with event: NSEvent) {
        clickedForFocus()
        toggle()
    }
    override func accessibilityPerformPress() -> Bool { toggle(); return true }
    /// Return, Enter or Space while it has the focus: once per press.
    override func keyDown(with event: NSEvent) {
        guard [36, 76, 49].contains(event.keyCode) else { return super.keyDown(with: event) }
        if !event.isARepeat { toggle() }
    }

    private func toggle() {
        if navigates {
            onToggle?(true)
            return
        }
        set(open: !isOpen, animated: true)
        onToggle?(isOpen)
    }
}

/// A few choices in a glass well; a lens slides on a spring to the chosen one and can be carried. Arrows move it while the
/// panel holds the keyboard.
@MainActor
final class GlassSegments: FocusableControl {
    private let well = CALayer(), lens = CALayer()
    private var labels: [Label] = []
    private(set) var selected = 0
    private var pressed: CGFloat?
    var onChange: ((Int) -> Void)?
    var style: AccountStyle { didSet { restyle() } }
    var title = "" { didSet { setAccessibilityLabel(title) } }
    static let height: CGFloat = 28

    init(_ choices: [String], style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(well)
        layer?.addSublayer(lens)
        lens.shadowColor = NSColor.black.cgColor
        lens.shadowOffset = CGSize(width: 0, height: -1)
        lens.shadowRadius = 3
        setChoices(choices)
        setAccessibilityElement(true)
        setAccessibilityRole(.radioGroup)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { true }
    /// The panel takes the keyboard when a choice is clicked, so the arrows move it and Esc closes.
    override var needsPanelToBecomeKey: Bool { true }

    var choices: [String] { labels.map(\.stringValue) }

    func setChoices(_ choices: [String]) {
        if choices.count != labels.count {
            labels.forEach { $0.removeFromSuperview() }
            labels = choices.map { _ in
                let l = Label(font: NSFont.systemFont(ofSize: 11.5, weight: .medium))
                l.alignment = .center
                addSubview(l)
                return l
            }
        }
        for (l, c) in zip(labels, choices) { l.stringValue = c }
        selected = min(selected, max(0, choices.count - 1))
        needsLayout = true
        restyle()
    }

    func select(_ index: Int, animated: Bool) {
        guard labels.indices.contains(index) else { return }
        selected = index
        placeLens(animated: animated)
        restyle()
    }

    /// Slots as wide as their words plus an even share of what is left; the words shrink together (to 80 %) only when
    /// they do not fit.
    func slots(width w: CGFloat) -> [CGRect] {
        let inset: CGFloat = 2
        let words = labels.map { $0.fittingWidth + 8 }
        let total = words.reduce(0, +), room = w - 2 * inset
        let share = max(0, (room - total) / CGFloat(max(1, words.count)))
        let scale = total > room ? room / total : 1
        var x = inset
        return words.map { word in
            let width = word * scale + share
            defer { x += width }
            return CGRect(x: x, y: inset, width: width, height: Self.height - 2 * inset)
        }
    }

    /// A comfortable width for the choices: each word with room around it, for a row that shares its line with a caption.
    var fittingWidth: CGFloat { ceil(labels.map { $0.fittingWidth + 20 }.reduce(0, +) + 4) }

    /// The words' scale when they do not fit at full size (1 when they do).
    func scale(width w: CGFloat) -> CGFloat {
        let total = labels.map { $0.fittingWidth + 8 }.reduce(0, +)
        return min(1, max(0.8, (w - 4) / max(1, total)))
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        well.frame = bounds
        well.cornerRadius = bounds.height / 2
        CATransaction.commit()
        let slots = slots(width: bounds.width)
        let scale = scale(width: bounds.width)
        for (l, slot) in zip(labels, slots) {
            l.font = NSFont.systemFont(ofSize: 11.5 * scale, weight: .medium)
            let h = ceil(l.intrinsicContentSize.height)
            l.frame = CGRect(x: slot.minX, y: (bounds.height - h) / 2, width: slot.width, height: h)
        }
        placeLens(animated: false)
    }

    private func placeLens(animated: Bool) {
        let slots = slots(width: bounds.width)
        guard slots.indices.contains(selected) else { return }
        var target = slots[selected]
        if let pressed {
            target.origin.x = min(max(slots.first!.minX, pressed - target.width / 2), slots.last!.maxX - target.width)
        }
        lens.cornerRadius = target.height / 2
        Spring.set(lens, "bounds", to: NSValue(rect: CGRect(origin: .zero, size: target.size)), animated: animated, reduced: style.reducedMotion,
                   damping: 24, stiffness: 300)
        Spring.set(lens, "position", to: NSValue(point: CGPoint(x: target.midX, y: target.midY)), animated: animated, reduced: style.reducedMotion,
                   damping: 24, stiffness: 300)
    }

    private func restyle() {
        let s = style
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        well.backgroundColor = s.track.cgColor
        well.borderColor = s.hairline.cgColor
        well.borderWidth = s.increasedContrast ? 1 : 0.5
        lens.backgroundColor = (s.reducedTransparency ? (s.dark ? NSColor(white: 0.32, alpha: 1) : .white) : NSColor(white: 1, alpha: s.dark ? 0.2 : 0.92)).cgColor
        lens.borderColor = (s.increasedContrast ? s.accent : NSColor(white: 1, alpha: s.dark ? 0.25 : 0.9)).cgColor
        lens.borderWidth = s.increasedContrast ? 1.5 : 0.5
        lens.shadowOpacity = s.dark ? 0.35 : 0.14
        CATransaction.commit()
        for (i, l) in labels.enumerated() { l.textColor = i == selected ? s.label : s.label2 }
        setAccessibilityValue(labels.indices.contains(selected) ? labels[selected].stringValue : "")
    }

    private func index(at x: CGFloat) -> Int {
        let slots = slots(width: bounds.width)
        return slots.firstIndex { x < $0.maxX } ?? max(0, slots.count - 1)
    }

    override func mouseDown(with event: NSEvent) {
        clickedForFocus()
        pressed = convert(event.locationInWindow, from: nil).x
        placeLens(animated: true)
    }

    override func mouseDragged(with event: NSEvent) {
        pressed = convert(event.locationInWindow, from: nil).x
        placeLens(animated: false)
    }

    override func mouseUp(with event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x
        pressed = nil
        choose(index(at: x))
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: choose(max(0, selected - 1))
        case 124: choose(min(labels.count - 1, selected + 1))
        default: super.keyDown(with: event)
        }
    }

    func choose(_ i: Int) {
        let changed = i != selected
        select(i, animated: true)
        if changed { onChange?(i) }
    }

    // VoiceOver: one radio button per choice.
    override func accessibilityChildren() -> [Any]? {
        let slots = slots(width: bounds.width)
        return labels.indices.map { i in
            let e = SegmentElement(index: i, owner: self)
            e.setAccessibilityLabel(labels[i].stringValue)
            e.setAccessibilityRole(.radioButton)
            e.setAccessibilityValue(i == selected ? 1 : 0)
            e.setAccessibilityParent(self)
            e.setAccessibilityFrameInParentSpace(slots[i])
            return e
        }
    }
}

@MainActor
final class SegmentElement: NSAccessibilityElement {
    let index: Int
    weak var owner: GlassSegments?
    init(index: Int, owner: GlassSegments) {
        self.index = index
        self.owner = owner
        super.init()
    }

    override func accessibilityPerformPress() -> Bool {
        owner?.choose(index)
        return true
    }
}

/// The place of an account in the priority order and the grip to carry it: a number on a disc over six dots.
@MainActor
final class PriorityGrip: NSView {
    private let disc = CALayer()
    private let number = Label(font: NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .bold))
    private var dots: [CALayer] = []
    var style: AccountStyle { didSet { restyle() } }
    var isActive = false { didSet { restyle() } }
    /// The six dots under the number; the active account's single line shows the number alone.
    var showsDots = true { didSet { for d in dots { d.isHidden = !showsDots } } }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: NSRect(x: 0, y: 0, width: 20, height: 44))
        wantsLayer = true
        layer?.addSublayer(disc)
        number.alignment = .center
        addSubview(number)
        dots = (0 ..< 6).map { _ in
            let d = CALayer()
            d.cornerRadius = 1.1
            layer?.addSublayer(d)
            return d
        }
        setAccessibilityElement(false)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    func set(_ n: Int) { number.stringValue = String(n) }
    /// The number shown (tests).
    var text: String { number.stringValue }

    private func restyle() {
        let s = style
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.backgroundColor = (isActive ? s.accent.withAlphaComponent(s.dark ? 0.22 : 0.14) : s.track).cgColor
        disc.borderColor = (isActive ? s.accent.withAlphaComponent(0.6) : s.hairline).cgColor
        disc.borderWidth = s.increasedContrast ? 1 : 0.5
        for d in dots { d.backgroundColor = s.label3.cgColor }
        CATransaction.commit()
        number.textColor = isActive ? s.accent : s.label2
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.frame = CGRect(x: (bounds.width - 18) / 2, y: 0, width: 18, height: 18)
        disc.cornerRadius = 9
        for (i, d) in dots.enumerated() {
            let col = CGFloat(i % 2), row = CGFloat(i / 2)
            d.frame = CGRect(x: bounds.midX - 3.6 + col * 5, y: 25 + row * 5, width: 2.2, height: 2.2)
        }
        CATransaction.commit()
        let h = ceil(number.intrinsicContentSize.height)
        number.frame = CGRect(x: (bounds.width - 18) / 2, y: (18 - h) / 2, width: 18, height: h)
    }
}

/// The glyph of the menu bar item, at any size, in the panel's own colours (the header).
@MainActor
final class GlyphView: NSView {
    var fill: Double? { didSet { needsDisplay = true } }
    var color: NSColor = .labelColor { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        MenuBarArt.glyph(in: bounds, fill: fill, ink: color)
    }
}
