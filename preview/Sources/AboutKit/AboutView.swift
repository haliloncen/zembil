import AppKit
import NotchKit

/// "Zembil Hakkında": a scene, not a dialog. The basket comes down on its rope from the top edge with the name, the four
/// creatures live around it, and below is the developer's card and a quiet line of thanks.
///
/// Zembil shows it as the settings window's About section (`SettingsContext.aboutPage`, docs/v2/settingswindow.md), in the
/// window's colours; the demos may still show it in `ChromeView.presentSurface`. Nothing ticks unless something moves:
/// the creatures tick only during a gesture and pause while the page cannot be seen, the parallax runs on the render
/// server.
@MainActor
public final class AboutView: NSView {
    public enum Opening: String, Sendable { case automatic, full, short, still }

    public static let preferredWidth: CGFloat = 560
    /// What the page needs without scrolling.
    public var preferredSize: CGSize { preferredSize(width: Self.preferredWidth) }
    /// What the page needs without scrolling at a narrower width: the card grows when its rows wrap.
    /// Hosted in a page (`hostedInPage`), the thanks' list counts while it is open: the page grows with it.
    public func preferredSize(width: CGFloat) -> CGSize {
        let w = min(Self.preferredWidth, width)
        return CGSize(width: w, height: contentHeight(width: w, withList: hostedInPage && listShown))
    }

    /// Hosted in a page that scrolls and has a ground of its own (the settings window's About section): no scroll view
    /// of its own, so that the wheel and the trackpad move one page, not a box inside a box; the page is as tall as its
    /// content, the thanks' list included while it is open (`preferredSize`, told by `onLayoutChange`); and the light
    /// behind the basket fades out before the page's edges instead of ending there in a hard rectangle. false: the page
    /// scrolls itself (a surface of a fixed size, the demos).
    public var hostedInPage = false {
        didSet {
            guard hostedInPage != oldValue else { return }
            if hostedInPage {
                scroll.documentView = nil
                scroll.removeFromSuperview()
                addSubview(page)
            } else {
                page.removeFromSuperview()
                scroll.documentView = page
                addSubview(scroll, positioned: .below, relativeTo: nil)
            }
            hero.fadesEdges = hostedInPage
            needsLayout = true
            onLayoutChange?()
        }
    }

    /// The page scrolls itself (an `NSScrollView` of its own holds it); false while hosted in a page.
    var scrollsItself: Bool { page.enclosingScrollView === scroll && scroll.superview === self }

    public var theme: AboutTheme { didSet { if theme != oldValue { restyle() } } }
    /// How the next presentation opens. `automatic`: the full moment once per launch, then a short one.
    public var opening: Opening = .automatic
    public var reduceMotionOverride: Bool? { didSet { restyle() } }
    public var increaseContrastOverride: Bool? { didSet { restyle() } }
    public var reduceTransparencyOverride: Bool? { didSet { restyle() } }
    /// Reports what happens, for the demo's log.
    public var onEvent: ((String) -> Void)?
    /// The update rows under the version chip (docs/v2/updates.md); nil hides them.
    public var update: AboutUpdate? {
        didSet {
            guard update != oldValue else { return }
            if let update { hero.updates.update = update }
            hero.showsUpdates = update != nil
            needsLayout = true
            onLayoutChange?()
        }
    }
    /// "Checked 3 min. ago" again, when the page is shown.
    public func refreshUpdateRows() { hero.updates.refresh() }
    /// A control of the update rows was used.
    public var onUpdateAction: ((AboutUpdateAction) -> Void)?
    /// The page's height may have changed (the update rows came or went): the host asks `preferredSize` again.
    public var onLayoutChange: (() -> Void)?
    /// The clock of "Checked 3 min. ago"; pictures and tests hold it still.
    public var now: () -> Date {
        get { hero.updates.now }
        set { hero.updates.now = newValue; hero.updates.refresh() }
    }

