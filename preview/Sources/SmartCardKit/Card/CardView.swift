import AppKit
import PanelKit

/// The note at the foot of the card (`.cap2`): a message and up to three buttons.
@MainActor
final class CardCapsule: NSView {
    let surface = GlassSurface()
    private let label = NSTextField(labelWithString: "")
    private(set) var buttons: [PillButton] = []
    private var style: CardStyle?
    private var still = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        surface.cornerRadius = 17
        surface.tintAlpha = 0.7
        addSubview(surface)
        label.font = .systemFont(ofSize: 12.5, weight: .medium)
        label.lineBreakMode = .byTruncatingTail
        addSubview(label)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    var message: String { label.stringValue }

    func apply(_ style: CardStyle, still: Bool) {
        self.style = style
        self.still = still
        surface.apply(style, still: still)
        label.textColor = style.label
        buttons.forEach { $0.style = style }
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = style.dark ? 0.35 : 0.16
        layer?.shadowRadius = 8
        layer?.shadowOffset = CGSize(width: 0, height: -2)
    }

    func set(_ text: String, buttons new: [PillButton]) {
        label.stringValue = text
        setAccessibilityLabel(text)
        buttons.forEach { $0.removeFromSuperview() }
        buttons = new
        for b in new {
            b.height = 24
            b.fontSize = 12
            b.style = style
            addSubview(b)
        }
        needsLayout = true
    }

    var preferredSize: CGSize {
        let w = ceil(label.attributedStringValue.size().width) + 6 + (buttons.isEmpty ? 28 : 14 + 8)
            + buttons.reduce(0) { $0 + $1.intrinsicContentSize.width + 6 }
        return CGSize(width: w, height: 34)
    }

    override func layout() {
        super.layout()
        surface.frame = bounds
        let lh = label.attributedStringValue.size().height
        // In a card narrower than the note the words give way, never the buttons.
        let words = buttons.isEmpty ? 28 : 14 + 8 + buttons.reduce(0) { $0 + $1.intrinsicContentSize.width + 6 }
        let lw = min(ceil(label.attributedStringValue.size().width) + 6, max(0, bounds.width - words))
        label.frame = CGRect(x: buttons.isEmpty ? (bounds.width - lw) / 2 : 14, y: (bounds.height - lh) / 2, width: lw, height: lh)
        var x = label.frame.maxX + 8
        for b in buttons {
            let w = b.intrinsicContentSize.width
            b.frame = CGRect(x: x, y: 5, width: w, height: 24)
            x += w + 6
        }
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: 17, cornerHeight: 17, transform: nil)
    }
}

/// The top of the card (`.hd`): what the file is and what can be done with it.
@MainActor
final class CardHeader: NSView {
    let icon = NSImageView()
    let name = NSTextField(labelWithString: "")
    let folder = NSTextField(labelWithString: "")
    private let dot = CALayer()
    private let badge = BadgeView()
    let pill = BadgeView()
    private(set) var actions: [NSView] = []
    var isDirty = false { didSet { dot.isHidden = !isDirty; needsLayout = true } }
    var line: String? { didSet { badge.text = line ?? ""; badge.isHidden = line == nil; needsLayout = true } }
    var status: String? { didSet { pill.text = status ?? ""; needsLayout = true } }
    private var style: CardStyle?
    private var symbol = "doc.text"

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        icon.imageScaling = .scaleProportionallyUpOrDown
        addSubview(icon)
        name.font = .systemFont(ofSize: 13.5, weight: .semibold)
        name.lineBreakMode = .byTruncatingMiddle
        folder.font = .systemFont(ofSize: 12)
        folder.lineBreakMode = .byTruncatingHead
        for f in [name, folder] { f.cell?.truncatesLastVisibleLine = true; addSubview(f) }
        dot.cornerRadius = 3.5
        dot.isHidden = true
        dot.actions = ["position": NSNull(), "bounds": NSNull(), "hidden": NSNull()]
        layer?.addSublayer(dot)
        badge.mono = true
        badge.isHidden = true
        addSubview(badge)
        pill.isHidden = true
        pill.height = 22
        addSubview(pill)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    /// Dragging the header (anywhere but its buttons) moves the card; window coordinates.
    var onDrag: ((CardGrip, CardDragPhase, NSPoint) -> Void)?
    private var moving = false

