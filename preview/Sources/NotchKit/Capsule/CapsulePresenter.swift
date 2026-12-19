import AppKit
import QuartzCore

/// The island on a display without a camera housing: a capsule of dark glass in the middle of the menu bar. A card hangs
/// from it; the capsule, down to mascot and mark, stays in the menu bar as its neck, so no menu is ever covered.
@MainActor
final class CapsulePresenter: IslandPresenter {
    private let capsule: CapsuleView
    private var cardKey = ""
    /// A full-screen app hides the menu bar here: running work is not shown, questions and results come as a card.
    var isBarHidden = false
    /// Its mascot stays when there is nothing to report. Otherwise it comes and goes with the capsule.
    var isHome = false
    private var content = CapsuleContent()
    private var fit = CapsuleFit()

    override init(displayID: CGDirectDisplayID, screenIndex: Int, geometry: ScreenGeometry, level: NSWindow.Level) {
        capsule = CapsuleView(shape: CapsuleShape(head: 54, body: 54, top: 0, bottom: 24, shoulder: 33, alpha: 0))
        super.init(displayID: displayID, screenIndex: screenIndex, geometry: geometry, level: level)
        root.stage.subviews.forEach { $0.removeFromSuperview() }
        root.stage.addSubview(capsule)
        hitPanel.setAccessibilityElement(false)
        root.setAccessibilityElement(true)
        root.setAccessibilityRole(.button)
        root.spoken = { [weak self] in self?.spoken ?? "" }
        capsule.onRest = { [weak self] in self?.settle() }
    }

    override var isSeen: Bool { didSet { if isSeen != oldValue { showLife() } } }

    /// What VoiceOver reads: what runs and how long.
    var spoken: String { content.spoken(now: RunClock.now) }
    var markInfo: String { capsule.mark.superview == nil ? "-" : capsule.mark.shape.map { "\($0)" } ?? "?" }

    // MARK: mascot

    override func host(_ mascot: MascotView) {
        capsule.mascotHost.addSubview(mascot)
    }

    override var mascotOrigin: CGPoint {
        let s = capsule.shape
        return CGPoint(x: stageCenterX - s.head / 2, y: s.top)
    }

    override func mascotPlace(_ v: IslandView, _ l: IslandLayout, _ kind: MascotKind) -> MascotPlace {
        MascotPlace(x: fit.mascotX, y: 0, stance: .beside(kind, height: fit.height, half: CapsuleFit.mascotHalf), ledge: false)
    }

    // MARK: showing

    private var room: CGFloat { CapsuleRoom.width(screen: geometry.screenFrame.width) }

