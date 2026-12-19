import AppKit

/// How the terminal background is made.
public enum BackdropMode: String, CaseIterable, Sendable {
    /// NSGlassEffectView with the terminal container as its `contentView`.
    case glass
    /// NSGlassEffectView as a sibling below the terminal container.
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
    var cornerRadius: CGFloat = 0 { didSet { needsDisplay = true } }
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

/// Theme background (at the user opacity) plus the terminal content, masked at the top so rows
/// fade under the floating chrome (design B scroll edge: 2 pt → 0, 14 → .10, 40 → .24, 47 → .42, 52 → 1).
public final class TerminalContainerView: NSView {
    let background = ColorView(cornerRadius: PanelMetrics.sheetRadius)
    private let maskHost = NSView()
    private let edgeMask = CAGradientLayer()
    public private(set) var content: NSView

    init(content: NSView) {
        self.content = content
        super.init(frame: .zero)
        wantsLayer = true
        maskHost.wantsLayer = true
        addSubview(background)
        addSubview(maskHost)
        maskHost.addSubview(content)
        edgeMask.colors = [0.0, 0.0, 0.10, 0.24, 0.42, 1.0, 1.0].map { NSColor(white: 0, alpha: $0).cgColor }
        edgeMask.startPoint = CGPoint(x: 0.5, y: 1)
        edgeMask.endPoint = CGPoint(x: 0.5, y: 0)
        maskHost.layer?.mask = edgeMask
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public func setContent(_ v: NSView) {
        content.removeFromSuperview()
        content = v
        maskHost.addSubview(v)
        needsLayout = true
    }

    /// Text alpha during the drop animation (the background stays).
    var contentAlpha: CGFloat {
        get { maskHost.alphaValue }
        set { maskHost.alphaValue = newValue }
    }

    public override func layout() {
        super.layout()
        background.frame = bounds
        let host = CGRect(x: PanelMetrics.sidePad, y: PanelMetrics.gridBottom,
                          width: max(0, bounds.width - 2 * PanelMetrics.sidePad),
                          height: max(0, bounds.height - PanelMetrics.gridBottom))
        maskHost.frame = host
        content.frame = maskHost.bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        edgeMask.frame = maskHost.bounds
        let h = max(1, host.height)
        // locations measured from the top edge (startPoint is the top)
        edgeMask.locations = [0, 2, 14, 40, 47, 52, h].map { NSNumber(value: Double(min(1, $0 / h))) }
        CATransaction.commit()
    }
}

/// The sheet of design B: backdrop (glass / visual effect / opaque), terminal container,
/// floating glass chrome, a rim, and the black "ink" used while the sheet leaves the notch.
public final class SheetView: NSView {
    public let terminal: TerminalContainerView
    public let chrome: ChromeView
    private let rim = ColorView(cornerRadius: PanelMetrics.sheetRadius)
    private let ink = ColorView(color: .black, cornerRadius: PanelMetrics.sheetRadius)
    private var backdropView: NSView?

    var onBackdropChange: (() -> Void)?
    public private(set) var theme: TerminalTheme
    public var requestedMode: BackdropMode = .vev { didSet { rebuildBackdrop() } }
    public var opacity: CGFloat = 0.8 { didSet { applyColors() } }
    public var vevMaterial: NSVisualEffectView.Material = .underWindowBackground { didSet { rebuildBackdrop() } }
    public var glassStyle: NSGlassEffectView.Style = .regular { didSet { rebuildBackdrop() } }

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

    public init(content: NSView, theme: TerminalTheme = .tabbyDefault) {
        self.theme = theme
        terminal = TerminalContainerView(content: content)
        chrome = ChromeView(dark: theme.isDark)
        super.init(frame: .zero)
        wantsLayer = true
        addSubview(terminal)
        addSubview(chrome)
        addSubview(rim)
        addSubview(ink)
        ink.alphaValue = 0
        rebuildBackdrop()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override var isOpaque: Bool { false }

    public func setTheme(_ t: TerminalTheme) {
        theme = t
        (terminal.content as? PlaceholderTerminalView)?.theme = t
        applyColors()
    }

    /// Animation progress 0 (folded into the notch) … 1 (settled).
    public func setProgress(_ q: CGFloat) {
        ink.alphaValue = clamp01(1.15 - q * 2.6)
        chrome.alphaValue = clamp01((q - 0.45) / 0.5)
        terminal.contentAlpha = clamp01((q - 0.3) / 0.45)
    }

    public func rebuildBackdrop() {
        let contentWasFirstResponder = window?.firstResponder === terminal.content
        backdropView?.removeFromSuperview()
        backdropView = nil
        if terminal.superview !== self {
            terminal.removeFromSuperview()
            addSubview(terminal, positioned: .below, relativeTo: chrome)
        }
        switch effectiveMode {
        case .glass:
            let g = NSGlassEffectView()
            g.cornerRadius = PanelMetrics.sheetRadius
            g.style = glassStyle
            terminal.removeFromSuperview()
            g.contentView = terminal
            addSubview(g, positioned: .below, relativeTo: chrome)
            backdropView = g
        case .glassSibling:
            let g = NSGlassEffectView()
            g.cornerRadius = PanelMetrics.sheetRadius
            g.style = glassStyle
            addSubview(g, positioned: .below, relativeTo: terminal)
            backdropView = g
        case .vev:
            let v = NSVisualEffectView()
            v.material = vevMaterial
            v.blendingMode = .behindWindow
            v.state = .active
            v.maskImage = Self.roundedMask(radius: PanelMetrics.sheetRadius)
            addSubview(v, positioned: .below, relativeTo: terminal)
            backdropView = v
        case .opaque, .clear:
            break
        }
        applyColors()
        needsLayout = true
        layoutSubtreeIfNeeded()
        if contentWasFirstResponder { window?.makeFirstResponder(terminal.content) }
        onBackdropChange?()
    }

    func applyColors() {
        terminal.background.color = NSColor(hex: theme.background, alpha: effectiveOpacity)
        let ic = increaseContrast
        rim.borderWidth = ic ? 1 : 0.5
        rim.borderColor = theme.isDark
            ? NSColor(white: 1, alpha: ic ? 0.42 : 0.14)
            : NSColor(white: 0, alpha: ic ? 0.42 : 0.12)
        chrome.increaseContrast = ic
    }

    public override func layout() {
        super.layout()
        backdropView?.frame = bounds
        if effectiveMode == .glass, let g = backdropView as? NSGlassEffectView {
            g.contentView?.frame = g.bounds
        } else {
            terminal.frame = bounds
        }
        chrome.frame = bounds
        rim.frame = bounds
        ink.frame = bounds
    }

    static func roundedMask(radius r: CGFloat) -> NSImage {
        let size = NSSize(width: r * 2 + 1, height: r * 2 + 1)
        let img = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
            return true
        }
        img.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
        img.resizingMode = .stretch
        return img
    }
}