    /// The icon, the name, the folder and the empty glass are the header's own, so a drag on them moves the card; the
    /// buttons keep their clicks.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        guard let hit, hit !== self else { return hit }
        if actions.contains(where: { hit === $0 || hit.isDescendant(of: $0) }) { return hit }
        return self
    }

    override func mouseDown(with event: NSEvent) {
        moving = true
        onDrag?(.move, .began, event.locationInWindow)
    }

    override func mouseDragged(with event: NSEvent) {
        guard moving else { return }
        onDrag?(.move, .changed, event.locationInWindow)
    }

    override func mouseUp(with event: NSEvent) {
        guard moving else { return }
        moving = false
        onDrag?(.move, .ended, event.locationInWindow)
    }

    func set(symbol: String, name text: String, folder path: String) {
        self.symbol = symbol
        name.stringValue = text
        folder.stringValue = path
        paintIcon()
        needsLayout = true
    }

    func set(actions new: [NSView]) {
        actions.forEach { $0.removeFromSuperview() }
        actions = new
        new.forEach { addSubview($0) }
        apply()
        needsLayout = true
    }

    func apply(_ style: CardStyle) {
        self.style = style
        apply()
    }

    private func apply() {
        guard let style else { return }
        name.textColor = style.label
        folder.textColor = style.label3
        dot.backgroundColor = style.label.cgColor
        badge.style = style
        pill.style = style
        for a in actions {
            (a as? PillButton)?.style = style
            (a as? IconButton)?.style = style
            (a as? SegmentPill)?.style = style
        }
        paintIcon()
    }

    private func paintIcon() {
        guard let style else { return }
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .medium))?.tinted(style.mint)
    }

    /// The narrowest this header lays out without the name going under its buttons (`layout`): the icon, the name's least
    /// 40 points, room for the unsaved dot, the buttons as symbols and their gaps. The line badge, the folder and the keys
    /// pill give way.
    var leastWidth: CGFloat {
        let buttons = actions.reduce(CGFloat(0)) { $0 + (($1 as? any Shortening)?.shortWidth ?? $1.intrinsicContentSize.width) + 6 }
        return 15 + 18 + 10 + 40 + 15 + 4 + buttons + 10
    }

    /// The name is worth more than the words on the buttons: with less than this for it (or for all of it, when it is
    /// shorter), buttons shorten to their symbols, the last one first. The card never grows for them.
    static let nameRoom: CGFloat = 96

    /// True: at least one button is a symbol now.
    private func shorten() -> Bool {
        let words = actions.compactMap { $0 as? any Shortening }
        words.forEach { $0.isShort = false }
        let wanted = min(Self.nameRoom, ceil(name.intrinsicContentSize.width) + 6) + (isDirty ? 15 : 0)
        func room() -> CGFloat { bounds.width - 10 - actions.reduce(CGFloat(4)) { $0 + $1.intrinsicContentSize.width + 6 } - 43 }
        for b in words.reversed() where room() < wanted { b.isShort = true }
        return words.contains(where: \.isShort)
    }

    override func layout() {
        super.layout()
        let short = shorten()
        let h = bounds.height
        var right = bounds.width - 10
        for a in actions.reversed() {
            let s = a.intrinsicContentSize
            right -= s.width
            a.frame = CGRect(x: right, y: (h - s.height) / 2, width: s.width, height: s.height)
            right -= 6
        }
        right -= 4
        icon.frame = CGRect(x: 15, y: (h - 18) / 2, width: 18, height: 18)
        var x = icon.frame.maxX + 10
        let nameSize = name.intrinsicContentSize
        let nameWant = ceil(nameSize.width) + 6
        let dotW: CGFloat = isDirty ? 15 : 0
        let badgeW: CGFloat = badge.isHidden ? 0 : badge.intrinsicContentSize.width + 8
        // What gives way first when the header is narrow: the keys pill, then the folder, then the buttons' words
        // (`shorten`), then the line, then the name.
        let pillW: CGFloat = status == nil ? 0 : pill.intrinsicContentSize.width + 10
        let showPill = status != nil && !short && right - x - nameWant - 8 - dotW - badgeW - pillW >= 72
        pill.isHidden = !showPill
        if showPill {
            let w = pill.intrinsicContentSize.width
            right -= w
            pill.frame = CGRect(x: right, y: (h - 22) / 2, width: w, height: 22)
            right -= 10
        }
        let nameW = min(nameWant, max(40, right - x - dotW - (badge.isHidden ? 0 : 30)))
        name.frame = CGRect(x: x, y: (h - nameSize.height) / 2 - 0.5, width: nameW, height: ceil(nameSize.height))
        x = name.frame.maxX + 8
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if isDirty {
            dot.frame = CGRect(x: x, y: h / 2 - 3.5, width: 7, height: 7)
            x += 15
        }
        CATransaction.commit()
        if !badge.isHidden {
            let w = badge.intrinsicContentSize.width
            badge.frame = CGRect(x: x, y: (h - 20) / 2, width: w, height: 20)
            badge.alphaValue = x + w <= right ? 1 : 0
            x += w + 8
        }
        let fs = folder.intrinsicContentSize
        folder.frame = CGRect(x: x, y: (h - fs.height) / 2, width: max(0, right - x), height: ceil(fs.height))
        folder.isHidden = right - x < 36
    }
}

