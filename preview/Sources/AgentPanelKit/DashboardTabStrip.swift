import AgentKit
import AppKit
import SwiftUI

/// The dashboard's tabs: a small glass capsule like the panel's own tab strip, with a lens of clear glass over the chosen
/// tab that glides to the next one. Each tab wears its mark (the agents' tool marks, the dashboard's bars for the summary)
/// and its name; when the names do not all fit, only the marks show (the chosen agent's name stands over its numbers
/// then), then the marks scroll. Choosing a tab never changes the fold, so no tab moves under the pointer. A tab group for
/// VoiceOver, its tabs radio buttons as in AppKit's own tab views.
@MainActor
final class DashboardTabStrip: NSView {
    struct Item: Equatable {
        var tab: DashboardTab
        var running = 0
    }

    static let height: CGFloat = 28
    static let inset: CGFloat = 3
    static let markSide: CGFloat = 13
    static let padding: CGFloat = 9
    static let gap: CGFloat = 5
    /// A tab with its mark only.
    static let markWidth: CGFloat = 30
    static var font: NSFont { .systemFont(ofSize: 12, weight: .medium) }

    var items: [Item] = [] {
        didSet {
            guard items != oldValue else { return }
            // Only a running count changed: the tabs stay as they are (the pointer's highlight too), only the dot follows.
            if items.map(\.tab) == itemViews.map(\.tab) {
                for (view, item) in zip(itemViews, items) { view.running = item.running }
                return
            }
            rebuild()
        }
    }

    var selected: DashboardTab = .summary {
        didSet {
            guard selected != oldValue else { return }
            for view in itemViews { view.isChosen = view.tab == selected }
            needsLayout = true
            NSAccessibility.post(element: self, notification: .valueChanged)
        }
    }

    var onSelect: ((DashboardTab) -> Void)?
    var theme = AgentPanelTheme.standard { didSet { if theme != oldValue { applyTheme() } } }
    var markImage: ((AgentKind) -> NSImage?)? { didSet { itemViews.forEach { $0.markImage = markImage } } }
    var reduceMotion = false
    /// A ring around the lens while the keys move it (the dashboard has the keyboard).
    var showsFocus = false { didSet { if showsFocus != oldValue { needsLayout = true } } }

    private(set) var fit = TabFit.labels
    private(set) var itemViews: [TabItemView] = []
    /// Horizontal offset of the tabs while they scroll.
    private(set) var offset: CGFloat = 0

    private let capsuleGlass = NSGlassEffectView()
    private let capsule = NSView()
    /// Reduce Transparency: the capsule's and the lens's bodies stand without their glass.
    private(set) var usesGlass = true
    private let clip = FlippedView()
    private let content = FlippedView()
    private let lensGlass = NSGlassEffectView()
    private let lens = NSView()
    private let hover = CALayer()
    private let ring = CALayer()
    /// While the tabs scroll, the ends where more tabs wait fade out.
    private let edges = CAGradientLayer()
    private(set) var hovered: Int?

    // The lens's two edges, on springs.
    private var lensX = SpringValue(), lensW = SpringValue()
    private var link: CADisplayLink?
    private var lastStep: CFTimeInterval = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        wantsLayer = true
        capsuleGlass.style = .regular
        capsuleGlass.cornerRadius = Self.height / 2
        capsule.wantsLayer = true
        capsule.layer?.cornerRadius = Self.height / 2
        capsule.layer?.cornerCurve = .continuous
        capsuleGlass.contentView = capsule
        addSubview(capsuleGlass)
        clip.wantsLayer = true
        clip.layer?.masksToBounds = true
        clip.layer?.cornerRadius = Self.height / 2
        clip.layer?.cornerCurve = .continuous
        addSubview(clip)
        clip.addSubview(content)
        content.wantsLayer = true
        hover.cornerRadius = (Self.height - 2 * Self.inset) / 2
        hover.cornerCurve = .continuous
        hover.opacity = 0
        content.layer?.addSublayer(hover)
        lensGlass.style = .clear
        lensGlass.cornerRadius = (Self.height - 2 * Self.inset) / 2
        lens.wantsLayer = true
        lens.layer?.cornerRadius = (Self.height - 2 * Self.inset) / 2
        lens.layer?.cornerCurve = .continuous
        lensGlass.contentView = lens
        content.addSubview(lensGlass)
        ring.cornerRadius = (Self.height - 2 * Self.inset) / 2 + 1.5
        ring.cornerCurve = .continuous
        ring.borderWidth = 2
        ring.opacity = 0
        content.layer?.addSublayer(ring)
        edges.startPoint = CGPoint(x: 0, y: 0.5)
        edges.endPoint = CGPoint(x: 1, y: 0.5)
        applyTheme()
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Tabs

