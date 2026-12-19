import AppKit

/// What appears above the terminal while a tab or a pane is in the hand: a glass shelf with the presets. The cell under the
/// pointer is where the thing in the hand goes; its real place lights up in the terminal. It takes no events itself.
@MainActor
public final class PresetShelfView: NSView {
    public struct Place: Equatable {
        public var preset: SplitPreset
        public var cell: Int
    }

    /// Where a drop would go right now.
    public private(set) var place: Place?
    public private(set) var isShown = false

    private let glass = NSGlassEffectView()
    private let board = FlippedView()
    private let caption = NSTextField(labelWithString: "")
    private let thumbs = SplitPreset.allCases.map { PresetThumb($0) }
    /// The cells of the preset at their real size; they flow from one preset to the next.
    private let ghosts = (0 ..< (SplitPreset.allCases.map(\.cells).max() ?? 0)).map { _ in CALayer() }
    private let ghostRoot = FlippedView()
    private var rooms: [SplitPreset: Bool] = [:]
    private var style = SplitStyle()
    private var resting = CGRect.zero

    private static let pad = CGSize(width: 14, height: 11)
    private static let captionHeight: CGFloat = 16

    public init() {
        super.init(frame: .zero)
        ghostRoot.wantsLayer = true
        addSubview(ghostRoot)
        for ghost in ghosts {
            ghost.cornerCurve = .continuous
            ghost.cornerRadius = 14
            ghost.opacity = 0
            ghostRoot.layer?.addSublayer(ghost)
        }
        glass.style = .regular
        glass.cornerRadius = 20
        glass.contentView = board
        glass.alphaValue = 0
        addSubview(glass)
        board.wantsLayer = true
        thumbs.forEach { board.layer?.addSublayer($0.layer) }
        caption.font = .systemFont(ofSize: 11.5, weight: .medium)
        caption.alignment = .center
        board.addSubview(caption)
        isHidden = true
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override public var isFlipped: Bool { true }
    override public func hitTest(_: NSPoint) -> NSView? { nil }

    /// Lays itself over the terminal area of `host`. It must already be in the same window.
    public func appear(over host: SplitHostView) {
        guard let superview else { return }
        style = host.style
        frame = superview.convert(host.area, from: host)
        ghostRoot.frame = bounds
        let wide = bounds.width >= 760, size = wide ? CGSize(width: 66, height: 42) : CGSize(width: 50, height: 32), gap: CGFloat = wide ? 14 : 10
        let count = CGFloat(thumbs.count)
        resting = CGRect(x: 0, y: 12, width: count * size.width + (count - 1) * gap + 2 * Self.pad.width, height: size.height + Self.captionHeight + 5 + 2 * Self.pad.height)
        resting.origin.x = ((bounds.width - resting.width) / 2).rounded()
        guard resting.width <= bounds.width - 16, resting.height <= bounds.height - 40 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (index, thumb) in thumbs.enumerated() {
            rooms[thumb.preset] = host.hasRoom(for: thumb.preset)
            thumb.look = style
            thumb.layer.opacity = rooms[thumb.preset] == true ? 1 : 0.35
            thumb.layer.transform = CATransform3DIdentity
            thumb.frame = CGRect(x: Self.pad.width + CGFloat(index) * (size.width + gap), y: Self.pad.height, width: size.width, height: size.height)
        }
        for ghost in ghosts {
            ghost.backgroundColor = style.rest.withAlphaComponent(style.isDark ? 0.06 : 0.05).cgColor
            ghost.borderColor = style.rest.cgColor
            ghost.borderWidth = 1
        }
        CATransaction.commit()
        caption.frame = CGRect(x: 8, y: Self.pad.height + size.height + 5, width: resting.width - 16, height: Self.captionHeight)
        caption.textColor = style.label2
        caption.stringValue = Self.hint
        glass.tintColor = style.background.withAlphaComponent(style.isDark ? 0.22 : 0.16)
        glass.frame = resting.offsetBy(dx: 0, dy: -10)
        board.frame = CGRect(origin: .zero, size: resting.size)
        place = nil
        isHidden = false
        isShown = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = host.reduceMotion ? 0 : 0.22
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
            glass.animator().alphaValue = 1
            glass.animator().frame = resting
        }
    }

    private static var hint: String { SplitKitStrings.presetLayout }

    /// Above the shelf nothing else takes the drop.
    public func covers(windowPoint: CGPoint) -> Bool {
        isShown && resting.insetBy(dx: -4, dy: -4).contains(convert(windowPoint, from: nil))
    }

    /// The thing in the hand is here now.
    public func follow(windowPoint: CGPoint) {
        guard isShown else { return }
        var next: Place?
        if covers(windowPoint: windowPoint) {
            let point = convert(windowPoint, from: nil), inside = CGPoint(x: point.x - resting.minX, y: point.y - resting.minY)
            // The spaces between the pictures belong to the nearer one, so a drop on the shelf never falls through.
            let nearest = thumbs.min { abs($0.frame.midX - inside.x) < abs($1.frame.midX - inside.x) }
            if let thumb = nearest, rooms[thumb.preset] == true {
                let frame = thumb.frame
                let held = CGPoint(x: min(frame.maxX - 1, max(frame.minX + 1, inside.x)) - frame.minX, y: min(frame.maxY - 1, max(frame.minY + 1, inside.y)) - frame.minY)
                next = thumb.cell(at: held).map { Place(preset: thumb.preset, cell: $0) }
            }
        }
        guard next != place else { return }
        if next != nil { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        place = next
        for thumb in thumbs {
            let isHere = thumb.preset == next?.preset
            thumb.light = isHere ? next.map { .cell($0.cell) } ?? .none : .none
            thumb.layer.transform = isHere ? CATransform3DMakeScale(1.1, 1.1, 1) : CATransform3DIdentity
        }
        caption.stringValue = next?.preset.title ?? Self.hint
        caption.textColor = next == nil ? style.label2 : style.label
        showGhosts()
    }

    private func showGhosts() {
        let frames = place.map { $0.preset.frames(in: bounds.insetBy(dx: 8, dy: 8), gap: 8) } ?? []
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.2)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1))
        for (index, ghost) in ghosts.enumerated() {
            guard frames.indices.contains(index) else { ghost.opacity = 0; continue }
            let isFresh = ghost.opacity == 0
            if isFresh { // grows in its own place instead of flying in from an old one
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                ghost.frame = frames[index].insetBy(dx: frames[index].width * 0.04, dy: frames[index].height * 0.04)
                CATransaction.commit()
            }
            ghost.frame = frames[index]
            ghost.opacity = 1
            let isHere = index == place?.cell
            ghost.backgroundColor = style.label.withAlphaComponent(isHere ? (style.isDark ? 0.20 : 0.16) : (style.isDark ? 0.05 : 0.04)).cgColor
            ghost.borderColor = style.label.withAlphaComponent(isHere ? 0.7 : 0.22).cgColor
            ghost.borderWidth = isHere ? 1.5 : 1
        }
        CATransaction.commit()
    }

    public func leave() {
        guard isShown else { return }
        isShown = false
        place = nil
        thumbs.forEach { $0.light = .none }
        showGhosts()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            glass.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { if let self, !self.isShown { self.isHidden = true } }
        }
    }
}