    public let content: AboutContent
    let version: AboutVersion
    private(set) var style: AboutStyle
    private let scroll = NSScrollView()
    private let page = PageView()
    let hero: AboutHero
    let card: DeveloperCard
    let cat = MascotFigureView(kind: .cat, scale: 1.9)
    let thanks: DisclosureLine
    let list: CreditsList
    private var listShown = false

    private var tracking: NSTrackingArea?
    private var pointer: CGPoint?
    private var hovered: MascotFigureView?
    private var pending: [DispatchWorkItem] = []
    private(set) var isOpening = false
    /// Layer time at which the last full opening started; its animations begin relative to it (for the demo's film strip).
    public private(set) var openingStart: CFTimeInterval?
    private var clicks: [TimeInterval] = []
    private var treats = 0
    private static var playedFull = false

    public init(content: AboutContent = .standard(), version: AboutVersion = .current, theme: AboutTheme = .dark) {
        self.content = content
        self.version = version
        self.theme = theme
        style = AboutStyle(theme: theme, increasedContrast: false, reducedTransparency: false, reducedMotion: false)
        hero = AboutHero(content: content, version: version, style: style)
        card = DeveloperCard(person: content.developer, made: content.made, style: style)
        // The packages by name, the themes together.
        let detail = AboutKitStrings.thanksDetail(content.credits.filter { $0.package != nil }.map(\.name).joined(separator: ", "))
        thanks = DisclosureLine(title: AboutKitStrings.thanks, detail: detail, style: style)
        list = CreditsList(credits: content.credits, ownLicence: content.ownLicence, style: style)
        super.init(frame: CGRect(origin: .zero, size: CGSize(width: Self.preferredWidth, height: 620)))
        wantsLayer = true

        scroll.drawsBackground = false
        scroll.contentView.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.verticalScrollElasticity = .none
        scroll.horizontalScrollElasticity = .none
        scroll.documentView = page
        addSubview(scroll)

        page.addSubview(hero)
        page.addSubview(card)
        card.addSubview(cat)
        page.addSubview(thanks)
        page.addSubview(list)
        list.isHidden = true
        thanks.action = { [weak self] in self?.setThanks(open: !(self?.listShown ?? true)) }
        list.onResize = { [weak self] in self?.relayout(reveal: nil) }
        hero.chip.onCopy = { [weak self] in self?.onEvent?("copied: \($0)") }
        hero.updates.onAction = { [weak self] action in
            self?.onEvent?("update: \(action)")
            self?.onUpdateAction?(action)
        }
        for f in allFigures {
            f.pointerOffset = { [weak self, weak f] in
                guard let self, let f, let p = pointer else { return nil }
                let c = convert(f.bodyCenter, from: f)
                return (Double(p.x - c.x), Double(p.y - c.y))
            }
        }
        for c in allControls { c.onTab = { [weak self] in self?.tab(from: $0, forward: $1) } }

        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AboutKitStrings.aboutZembil)
        restyle()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    public override var isFlipped: Bool { true }
    public override var acceptsFirstResponder: Bool { true }
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    @objc private func displayOptionsChanged() { restyle() }

    /// The creatures on the page now; the cat stays away when the page is too narrow for it.
    var figures: [MascotFigureView] { hero.figures + (cat.isHidden ? [] : [cat]) }
    private var allFigures: [MascotFigureView] { hero.figures + [cat] }
    private var allControls: [PageControl] { hero.controls + hero.updates.controls + card.controls + [thanks] + list.rows }
    /// In the order of Tab and of reading.
    private var controls: [PageControl] { hero.controls + card.controls + [thanks] + (listShown ? list.controls : []) }

    // MARK: style

    private func restyle() {
        let ws = NSWorkspace.shared
        style = AboutStyle(theme: theme,
                           increasedContrast: increaseContrastOverride ?? ws.accessibilityDisplayShouldIncreaseContrast,
                           reducedTransparency: reduceTransparencyOverride ?? ws.accessibilityDisplayShouldReduceTransparency,
                           reducedMotion: reduceMotionOverride ?? ws.accessibilityDisplayShouldReduceMotion)
        appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        hero.style = style
        card.style = style
        thanks.style = style
        list.style = style
        allFigures.forEach { $0.setReduceMotion(style.reducedMotion) }
        needsLayout = true
    }