    private func rebuild() {
        let old = Dictionary(itemViews.map { ($0.tab, $0) }, uniquingKeysWith: { a, _ in a })
        var views: [TabItemView] = []
        for item in items {
            let view = old[item.tab] ?? TabItemView(tab: item.tab)
            view.running = item.running
            view.markImage = markImage
            view.theme = theme
            view.isChosen = item.tab == selected
            view.onPress = { [weak self] in self?.press(item.tab) }
            views.append(view)
        }
        for view in itemViews where !views.contains(where: { $0 === view }) { view.removeFromSuperview() }
        for view in views where view.superview !== content { content.addSubview(view) }
        itemViews = views
        hovered = nil
        hover.opacity = 0
        needsLayout = true
        NSAccessibility.post(element: self, notification: .layoutChanged)
    }

    private func press(_ tab: DashboardTab) {
        showsFocus = false
        onSelect?(tab)
    }

    // MARK: Layout

    /// Widths of the tabs as the fit has them.
    private func widths(for fit: TabFit) -> [CGFloat] {
        itemViews.map { fit == .labels ? $0.labelledWidth : Self.markWidth }
    }

    /// How the tabs would fit at a width (the dashboard asks before the strip is laid out).
    func fit(forWidth width: CGFloat) -> TabFit {
        TabFit.decide(labelled: itemViews.map(\.labelledWidth), mark: Self.markWidth, room: width, inset: Self.inset)
    }

    /// The capsule's width with the tabs as they are now: it hugs them, at most the strip's width.
    var capsuleWidth: CGFloat { min(bounds.width, widths(for: fit).reduce(0, +) + 2 * Self.inset) }

    override func layout() {
        super.layout()
        fit = fit(forWidth: bounds.width)
        let widths = widths(for: fit)
        let total = widths.reduce(0, +)
        let h = Self.height
        let capsuleFrame = CGRect(x: 0, y: (bounds.height - h) / 2, width: capsuleWidth, height: h)
        capsuleGlass.frame = capsuleFrame
        capsule.frame = usesGlass ? capsuleGlass.bounds : capsuleFrame
        clip.frame = capsuleFrame
        content.frame = CGRect(x: -offset, y: 0, width: max(capsuleFrame.width, total + 2 * Self.inset), height: h)
        var x = Self.inset
        for (view, w) in zip(itemViews, widths) {
            view.showsLabel = fit == .labels
            view.frame = CGRect(x: x, y: Self.inset, width: w, height: h - 2 * Self.inset)
            view.toolTip = view.showsLabel ? nil : view.tab.title
            x += w
        }
        if fit == .scrolls { keepChosenInView() } else if offset != 0 { offset = 0; content.frame.origin.x = 0 }
        placeEdges()
        placeLens(animated: window != nil && !reduceMotion && !lensX.isUnset)
        placeHover()
    }

    private func placeLens(animated: Bool) {
        guard let chosen = itemViews.first(where: \.isChosen) else {
            lensHolder.isHidden = true
            return
        }
        lensHolder.isHidden = false
        let target = chosen.frame
        // Already there, or already on its way there.
        if animated, lensX.target == target.minX, lensW.target == target.width, link != nil || lensX.isSettled && lensX.value == target.minX && lensW.value == target.width {
            drawLens()
            return
        }
        if !animated {
            lensX.jump(to: target.minX)
            lensW.jump(to: target.width)
            stopLink()
            if reduceMotion, window != nil { fadeLens() }
        } else {
            lensX.target = target.minX
            lensW.target = target.width
            startLink()
        }
        drawLens()
    }

    /// The view that carries the lens: its glass, or under Reduce Transparency its body alone.
    private var lensHolder: NSView { usesGlass ? lensGlass : lens }

