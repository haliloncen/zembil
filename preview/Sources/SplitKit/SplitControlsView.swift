import AppKit
import PanelKit

public enum DragPhase: Sendable { case began, moved, ended, cancelled }

/// A pane on its way, dragged by its handle.
public struct PaneDrag {
    public var pane: PaneID
    public var phase: DragPhase
    public var windowPoint: CGPoint
    /// Where it would go inside this tab; nil when the pointer is elsewhere.
    public var target: DropTarget?
}

/// Everything on top of the terminals that takes the pointer: dividers with their grip, and each pane's chrome (its handle
/// and close mark, `PaneChromeGeometry`). Clicks anywhere else fall through to the terminals.
final class SplitControlsView: NSView {
    private unowned let host: SplitHostView
    private let grip = GripView()
    private let lit = CAGradientLayer()
    private let map = ZoomMapView()
    private var chip: PaneChipView?
    /// The pane in the chip, for a chip that has to fly home after the drag.
    private var chipPane: PaneID?

    /// One pane's handle and close mark.
    @MainActor private final class Chrome {
        let handle = HandleView()
        let close = PaneCloseView()
        /// 0 nothing, 1 there: the quiet bar or the open capsule.
        var shown = Glide(0, response: PaneChromeMotion.fadeIn, damping: 1, precision: 0.004)
        /// The bar opens into the capsule and the mark comes out of it.
        var open = Glide(0, response: PaneChromeMotion.open, damping: 0.86, precision: 0.004)
        var isLive: Bool { shown.isLive || open.isLive }
        /// Gone and nothing on its way: its views can go.
        var isDone: Bool { !isLive && shown.target == 0 && shown.value == 0 }
    }

    private var chromes: [PaneID: Chrome] = [:]
    private var chromeHover = PaneChromeHover()
    /// The last place of the pointer in this view's coordinates; nil outside.
    private var pointer: CGPoint?
    private var graceTimer: Timer?
    /// The shape set last by this view; nil when the pointer is not on anything of ours.
    private(set) var appliedCursor: PaneCursor?
    /// The cursor rectangles as AppKit last got them (or was told to ask for again).
    private var givenRegions: [CGRect]?

    private enum Hot: Equatable { case divider(SplitPath), handle(PaneID), close(PaneID), map }
    private enum Drag {
        case divider(SplitPath, start: SplitTree, offset: CGFloat, snapped: CGFloat?)
        case pane(PaneID, from: CGPoint, isMoving: Bool)
        /// Pressed, and closed when it is let go there.
        case close(PaneID)
    }

    private var hot: Hot?
    private var drag: Drag?
    /// The last pointer position of a drag that has not been drawn yet.
    private var pending: (point: CGPoint, free: Bool)?
    private var lastMove = 0.0
    private var escape: Any?

    private var gripShown = Glide(0, response: 0.20, damping: 0.9, precision: 0.004)
    private var gripPressed = Glide(0, response: 0.22, damping: 0.7, precision: 0.004)
    private var gripAlong = Glide(0, response: 0.16, damping: 0.9)
    private var gripPull = Glide(0, response: 0.26, damping: 0.55)
    private var gripPath: SplitPath?

    /// The map comes when the pointer moves over a zoomed tab and goes when it rests.
    private var mapShown = Glide(0, response: 0.24, damping: 1, precision: 0.004)
    private var mapNear = Glide(0, response: 0.24, damping: 0.72, precision: 0.004)
    private var mapRest: Timer?

    /// Where the pointer's shape goes: the real cursor, or a test's record.
    var setCursor: (NSCursor) -> Void = { $0.set() }
    /// The shape set last by anybody: the real cursor, or a test's record.
    var currentCursor: () -> NSCursor = { NSCursor.current }

    var draggedPane: PaneID? {
        if case let .pane(pane, _, true)? = drag { return pane }
        return nil
    }

