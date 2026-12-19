import AppKit

/// A tab as the capsule shows it.
public struct TabItem: Sendable {
    public enum Accessory: Sendable { case none, text(String), dot, waiting(String) }
    public var title: String
    public var accessory: Accessory
    public init(_ title: String, accessory: Accessory = .none) {
        self.title = title
        self.accessory = accessory
    }
}

/// Borderless icon button that takes the first click on a non-key panel.
final class IconButton: NSButton {
    var onClick: (() -> Void)?

    init(symbol: String, tint: NSColor) {
        super.init(frame: .zero)
        isBordered = false
        imagePosition = .imageOnly
        setSymbol(symbol)
        contentTintColor = tint
        target = self
        action = #selector(fire)
        setButtonType(.momentaryChange)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func setSymbol(_ name: String) {
        let cfg = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        image = (NSImage(systemSymbolName: name, accessibilityDescription: name)
            ?? NSImage(systemSymbolName: "rectangle", accessibilityDescription: name))?
            .withSymbolConfiguration(cfg)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    @objc private func fire() { onClick?() }
}

/// Text button used inside the position menu.
final class TextButton: NSButton {
    var onClick: (() -> Void)?
    init(title: String, symbol: String, tint: NSColor) {
        super.init(frame: .zero)
        isBordered = false
        self.title = title
        font = .systemFont(ofSize: 12, weight: .medium)
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)?
            .withSymbolConfiguration(.init(pointSize: 26, weight: .regular))
        imagePosition = .imageAbove
        contentTintColor = tint
        target = self
        action = #selector(fire)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    @objc private func fire() { onClick?() }
}

/// Tabs inside the glass capsule, with a sliding lens whose two edges travel on different springs
/// (leading edge 0.20 s, trailing edge 0.30 s, design B).
public final class TabStripView: NSView {
    public private(set) var tabs: [TabItem] = []
    public private(set) var selected = 0
    public var onSelect: ((Int) -> Void)?
    var tabWidth: CGFloat = 160 { didSet { needsLayout = true } }
    var palette: ChromePalette

    private let lens = ColorView(cornerRadius: PanelMetrics.lensRadius)
    private var titleLayers: [CATextLayer] = []
    private var accessoryLayers: [CALayer] = []
    private var separators: [CALayer] = []
    private var left = Spring(3), right = Spring(3)
    private var link: CADisplayLink?
    private var lastTS: CFTimeInterval?

    init(palette: ChromePalette) {
        self.palette = palette
        super.init(frame: .zero)
        wantsLayer = true
        lens.color = palette.lens
        lens.wantsLayer = true
        addSubview(lens)
        lens.layer?.shadowColor = NSColor.black.cgColor
        lens.layer?.shadowOpacity = 0.22
        lens.layer?.shadowRadius = 2.5
        lens.layer?.shadowOffset = CGSize(width: 0, height: -1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    public func setTabs(_ items: [TabItem], selected sel: Int) {
        tabs = items
        selected = min(max(0, sel), max(0, items.count - 1))
        titleLayers.forEach { $0.removeFromSuperlayer() }
        accessoryLayers.forEach { $0.removeFromSuperlayer() }
        separators.forEach { $0.removeFromSuperlayer() }
        titleLayers = []
        accessoryLayers = []
        separators = []
        let scale = window?.backingScaleFactor ?? 2
        for item in items {
            let t = CATextLayer()
            t.string = item.title
            t.fontSize = 13
            t.truncationMode = .end
            t.contentsScale = scale
            t.isWrapped = false
            layer?.addSublayer(t)
            titleLayers.append(t)
            let a: CALayer
            switch item.accessory {
            case .none:
                a = CALayer()
            case .dot:
                a = CALayer()
                a.backgroundColor = palette.accent.cgColor
                a.cornerRadius = 3.5
            case .text(let s), .waiting(let s):
                let tl = CATextLayer()
                tl.string = s
                tl.fontSize = 12
                tl.contentsScale = scale
                tl.alignmentMode = .right
                if case .waiting = item.accessory {
                    tl.font = NSFont.systemFont(ofSize: 12, weight: .semibold)
                    tl.foregroundColor = palette.orange.cgColor
                } else {
                    tl.font = NSFont.systemFont(ofSize: 12, weight: .medium)
                    tl.foregroundColor = palette.label2.cgColor
                }
                a = tl
            }
            layer?.addSublayer(a)
            accessoryLayers.append(a)
            let s = CALayer()
            s.backgroundColor = palette.separator.cgColor
            layer?.addSublayer(s)
            separators.append(s)
        }
        let x = 3 + CGFloat(selected) * tabWidth
        left.jump(to: x)
        right.jump(to: x + tabWidth)
        needsLayout = true
    }

    public func select(_ i: Int, animated: Bool = true) {
        guard i >= 0, i < tabs.count else { return }
        let movingRight = i > selected
        selected = i
        let x = 3 + CGFloat(i) * tabWidth
        if animated && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            left.animate(to: x, response: movingRight ? 0.30 : 0.20, damping: 0.82)
            right.animate(to: x + tabWidth, response: movingRight ? 0.20 : 0.30, damping: 0.82)
            startLink()
        } else {
            left.jump(to: x)
            right.jump(to: x + tabWidth)
        }
        styleTabs()
        needsLayout = true
    }

    private func startLink() {
        guard link == nil, window != nil else { return }
        let l = displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
        lastTS = nil
    }

    @objc private func tick(_ l: CADisplayLink) {
        let dt = lastTS.map { min(0.034, max(0.001, l.targetTimestamp - $0)) } ?? l.duration
        lastTS = l.targetTimestamp
        let a = left.step(dt), b = right.step(dt)
        layoutLens()
        if !a && !b {
            link?.invalidate()
            link = nil
        }
    }

    private func layoutLens() {
        let h = bounds.height
        lens.frame = CGRect(x: left.value, y: PanelMetrics.lensInset,
                            width: max(30, right.value - left.value), height: h - 2 * PanelMetrics.lensInset)
    }

    private func styleTabs() {
        for (i, t) in titleLayers.enumerated() {
            let on = i == selected
            t.font = NSFont.systemFont(ofSize: 13, weight: on ? .semibold : .medium)
            t.foregroundColor = (on ? palette.label : palette.label2).cgColor
        }
        for (i, s) in separators.enumerated() {
            // separator at the left edge of tab i; hidden for the first tab and around the selected one
            s.isHidden = i == 0 || i == selected || i == selected + 1
        }
    }

    public override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let h = bounds.height
        for i in tabs.indices {
            let x = 3 + CGFloat(i) * tabWidth
            let accW: CGFloat
            switch tabs[i].accessory {
            case .none: accW = 0
            case .dot: accW = 9
            case .text(let s), .waiting(let s): accW = CGFloat(s.count) * 7.2 + 4
            }
            let a = accessoryLayers[i]
            if case .dot = tabs[i].accessory {
                a.frame = CGRect(x: x + tabWidth - 11 - 7, y: (h - 7) / 2, width: 7, height: 7)
            } else {
                a.frame = CGRect(x: x + tabWidth - 11 - accW, y: (h - 15) / 2, width: accW, height: 15)
            }
            titleLayers[i].frame = CGRect(x: x + 12, y: (h - 16) / 2, width: max(10, tabWidth - 12 - 11 - accW - 6), height: 16)
            separators[i].frame = CGRect(x: x, y: (h - 14) / 2, width: 1, height: 14)
        }
        CATransaction.commit()
        styleTabs()
        layoutLens()
    }

    public override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let i = Int((p.x - 3) / tabWidth)
        guard i >= 0, i < tabs.count else { return }
        select(i)
        onSelect?(i)
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let s = window?.backingScaleFactor ?? 2
        titleLayers.forEach { $0.contentsScale = s }
        accessoryLayers.forEach { $0.contentsScale = s }
    }
}

/// The floating Liquid Glass controls of design B: tab capsule with lens, + button, tools group
/// (split, position, settings) and the position menu (Üst / Orta / Tam). Glass only here; the
/// terminal itself sits on the theme background.
public final class ChromeView: NSView {
    public let tabStrip: TabStripView
    public var onNewTab: (() -> Void)?
    public var onSplit: (() -> Void)?
    public var onSettings: (() -> Void)?
    public var onPreset: ((PanelPreset) -> Void)?