    private func drawLens() {
        let frame = CGRect(x: lensX.value, y: Self.inset, width: max(0, lensW.value), height: Self.height - 2 * Self.inset)
        lensGlass.frame = frame
        lens.frame = usesGlass ? lensGlass.bounds : frame
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ring.frame = frame.insetBy(dx: -1.5, dy: -1.5)
        ring.opacity = showsFocus ? 1 : 0
        CATransaction.commit()
    }

    /// Reduce Motion: the lens does not travel, it appears in its new place.
    private func fadeLens() {
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.2
        fade.toValue = 1
        fade.duration = 0.18
        lensHolder.layer?.add(fade, forKey: "fade")
    }

    private func startLink() {
        guard link == nil else { return }
        let new = displayLink(target: self, selector: #selector(tick(_:)))
        new.add(to: .main, forMode: .common)
        link = new
        lastStep = 0
    }

    private func stopLink() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = lastStep == 0 ? 1.0 / 120 : min(1.0 / 30, now - lastStep)
        lastStep = now
        lensX.step(dt)
        lensW.step(dt)
        drawLens()
        // Nothing ticks while nothing moves.
        if lensX.isSettled, lensW.isSettled {
            lensX.jump(to: lensX.target)
            lensW.jump(to: lensW.target)
            drawLens()
            stopLink()
        }
    }

    private func keepChosenInView() {
        guard let chosen = itemViews.first(where: \.isChosen) else { return }
        let visible = clip.bounds.width
        var next = offset
        if chosen.frame.minX - Self.inset < next { next = chosen.frame.minX - Self.inset }
        if chosen.frame.maxX + Self.inset > next + visible { next = chosen.frame.maxX + Self.inset - visible }
        setOffset(next)
    }

    private func setOffset(_ value: CGFloat) {
        let most = max(0, content.frame.width - clip.bounds.width)
        offset = min(most, max(0, value))
        content.frame.origin.x = -offset
        placeEdges()
    }

    /// A fade at each end with tabs beyond it, none without scrolling.
    private func placeEdges() {
        guard fit == .scrolls, clip.bounds.width > 0 else {
            if clip.layer?.mask != nil { clip.layer?.mask = nil }
            return
        }
        let width = clip.bounds.width, fade = min(18, width / 4)
        let most = max(0, content.frame.width - width)
        let solid = NSColor.black.cgColor, gone = NSColor.black.withAlphaComponent(0).cgColor
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        edges.frame = clip.bounds
        edges.colors = [offset > 0.5 ? gone : solid, solid, solid, offset < most - 0.5 ? gone : solid]
        edges.locations = [0, NSNumber(value: Double(fade / width)), NSNumber(value: Double(1 - fade / width)), 1]
        CATransaction.commit()
        if clip.layer?.mask !== edges { clip.layer?.mask = edges }
    }

    /// For tests: whether the left and the right end fade (more tabs that way).
    var fadedEnds: (left: Bool, right: Bool) {
        guard clip.layer?.mask === edges, let colors = edges.colors as? [CGColor], colors.count == 4 else { return (false, false) }
        return (colors[0].alpha < 0.5, colors[3].alpha < 0.5)
    }

    // MARK: Pointer

    override func scrollWheel(with event: NSEvent) {
        guard fit == .scrolls else { return super.scrollWheel(with: event) }
        let delta = abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
        setOffset(offset - delta * (event.hasPreciseScrollingDeltas ? 1 : 8))
        placeHover()
    }

    override func mouseMoved(with event: NSEvent) { hoverAt(event) }
    override func mouseEntered(with event: NSEvent) { hoverAt(event) }

    override func mouseExited(with event: NSEvent) {
        hovered = nil
        placeHover()
    }

    private func hoverAt(_ event: NSEvent) {
        pointer(at: convert(event.locationInWindow, from: nil))
    }

    /// The pointer at a point of the strip (nil: it left).
    func pointer(at stripPoint: CGPoint?) {
        let index = stripPoint.flatMap { p -> Int? in
            guard clip.frame.contains(p) else { return nil }
            let point = content.convert(p, from: self)
            return itemViews.firstIndex { $0.frame.contains(point) }
        }
        guard index != hovered else { return }
        hovered = index
        placeHover()
    }

    private func placeHover() {
        CATransaction.begin()
        CATransaction.setAnimationDuration(reduceMotion ? 0 : 0.14)
        if let hovered, itemViews.indices.contains(hovered), !itemViews[hovered].isChosen {
            hover.frame = itemViews[hovered].frame
            hover.opacity = 1
        } else {
            hover.opacity = 0
        }
        CATransaction.commit()
    }