    init(host: SplitHostView) {
        self.host = host
        super.init(frame: .zero)
        wantsLayer = true
        lit.opacity = 0
        layer?.addSublayer(lit)
        addSubview(grip)
        addSubview(map)
        map.isHidden = true
        grip.isHidden = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    /// A drag here must never move a window.
    override var mouseDownCanMoveWindow: Bool { false }

    func styleChanged() {
        grip.apply(host.style)
        for chrome in chromes.values {
            chrome.handle.apply(host.style)
            chrome.close.apply(host.style)
        }
        map.apply(host.style)
        let colour = host.style.lineLit
        lit.colors = [colour.withAlphaComponent(0).cgColor, colour.cgColor, colour.withAlphaComponent(0).cgColor]
    }

    // MARK: - What is where

    /// The sheet's resize grips (PanelKit's `ResizeOverlay`) lie over the margins along its sides and its bottom,
    /// `PanelMetrics.resizeBand` wide, on top of these controls: they take the press there and set their own shape on every
    /// move. The ends of the dividers that reach into those bands are theirs.
    private var gripBands: [CGRect] {
        let area = host.area, band = PanelMetrics.resizeBand
        return [CGRect(x: area.minX, y: area.minY, width: band, height: area.height),
                CGRect(x: area.maxX - band, y: area.minY, width: band, height: area.height),
                CGRect(x: area.minX, y: area.maxY - band, width: area.width, height: band)]
    }

    /// The dividers whose grab area holds the point, in the layout's order. Where two meet the first one wins, here as in
    /// `cursorRegions`, so that the shape and the press agree also on a junction.
    private func dividers(at point: CGPoint) -> [SplitDivider] {
        guard let tree = host.tree, tree.count > 1, tree.zoomed == nil, !gripBands.contains(where: { $0.contains(point) }) else { return [] }
        return host.layout(of: tree).dividers.filter { divider in
            divider.region.insetBy(dx: -0.5, dy: -0.5).contains(point)
                && abs((divider.axis == .sideBySide ? point.x : point.y) - divider.position) <= SplitStyle.grabWidth / 2
        }
    }

    private func distance(_ divider: SplitDivider, _ point: CGPoint) -> CGFloat {
        abs((divider.axis == .sideBySide ? point.x : point.y) - divider.position)
    }

    private func pane(at point: CGPoint) -> PaneID? {
        guard let tree = host.tree, tree.count > 1 else { return nil }
        return tree.panes.first { pane in host.frames[pane].map { $0.frame.contains(point) } == true }
    }

    private func handleCentre(of pane: PaneID) -> CGPoint? {
        host.frames[pane].map { CGPoint(x: $0.frame.midX, y: $0.frame.minY) }
    }

    /// A pane's chrome where its tile is in this moment; nil for a lone pane and for one folded away by a zoom.
    func geometry(of pane: PaneID) -> PaneChromeGeometry? {
        guard let tree = host.tree, tree.count > 1, let tile = host.frames[pane]?.frame else { return nil }
        let geometry = PaneChromeGeometry(tile: tile, ceiling: host.area.minY)
        return geometry.exists ? geometry : nil
    }

    /// The pane whose chrome has this part at the point.
    private func chromePane(at point: CGPoint, _ part: KeyPath<PaneChromeGeometry, CGRect>) -> PaneID? {
        host.tree?.panes.first { geometry(of: $0)?[keyPath: part].contains(point) == true }
    }

    /// The handle, the close mark or the gap between them of some pane lies here: the pointer is the chrome's.
    func claims(_ point: CGPoint) -> Bool { !isHidden && chromePane(at: point, \.strip) != nil }

    private var mapCorner: CGPoint? {
        guard let zoomed = host.tree?.zoomed, let tile = host.frames[zoomed]?.frame else { return nil }
        return CGPoint(x: tile.maxX - 12, y: tile.minY + 6)
    }

    private func isOnMap(_ point: CGPoint) -> Bool {
        guard let corner = mapCorner, mapShown.target > 0 else { return false }
        return CGRect(x: corner.x - ZoomMapView.size.width, y: corner.y, width: ZoomMapView.size.width, height: ZoomMapView.size.height).insetBy(dx: -6, dy: -6).contains(point)
    }

    /// Shows the map for a moment; while the pointer is on it, it stays.
    func showMap(near: Bool) {
        mapRest?.invalidate()
        guard host.tree?.zoomed != nil else {
            mapShown.animate(to: 0)
            mapNear.animate(to: 0)
            return
        }
        mapShown.animate(to: 1)
        mapNear.animate(to: near ? 1 : 0)
        guard !near else { return }
        let rest = Timer(timeInterval: 1.8, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.mapShown.animate(to: 0)
                self.wake("map")
            }
        }
        RunLoop.main.add(rest, forMode: .common)
        mapRest = rest
    }

    /// The handle hangs right below a divider: on the line itself the divider wins.
    private static let dividerCore: CGFloat = 3.5

    private func thing(at point: CGPoint) -> Hot? {
        if isOnMap(point) { return .map }
        let near = dividers(at: point)
        if let core = near.first(where: { distance($0, point) <= Self.dividerCore }) { return .divider(core.path) }
        if let pane = chromePane(at: point, \.close) { return .close(pane) }
        if let pane = chromePane(at: point, \.handle) { return .handle(pane) }
        return near.first.map { .divider($0.path) }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview, !isHidden else { return nil }
        return thing(at: convert(point, from: superview)) == nil ? nil : self
    }

    // MARK: - Hover