    // MARK: layout

    private func contentHeight(width: CGFloat, withList: Bool) -> CGFloat {
        let spot = catSpot(pageWidth: width)
        let thanksHeight = thanks.height(width: min(width - 48, thanks.fittingWidth))
        var h = hero.height(width: width) + card.height(width: width - 48, madeEnd: spot?.madeEnd) + 14 + thanksHeight + 16
        if withList { h += 6 + list.height(width: width - 48) + 12 }
        return h
    }

    /// Where the cat lies on the card's top edge (x of its view in the card), and where the line over the name has to end
    /// beside it. Over the card's right end; on a narrower page further right, clear of the version chip above the card
    /// and, while there is room, of the line over the name; nil when it would not be clear of the chip anywhere.
    func catSpot(pageWidth w: CGFloat) -> (x: CGFloat, madeEnd: CGFloat)? {
        let cardWidth = w - 48, support = CGPoint(x: 60, y: 70)
        cat.place(at: support, onDark: style.dark)
        let body = cat.bodyFrame, gap: CGFloat = 10
        let last = cardWidth - 6 - body.maxX
        // The chip is centred on the page; the card starts 24 pt in.
        let chipEnd = w / 2 + hero.centreWidth(pageWidth: w) / 2 - 24
        var x = max(cardWidth - 150, chipEnd + 12 - body.minX)
        guard x <= last else { return nil }
        // The line over the name on one line, if moving over makes room for it.
        let oneLine = card.madeStart + card.made.fit().width + gap - body.minX
        if oneLine > x, oneLine <= last { x = oneLine }
        return (x, x + body.minX - gap)
    }

    public override func layout() {
        super.layout()
        relayout(reveal: nil)
    }

    private func relayout(reveal: NSView?) {
        let w = bounds.width
        scroll.frame = bounds
        let total = hostedInPage ? bounds.height : max(bounds.height, contentHeight(width: w, withList: listShown))
        page.frame = CGRect(x: 0, y: 0, width: w, height: total)
        let heroHeight = hero.height(width: w)
        hero.frame = CGRect(x: 0, y: 0, width: w, height: heroHeight)
        // The cat lies on the card's top edge, paws and tail over the edge.
        let spot = catSpot(pageWidth: w)
        cat.isHidden = spot == nil
        if let spot { cat.frame = CGRect(x: spot.x, y: -70, width: 120, height: 110) }
        if spot == nil, hovered === cat { setHovered(nil) }
        card.madeEnd = spot?.madeEnd
        let ch = card.height(width: w - 48, madeEnd: spot?.madeEnd)
        card.frame = CGRect(x: 24, y: heroHeight, width: w - 48, height: ch)
        let tw = min(w - 48, thanks.fittingWidth)
        thanks.frame = CGRect(x: (w - tw) / 2, y: card.frame.maxY + 14, width: tw, height: thanks.height(width: tw))
        list.frame = CGRect(x: 24, y: thanks.frame.maxY + 6, width: w - 48, height: list.height(width: w - 48))
        if let reveal { page.scrollToVisible(reveal.frame.insetBy(dx: 0, dy: -12)) }
    }

    // MARK: thanks

    public var isThanksOpen: Bool { listShown }

    public func setThanks(open: Bool) {
        guard open != listShown else { return }
        listShown = open
        thanks.isOpen = open
        list.isHidden = !open
        relayout(reveal: open ? list : nil)
        // Hosted, the page itself grows or shrinks by the list: the host asks its height again.
        onLayoutChange?()
        if open, !style.reducedMotion {
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 0
            a.toValue = 1
            a.duration = 0.24
            list.layer?.add(a, forKey: "in")
        }
        if hostedInPage {
            // The host's page scrolls to the list once it has grown (on the next turn, after the host's layout).
            if open { DispatchQueue.main.async { [weak self] in self.map { $0.page.scrollToVisible($0.list.frame.insetBy(dx: 0, dy: -12)) } } }
        } else if open {
            scrollTo(list)
        } else {
            scroll.contentView.scroll(to: .zero)
            scroll.reflectScrolledClipView(scroll.contentView)
        }
        onEvent?("thanks \(open ? "open" : "closed")")
    }