    override func mouseDown(with event: NSEvent) {
        let point = content.convert(event.locationInWindow, from: nil)
        if let view = itemViews.first(where: { $0.frame.contains(point) }) { press(view.tab) } else { super.mouseDown(with: event) }
    }

    // MARK: Look

    private func applyTheme() {
        capsule.layer?.backgroundColor = theme.capsuleColor.cgColor
        capsule.layer?.borderColor = theme.hairlineColor.cgColor
        capsule.layer?.borderWidth = theme.increaseContrast ? 1 : 0.5
        // Reduce Transparency: the capsule's and the lens's bodies alone, no glass.
        let glass = !theme.reduceTransparency
        if glass != usesGlass || capsule.superview == nil {
            usesGlass = glass
            if glass {
                capsule.removeFromSuperview()
                capsuleGlass.contentView = capsule
                capsuleGlass.isHidden = false
                lens.removeFromSuperview()
                lensGlass.contentView = lens
                lensGlass.isHidden = false
            } else {
                capsuleGlass.contentView = nil
                capsuleGlass.isHidden = true
                addSubview(capsule, positioned: .below, relativeTo: clip)
                lensGlass.contentView = nil
                lensGlass.isHidden = true
                content.addSubview(lens, positioned: .above, relativeTo: lensGlass)
            }
            needsLayout = true
        }
        capsuleGlass.style = .regular
        lensGlass.style = .clear
        lens.layer?.backgroundColor = theme.lensColor.cgColor
        lens.layer?.borderColor = (theme.isDark ? NSColor(white: 1, alpha: theme.increaseContrast ? 0.5 : 0.12) : theme.color(theme.foreground, theme.increaseContrast ? 0.4 : 0.10)).cgColor
        lens.layer?.borderWidth = 0.5
        hover.backgroundColor = theme.hoverColor.cgColor
        ring.borderColor = theme.accentColor.withAlphaComponent(0.85).cgColor
        appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        itemViews.forEach { $0.theme = theme }
    }

    // MARK: Accessibility

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .tabGroup }
    override func accessibilityLabel() -> String? { AgentPanelKitStrings.title }
    override func accessibilityTabs() -> [Any]? { itemViews }
    override func accessibilityChildren() -> [Any]? { itemViews }
    override func accessibilityValue() -> Any? { itemViews.first(where: \.isChosen) }

    // MARK: Checks

    /// For tests: the lens's place, and whether it is still moving.
    var lensFrame: CGRect { lensHolder.frame }
    var isLensMoving: Bool { link != nil }
}

/// One tab: its mark, its name, a dot while the agent runs.
@MainActor
final class TabItemView: NSView {
    let tab: DashboardTab
    var onPress: (() -> Void)?
    var running = 0 { didSet { if running != oldValue { refresh() } } }
    var theme = AgentPanelTheme.standard { didSet { if theme != oldValue { refresh() } } }
    var markImage: ((AgentKind) -> NSImage?)? { didSet { refreshMark() } }
    var isChosen = false { didSet { if isChosen != oldValue { refresh() } } }
    var showsLabel = true { didSet { if showsLabel != oldValue { label.isHidden = !showsLabel; needsLayout = true } } }

    private let label = NSTextField(labelWithString: "")
    private let image = NSImageView()
    private let glyph = CAShapeLayer()
    private let glyphFill = CAShapeLayer()
    private let dot = CALayer()

    init(tab: DashboardTab) {
        self.tab = tab
        super.init(frame: .zero)
        wantsLayer = true
        label.font = DashboardTabStrip.font
        label.stringValue = tab.title
        label.lineBreakMode = .byClipping
        label.maximumNumberOfLines = 1
        label.setAccessibilityElement(false)
        addSubview(label)
        image.imageScaling = .scaleProportionallyUpOrDown
        image.setAccessibilityElement(false)
        addSubview(image)
        for l in [glyphFill, glyph] { layer?.addSublayer(l) }
        glyph.fillColor = nil
        glyph.lineCap = .round
        glyph.lineJoin = .round
        dot.cornerRadius = 2.5
        layer?.addSublayer(dot)
        refreshMark()
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    /// Clicks go to the strip, which knows the tabs.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    var labelledWidth: CGFloat {
        let text = ceil((tab.title as NSString).size(withAttributes: [.font: DashboardTabStrip.font]).width) + 1
        return DashboardTabStrip.padding * 2 + DashboardTabStrip.markSide + DashboardTabStrip.gap + text
    }