    override func mouseMoved(with event: NSEvent) {
        guard !isHiddenOrHasHiddenAncestor else { return }
        placeBand()
        hover(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }

    /// One of the two areas lost the pointer. When it is still inside the controls the other one has it (crossing the host's
    /// top between the controls' own area and the band's): it moved, it did not leave.
    override func mouseExited(with event: NSEvent) {
        guard drag == nil, !isHiddenOrHasHiddenAncestor else { return }
        let point = convert(event.locationInWindow, from: nil)
        hover(at: bounds.contains(point) ? point : nil)
    }

    func hover(at point: CGPoint?) {
        pointer = point
        guard drag == nil else { return applyCursor(at: point) }
        hot = point.flatMap(thing)
        if let point, case let .divider(path)? = hot, let divider = currentDivider(path) {
            let along = clampedAlong(point, divider)
            if gripPath != path || gripShown.value < 0.02 { gripAlong.jump(to: along) } else { gripAlong.animate(to: along) }
            gripPath = path
            gripShown.animate(to: 1)
        } else {
            gripShown.animate(to: 0)
        }
        chromeHover.pointer(inZoneOf: point.flatMap(zonePane), now: host.now)
        scheduleGrace()
        if point != nil { showMap(near: hot == .map) } else if mapNear.target > 0 { showMap(near: false) }
        for (pane, chrome) in chromes { chrome.close.isLit = hot == .close(pane) }
        applyCursor(at: point)
        retarget()
        if [gripShown, gripAlong, mapShown, mapNear].contains(where: \.isLive) { wake("hover") }
    }

    /// The pane in whose zone the pointer is.
    private func zonePane(at point: CGPoint) -> PaneID? { chromePane(at: point, \.zone) }

    /// Sets what every pane's chrome is heading for: the open one opens, the focused one keeps its quiet bar, the rest go.
    func retarget() {
        retargetQuietly()
        if chromes.values.contains(where: \.isLive) {
            wake("hover")
        } else if host.reduceMotion {
            draw()
        }
    }

    /// The targets only, without starting the frames.
    private func retargetQuietly() {
        let tree = host.tree.flatMap { $0.count > 1 ? $0 : nil }
        if let open = chromeHover.open, tree?.contains(open) != true { chromeHover.forget(open) }
        if let held = chromeHover.held, tree?.contains(held) != true { chromeHover.forget(held) }
        let quiet = tree.map { $0.zoomed ?? $0.focused }
        var panes = Set(chromes.keys)
        if let tree { panes.formUnion(tree.panes) }
        for pane in panes {
            let exists = tree?.contains(pane) == true && geometry(of: pane) != nil
            let isOpen = exists && chromeHover.open == pane
            let shown: Double = exists && (isOpen || pane == quiet) ? 1 : 0
            guard shown > 0 || chromes[pane] != nil else { continue }
            let chrome = chromes[pane] ?? makeChrome(pane)
            if chrome.shown.target != shown { chrome.shown.animate(to: shown, response: shown > 0 ? PaneChromeMotion.fadeIn : PaneChromeMotion.fadeOut) }
            if chrome.open.target != (isOpen ? 1 : 0) { chrome.open.animate(to: isOpen ? 1 : 0) }
            if host.reduceMotion {
                chrome.shown.jump(to: chrome.shown.target)
                chrome.open.jump(to: chrome.open.target)
            }
        }
    }

    private func makeChrome(_ pane: PaneID) -> Chrome {
        let chrome = Chrome()
        chrome.handle.apply(host.style)
        chrome.close.apply(host.style)
        chrome.handle.isHidden = true
        chrome.close.isHidden = true
        addSubview(chrome.handle, positioned: .below, relativeTo: map)
        addSubview(chrome.close, positioned: .below, relativeTo: map)
        chromes[pane] = chrome
        return chrome
    }

    /// The grace runs on a timer of its own, so that nothing ticks while it waits.
    private func scheduleGrace() {
        graceTimer?.invalidate()
        graceTimer = nil
        guard let closesAt = chromeHover.closesAt, !host.framesByHand else { return }
        let timer = Timer(timeInterval: max(0, closesAt - host.now), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.clockMoved() }
        }
        RunLoop.main.add(timer, forMode: .common)
        graceTimer = timer
    }

    /// The host's clock moved: the grace may be over. A timer that fired a little early (its clock is not the media clock)
    /// sets a new one for the rest.
    func clockMoved() {
        guard chromeHover.tick(now: host.now) else {
            if chromeHover.closesAt != nil { scheduleGrace() }
            return
        }
        graceTimer?.invalidate()
        graceTimer = nil
        retarget()
    }

    // MARK: - The band above the host