    private func scrollTo(_ v: NSView) {
        let visible = scroll.contentView.bounds.height, target = page.convert(v.bounds, from: v)
        let y = max(0, min(page.bounds.height - visible, target.maxY + 16 - visible))
        guard y > scroll.contentView.bounds.minY + 0.5 else { return }
        if style.reducedMotion {
            scroll.contentView.scroll(to: CGPoint(x: 0, y: y))
        } else {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.32
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.8, 0.2, 1)
                scroll.contentView.animator().setBoundsOrigin(CGPoint(x: 0, y: y))
            }
        }
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    // MARK: opening

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let tracking { removeTrackingArea(tracking) }
        tracking = nil
        guard window != nil else {
            finishOpening()
            pointer = nil
            setHovered(nil)
            return
        }
        let t = NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
        layoutSubtreeIfNeeded()
        beginOpening()
    }

    private func beginOpening() {
        finishOpening()
        scroll.contentView.scroll(to: .zero)
        let mode: Opening = style.reducedMotion ? .still : opening == .automatic ? (Self.playedFull ? .short : .full) : opening
        onEvent?("opening \(mode.rawValue)")
        switch mode {
        case .full:
            Self.playedFull = true
            playFull()
        case .short:
            playShort()
        case .still, .automatic:
            allFigures.forEach { $0.alphaValue = 1 }
        }
    }

    private func after(_ seconds: Double, _ run: @escaping () -> Void) {
        let item = DispatchWorkItem(block: run)
        pending.append(item)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }

    /// The moment: the basket comes down on its rope, the name falls out of it into its place, the flame lights up after
    /// it, then the rest settles and the others arrive. About 1.9 s; a click, a key or the wheel ends it at once.
    private func playFull() {
        isOpening = true
        allFigures.forEach { $0.alphaValue = 0 }
        let now = CACurrentMediaTime()
        openingStart = now
        after(0.08) { [weak self] in self?.show(self?.hero.basket) }
        // The name comes out of the basket: from its middle, small, then down onto the line with a little give.
        if let layer = hero.wordmark.layer {
            let f = hero.wordmark.frame, basket = hero.convert(hero.basket.bodyCenter, from: hero.basket)
            let dx = basket.x - f.midX, dy = basket.y - f.midY
            let center = CATransform3DMakeTranslation(f.width / 2, f.height / 2, 0)
            let start = CATransform3DConcat(CATransform3DConcat(CATransform3DTranslate(CATransform3DIdentity, -f.width / 2, -f.height / 2, 0), CATransform3DMakeScale(0.3, 0.3, 1)),
                                            CATransform3DTranslate(center, dx, dy, 0))
            reveal(layer, from: start, at: now + 0.62, response: 0.5, damping: 0.62)
        }
        after(0.98) { [weak self] in self?.show(self?.hero.flame) }
        let rise = CATransform3DMakeTranslation(0, 10, 0)
        for (i, v) in ([hero.tagline, hero.summary, hero.chip] + hero.projectLinks as [NSView]).enumerated() {
            if let l = v.layer { reveal(l, from: rise, at: now + 0.86 + Double(i) * 0.07, response: 0.42, damping: 0.86) }
        }
        if let l = card.layer { reveal(l, from: CATransform3DMakeTranslation(0, 18, 0), at: now + 1.0, response: 0.5, damping: 0.84) }
        if let l = thanks.layer { reveal(l, from: CATransform3DIdentity, at: now + 1.25, response: 0.4, damping: 1) }
        after(1.18) { [weak self] in self?.show(self?.cat) }
        after(1.34) { [weak self] in self?.show(self?.hero.bat) }
        after(1.95) { [weak self] in self?.isOpening = false }
    }

    /// Later visits: everything is there at once; the basket nods, the name settles from a few points above.
    private func playShort() {
        allFigures.forEach { $0.alphaValue = 1 }
        let now = CACurrentMediaTime()
        if let l = hero.title.layer { reveal(l, from: CATransform3DMakeTranslation(0, -5, 0), at: now + 0.05, response: 0.36, damping: 0.9) }
        after(0.2) { [weak self] in self?.hero.basket.hello() }
    }

    private func show(_ figure: MascotFigureView?) {
        guard let figure, !figure.isHidden else { return }
        figure.alphaValue = 1
        figure.arrive()
    }

    /// Fades in and springs from `from` to where the layer is; before `at` it waits unseen.
    private func reveal(_ layer: CALayer, from: CATransform3D, at time: CFTimeInterval, response: Double, damping: Double) {
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = 0.22
        fade.beginTime = time
        fade.fillMode = .backwards
        layer.add(fade, forKey: "open.fade")
        guard !CATransform3DIsIdentity(from) else { return }
        let move = CASpringAnimation(keyPath: "transform")
        move.mass = 1
        move.stiffness = pow(2 * .pi / response, 2)
        move.damping = 4 * .pi * damping / response
        move.fromValue = from
        move.toValue = layer.transform
        move.duration = move.settlingDuration
        move.beginTime = time
        move.fillMode = .backwards
        layer.add(move, forKey: "open.move")
    }

    /// Everything at its place now.
    private func finishOpening() {
        pending.forEach { $0.cancel() }
        pending.removeAll()
        guard isOpening else { return }
        isOpening = false
        for l in [hero.wordmark.layer, hero.tagline.layer, hero.summary.layer, hero.chip.layer, card.layer, thanks.layer, hero.title.layer] + hero.projectLinks.map(\.layer) {
            l?.removeAnimation(forKey: "open.fade")
            l?.removeAnimation(forKey: "open.move")
        }
        allFigures.forEach { $0.alphaValue = 1 }
        // A note for the demo's log, not shown. l10n-scan: off
        onEvent?("opening cut short")
        // l10n-scan: on
    }

    // MARK: pointer

    public override func mouseMoved(with event: NSEvent) { pointerMoved(to: convert(event.locationInWindow, from: nil)) }
    public override func mouseEntered(with event: NSEvent) { pointerMoved(to: convert(event.locationInWindow, from: nil)) }
    public override func mouseExited(with event: NSEvent) { pointerMoved(to: nil) }

    /// Depth: the far things move more than the near ones, against the pointer, and the creatures look at it.
    private func pointerMoved(to p: CGPoint?) {
        pointer = p
        let n = p.map { CGPoint(x: max(-1, min(1, ($0.x - bounds.midX) / (bounds.width / 2))), y: max(-1, min(1, ($0.y - 200) / 300))) } ?? .zero
        if !style.reducedMotion {
            glide(hero.sky, CGPoint(x: -n.x * 14, y: -n.y * 8))
            glide(hero.hanging, CGPoint(x: n.x * 6, y: n.y * 2.5))
            glide(hero.title, CGPoint(x: n.x * 2.5, y: n.y * 1))
        }
        guard let p else { return setHovered(nil) }
        setHovered(figure(at: p))
        for f in figures where f.alphaValue > 0 {
            let c = convert(f.bodyCenter, from: f)
            f.notice(dx: Double(p.x - c.x), dy: Double(p.y - c.y))
        }
    }

    private func glide(_ view: NSView, _ offset: CGPoint) {
        guard let layer = view.layer else { return }
        let to = CATransform3DMakeTranslation(offset.x, offset.y, 0)
        let from = layer.presentation()?.sublayerTransform ?? layer.sublayerTransform
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.sublayerTransform = to
        let a = CASpringAnimation(keyPath: "sublayerTransform")
        a.mass = 1
        a.stiffness = pow(2 * .pi / 0.7, 2)
        a.damping = 4 * .pi * 1.0 / 0.7
        a.fromValue = from
        a.toValue = to
        a.duration = a.settlingDuration
        layer.add(a, forKey: "parallax")
        CATransaction.commit()
    }

    private func figure(at p: CGPoint) -> MascotFigureView? {
        figures.first { $0.alphaValue > 0 && convert($0.bodyFrame, from: $0).insetBy(dx: -4, dy: -4).contains(p) }
    }

    private func setHovered(_ f: MascotFigureView?) {
        guard f !== hovered else { return }
        hovered?.pointer(over: false)
        hovered = f
        f?.pointer(over: true)
    }

    // MARK: clicks and keys

    public override func mouseDown(with event: NSEvent) {
        finishOpening()
        let p = convert(event.locationInWindow, from: nil)
        if let f = figure(at: p) { tapped(f) }
    }

    public override func scrollWheel(with event: NSEvent) {
        finishOpening()
        super.scrollWheel(with: event)
    }

    public override func keyDown(with event: NSEvent) {
        finishOpening()
        let plain = event.modifierFlags.intersection([.command, .control, .option]).isEmpty
        if plain, event.keyCode == 48, let first = event.modifierFlags.contains(.shift) ? controls.last : controls.first {
            window?.makeFirstResponder(first)
            return
        }
        super.keyDown(with: event)
    }

    /// Moves the keyboard through the page's controls in reading order.
    private func tab(from control: PageControl, forward: Bool) {
        finishOpening()
        let all = controls
        guard let i = all.firstIndex(where: { $0 === control }) else { return }
        let next = all[(i + (forward ? 1 : all.count - 1)) % all.count]
        window?.makeFirstResponder(next)
        let r = page.convert(next.bounds, from: next)
        // Hosted, the host's page scrolls (`scrollToVisible` goes up to it).
        if hostedInPage || !scroll.contentView.bounds.contains(r) { page.scrollToVisible(r.insetBy(dx: 0, dy: -16)) }
    }

    public func focusFirstControl() { controls.first.map { _ = window?.makeFirstResponder($0) } }

    /// A creature was clicked. Three quick clicks call all four together.
    private func tapped(_ f: MascotFigureView) {
        let now = CACurrentMediaTime()
        clicks = clicks.filter { now - $0 < 0.9 } + [now]
        if clicks.count >= 3 {
            clicks.removeAll()
            gather()
            return
        }
        if f === hero.basket {
            f.nudge()
            dropTreat()
        } else {
            f.trick()
        }
        onEvent?("tap \(f.kind.rawValue)")
    }

    /// Everybody at once, the way each of them is glad.
    private func gather() {
        for (i, f) in figures.enumerated() {
            if i == 0 { f.celebrate() } else { after(Double(i) * 0.07) { f.celebrate() } }
        }
        onEvent?("gather")
    }

    // MARK: what falls out of the basket

    /// A simit falls out of the basket, bounces on the name and rolls off its end. Core Animation carries it; nothing
    /// ticks here.
    private func dropTreat() {
        guard !style.reducedMotion, let pageLayer = page.layer else { return }
        treats += 1
        let start = page.convert(CGPoint(x: hero.basket.bodyFrame.midX, y: hero.basket.bodyFrame.maxY - 14), from: hero.basket)
        let top = hero.wordmarkTop
        let floor = page.convert(CGPoint(x: 0, y: top.y), from: hero).y
        let from = page.convert(CGPoint(x: top.from, y: 0), from: hero).x, to = page.convert(CGPoint(x: top.to, y: 0), from: hero).x
        let path = Self.fall(start: start, floor: floor, from: from, to: to, vx: treats % 2 == 0 ? -70 : 80, until: page.bounds.height)
        let simit = Self.simit(diameter: 18)
        simit.position = path.points.last ?? start
        pageLayer.addSublayer(simit)
        CATransaction.begin()
        CATransaction.setCompletionBlock { simit.removeFromSuperlayer() }
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = path.points.map { NSValue(point: $0) }
        move.keyTimes = path.times.map { NSNumber(value: $0 / path.duration) }
        move.duration = path.duration
        move.calculationMode = .linear
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = (treats % 2 == 0 ? 1 : -1) * path.duration * 5
        spin.duration = path.duration
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.keyTimes = [0, 0.06, 0.8, 1]
        fade.duration = path.duration
        let group = CAAnimationGroup()
        group.animations = [move, spin, fade]
        group.duration = path.duration
        group.fillMode = .forwards
        group.isRemovedOnCompletion = false
        simit.add(group, forKey: "fall")
        simit.opacity = 0
        CATransaction.commit()
        // The others look at it.
        after(0.25) { [weak self] in
            guard let self else { return }
            for f in [cat, hero.flame, hero.bat] { f.glance(x: f === hero.bat ? 0.3 : -0.2, y: 0.6) }
        }
        onEvent?("treat")
    }

    /// A ball thrown down: it bounces on the line between `from` and `to`, rolls off the end and falls out of sight.
    static func fall(start: CGPoint, floor: CGFloat, from: CGFloat, to: CGFloat, vx: CGFloat, until bottom: CGFloat) -> (points: [CGPoint], times: [Double], duration: Double) {
        var p = start, v = CGVector(dx: vx, dy: -60)
        let g: CGFloat = 1500, dt: CGFloat = 1.0 / 60, r: CGFloat = 9
        var points = [p], times = [0.0], t = 0.0, bounces = 0
        while t < 1.8, p.y < bottom + 20 {
            v.dy += g * dt
            p.x += v.dx * dt
            p.y += v.dy * dt
            if v.dy > 0, p.y + r >= floor, p.y + r - v.dy * dt <= floor + 1, p.x > from, p.x < to {
                p.y = floor - r
                v.dy = bounces < 2 ? -v.dy * 0.42 : 0
                v.dx *= 0.85
                bounces += 1
                if bounces > 2 { v.dx = v.dx < 0 ? min(v.dx, -150) : max(v.dx, 150) } // rolls on, off the end
            }
            if bounces > 2, p.x > from, p.x < to { p.y = floor - r }
            t += Double(dt)
            points.append(p)
            times.append(t)
        }
        return (points, times, t)
    }

    static func simit(diameter d: CGFloat) -> CALayer {
        let root = CALayer()
        root.bounds = CGRect(x: 0, y: 0, width: d, height: d)
        let ring = CAShapeLayer()
        ring.path = CGPath(ellipseIn: root.bounds.insetBy(dx: d * 0.17, dy: d * 0.17), transform: nil)
        ring.fillColor = nil
        ring.strokeColor = NSColor(rgb: 0xB8692A).cgColor
        ring.lineWidth = d * 0.3
        let lit = CAShapeLayer()
        lit.path = ring.path
        lit.fillColor = nil
        lit.strokeColor = NSColor(rgb: 0xE3A25A).cgColor
        lit.lineWidth = d * 0.13
        lit.strokeStart = 0.55
        lit.strokeEnd = 0.95
        lit.lineCap = .round
        let seeds = CAShapeLayer()
        let s = CGMutablePath()
        for i in 0..<9 {
            let a = CGFloat(i) / 9 * 2 * .pi + 0.3, rr = d * 0.33 + (i % 2 == 0 ? 1 : -1) * d * 0.05
            let c = CGPoint(x: d / 2 + cos(a) * rr, y: d / 2 + sin(a) * rr)
            s.addEllipse(in: CGRect(x: c.x - 0.8, y: c.y - 0.5, width: 1.6, height: 1.0), transform: CGAffineTransform(translationX: c.x, y: c.y).rotated(by: a).translatedBy(x: -c.x, y: -c.y))
        }
        seeds.path = s
        seeds.fillColor = NSColor(rgb: 0xFFF2D6).cgColor
        for l in [ring, lit, seeds] { l.frame = root.bounds; l.contentsScale = 2; root.addSublayer(l) }
        root.shadowColor = NSColor.black.cgColor
        root.shadowOpacity = 0.25
        root.shadowRadius = 1.5
        root.shadowOffset = CGSize(width: 0, height: -1)
        return root
    }

    // MARK: accessibility

    public override func accessibilityChildren() -> [Any]? {
        var out: [Any] = [hero.wordmark, hero.tagline, hero.summary, hero.chip]
        if hero.showsUpdates { out += [hero.updates.button, hero.updates.note, hero.updates.toggle] }
        out += hero.projectLinks
        out.append(card)
        out.append(thanks)
        if listShown { out += list.readingOrder }
        return out
    }

    // MARK: for tools

    /// The page as text: what VoiceOver reads, in its order, and where each thing is (page points from the top left).
    public var describeForTesting: String {
        func line(_ v: NSView) -> String {
            let r = page.convert(v.bounds, from: v)
            let what = (v.accessibilityLabel() ?? (v as? NSTextField)?.stringValue ?? "").replacingOccurrences(of: "\n", with: " ")
            return String(format: "%@ “%@” @%.0f,%.0f %.0fx%.0f", "\(v.accessibilityRole()?.rawValue ?? "-")", String(what.prefix(70)), r.minX, r.minY, r.width, r.height)
        }
        var lines = (accessibilityChildren() ?? []).compactMap { $0 as? NSView }.flatMap { v -> [String] in
            v === card ? [line(v)] + (card.accessibilityChildren() ?? []).compactMap { $0 as? NSView }.map { "  " + line($0) } : [line(v)]
        }
        lines.append("tab: " + controls.map { $0.accessibilityLabel() ?? "?" }.joined(separator: " → "))
        lines.append("figures: " + figures.map { f in
            let r = convert(f.bodyFrame, from: f)
            return String(format: "%@ %.0f,%.0f %.0fx%.0f", f.kind.rawValue, r.minX, r.minY, r.width, r.height)
        }.joined(separator: " · "))
        lines.append("links: " + content.allLinks.map(\.url.absoluteString).joined(separator: " "))
        return lines.joined(separator: "\n")
    }

    /// Clicks without a pointer: `basket`, `bat`, `cat`, `flame`, `version`, `update` (check or restart), `automatic`,
    /// `thanks`, `credit N`, or a link by its title.
    @discardableResult public func pressForTesting(_ target: String) -> Bool {
        finishOpening()
        if target == "update", hero.showsUpdates { hero.updates.button.activate(); return true }
        if target == "automatic", hero.showsUpdates { hero.updates.toggle.activate(); return true }
        if let f = figures.first(where: { $0.kind.rawValue == target || (target == "basket" && $0.kind == .zembil) }) { tapped(f); return true }
        if target == "version" { hero.chip.activate(); return true }
        if target == "thanks" { thanks.activate(); return true }
        if target.hasPrefix("credit "), let i = Int(target.dropFirst(7)), list.rows.indices.contains(i) { list.rows[i].activate(); return true }
        if let link = allControls.compactMap({ $0 as? LinkControl }).first(where: { $0.link.title == target }) ?? list.controls.compactMap({ $0 as? LinkControl }).first(where: { $0.link.title == target }) {
            link.activate()
            return true
        }
        return false
    }

    /// Moves the pointer the page believes in, in its own points; nil: the pointer left.
    public func hoverForTesting(at p: CGPoint?) { pointerMoved(to: p) }

    /// Shows the keyboard ring on the control at `index` of the Tab order, without a keyboard.
    public func focusForTesting(_ index: Int) {
        let all = controls
        guard all.indices.contains(index) else { return }
        window?.makeFirstResponder(all[index])
    }

    /// The creature by its kind, for the demo.
    public func figure(_ kind: MascotKind) -> MascotFigureView? { allFigures.first { $0.kind == kind } }

    /// Every creature at rest and no work pending: nothing will move until something happens.
    public var isQuiet: Bool { pending.allSatisfy(\.isCancelled) && !isOpening && allFigures.allSatisfy(\.isResting) }
}

/// The document of the scroll view.
private final class PageView: NSView {
    override var isFlipped: Bool { true }
}