/// A small rounded label: the line badge (`.lb`) and the keys pill (`.ps.kz`).
@MainActor
final class BadgeView: NSView {
    var text = "" { didSet { invalidateIntrinsicContentSize(); needsDisplay = true } }
    var mono = false
    var height: CGFloat = 20
    var style: CardStyle? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    private var font: NSFont { mono ? (style?.mono(12) ?? .monospacedSystemFont(ofSize: 12, weight: .regular)) : .systemFont(ofSize: 12, weight: .medium) }
    override var intrinsicContentSize: NSSize {
        NSSize(width: ceil((text as NSString).size(withAttributes: [.font: font]).width) + (mono ? 12 : 18), height: height)
    }
    override func draw(_: NSRect) {
        guard let style else { return }
        style.fill.setFill()
        let r = mono ? 6 : bounds.height / 2
        NSBezierPath(roundedRect: bounds, xRadius: r, yRadius: r).fill()
        let t = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: style.label2])
        t.draw(at: CGPoint(x: (bounds.width - t.size().width) / 2, y: (bounds.height - t.size().height) / 2))
    }
}

/// The card: glass with a header, the theme's colour below it, and a note at its foot. Grows out of the mention.
@MainActor
final class SmartCardView: NSView {
    let surface = GlassSurface()
    let header = CardHeader()
    let bodyHost = NSView()
    let capsule = CardCapsule()
    let ring = KeyRing()
    /// The edges and corners that resize the card; above everything but the ring.
    let grips = CardGrips()
    private(set) var body: (any CardBody)?
    private(set) var style: CardStyle
    var still = false { didSet { if still != oldValue { apply(style) } } }
    /// The card has the keys: a stronger shadow and a thin ring, as design B's `#card.key`.
    var hasKeys = false { didSet { if hasKeys != oldValue { paintKeys() } } }
    var allowsKeys = true
    static let headerHeight: CGFloat = 50
    static let inset: CGFloat = 6
    static let radius: CGFloat = 20

    init(style: CardStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
        surface.cornerRadius = Self.radius
        addSubview(surface)
        addSubview(header)
        bodyHost.wantsLayer = true
        bodyHost.layer?.masksToBounds = true
        bodyHost.layer?.cornerCurve = .continuous
        bodyHost.layer?.cornerRadius = PanelMetrics.concentric(Self.radius, inset: Self.inset, height: 400)
        addSubview(bodyHost)
        capsule.isHidden = true
        addSubview(capsule)
        ring.cornerRadius = Self.radius
        // The grips draw nothing and the ring takes no pointer: the grips go just under the ring, which stays last, above
        // the glass, the body and the note.
        addSubview(grips)
        grips.onMove = { [weak self] in self?.body?.pointerMoved() }
        // Last, so it stays above the glass, the body and the note.
        addSubview(ring)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        apply(style)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override var acceptsFirstResponder: Bool { allowsKeys }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    /// Just beyond the card its rim still takes the pointer (`CardGrips.outside`, where the presenter allows it).
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard !frame.contains(point), let superview else { return super.hitTest(point) }
        return grips.grip(at: grips.convert(point, from: superview)) != nil ? grips : nil
    }

