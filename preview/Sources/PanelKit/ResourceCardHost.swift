import AppKit
import ResourceKit

/// When the card opens and closes. Pure: the host runs the one timer it asks for.
struct CardIntent: Equatable {
    enum Place: Equatable { case gauge(String), card, elsewhere }
    enum Wish: Equatable { case open(String), close }

    /// Time the pointer has to rest on a gauge, also when a card is already open on another one: crossing the strip opens nothing.
    static let openDelay = 0.28, switchDelay = 0.14
    /// Time to get from the gauge to the card, or back.
    static let closeDelay = 0.24

    /// The tab whose card is open.
    private(set) var tab: String?
    /// Opened by a click: it stays until a click outside or Esc.
    private(set) var isPinned = false
    private(set) var wish: Wish?
    var delay: Double {
        switch wish {
        case .open: tab == nil ? Self.openDelay : Self.switchDelay
        case .close: Self.closeDelay
        case nil: 0
        }
    }

    mutating func pointer(_ place: Place) {
        switch place {
        case let .gauge(id): wish = id == tab || isPinned ? nil : .open(id)
        case .card: wish = nil
        case .elsewhere: wish = tab == nil || isPinned ? nil : .close
        }
    }

    /// The time is over and the pointer has not changed its mind.
    mutating func fire() {
        switch wish {
        case let .open(id): tab = id
        case .close: tab = nil
        case nil: break
        }
        wish = nil
    }

    mutating func click(_ id: String) {
        wish = nil
        if tab == id, isPinned { return close() }
        tab = id
        isPinned = true
    }

    mutating func pin() { if tab != nil { isPinned = true; wish = nil } }

    mutating func close() { self = CardIntent() }
}

/// The glass card that grows out of a gauge. One for the whole strip: it glides from tab to tab.
@MainActor final class ResourceCardHost {
    let surface = MorphSurface(vanishes: true)
    private(set) var intent = CardIntent()
    /// Asked whenever the card needs numbers for a tab.
    var numbers: ((String) -> TabResources?)?
    /// Another tab's card is open now; nil when it closed.
    var onChange: ((String?) -> Void)?
    private weak var chrome: ChromeView?
    private var view: ResourceCardView?
    private var style: ChromeStyle?
    private var timer: Task<Void, Never>?
    private var announced: String?
    /// Where the pointer is, as each side last said: the strip knows its dials, the card its glass, and neither knows where
    /// the other one's place ends. The glass grows out of the dial, under a pointer that rests there, and away from it: the
    /// card then hears the pointer leave while the strip, which tells only changes, says nothing new. Taken alone, that
    /// "left the card" closed the card under a pointer still on its dial.
    private var onDial: String?
    private var onCard = false
    /// Middle of the gauge the card hangs on.
    private var x = Spring(0, response: 0.30, damping: 0.84)
    private var isUnderTest = false
    private lazy var motion = chrome.map { chrome in
        Motion("kaynak", view: chrome) { [weak self] dt in
            guard let self else { return false }
            let glides = self.x.step(dt), live = self.surface.step(dt)
            if glides, !live { self.surface.paint() }
            return glides || live
        }
    }

    var isOpen: Bool { surface.isOpen }
    private var strip: TabStripView? { chrome?.tabStrip }

    func attach(to chrome: ChromeView) {
        self.chrome = chrome
        chrome.tabStrip.onGauge = { [weak self] event in
            guard let self else { return }
            switch event {
            case let .over(id): self.chrome?.hideTip(); self.onDial = id; self.pointerMoved()
            case .off: self.onDial = nil; self.pointerMoved()
            case let .clicked(id): self.intent.click(id); self.follow()
            case .disturbed: self.close()
            }
        }
        surface.closedFrame = { [weak self] in
            guard let self, let gauge = self.gauge else { return (.zero, 12) }
            return (CGRect(x: self.x.value - 12, y: gauge.midY - 12, width: 24, height: 24), 12)
        }
        surface.openFrame = { [weak self] size in
            guard let self, let chrome = self.chrome else { return (.zero, 20) }
            let inset = PanelMetrics.chromeInset
            let left = min(chrome.bounds.width - inset - size.width, max(inset, CGFloat(self.x.value) - size.width / 2))
            return (CGRect(x: left, y: chrome.bounds.height - self.top - size.height, width: size.width, height: size.height), 20)
        }
        surface.anchor = { [weak self] in
            guard let self else { return 1 }
            let open = self.surface.openFrame(CGSize(width: CardPlan.width, height: 1)).0
            return clamp01((CGFloat(self.x.value) - open.minX) / max(1, open.width))
        }
        surface.onClosed = { [weak self] in
            self?.view = nil
            self?.leftCard()
        }
    }

