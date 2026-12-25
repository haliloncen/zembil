import AppKit

/// How the terminal background is made.
public enum BackdropMode: String, CaseIterable, Sendable {
    /// NSGlassEffectView below the terminal container.
    case glass
    /// The same as `glass`; M0 measured both ways of nesting under two names.
    case glassSibling = "glass-sibling"
    /// NSVisualEffectView, behind-window blending, state `.active` (design B default).
    case vev
    /// Theme background at full opacity, no blur.
    case opaque
    /// Theme background at the user opacity with no blur at all (baseline).
    case clear
}

/// Plain layer-backed colour view (no drawing pass).
final class ColorView: NSView {
    var color: NSColor = .clear { didSet { needsDisplay = true } }
    var cornerRadius: CGFloat = 0 { didSet { if cornerRadius != oldValue { needsDisplay = true } } }
    var borderColor: NSColor = .clear { didSet { needsDisplay = true } }
    var borderWidth: CGFloat = 0 { didSet { needsDisplay = true } }

    init(color: NSColor = .clear, cornerRadius: CGFloat = 0) {
        self.color = color
        self.cornerRadius = cornerRadius
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        guard let l = layer else { return }
        l.backgroundColor = color.cgColor
        l.cornerRadius = cornerRadius
        l.cornerCurve = .continuous
        l.borderColor = borderColor.cgColor
        l.borderWidth = borderWidth
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Theme background (at the user opacity) plus the terminal content. The content starts below the floating
/// chrome: libghostty draws nothing in its padding, so there are no rows to fade under the capsule and the
/// design's scroll-edge mask would only cost an offscreen pass over the Metal layer.
public final class TerminalContainerView: NSView {
    let background = ColorView(cornerRadius: PanelMetrics.sheetRadius)
    /// Cuts the content with a plain rectangle while the sheet is smaller than its grid. No rounded mask, no offscreen pass:
    /// the rectangle lies so far inside that the sheet's corners never show through.
    private let hole = NSView()
    public let content: NSView

    init(content: NSView) {
        self.content = content
        super.init(frame: .zero)
        wantsLayer = true
        hole.wantsLayer = true
        hole.layer?.masksToBounds = true
        content.wantsLayer = true
        addSubview(background)
        addSubview(hole)
        hole.addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Text alpha during the drop animation (the background stays).
    var contentAlpha: CGFloat {
        get { hole.alphaValue }
        set { if hole.alphaValue != newValue { hole.alphaValue = newValue } }
    }

    /// `grid` is the size of the content. Its top left corner hangs below the chrome, `shift` points to the right of
    /// the margin (the sheet grows around its middle while the text already stands where it will stay).
    func place(grid: CGSize, shift: CGFloat, cut: Bool) {
        background.frame = bounds
        let inset: CGFloat = cut ? 8 : 0
        let cutout = bounds.insetBy(dx: inset, dy: inset)
        hole.frame = cutout
        content.frame = CGRect(x: PanelMetrics.sidePad + shift - cutout.minX, y: bounds.height - PanelMetrics.gridTop - grid.height - cutout.minY,
                               width: grid.width, height: grid.height)
    }

    // Clicks beside the grid do nothing; they must not reach a view that is not there.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        let v = super.hitTest(point)
        return v === self || v === hole || v === background ? nil : v
    }
}

/// The sheet of design B: backdrop (glass / visual effect / opaque), terminal container,
/// floating glass chrome, a light rim, and the black "ink" used while the sheet leaves the notch.
/// Its frame is what is visible right now: while the sheet drops, glides or is being resized, the controller moves
/// the frame and everything inside follows.
public final class SheetView: NSView {
    public let terminal: TerminalContainerView
    public let chrome: ChromeView
    let grips = ResizeOverlay()
    /// Over everything that is in the sheet while it goes to the side of the display and comes back (docs/v2/body.md, "The
    /// edge it leaves").
    let plainSheet = PlainSheetView()
    private let rim = SliceView()
    private let ink = InkView()
    private var backdropView: NSView?

    var onBackdropChange: (() -> Void)?
    public internal(set) var theme: PanelTheme { didSet { if theme != oldValue { applyTheme() } } }
    public var requestedMode: BackdropMode = .vev { didSet { if requestedMode != oldValue { rebuildBackdrop() } } }
    public var opacity: CGFloat = 0.8 { didSet { applyColors() } }
    public var vevMaterial: NSVisualEffectView.Material = .underWindowBackground { didSet { rebuildBackdrop() } }
    public var glassStyle: NSGlassEffectView.Style = .regular { didSet { rebuildBackdrop() } }
    /// Set through `BodyPanelController.cornerRadius`.
    public internal(set) var cornerRadius = PanelMetrics.sheetRadius { didSet { if cornerRadius != oldValue { applyRadius() } } }

    /// Accessibility: overrides for tests; nil follows the system setting.
    public var reduceTransparencyOverride: Bool? { didSet { rebuildBackdrop() } }
    public var increaseContrastOverride: Bool? { didSet { applyColors() } }

    public var reduceTransparency: Bool {
        reduceTransparencyOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
    }
    public var increaseContrast: Bool {
        increaseContrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }
    public var effectiveMode: BackdropMode { reduceTransparency ? .opaque : requestedMode }
    /// Opacity actually used for the theme background.
    public var effectiveOpacity: CGFloat {
        switch effectiveMode {
        case .opaque: 1
        default: increaseContrast ? max(opacity, 0.92) : opacity
        }
    }

    public init(content: NSView, theme: PanelTheme) {
        self.theme = theme
        terminal = TerminalContainerView(content: content)
        chrome = ChromeView(dark: theme.isDark)
        super.init(frame: .zero)
        wantsLayer = true
        addSubview(terminal)
        addSubview(chrome)
        addSubview(plainSheet)
        addSubview(rim)
        addSubview(grips)
        addSubview(ink)
        ink.isHidden = true
        plainSheet.isHidden = true
        grips.chrome = chrome
        grips.terminal = terminal
        rebuildBackdrop()
        applyTheme()
        applyRadius()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override var isOpaque: Bool { false }

    // MARK: one state of the sheet

    /// Lays out everything for the frame the sheet has now.
    ///
    /// - Parameters:
    ///   - grid: size of the terminal content, fixed while the sheet moves around it.
    ///   - shift: how far right of the margin the text starts.
    ///   - progress: 0 folded into the notch … 1 open.
    ///   - ink: the sheet comes out of a black notch.
    ///   - plain: 0 the sheet with all that is in it … 1 looks like the edge it becomes at `side`.
    func place(grid: CGSize, shift: CGFloat, progress q: CGFloat, cut: Bool, inkTop: CGFloat?, plain: CGFloat = 0, side: EdgePlace.Side = .left) {
        let r = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        terminal.frame = bounds
        terminal.background.cornerRadius = r
        terminal.place(grid: grid, shift: shift, cut: cut || q < 1)
        terminal.contentAlpha = clamp01((q - 0.3) / 0.45)
        if let backdropView {
            backdropView.frame = bounds
            (backdropView as? NSGlassEffectView)?.cornerRadius = r
            // Below two radii the stretched blur mask would overlap itself; the ink covers that moment.
            if backdropView is NSVisualEffectView { backdropView.isHidden = min(bounds.width, bounds.height) < 2 * cornerRadius }
        }
        // Never quite gone: the first visible frame of glass costs 4 ms, and half way through the drop that is a late frame.
        chrome.frame = bounds
        chrome.alphaValue = max(0.004, clamp01((q - 0.45) / 0.5))
        plainSheet.isHidden = plain <= 0
        if plain > 0 {
            plainSheet.frame = bounds
            plainSheet.cornerRadius = r
            plainSheet.side = side
            plainSheet.alphaValue = plain
        }
        rim.frame = bounds
        grips.frame = bounds
        grips.isHidden = plain > 0
        // Design B: gone at 0.44 of the way in dark themes, at 0.34 in light ones; a display without a notch has none.
        let inkAlpha = inkTop == nil ? 0 : clamp01(1.15 - q * (theme.isDark ? 2.6 : 3.4))
        ink.isHidden = inkAlpha == 0
        if inkAlpha > 0, let inkTop {
            ink.frame = bounds
            ink.alphaValue = inkAlpha
            ink.topRadius = lerp(0, cornerRadius, clamp01(q))
            ink.bottomRadius = lerp(inkTop, cornerRadius, clamp01(q))
            ink.place()
        }
    }

    // MARK: looks

    public func rebuildBackdrop() {
        backdropView?.removeFromSuperview()
        backdropView = nil
        switch effectiveMode {
        case .glass, .glassSibling:
            // Below the terminal and not around it: switching the backdrop then never moves the terminal view, which
            // would drop the keyboard. Both ways measured the same contrast (docs/m0/panel.md).
            let g = NSGlassEffectView()
            g.style = glassStyle
            backdropView = g
        case .vev:
            let v = NSVisualEffectView()
            v.material = vevMaterial
            v.blendingMode = .behindWindow
            v.state = .active
            v.maskImage = SheetArt.mask(radius: cornerRadius)
            backdropView = v
        case .opaque, .clear:
            break
        }
        if let backdropView {
            backdropView.frame = bounds
            (backdropView as? NSGlassEffectView)?.cornerRadius = cornerRadius
            addSubview(backdropView, positioned: .below, relativeTo: terminal)
        }
        applyColors()
        onBackdropChange?()
    }

    private func applyTheme() {
        ink.dark = theme.isDark
        grips.apply(dark: theme.isDark)
        applyColors()
    }

    private func applyRadius() {
        (backdropView as? NSVisualEffectView)?.maskImage = SheetArt.mask(radius: cornerRadius)
        (backdropView as? NSGlassEffectView)?.cornerRadius = cornerRadius
        terminal.background.cornerRadius = cornerRadius
        rim.slice = SheetArt.rim(radius: cornerRadius, dark: theme.isDark, contrast: increaseContrast)
        grips.cornerRadius = cornerRadius
        if #available(macOS 27.0, *) { invalidateCornerConfiguration() }
    }

    /// Glass inside the sheet that asks for a container-concentric radius follows ours.
    @available(macOS 27.0, *)
    public override var cornerConfiguration: NSViewCornerConfiguration? { .uniformCorners(radius: .fixed(cornerRadius)) }

    func applyColors() {
        terminal.background.color = NSColor(hex: theme.background, alpha: effectiveOpacity)
        plainSheet.dress(theme: theme, contrast: increaseContrast)
        rim.slice = SheetArt.rim(radius: cornerRadius, dark: theme.isDark, contrast: increaseContrast)
    }
}
