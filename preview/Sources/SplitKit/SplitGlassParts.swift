import AppKit

@MainActor
private func makeGlass(radius: CGFloat) -> NSGlassEffectView {
    let glass = NSGlassEffectView()
    glass.style = .regular
    glass.cornerRadius = radius
    if #available(macOS 27.0, *) { glass.effectIsInteractive = true }
    return glass
}

/// The glass bead on a divider, under the pointer.
final class GripView: NSView {
    private let glass = makeGlass(radius: 5)
    private let content = FlippedView()
    private let mark = CALayer()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        glass.contentView = content
        content.layer?.addSublayer(mark)
        mark.cornerCurve = .continuous
        addSubview(glass)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: SplitStyle) { mark.backgroundColor = style.mark.cgColor }

    func arrange(standing: Bool) {
        glass.frame = bounds
        content.frame = bounds
        glass.cornerRadius = min(bounds.width, bounds.height) / 2
        let size = standing ? CGSize(width: 2, height: bounds.height * 0.42) : CGSize(width: bounds.width * 0.42, height: 2)
        mark.frame = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height)
        mark.cornerRadius = 1
    }
}

/// The handle at the top of a pane: a short bar that opens into a glass capsule when the pointer comes close.
final class HandleView: NSView {
    private let glass = makeGlass(radius: 9)
    private let content = FlippedView()
    private let bar = CALayer()
    private var dots: [CALayer] = []

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        glass.contentView = content
        addSubview(glass)
        layer?.addSublayer(bar)
        for _ in 0 ..< 6 {
            let dot = CALayer()
            dot.cornerRadius = 1.25
            content.layer?.addSublayer(dot)
            dots.append(dot)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: SplitStyle) {
        bar.backgroundColor = style.rest.cgColor
        dots.forEach { $0.backgroundColor = style.mark.cgColor }
    }

    /// Fully open.
    static let size = CGSize(width: 54, height: 17)

    func arrange(top: CGPoint, near: CGFloat, shown: CGFloat, isZoomed: Bool) {
        let open = max(0, near)
        let size = CGSize(width: 30 + 24 * open, height: 4 + 13 * open)
        // It rises 2 pt into its place as it comes; the place it can be taken from does not move (PaneChromeGeometry).
        frame = CGRect(x: top.x - size.width / 2, y: top.y + 3 - 1.5 * min(1, open) - 2 * (1 - shown), width: size.width, height: size.height)
        glass.frame = bounds
        content.frame = bounds
        glass.cornerRadius = size.height / 2
        glass.alphaValue = min(1, open * 1.6)
        bar.frame = bounds
        bar.cornerRadius = size.height / 2
        bar.opacity = Float(max(0, 1 - open * 2))
        let shownDots = Float(min(1, max(0, open * 2 - 0.8)))
        for (index, dot) in dots.enumerated() {
            let column = CGFloat(index % 3) - 1, row = CGFloat(index / 3) - 0.5
            dot.frame = CGRect(x: bounds.midX + column * 7 * open - 1.25, y: bounds.midY + row * 5 - 1.25, width: 2.5, height: 2.5)
            dot.opacity = shownDots
        }
    }
}

/// The close mark left of the open handle. It comes out of the handle and goes back into it.
final class PaneCloseView: NSView {
    private let glass = makeGlass(radius: 9)
    private let content = FlippedView()
    private let cross = CAShapeLayer()
    private var style = SplitStyle()
    var isLit = false { didSet { if isLit != oldValue { colour() } } }
    var isPressed = false { didSet { if isPressed != oldValue { colour() } } }