    private var top: CGFloat { PanelMetrics.chromeInset + PanelMetrics.chromeHeight + PanelMetrics.chromeGap }
    private var room: CGFloat { max(120, (chrome?.bounds.height ?? 600) - top - PanelMetrics.chromeInset) }
    /// The gauge in the chrome's coordinates; where it was last, once the tab is gone.
    private var gauge: CGRect? {
        if let id = intent.tab ?? announced, let strip, let r = strip.gaugeRect(of: id), let chrome { lastGauge = chrome.convert(r, from: strip) }
        return lastGauge
    }
    private var lastGauge: CGRect?

    // MARK: pointer

    /// The card is on top: while the glass still grows out of the dial it covers it. Only an open card, though: the glass of
    /// a closed one shrinks back into its dial, and a quick hand that comes back onto a dial through it is on the dial.
    private func pointerMoved() {
        move(onCard && intent.tab != nil ? .card : onDial.map { .gauge($0) } ?? .elsewhere)
    }

    /// The pointer came onto the card's glass or left it. Only an open card listens: the glass of a closing card shrinks
    /// back over its dial and away, and that must not open it again under a pointer that just closed it with a click.
    private func cardPointer(_ inside: Bool) {
        onCard = inside
        if intent.tab != nil { pointerMoved() }
    }

    /// A view taken out of the window, or not yet in it, hears no exit: nothing is on it, a capture's pointer neither.
    private func leftCard() {
        onCard = false
        isUnderTest = false
    }

    private func move(_ place: CardIntent.Place) {
        if case .gauge = place, let chrome, chrome.isPositionMenuOpen || chrome.isTabListOpen || chrome.tabStrip.isDragging { return }
        intent.pointer(place)
        timer?.cancel()
        guard let wish = intent.wish else { return }
        // The time counts from this move of the pointer, not from when the task first runs: on a busy main thread
        // that can be much later, and the card would open late by as much.
        let deadline = ContinuousClock.now.advanced(by: .seconds(intent.delay))
        timer = Task { [weak self] in
            if ContinuousClock.now < deadline { try? await Task.sleep(until: deadline, clock: .continuous) }
            guard !Task.isCancelled, let self, self.intent.wish == wish else { return }
            self.intent.fire()
            self.follow()
        }
    }

    /// Makes the card what the intent says.
    private func follow() {
        timer?.cancel()
        strip?.gaugeCard = intent.tab
        guard let id = intent.tab else {
            surface.close()
            motion?.start()
            return announce(nil)
        }
        chrome?.hideTip()
        announce(id) // whoever measures may have numbers at once
        guard let style, let data = numbers?(id), let middle = strip?.gaugeRect(of: id).flatMap({ r in chrome?.convert(r, from: strip).midX }) else { return close() }
        if let view, surface.isOpen {
            view.show(data, isNew: true, room: room)
            x.animate(to: Double(middle))
        } else {
            let fresh = ResourceCardView(data, style: style, room: room)
            leftCard()
            fresh.onPointer = { [weak self] inside in self?.cardPointer(inside) }
            fresh.onPress = { [weak self] in self?.intent.pin() }
            view = fresh
            if surface.progress.value < 0.02 { x.jump(to: Double(middle)) } else { x.animate(to: Double(middle)) }
        }
        fit()
        if let view { NSAccessibility.post(element: view, notification: .layoutChanged) }
    }