    override func render(animated: Bool) {
        let model = scene.model, focus = scene.suppressed ? nil : model.focus
        let active = Array(model.active.prefix(4)), creature = hasMascot && isHome
        let height = CapsuleRoom.height(menuBar: geometry.menuBarHeight)
        var said = focus == nil ? CapsuleContent() : CapsuleContent(model)
        func choose(_ hover: Bool) -> IslandView {
            let v = model.view(hover: hover, peek: scene.peek, suppressed: scene.suppressed, details: scene.details, mascot: creature)
            if isBarHidden { return v == .toast || v == .ask ? v : .none }
            return v == .nudge ? (creature ? .perch : .none) : v
        }
        func fitted(_ v: IslandView) -> CapsuleFit {
            CapsuleFit.make(said, height: height, room: room, mascot: hasMascot, wide: v == .mini || (v == .dot && scene.telling), bare: v.isCard, now: RunClock.now)
        }
        func place(_ v: IslandView, _ c: CapsuleFit) -> IslandLayout {
            var g = geometry
            if isBarHidden { g.menuBarHeight = 0 }
            return IslandLayout.make(v, geometry: g, focus: focus, listCount: active.count, mascot: hasMascot, capsule: isBarHidden ? nil : c, foot: scene.footHeight)
        }

        // At rest the capsule takes clicks.
        let resting: IslandView = focus == nil ? (creature ? .perch : .none) : focus?.state == .busy || focus?.state == .waiting ? .mini : .dot
        placeHitPanel(isBarHidden || resting == .none ? nil : place(resting, fitted(resting)).hitRect(in: geometry))
        var v = choose(hover)
        if dropHover(card: v.isCard ? place(v, fitted(v)).hitRect(in: geometry) : nil) { v = choose(false) }
        // While a card hangs from it only the neck is drawn in the bar, and the menu bar beside the neck keeps its clicks.
        // The pointer there is still over the card's area, so the card stays open.
        if v.isCard, !isBarHidden, let neck = Self.neck(place(v, fitted(v)), in: geometry) { placeHitPanel(neck) }

        if v == .none, !ordered { view = v; layout = place(v, fit); return }
        if v == .none { said = content } // it leaves saying what it said last
        content = said
        fit = fitted(v)
        // Without the capsule the card shows the mark itself.
        if isBarHidden { fit.hasMark = false }
        let new = place(v, fit)
        let shown = v != .none
        let goal = goal(new, shown: shown)
        view = v
        layout = new

        if !ordered {
            var start = goal
            start.alpha = 0
            if isBarHidden {
                // A card on its own comes down a little.
                start.top -= 8
                start.bottom -= 8
            } else {
                // It comes out of the menu bar small and opens.
                start.head = min(goal.head, height * 2)
                start.body = start.head
                start.bottom = goal.top + height
            }
            capsule.show(CapsuleContent(), CapsuleFit(), goal: start, now: RunClock.now, animate: false)
            ordered = true
            mascotIsOut = true
        }
        setWindowFrame(frame(capsule.shape, goal))
        if !panel.isVisible, !offscreen {
            panel.orderFrontRegardless()
            if hitPanel.isVisible { hitPanel.orderFrontRegardless() }
        }
        fillCard(v, focus, active)
        capsule.show(said, fit, goal: goal, now: RunClock.now, animate: animated)
        placeMascot(v, new, animate: animated)
        showLife()
    }

    private func goal(_ l: IslandLayout, shown: Bool) -> CapsuleShape {
        guard shown else {
            var s = capsule.shape
            s.alpha = 0
            if s.head < s.body - 1 || !s.isPlain || s.height > fit.height * 1.5 {
                // A card on its own rises a little as it fades.
                s.top -= 8
                s.bottom -= 8
            } else {
                // A capsule closes where it is.
                s.head = min(s.head, 54)
                s.body = s.head
            }
            return s
        }
        return CapsuleShape(l, radius: isBarHidden ? CapsuleShape.cardRadius : fit.height / 2)
    }

    /// Clicks reach us on what is drawn (the window takes no click where it is transparent): the capsule at rest, and with a
    /// card the neck and the card, never the menu bar beside them.
    override var clickRects: [CGRect] {
        guard isCard else { return restAndCard }
        let s = CapsuleShape(layout, radius: 0)
        let body = CGRect(x: geometry.centerX - s.body / 2, y: geometry.screenTop - s.bottom, width: s.body, height: s.bottom - s.shoulder)
        return [currentRestRect, Self.neck(layout, in: geometry), body].compactMap { $0 }
    }

    /// The neck of a card in the menu bar, from the capsule's top down to where the card begins (AppKit global).
    nonisolated static func neck(_ l: IslandLayout, in g: ScreenGeometry) -> CGRect? {
        guard l.neck > 0 else { return nil }
        let s = CapsuleShape(l, radius: 0)
        return CGRect(x: g.centerX - s.head / 2, y: g.screenTop - s.shoulder, width: s.head, height: s.shoulder - s.top)
    }

