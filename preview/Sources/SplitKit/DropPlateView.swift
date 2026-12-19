import AppKit

/// Glass over the space a drop would take. It flows from target to target: the edge that leads goes first, so the plate
/// stretches towards the new place and gathers there.
final class DropPlateView: NSView {
    private(set) var target: DropTarget?
    private(set) var edges = GlideRect(.zero)
    private(set) var isShown = false

    private let glass = NSGlassEffectView()
    private let content = FlippedView()
    /// A soft light inside the glass that goes with the pointer.
    private let glow = CAGradientLayer()
    private let icon = NSImageView()
    private let caption = NSTextField(labelWithString: "")
    private var presence = Glide(0, response: 0.20, damping: 1, precision: 0.004)
    /// The plate turned into a pane and goes away without shrinking.
    private var isLanding = false
    private var labelOffset = Glide(0, response: 0.26, damping: 0.9)
    private var labelPulse = Glide(1, response: 0.24, damping: 0.62, precision: 0.002)
    private var glowX = Glide(0, response: 0.20, damping: 0.9), glowY = Glide(0, response: 0.20, damping: 0.9)
    private var style = SplitStyle()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        glass.style = .regular
        glass.cornerRadius = SplitStyle.plateRadius
        glass.contentView = content
        addSubview(glass)
        caption.font = .systemFont(ofSize: 13, weight: .semibold)
        caption.alignment = .center
        glow.type = .radial
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        content.wantsLayer = true
        content.layer?.masksToBounds = true
        content.layer?.cornerCurve = .continuous
        content.layer?.addSublayer(glow)
        content.addSubview(icon)
        content.addSubview(caption)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ style: SplitStyle) {
        self.style = style
        caption.textColor = style.label
        icon.contentTintColor = style.label
        // A breath of the theme's colour keeps the label readable over bright text.
        glass.tintColor = style.background.withAlphaComponent(style.isDark ? 0.18 : 0.14)
        let light = style.isDark ? 0.20 : 0.75
        glow.colors = [1, 0.62, 0.28, 0.07, 0].map { NSColor(white: 1, alpha: light * $0).cgColor }
        glow.locations = [0, 0.25, 0.5, 0.78, 1]
    }

    // MARK: -

    func show(_ new: DropTarget, tile: CGRect, label: String, pointer: CGPoint?, animated: Bool) {
        let place = tile.insetBy(dx: SplitStyle.plateInset, dy: SplitStyle.plateInset)
        if new != target || caption.stringValue != label {
            caption.stringValue = label
            icon.image = NSImage(systemSymbolName: new.symbolName, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 22, weight: .regular))
            caption.sizeToFit()
            if isShown, animated {
                labelPulse.jump(to: 0.86)
                labelPulse.animate(to: 1)
            }
        }
        target = new
        isLanding = false
        isHidden = false
        let light = pointer ?? CGPoint(x: place.midX, y: place.midY)
        if isShown, animated {
            glowX.animate(to: light.x)
            glowY.animate(to: light.y)
        } else {
            glowX.jump(to: light.x)
            glowY.jump(to: light.y)
        }
        // Out of the pointer's way: the dragged thing hangs just below it.
        var offset: CGFloat = 0
        if let pointer, abs(pointer.x - place.midX) < 130, abs(pointer.y + 22 - place.midY) < 76 {
            let hand = pointer.y + 22 - place.midY, room = max(0, place.height / 2 - 44)
            offset = min(room, max(-room, hand > 0 ? hand - 82 : hand + 82))
        }
        labelOffset.animate(to: offset)
        if !isShown {
            isShown = true
            // It opens from the edge it belongs to.
            var start = place.insetBy(dx: place.width * 0.10, dy: place.height * 0.10)
            switch new {
            case .pane(_, .left), .root(.left): start.origin.x = place.minX
            case .pane(_, .right), .root(.right): start.origin.x = place.maxX - start.width
            case .pane(_, .top), .root(.top): start.origin.y = place.minY
            case .pane(_, .bottom), .root(.bottom): start.origin.y = place.maxY - start.height
            case .swap: break
            }
            if presence.value < 0.05 { edges.jump(to: start) }
        }
        presence.animate(to: 1, response: 0.18)
        if animated {
            edges.flow(to: place, leading: 0.24, trailing: 0.38, damping: 0.82)
        } else {
            edges.jump(to: place)
            presence.jump(to: 1)
            labelOffset.jump(to: labelOffset.target)
        }
    }

    /// The drop happened: the plate goes on to the pane's place and dissolves into it.
    func land(on tile: CGRect, response: Double, damping: Double) {
        guard isShown else { return }
        isShown = false
        isLanding = true
        target = nil
        edges.animate(to: tile, response: response, damping: damping)
        presence.animate(to: 0, response: 0.30)
    }

    func vanish(animated: Bool) {
        target = nil
        guard isShown || presence.isLive else { return }
        if isShown, animated {
            edges.animate(to: edges.targetRect.insetBy(dx: edges.targetRect.width * 0.04, dy: edges.targetRect.height * 0.04), response: 0.3, damping: 1)
        }
        isShown = false
        if animated { presence.animate(to: 0, response: 0.20) } else { presence.jump(to: 0) }
    }

    func step(_ dt: Double) -> Bool {
        let a = edges.step(dt), b = presence.step(dt), c = labelOffset.step(dt), d = labelPulse.step(dt), e = glowX.step(dt), f = glowY.step(dt)
        return a || b || c || d || e || f
    }

    func apply(scale: CGFloat) {
        let shown = min(1, max(0, CGFloat(presence.value)))
        guard shown > 0.002 else {
            if !isHidden { isHidden = true }
            return
        }
        let rect = edges.rect.aligned(to: scale)
        if frame != rect { frame = rect }
        glass.frame = bounds
        content.frame = bounds
        glass.cornerRadius = min(SplitStyle.plateRadius, rect.width / 2, rect.height / 2)
        content.layer?.cornerRadius = glass.cornerRadius
        let reach = min(340, max(180, max(rect.width, rect.height) * 0.55))
        glow.frame = CGRect(x: CGFloat(glowX.value) - rect.minX - reach, y: CGFloat(glowY.value) - rect.minY - reach, width: 2 * reach, height: 2 * reach)
        alphaValue = shown
        let size = caption.frame.size, image = icon.image?.size ?? .zero, pulse = CGFloat(labelPulse.value)
        let height = image.height + 8 + size.height
        let middle = CGPoint(x: rect.width / 2, y: rect.height / 2 + CGFloat(labelOffset.value))
        icon.frame = CGRect(x: middle.x - image.width / 2, y: middle.y - height / 2, width: image.width, height: image.height).aligned(to: scale)
        caption.frame = CGRect(x: middle.x - size.width / 2, y: middle.y + height / 2 - size.height, width: size.width, height: size.height).aligned(to: scale)
        content.alphaValue = isLanding ? max(0, shown * 3 - 2) : min(1, max(0, 1 - (1 - pulse) * 4))
        caption.isHidden = rect.width < size.width + 16 || rect.height < height + 8
        icon.isHidden = caption.isHidden
    }
}