    private func fit() {
        guard let view else { return }
        surface.open(view, size: CGSize(width: CardPlan.width, height: view.plan.height))
        motion?.start()
    }

    private func announce(_ id: String?) {
        guard id != announced else { return }
        announced = id
        onChange?(id)
    }

    // MARK: what the chrome tells

    func show(_ id: String) {
        if intent.tab != id || !intent.isPinned { intent.click(id) }
        follow()
    }

    func close(animated: Bool = true) {
        timer?.cancel()
        guard intent.tab != nil || intent.wish != nil || surface.isOpen else { return }
        intent.close()
        follow()
        if !animated { motion?.finish() }
    }

    /// New numbers.
    func refresh() {
        guard surface.isOpen, let id = intent.tab, let view else { return }
        guard let data = numbers?(id) else { return close() }
        let height = view.plan.height
        view.show(data, isNew: false, room: room)
        if view.plan.height != height { fit() }
    }

    /// Tabs came, went or moved, or the panel changed its size.
    func tabsMoved() {
        guard surface.isOpen, let id = intent.tab, let chrome, let strip else { return }
        guard strip.tabs.contains(where: { $0.id == id }), let r = strip.gaugeRect(of: id) else { return close() }
        let middle = Double(chrome.convert(r, from: strip).midX)
        if abs(x.target - middle) > 0.5 { x.animate(to: middle); motion?.start() }
        if let view, view.plan.height > room { view.show(view.shown, isNew: false, room: room); fit() }
        if motion?.isRunning != true { surface.paint() }
    }

    func apply(_ style: ChromeStyle) {
        self.style = style
        surface.apply(style)
        view?.apply(style)
        surface.paint()
    }

    /// A click somewhere in the window. On the card or on its gauge it is the card's own business.
    func closeFor(click p: CGPoint) {
        guard surface.isOpen, !surface.glass.frame.contains(p), gauge.map({ !$0.insetBy(dx: -6, dy: -11).contains(p) }) ?? true else { return }
        close()
    }

    /// Esc belongs to the card only once it was asked to stay; before that it is the terminal's.
    func takeEscape() -> Bool {
        guard holdsEscape else { return false }
        close()
        return true
    }

    /// Open and asked to stay: Esc would close it.
    var holdsEscape: Bool { surface.isOpen && intent.isPinned }

    /// For captures: the pointer is here, without a pointer.
    func simulateHover(at p: CGPoint?) {
        let inside = p.map { surface.isOpen && surface.glass.frame.contains($0) } ?? false
        if inside != isUnderTest { isUnderTest = inside; cardPointer(inside) }
    }

    var debugState: [String: Any] {
        let f = surface.glass.frame, h = chrome?.bounds.height ?? 0
        return ["tab": intent.tab ?? "-", "pinned": intent.isPinned, "open": surface.isOpen, "moving": motion?.isRunning ?? false,
                "pointer": onCard ? "card" : onDial ?? "-",
                "frame": surface.glass.isHidden ? [] : [f.minX, h - f.maxY, f.width, f.height].map { (Double($0) * 10).rounded() / 10 }]
    }
}

public extension ChromeView {
    /// The numbers for a tab, asked for when its card opens and after every `resourcesChanged()`. Without them there is no card.
    var resources: ((_ tabID: String) -> TabResources?)? {
        get { card.numbers }
        set { card.numbers = newValue }
    }

    /// The card of this tab is open now, nil when it closed: the time to look more often, or less.
    var onResourceCard: ((_ tabID: String?) -> Void)? {
        get { card.onChange }
        set { card.onChange = newValue }
    }

    var isResourceCardOpen: Bool { card.isOpen }

    /// Opens the card of a tab until a click outside or Esc, also where the gauge has no room.
    func showResources(of tabID: String) {
        closeMenus()
        card.show(tabID)
    }

    func closeResources(animated: Bool = true) { card.close(animated: animated) }

    /// There are new numbers.
    func resourcesChanged() { card.refresh() }
}