    /// Covers the way from one shape to the other; springs swing a little over.
    private func frame(_ a: CapsuleShape, _ b: CapsuleShape) -> CGRect {
        let w = max(a.head, a.body, b.head, b.body) + 16, bottom = max(a.bottom, b.bottom) + 8
        return CGRect(x: geometry.centerX - w / 2, y: geometry.screenTop - bottom, width: w, height: bottom)
    }

    private func settle() {
        guard ordered else { return }
        if !view.isCard, !cardKey.isEmpty || !capsule.card.subviews.isEmpty {
            // The card is gone: what was in it leaves the window, so the marks of its rows stop with it.
            capsule.emptyCard()
            cardKey = ""
            rowParts = [:]
            buttons = [:]
        }
        if view == .none {
            panel.orderOut(nil)
            ordered = false
            showLife()
        } else {
            setWindowFrame(layout.shapeFrame(in: geometry))
        }
    }

    private func showLife() {
        let alive = isSeen && ordered
        capsule.setLive(alive)
        if !isHome { alive && !isBarHidden ? mascot?.resume(.windowHidden) : mascot?.pause(.windowHidden) }
    }

    override func tearDown() {
        capsule.stop()
        super.tearDown()
    }

    func matchSettings() { capsule.matchSettings() }

    // MARK: cards

    private func fillCard(_ v: IslandView, _ focus: NotchItem?, _ active: [NotchItem]) {
        guard v.isCard, let t = focus else {
            // What is on its way out stays readable until it is gone.
            if v != .none { cardKey = "" }
            return
        }
        var key = "\(v.rawValue)|\(scene.keyLabel)|\(scene.answers)|\(isBarHidden)|"
        if v == .list {
            key += active.map { "\($0.tab):\($0.state.rawValue):\($0.name):\($0.text):\($0.progress == nil)" }.joined(separator: ",")
            key += "|foot \(scene.foot.map { ObjectIdentifier($0).hashValue } ?? 0)"
        } else {
            key += "\(t.tab)|\(t.state.rawValue)|\(t.title)|\(t.name)|\(t.text)|\(t.actions.map(\.title))"
        }
        guard key != cardKey else { return refreshRows(active, now: RunClock.now) }
        cardKey = key
        let card = capsule.card, w = layout.width, h = layout.height - layout.shoulder
        card.subviews.forEach { $0.removeFromSuperview() }
        card.frame.size = CGSize(width: w, height: h)
        rowParts = [:]
        buttons = [:]
        if v == .list {
            addRows(active, to: card, y: 5, width: w)
            return addFoot(to: card, y: 5 + 46 * CGFloat(max(1, active.count)), width: w)
        }
        let ask = v == .ask, rowHeight: CGFloat = ask ? 62 : 66
        // The capsule above shows the mark; without it the card has to.
        let x: CGFloat = isBarHidden ? 58 : 22
        if isBarHidden {
            let g = GlyphView(size: 26)
            g.frame = CGRect(x: 19, y: (rowHeight - 26) / 2, width: 26, height: 26)
            g.set(GlyphKind(t))
            card.addSubview(g)
        }
        let cap = KeyCapView(label: scene.keyLabel)
        cap.setFrameOrigin(CGPoint(x: w - 20 - cap.frame.width, y: (rowHeight - 24) / 2))
        if !scene.keyLabel.isEmpty { card.addSubview(cap) }
        addText(t, to: card, x: x - 2, y: 0, width: (scene.keyLabel.isEmpty ? w - 20 : cap.frame.minX - 12) - x, height: rowHeight)
        if ask { addButtons(t, to: card, x: 18, y: rowHeight, width: w - 36) }
    }

    // MARK: time

    override var timed: [NotchItem] {
        capsule.showsTime ? [scene.model.focus].compactMap { $0 } : super.timed
    }

    override func refreshTime(now: Double) {
        // A time that needs more room than it was laid out for gets it: the capsule grows on its spring.
        if capsule.refresh(now: now) { render(animated: true) }
        super.refreshTime(now: now)
    }
}