    override func layout() {
        super.layout()
        let side = DashboardTabStrip.markSide
        let x = showsLabel ? DashboardTabStrip.padding : (bounds.width - side) / 2
        let markFrame = CGRect(x: x, y: (bounds.height - side) / 2, width: side, height: side)
        image.frame = markFrame
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in [glyph, glyphFill] { l.frame = markFrame }
        dot.frame = CGRect(x: markFrame.maxX - 2, y: markFrame.minY - 2.5, width: 5, height: 5)
        CATransaction.commit()
        let textX = markFrame.maxX + DashboardTabStrip.gap
        label.frame = CGRect(x: textX, y: (bounds.height - 16) / 2, width: max(0, bounds.width - textX - DashboardTabStrip.padding + 1), height: 16)
    }

    private var tint: NSColor {
        switch tab {
        case .summary: isChosen ? theme.inkColor : theme.ink2Color
        case let .tool(kind): theme.tintColor(kind)
        }
    }

    private func refreshMark() {
        let side = DashboardTabStrip.markSide
        if case let .tool(kind) = tab, let made = markImage?(kind) {
            image.image = made
            image.isHidden = false
            glyph.path = nil
            glyphFill.path = nil
        } else {
            image.isHidden = true
            image.image = nil
            let box = CGRect(x: 0, y: 0, width: side, height: side)
            switch tab {
            case .summary:
                // The dashboard's own mark: the bars of its button in the panel's tools.
                let s = side / 18, path = CGMutablePath()
                for (x, top) in [(4.5, 10.0), (9, 4.5), (13.5, 7.5)] {
                    path.move(to: CGPoint(x: x * s, y: 14 * s))
                    path.addLine(to: CGPoint(x: x * s, y: top * s))
                }
                glyph.path = path
                glyph.lineWidth = 2 * s * 1.1
                glyphFill.path = nil
            case let .tool(kind):
                glyph.path = AgentGlyph(kind: kind).path(in: box).cgPath
                glyph.lineWidth = max(1.2, side / 9)
                glyphFill.path = AgentGlyph(kind: kind, filled: true).path(in: box).cgPath
            }
        }
        refresh()
    }

    private func refresh() {
        label.textColor = isChosen ? theme.inkColor : theme.ink2Color
        image.contentTintColor = tint
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glyph.strokeColor = tint.cgColor
        glyphFill.fillColor = tint.withAlphaComponent(0.9).cgColor
        dot.backgroundColor = theme.liveColor.cgColor
        dot.isHidden = running == 0
        CATransaction.commit()
        setAccessibilityValue(NSNumber(value: isChosen ? 1 : 0))
    }

    // MARK: Accessibility: a tab, as AppKit's tab views make them.

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .radioButton }
    /// The subrole AppKit gives its own tabs ("AXTabButton").
    override func accessibilitySubrole() -> NSAccessibility.Subrole? { .tabButtonSubrole }
    override func accessibilityLabel() -> String? {
        running > 0 ? tab.title + ", " + AgentPanelKitStrings.running(running) : tab.title
    }
    override func accessibilityValue() -> Any? { NSNumber(value: isChosen ? 1 : 0) }
    override func isAccessibilitySelected() -> Bool { isChosen }
    override func accessibilityPerformPress() -> Bool {
        onPress?()
        return onPress != nil
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// A value that follows its target on a spring (response 0.32 s, a little bounce), keeping its speed when the target moves.
struct SpringValue {
    var value: CGFloat = 0
    var velocity: CGFloat = 0
    var target: CGFloat = 0
    private(set) var isUnset = true
    var response: CGFloat = 0.32
    var damping: CGFloat = 0.82

    mutating func jump(to v: CGFloat) {
        value = v
        target = v
        velocity = 0
        isUnset = false
    }

    mutating func step(_ dt: CGFloat) {
        let omega = 2 * .pi / response
        let force = -omega * omega * (value - target) - 2 * damping * omega * velocity
        velocity += force * dt
        value += velocity * dt
    }

    var isSettled: Bool { abs(value - target) < 0.3 && abs(velocity) < 3 }
}