    /// The part of the controls above the host's own bounds: the upper half of a top-row pane's handle and close mark, and
    /// their zone, hang there in the sheet's margin. Whether AppKit cuts the tracking area of a view that sticks out of its
    /// parent cannot be asked (before macOS 14 an area was cut by the bounds of every view above; since then views do not
    /// clip, and `visibleRect` says the whole window), and the real pointer is not ours to try it. So the band gets an area
    /// of its own, with a rectangle of its own, on the window's content view, whose bounds hold it under any reading. It
    /// follows the host when the host or any view above it moves, and goes while the host is hidden or out of a window.
    private var band: (view: NSView, area: NSTrackingArea)?
    /// Frame and bounds changes of the host and every view above it, up to the content view.
    private var watchers: [NSObjectProtocol] = []

    /// The band in this view's coordinates (the host's): from the controls' top down to the host's top.
    private var bandRect: CGRect {
        let bottom = host.bounds.minY
        guard bottom > bounds.minY, bounds.width > 0 else { return .null }
        return CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bottom - bounds.minY)
    }

    /// Puts the band's area where the band is now; nothing when it is already there.
    func placeBand() {
        guard let content = window?.contentView, !isHiddenOrHasHiddenAncestor, !bandRect.isNull, isDescendant(of: content) else { return removeBand() }
        let rect = convert(bandRect, to: content)
        if let band, band.view === content, band.area.rect == rect { return }
        removeBand()
        let area = NSTrackingArea(rect: rect, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways], owner: self)
        content.addTrackingArea(area)
        band = (content, area)
    }

    private func removeBand() {
        guard let band else { return }
        band.view.removeTrackingArea(band.area)
        self.band = nil
    }

    /// For tests: where the band's area is, in window coordinates.
    var bandInWindow: CGRect? { band.map { $0.view.convert($0.area.rect, to: nil) } }

    /// Watches the host and every view above it up to the content view: any of them that moves moves the band.
    func watchAncestors() {
        for watcher in watchers { NotificationCenter.default.removeObserver(watcher) }
        watchers = []
        guard let content = window?.contentView else { return }
        var current: NSView? = host
        while let view = current, view !== content {
            for name in [NSView.frameDidChangeNotification, NSView.boundsDidChangeNotification] {
                watchers.append(NotificationCenter.default.addObserver(forName: name, object: view, queue: nil) { [weak self] _ in
                    MainActor.assumeIsolated { self?.placeBand() }
                })
            }
            current = view.superview
        }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        removeBand()
        for watcher in watchers { NotificationCenter.default.removeObserver(watcher) }
        watchers = []
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        watchAncestors()
        placeBand()
    }

    override func viewDidHide() {
        super.viewDidHide()
        removeBand()
    }

    override func viewDidUnhide() {
        super.viewDidUnhide()
        placeBand()
    }

    /// AppKit asks when it thinks the areas moved; the band is checked too.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        placeBand()
    }

    // MARK: - The pointer's shape

    /// What the pointer looks like here; nil where nothing of ours is.
    func cursorDecision(at point: CGPoint?) -> PaneCursor? {
        switch drag {
        case .pane?: return .closedHand
        case let .divider(path, _, _, _)?: return currentDivider(path)?.axis == .sideBySide ? .columnResize : .rowResize
        case .close?: return .arrow
        case nil: break
        }
        guard let point, let part = thing(at: point), takesPress(at: point) else { return nil }
        switch part {
        case let .divider(path): return currentDivider(path)?.axis == .sideBySide ? .columnResize : .rowResize
        case .handle: return .openHand
        case .close: return .arrow
        case .map: return .pointingHand
        }
    }

    /// Whether a press here comes to these controls. Where another view of the window lies on top (the tab capsule, a
    /// surface of the sheet's chrome that reaches down, the resize grips) the press is that view's, and so is the shape:
    /// two views that both set it on every move would fight.
    private func takesPress(at point: CGPoint) -> Bool {
        guard let content = window?.contentView else { return true }
        let inWindow = convert(point, to: nil)
        return content.hitTest(content.superview?.convert(inWindow, from: nil) ?? inWindow) === self
    }

    /// Set on every move over something of ours, not only when it changes: whatever set another shape meanwhile (AppKit
    /// building the cursor rectangles again, a view under ours) is answered by the next move. Leaving ours puts the arrow
    /// back once, and only when the shape is still ours: a terminal that set its own on the same move keeps it.
    private func applyCursor(at point: CGPoint?) {
        let decision = cursorDecision(at: point)
        if let decision {
            setCursor(decision.cursor)
        } else if let applied = appliedCursor, currentCursor() == applied.cursor {
            setCursor(.arrow)
        }
        appliedCursor = decision
    }

    /// The same places as the presses and the shapes on moves, handed to AppKit so that it sets them itself, and none of
    /// them on top of another: the divider's line, the close mark, the handle, then the rest of the divider's grab area.
    var cursorRegions: [(rect: CGRect, cursor: NSCursor)] {
        guard let tree = host.tree, tree.count > 1 else { return [] }
        // The sheet's grips own their bands; the strip already stops at the sheet's inside, under the tab capsule.
        var taken: [CGRect] = gripBands, regions: [(CGRect, NSCursor)] = []
        func add(_ rect: CGRect, _ cursor: PaneCursor) {
            var pieces = [rect]
            for earlier in taken { pieces = pieces.flatMap { $0.subtracting(earlier) } }
            regions += pieces.filter { $0.width > 0.01 && $0.height > 0.01 }.map { ($0, cursor.cursor) }
            taken.append(rect)
        }
        let dividers = tree.zoomed == nil ? host.layout(of: tree).dividers : []
        func band(_ divider: SplitDivider, _ half: CGFloat) -> CGRect {
            divider.line.insetBy(dx: divider.axis == .sideBySide ? -half : 0, dy: divider.axis == .stacked ? -half : 0)
        }
        func resize(_ divider: SplitDivider) -> PaneCursor { divider.axis == .sideBySide ? .columnResize : .rowResize }
        for divider in dividers { add(band(divider, Self.dividerCore), resize(divider)) }
        for pane in tree.panes {
            guard let geometry = geometry(of: pane) else { continue }
            add(geometry.close, .arrow)
            add(geometry.handle, .openHand)
        }
        for divider in dividers { add(band(divider, SplitStyle.grabWidth / 2), resize(divider)) }
        return regions
    }

    override func resetCursorRects() {
        let regions = cursorRegions
        givenRegions = regions.map(\.rect)
        for region in regions { addCursorRect(region.rect, cursor: region.cursor) }
    }

    private func currentDivider(_ path: SplitPath) -> SplitDivider? {
        host.tree.flatMap { host.layout(of: $0).dividers.first { $0.path == path } }
    }

    private func clampedAlong(_ point: CGPoint, _ divider: SplitDivider) -> CGFloat {
        let half = SplitStyle.grip.height / 2 + 8
        let (low, high, value) = divider.axis == .sideBySide
            ? (divider.region.minY + half, divider.region.maxY - half, point.y)
            : (divider.region.minX + half, divider.region.maxX - half, point.x)
        return low < high ? min(high, max(low, value)) : (low + high) / 2
    }

    // MARK: - Dragging

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        hover(at: point)
        guard let tree = host.tree else { return }
        switch thing(at: point) {
        case .map:
            var whole = tree
            whole.zoom(nil)
            host.change(to: whole, animated: true)
            return
        case let .divider(path):
            if event.clickCount == 2 {
                var even = tree
                even.equalize(at: path)
                host.change(to: even, animated: true)
                return
            }
            guard let divider = currentDivider(path) else { return }
            drag = .divider(path, start: tree, offset: divider.position - (divider.axis == .sideBySide ? point.x : point.y), snapped: nil)
            gripPressed.animate(to: 1)
        case let .handle(pane):
            if event.clickCount == 2 {
                var zoomed = tree
                zoomed.zoom(tree.zoomed == pane ? nil : pane)
                host.change(to: zoomed, animated: true)
                return
            }
            drag = .pane(pane, from: point, isMoving: false)
            hold(pane)
            gripPressed.animate(to: 1)
            applyCursor(at: point)
        case let .close(pane):
            // Never by a click on something that is not there yet.
            guard let chrome = chromes[pane], chrome.open.value > 0.6, chrome.shown.value > 0.6 else { return }
            drag = .close(pane)
            hold(pane)
            chrome.close.isPressed = true
        case nil: return
        }
        watchEscape()
        wake("press")
    }

    /// Scrolling goes on when the pointer crosses a divider or a handle.
    override func scrollWheel(with event: NSEvent) {
        guard let pane = pane(at: convert(event.locationInWindow, from: nil)), let content = host.frames[pane]?.content else { return super.scrollWheel(with: event) }
        content.scrollWheel(with: event)
    }

    /// A hand on the handle or the mark: the chrome stays until it is let go.
    private func hold(_ pane: PaneID) {
        chromeHover.hold(pane)
        scheduleGrace()
        retarget()
    }

    override func mouseDragged(with event: NSEvent) {
        guard drag != nil else { return }
        pointer = convert(event.locationInWindow, from: nil)
        applyCursor(at: pointer)
        pending = (convert(event.locationInWindow, from: nil), event.modifierFlags.contains(.command))
        lastMove = CACurrentMediaTime()
        wake("drag")
    }

    override func mouseUp(with event: NSEvent) {
        guard let drag else { return }
        flush()
        let point = convert(event.locationInWindow, from: nil)
        switch drag {
        case .divider:
            finishDrag()
        case let .pane(pane, _, isMoving):
            if isMoving || draggedPane != nil { drop(pane, at: point) } else { finishDrag() }
        case let .close(pane):
            let isMeant = geometry(of: pane)?.close.contains(point) == true
            finishDrag()
            if isMeant { host.onClosePane?(pane) }
        }
        hover(at: bounds.insetBy(dx: -20, dy: -20).contains(point) ? point : nil)
    }

    private func finishDrag() {
        drag = nil
        pending = nil
        gripPressed.animate(to: 0)
        gripPull.animate(to: 0)
        for chrome in chromes.values { chrome.close.isPressed = false }
        if let escape { NSEvent.removeMonitor(escape) }
        escape = nil
        // Let go: from here the pointer's place decides, with the grace when it is outside the zone.
        chromeHover.release(inZoneOf: pointer.flatMap(zonePane), now: host.now)
        scheduleGrace()
        retarget()
        host.updateDimming(animated: true)
        applyCursor(at: pointer)
        wake("release")
    }

    func endDividerDrag() {
        if case .divider? = drag { finishDrag() }
    }

    private func watchEscape() {
        guard escape == nil else { return }
        escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53, let self, self.drag != nil else { return event }
            self.cancelDrag()
            return nil
        }
    }

    /// Everything goes back to where it was.
    func cancelDrag() {
        guard let drag else { return }
        pending = nil
        switch drag {
        case let .divider(_, start, _, _):
            finishDrag()
            host.change(to: start, animated: true)
        case .close: finishDrag()
        case let .pane(pane, _, isMoving):
            let point = chip?.pointer ?? .zero
            finishDrag()
            guard isMoving else { return }
            host.showDrop(nil, label: nil)
            returnChip(to: pane)
            host.onPaneDrag?(PaneDrag(pane: pane, phase: .cancelled, windowPoint: convert(point, to: nil), target: nil))
        }
    }

    /// Applies the newest pointer position, once per frame.
    private func flush() {
        guard let (point, free) = pending, let drag else { return }
        pending = nil
        switch drag {
        case let .divider(path, start, offset, snapped): moveDivider(path, start: start, to: point, offset: offset, snapped: snapped, free: free)
        case let .pane(pane, from, isMoving):
            if !isMoving {
                guard hypot(point.x - from.x, point.y - from.y) > 4 else { return }
                self.drag = .pane(pane, from: from, isMoving: true)
                lift(pane, at: from)
            }
            carry(pane, to: point)
        case let .close(pane):
            let isOn = geometry(of: pane)?.close.contains(point) == true
            chromes[pane]?.close.isLit = isOn
            chromes[pane]?.close.isPressed = isOn
        }
    }

    private func moveDivider(_ path: SplitPath, start: SplitTree, to point: CGPoint, offset: CGFloat, snapped: CGFloat?, free: Bool) {
        guard let divider = host.layout(of: start).dividers.first(where: { $0.path == path }) else { return }
        let wish = (divider.axis == .sideBySide ? point.x : point.y) + offset
        // A light magnet: level with another divider, or in the middle.
        var position = wish, magnet: CGFloat?
        if !free {
            let others = host.layout(of: start).dividers.filter { $0.path != path && $0.axis == divider.axis }.map(\.position)
            let middle = divider.axis == .sideBySide ? divider.region.midX : divider.region.midY
            magnet = (others + [middle]).filter { abs($0 - wish) < 5 && divider.range.contains($0) }.min { abs($0 - wish) < abs($1 - wish) }
            if let magnet { position = magnet }
        }
        if let magnet, magnet != snapped { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        drag = .divider(path, start: start, offset: offset, snapped: magnet)
        // From the start every time: panes that were pushed to their minimum come back when the hand does.
        var tree = start
        tree.moveDivider(at: path, to: position, in: host.area, minimum: host.minimumTile)
        if tree != host.tree { host.follow(tree) }
        // The grip gives a little when the line cannot.
        let reached = min(max(position, divider.range.lowerBound), divider.range.upperBound), over = position - reached
        let give = Double(7) * (1 - exp(-Double(abs(over)) / 60))
        gripPull.jump(to: over < 0 ? -give : give)
        gripAlong.animate(to: clampedAlong(point, divider))
    }

    // MARK: pane in hand

    private func lift(_ pane: PaneID, at point: CGPoint) {
        guard let surface = window?.contentView else { return }
        chip?.removeFromSuperview()
        let new = PaneChipView(title: host.paneTitle?(pane) ?? "", style: host.style)
        chip = new
        surface.addSubview(new)
        new.pointer = point
        new.start(at: surface.convert(convert(handleCentre(of: pane) ?? point, to: nil), from: nil), animated: !host.reduceMotion)
        chipPane = pane
        host.updateDimming(animated: true)
        host.onPaneDrag?(PaneDrag(pane: pane, phase: .began, windowPoint: convert(point, to: nil), target: nil))
    }

    private func carry(_ pane: PaneID, to point: CGPoint) {
        let windowPoint = convert(point, to: nil)
        let target = host.dropTarget(atWindowPoint: windowPoint, moving: pane)
        chip?.pointer = point
        if let surface = chip?.superview { chip?.follow(surface.convert(windowPoint, from: nil)) }
        if target != host.plate.target || target != nil { host.showDrop(target, label: nil, moving: pane, pointer: point) }
        host.onPaneDrag?(PaneDrag(pane: pane, phase: .moved, windowPoint: windowPoint, target: target))
    }

    private func drop(_ pane: PaneID, at point: CGPoint) {
        let windowPoint = convert(point, to: nil)
        let target = host.dropTarget(atWindowPoint: windowPoint, moving: pane)
        finishDrag()
        if let target, var tree = host.tree, tree.move(pane, to: target) {
            tree.focus(pane)
            chip?.dissolve()
            host.change(to: tree, animated: true)
            host.onPaneDrag?(PaneDrag(pane: pane, phase: .ended, windowPoint: windowPoint, target: target))
        } else {
            host.showDrop(nil, label: nil)
            host.onPaneDrag?(PaneDrag(pane: pane, phase: .ended, windowPoint: windowPoint, target: nil))
            if chip?.isLeaving == false { returnChip(to: pane) } // nobody took it
        }
        wake("drop")
    }

    private func returnChip(to pane: PaneID) {
        guard let chip, let surface = chip.superview, let home = handleCentre(of: pane) else { chip?.dissolve(); return }
        chip.fly(home: surface.convert(convert(home, to: nil), from: nil))
    }

    func completePaneDrag(accepted: Bool) {
        if accepted { chip?.dissolve() } else if let pane = chipPane { returnChip(to: pane) }
        wake("drop")
    }

    // MARK: - Drawing

    func treeChanged() {
        for pane in Set(chromes.keys).subtracting(host.tree?.panes ?? []) { chromeHover.forget(pane) }
        retarget()
        if case let .divider(path)? = hot, currentDivider(path) == nil { hot = nil; gripShown.animate(to: 0) }
        if let tree = host.tree, tree.zoomed != nil { map.show(tree) } else if hot == .map { hot = nil }
        if (host.tree?.zoomed != nil) != (mapShown.target > 0) { showMap(near: false) }
    }

    /// Tiles or dividers moved. The cursor rectangles are given again only when they are not the same any more (throwing
    /// them away sets the arrow for a moment), and the pointer, which did not move, may now be in another zone.
    func layoutChanged() {
        let regions = cursorRegions.map(\.rect)
        if regions != givenRegions {
            givenRegions = regions
            window?.invalidateCursorRects(for: self)
        }
        guard drag == nil, let pointer else { return }
        chromeHover.pointer(inZoneOf: zonePane(at: pointer), now: host.now)
        scheduleGrace()
        retarget()
    }

    /// How much of a pane's handle and close mark one sees now: for tests and pictures.
    func chromeAlpha(of pane: PaneID) -> (handle: CGFloat, close: CGFloat) {
        guard let chrome = chromes[pane] else { return (0, 0) }
        return (chrome.handle.isHidden ? 0 : chrome.handle.alphaValue, chrome.close.isHidden ? 0 : chrome.close.alphaValue)
    }

    /// For pictures: the views of a pane's chrome.
    func chromeViews(of pane: PaneID) -> (handle: HandleView, close: PaneCloseView)? { chromes[pane].map { ($0.handle, $0.close) } }

    /// For tests and pictures: which chrome is open, and whether it is on its way out.
    var chromeState: PaneChromeHover { chromeHover }

    /// For tests: the timer that ends the grace, while one waits.
    var pendingGrace: Timer? { graceTimer }

    private func wake(_ label: String) { host.run(label: label) }

    func step(_ dt: Double) -> Bool {
        flush()
        if host.reduceMotion { settle() }
        let moving = [gripShown.step(dt), gripPressed.step(dt), gripAlong.step(dt), gripPull.step(dt), mapShown.step(dt), mapNear.step(dt)]
        var chromesMove = false
        for chrome in chromes.values {
            let a = chrome.shown.step(dt), b = chrome.open.step(dt)
            chromesMove = chromesMove || a || b
        }
        // A chrome that went keeps its views, hidden, while its pane is in the tab: adding and removing views makes AppKit
        // throw the cursor rectangles away. They go with the pane.
        for (pane, chrome) in chromes where chrome.isDone && host.tree?.contains(pane) != true {
            chrome.handle.removeFromSuperview()
            chrome.close.removeFromSuperview()
            chromes[pane] = nil
        }
        // Between two moves of one drag the frames go on, or every move would lose one. A hand that rests lets them rest.
        var lives = moving.contains(true) || chromesMove || pending != nil || (drag != nil && CACurrentMediaTime() - lastMove < 0.25)
        if let chip {
            if chip.step(dt) { lives = true } else if chip.isLeaving { chip.removeFromSuperview(); self.chip = nil }
        }
        return lives
    }

    private func settle() {
        for path in [\SplitControlsView.gripShown, \.gripPressed, \.gripAlong, \.gripPull, \.mapShown, \.mapNear] { self[keyPath: path].jump(to: self[keyPath: path].target) }
        for chrome in chromes.values {
            chrome.shown.jump(to: chrome.shown.target)
            chrome.open.jump(to: chrome.open.target)
        }
    }

    /// Nobody can see it: everything is where it was going, and the pointer is not over it.
    func finishAtOnce() {
        if drag == nil {
            pointer = nil
            appliedCursor = nil
            if let open = chromeHover.open { chromeHover.forget(open) }
            graceTimer?.invalidate()
            graceTimer = nil
            retargetQuietly()
        }
        settle()
        if chip?.isLeaving == true {
            chip?.removeFromSuperview()
            chip = nil
        }
    }

    func draw() {
        drawGrip()
        drawChromes()
        chip?.apply()
        let shown = CGFloat(min(1, max(0, mapShown.value)))
        map.isHidden = shown < 0.01
        guard !map.isHidden, let corner = mapCorner ?? lastMapCorner else { return }
        lastMapCorner = corner
        map.alphaValue = shown
        map.arrange(corner: corner, near: CGFloat(mapNear.value))
    }

    private var lastMapCorner: CGPoint?

    private func drawGrip() {
        let shown = CGFloat(min(1.15, max(0, gripShown.value)))
        guard shown > 0.01, let path = gripPath, let divider = currentDivider(path) else {
            grip.isHidden = true
            lit.opacity = 0
            return
        }
        let pressed = CGFloat(gripPressed.value), standing = divider.axis == .sideBySide
        let thickness = SplitStyle.grip.width * (0.15 + 0.85 * shown) + 2 * pressed
        let length = SplitStyle.grip.height * (0.55 + 0.45 * shown) + 12 * pressed
        let across = divider.position + CGFloat(gripPull.value), along = CGFloat(gripAlong.value)
        grip.isHidden = false
        grip.alphaValue = min(1, shown)
        grip.frame = standing
            ? CGRect(x: across - thickness / 2, y: along - length / 2, width: thickness, height: length)
            : CGRect(x: along - length / 2, y: across - thickness / 2, width: length, height: thickness)
        grip.arrange(standing: standing)
        // Light runs along the line on both sides of the grip.
        let reach: CGFloat = 150 + 70 * pressed
        let line = divider.line, half = (0.5 * host.scale).rounded(.down) / host.scale
        let from = max(standing ? line.minY : line.minX, along - reach), to = min(standing ? line.maxY : line.maxX, along + reach)
        lit.startPoint = standing ? CGPoint(x: 0.5, y: 0) : CGPoint(x: 0, y: 0.5)
        lit.endPoint = standing ? CGPoint(x: 0.5, y: 1) : CGPoint(x: 1, y: 0.5)
        lit.frame = standing
            ? CGRect(x: divider.position - half, y: from, width: 1, height: max(0, to - from))
            : CGRect(x: from, y: divider.position - half, width: max(0, to - from), height: 1)
        lit.opacity = Float(min(1, shown) * (0.75 + 0.25 * min(1, pressed)))
    }

    /// The focused pane's bar stays this visible while its chrome is closed: it says where the handle is, and nothing more.
    static let quietHint: CGFloat = 0.5

    private func drawChromes() {
        for (pane, chrome) in chromes {
            let shown = CGFloat(min(1, max(0, chrome.shown.value))), open = CGFloat(min(1.08, max(0, chrome.open.value)))
            guard shown > 0.01, let tile = host.frames[pane]?.frame, tile.width >= 1, tile.height >= 1 else {
                chrome.handle.isHidden = true
                chrome.close.isHidden = true
                continue
            }
            let top = CGPoint(x: tile.midX, y: tile.minY)
            chrome.handle.isHidden = false
            chrome.handle.alphaValue = shown * (Self.quietHint + (1 - Self.quietHint) * min(1, open))
            chrome.handle.arrange(top: top, near: open, shown: shown, isZoomed: host.tree?.zoomed == pane)
            chrome.close.arrange(top: top, near: open, shown: shown)
        }
    }
}

extension SplitHostView {
    /// After `onPaneDrag` ended outside the tab: the chip dissolves when somebody took the pane, or flies back home.
    public func completePaneDrag(accepted: Bool) { controls.completePaneDrag(accepted: accepted) }

    /// Moves the pointer for tests, without the real one. nil: it left the view.
    public func hover(atWindowPoint point: CGPoint?) { controls.hover(at: point.map { controls.convert($0, from: nil) }) }

    public func cancelDrag() { controls.cancelDrag() }
}