    static let side: CGFloat = 19
    private static let gap: CGFloat = 5
    /// From the middle of the handle to the middle of the mark.
    static let offset = HandleView.size.width / 2 + gap + side / 2

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Self.side, height: Self.side))
        wantsLayer = true
        glass.cornerRadius = Self.side / 2
        glass.contentView = content
        addSubview(glass)
        glass.frame = bounds
        content.frame = bounds
        let arm: CGFloat = 3.2, middle = Self.side / 2, path = CGMutablePath()
        for way in [CGFloat(1), -1] {
            path.move(to: CGPoint(x: middle - arm, y: middle - arm * way))
            path.addLine(to: CGPoint(x: middle + arm, y: middle + arm * way))
        }
        cross.path = path
        cross.fillColor = nil
        cross.lineWidth = 1.5
        cross.lineCap = .round
        cross.frame = bounds
        content.layer?.addSublayer(cross)
        content.layer?.cornerRadius = Self.side / 2
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: SplitStyle) {
        self.style = style
        colour()
    }

    private func colour() {
        cross.strokeColor = (isLit ? style.label : style.mark).cgColor
        content.layer?.backgroundColor = (isLit ? style.rest.withAlphaComponent(isPressed ? 0.45 : 0.28) : .clear).cgColor
    }

    /// `near` is how far the handle has opened.
    func arrange(top: CGPoint, near: CGFloat, shown: CGFloat) {
        let open = min(1, max(0, near))
        isHidden = open * shown < 0.02
        alphaValue = min(1, max(0, open * 1.8 - 0.8)) * shown
        // Level with the middle of the capsule.
        frame.origin = CGPoint(x: top.x - Self.offset * (0.55 + 0.45 * min(1, near)) - Self.side / 2, y: top.y + 1.5 + (HandleView.size.height - Self.side) / 2 - 2 * (1 - shown))
    }
}

/// What a zoomed tab hides: a small map of its panes. A click brings them back.
final class ZoomMapView: NSView {
    private let glass = makeGlass(radius: 8)
    private let content = FlippedView()
    private var tiles: [CALayer] = []
    private var style = SplitStyle()
    private var shares: [(rect: CGRect, isZoomed: Bool)] = []
    static let size = CGSize(width: 40, height: 27)

    init() {
        super.init(frame: CGRect(origin: .zero, size: Self.size))
        wantsLayer = true
        glass.contentView = content
        addSubview(glass)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: SplitStyle) {
        self.style = style
        colour()
    }

    /// The tree without its zoom, in shares of the whole.
    func show(_ tree: SplitTree) {
        let zoomed = tree.zoomed
        let layout = tree.layout(in: CGRect(x: 0, y: 0, width: 1000, height: 1000), minimum: .zero, scale: 1, expanding: nil)
        shares = tree.panes.compactMap { pane in layout.tiles[pane].map { (CGRect(x: $0.minX / 1000, y: $0.minY / 1000, width: $0.width / 1000, height: $0.height / 1000), pane == zoomed) } }
        while tiles.count > shares.count { tiles.removeLast().removeFromSuperlayer() }
        while tiles.count < shares.count {
            let new = CALayer()
            new.cornerCurve = .continuous
            content.layer?.addSublayer(new)
            tiles.append(new)
        }
        colour()
    }

    private func colour() {
        for (tile, share) in zip(tiles, shares) { tile.backgroundColor = (share.isZoomed ? style.label : style.rest).cgColor }
    }

    func arrange(corner: CGPoint, near: CGFloat) {
        let size = CGSize(width: Self.size.width + 6 * near, height: Self.size.height + 4 * near)
        frame = CGRect(x: corner.x - size.width, y: corner.y, width: size.width, height: size.height)
        glass.frame = bounds
        content.frame = bounds
        glass.cornerRadius = 8 + near
        let inner = bounds.insetBy(dx: 6, dy: 6), gap: CGFloat = 0.75
        for (tile, share) in zip(tiles, shares) {
            let rect = CGRect(x: inner.minX + share.rect.minX * inner.width, y: inner.minY + share.rect.minY * inner.height,
                              width: share.rect.width * inner.width, height: share.rect.height * inner.height).insetBy(dx: gap, dy: gap)
            tile.frame = rect
            tile.cornerRadius = min(2, rect.width / 2, rect.height / 2)
        }
    }
}