    /// Keys reach here only when the card holds the focus and nothing inside it took them; the presenter decides.
    var onKey: ((NSEvent) -> Bool)?
    override func keyDown(with event: NSEvent) {
        if onKey?(event) != true { super.keyDown(with: event) }
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .arrow)
    }

    func apply(_ style: CardStyle) {
        self.style = style
        surface.tintAlpha = 0.62
        surface.apply(style, still: still)
        header.apply(style)
        bodyHost.layer?.backgroundColor = NSColor(hex: style.theme.background, alpha: still || CardAccessibility.reduceTransparency ? 1 : 0.94).cgColor
        capsule.apply(style, still: still)
        body?.apply(style)
        paintKeys()
    }

    private func paintKeys() {
        guard let layer else { return }
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowOpacity = hasKeys ? style.shadowAlpha : style.shadowAlpha * 0.78
        layer.shadowRadius = hasKeys ? 25 : 22
        layer.shadowOffset = CGSize(width: 0, height: hasKeys ? -18 : -16)
        ring.color = KeyRing.color(keys: hasKeys, style)
    }

    func set(body new: any CardBody) {
        body?.close()
        body?.removeFromSuperview()
        body = new
        new.apply(style)
        bodyHost.addSubview(new)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        surface.frame = bounds
        ring.frame = bounds
        if grips.frame != bounds {
            grips.frame = bounds
            window?.invalidateCursorRects(for: grips)
        }
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: Self.radius, cornerHeight: Self.radius, transform: nil)
        header.frame = CGRect(x: 0, y: 0, width: bounds.width, height: Self.headerHeight)
        let b = CGRect(x: Self.inset, y: Self.headerHeight, width: bounds.width - 2 * Self.inset, height: max(0, bounds.height - Self.headerHeight - Self.inset))
        bodyHost.frame = b
        bodyHost.layer?.cornerRadius = PanelMetrics.concentric(Self.radius, inset: Self.inset, height: b.height)
        body?.frame = bodyHost.bounds
        if !capsule.isHidden {
            let s = capsule.preferredSize
            let w = min(s.width, bounds.width - 24)
            capsule.frame = CGRect(x: (bounds.width - w) / 2, y: bounds.height - 16 - s.height, width: w, height: s.height)
        }
        CATransaction.commit()
    }

    // MARK: the note at the foot

    private var capsuleTimer: DispatchWorkItem?

    /// A note; without buttons it goes by itself after a moment.
    func note(_ text: String, buttons: [PillButton] = [], for seconds: TimeInterval = 2.4) {
        capsuleTimer?.cancel()
        capsule.set(text, buttons: buttons)
        capsule.apply(style, still: still)
        let wasHidden = capsule.isHidden
        capsule.isHidden = false
        needsLayout = true
        layoutSubtreeIfNeeded()
        if wasHidden, !CardAccessibility.reduceMotion {
            let a = CASpringAnimation(perceptualDuration: 0.3, bounce: 0.18)
            a.keyPath = "transform.translation.y"
            a.fromValue = -10
            a.toValue = 0
            a.duration = a.settlingDuration
            capsule.layer?.add(a, forKey: "rise")
        }
        if wasHidden {
            let f = CABasicAnimation(keyPath: "opacity")
            f.fromValue = 0
            f.toValue = 1
            f.duration = 0.18
            capsule.layer?.add(f, forKey: "fade")
        }
        guard buttons.isEmpty else { return }
        let work = DispatchWorkItem { [weak self] in self?.hideNote() }
        capsuleTimer = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    func hideNote() {
        capsuleTimer?.cancel()
        capsuleTimer = nil
        guard !capsule.isHidden else { return }
        capsule.isHidden = true
    }

    var noteText: String? { capsule.isHidden ? nil : capsule.message }
    var noteButtons: [PillButton] { capsule.isHidden ? [] : capsule.buttons }
}