    private let container = NSGlassEffectContainerView()
    private let content = NSView()
    private let capsule = NSGlassEffectView()
    private let plusGlass = NSGlassEffectView()
    private let toolsGlass = NSGlassEffectView()
    private let menuGlass = NSGlassEffectView()
    private let plusButton: IconButton
    private let splitButton: IconButton
    private let positionButton: IconButton
    private let settingsButton: IconButton
    private var presetButtons: [TextButton] = []
    private let palette: ChromePalette
    public var preset: PanelPreset = .ust { didSet { positionButton.setSymbol(preset.symbolName) } }
    public private(set) var isPositionMenuOpen = false
    var increaseContrast = false { didSet { applyContrast() } }

    init(dark: Bool) {
        palette = ChromePalette.forDark(dark)
        tabStrip = TabStripView(palette: palette)
        plusButton = IconButton(symbol: "plus", tint: palette.label2)
        splitButton = IconButton(symbol: "rectangle.split.2x1", tint: palette.label2)
        positionButton = IconButton(symbol: PanelPreset.ust.symbolName, tint: palette.label2)
        settingsButton = IconButton(symbol: "gearshape", tint: palette.label2)
        super.init(frame: .zero)
        wantsLayer = true

        for g in [capsule, plusGlass, toolsGlass, menuGlass] {
            g.cornerRadius = PanelMetrics.capsuleRadius
            g.style = .regular
            if #available(macOS 27.0, *) { g.effectIsInteractive = true }
            content.addSubview(g)
        }
        capsule.contentView = tabStrip
        plusGlass.contentView = plusButton
        let tools = NSView()
        for b in [splitButton, positionButton, settingsButton] { tools.addSubview(b) }
        toolsGlass.contentView = tools
        let menu = NSView()
        for p in PanelPreset.allCases {
            let b = TextButton(title: p.label, symbol: p.symbolName, tint: palette.label)
            b.onClick = { [weak self] in
                self?.preset = p
                self?.setPositionMenu(open: false)
                self?.onPreset?(p)
            }
            presetButtons.append(b)
            menu.addSubview(b)
        }
        menuGlass.contentView = menu
        menuGlass.isHidden = true
        container.contentView = content
        container.spacing = 0
        addSubview(container)

        plusButton.onClick = { [weak self] in self?.onNewTab?() }
        splitButton.onClick = { [weak self] in self?.onSplit?() }
        settingsButton.onClick = { [weak self] in self?.onSettings?() }
        positionButton.onClick = { [weak self] in
            guard let self else { return }
            self.setPositionMenu(open: !self.isPositionMenuOpen)
        }

        tabStrip.setTabs([
            TabItem("katalog"),
            TabItem("pnpm test", accessory: .text("%66")),
            TabItem("pnpm dev", accessory: .dot),
            TabItem("ajan · para-birimi", accessory: .waiting("bekliyor")),
            TabItem("isci.log"),
        ], selected: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public func setPositionMenu(open: Bool) {
        isPositionMenuOpen = open
        menuGlass.isHidden = !open
        for (i, p) in PanelPreset.allCases.enumerated() {
            presetButtons[i].contentTintColor = p == preset ? palette.accent : palette.label
        }
    }

    private func applyContrast() {
        // Glass handles Increase Contrast itself; we only strengthen the lens and separators.
        tabStrip.needsLayout = true
    }

    /// Width of the tab capsule for a sheet width (design B `layTabs`).
    static func tabLayout(sheetWidth w: CGFloat, count n: Int) -> (tab: CGFloat, capsule: CGFloat) {
        let m = PanelMetrics.self
        let av = w - m.chromeInset - (m.toolsWidth + m.chromeGap) - m.chromeGap - m.plusDiameter - m.chromeGap
        let tab = min(m.tabMax, max(m.tabMin, ((av - 6) / CGFloat(max(1, n))).rounded(.down)))
        return (tab, min(av, tab * CGFloat(n) + 6))
    }

    public override func layout() {
        super.layout()
        container.frame = bounds
        content.frame = container.bounds
        let m = PanelMetrics.self
        let top = bounds.height - m.chromeInset - m.chromeHeight
        let tl = Self.tabLayout(sheetWidth: bounds.width, count: tabStrip.tabs.count)
        tabStrip.tabWidth = tl.tab
        capsule.frame = CGRect(x: m.chromeInset, y: top, width: tl.capsule, height: m.chromeHeight)
        tabStrip.frame = capsule.bounds
        plusGlass.frame = CGRect(x: capsule.frame.maxX + m.chromeGap, y: top, width: m.plusDiameter, height: m.chromeHeight)
        plusButton.frame = plusGlass.bounds
        toolsGlass.frame = CGRect(x: bounds.width - m.chromeInset - m.toolsWidth, y: top, width: m.toolsWidth, height: m.chromeHeight)
        toolsGlass.contentView?.frame = toolsGlass.bounds
        for (i, b) in [splitButton, positionButton, settingsButton].enumerated() {
            b.frame = CGRect(x: 3 + CGFloat(i) * 36, y: 3, width: 36, height: 30)
        }
        let ms = m.positionMenuSize
        menuGlass.frame = CGRect(x: bounds.width - m.chromeInset - ms.width, y: top - m.chromeGap - ms.height,
                                 width: ms.width, height: ms.height)
        menuGlass.contentView?.frame = menuGlass.bounds
        let bw = (ms.width - 16) / 3
        for (i, b) in presetButtons.enumerated() {
            b.frame = CGRect(x: 8 + CGFloat(i) * bw, y: 8, width: bw, height: ms.height - 16)
        }
    }

    /// Only the glass controls take clicks; everything else goes to the terminal below.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard let v = super.hitTest(point) else { return nil }
        if v === self || v === container || v === content { return nil }
        return v
    }
}