/// The pane in the user's hand: a glass capsule with its name.
final class PaneChipView: NSView {
    /// Last pointer position, in the coordinates of the controls.
    var pointer = CGPoint.zero
    private(set) var isLeaving = false

    private let glass = makeGlass(radius: 17)
    private let content = NSView()
    private let icon = NSImageView()
    private let caption: NSTextField
    private let size: CGSize
    private var x = Glide(0, response: 0.14, damping: 0.82), y = Glide(0, response: 0.14, damping: 0.82)
    private var grow = Glide(0.4, response: 0.28, damping: 0.68, precision: 0.002)
    private var shown = Glide(0, response: 0.16, damping: 1, precision: 0.004)

    init(title: String, style: SplitStyle) {
        caption = NSTextField(labelWithString: title)
        caption.font = .systemFont(ofSize: 12, weight: .medium)
        caption.textColor = style.label
        caption.lineBreakMode = .byTruncatingMiddle
        caption.sizeToFit()
        let width = min(180, caption.frame.width)
        size = CGSize(width: title.isEmpty ? 40 : 34 + width + 14, height: 34)
        super.init(frame: CGRect(origin: .zero, size: size))
        wantsLayer = true
        icon.image = NSImage(systemSymbolName: "apple.terminal", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 13, weight: .medium))
        icon.contentTintColor = style.label2
        icon.frame = CGRect(x: title.isEmpty ? 11 : 11, y: 8, width: 18, height: 18)
        caption.frame = CGRect(x: 34, y: (34 - caption.frame.height) / 2, width: width, height: caption.frame.height)
        content.addSubview(icon)
        if !title.isEmpty { content.addSubview(caption) }
        glass.contentView = content
        glass.frame = bounds
        content.frame = bounds
        addSubview(glass)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func start(at point: CGPoint, animated: Bool) {
        x.jump(to: point.x)
        y.jump(to: point.y)
        shown.animate(to: 1)
        grow.animate(to: 1)
        if !animated {
            grow.jump(to: 1)
            shown.jump(to: 1)
        }
        apply()
    }

    /// Hangs a little below the pointer, so that the hand does not cover the name.
    func follow(_ point: CGPoint) {
        guard !isLeaving else { return }
        // It never leaves the window, which ends a few points outside the sheet.
        let room = (superview?.bounds ?? .infinite).insetBy(dx: size.width / 2 + 20, dy: size.height / 2 + 20)
        x.animate(to: min(max(point.x, room.minX), room.maxX))
        y.animate(to: min(max(point.y - (superview?.isFlipped == true ? -22 : 22), room.minY), room.maxY))
    }

    func dissolve() {
        isLeaving = true
        shown.animate(to: 0, response: 0.14)
        grow.animate(to: 1.25, response: 0.30, damping: 1)
    }

    func fly(home point: CGPoint) {
        isLeaving = true
        x.animate(to: point.x, response: 0.30, damping: 0.85)
        y.animate(to: point.y, response: 0.30, damping: 0.85)
        grow.animate(to: 0.35, response: 0.34, damping: 1)
        shown.animate(to: 0, response: 0.42)
    }

    func step(_ dt: Double) -> Bool {
        let a = x.step(dt), b = y.step(dt), c = grow.step(dt), d = shown.step(dt)
        return a || b || c || d
    }

    func apply() {
        let factor = CGFloat(grow.value)
        alphaValue = min(1, max(0, CGFloat(shown.value)))
        frame = CGRect(x: x.value - size.width / 2, y: y.value - size.height / 2, width: size.width, height: size.height)
        layer?.transform = CATransform3DConcat(
            CATransform3DConcat(CATransform3DMakeTranslation(-size.width / 2, -size.height / 2, 0), CATransform3DMakeScale(factor, factor, 1)),
            CATransform3DMakeTranslation(size.width / 2, size.height / 2, 0))
    }
}
