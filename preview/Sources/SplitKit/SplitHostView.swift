import AppKit
import PanelKit
import QuartzCore

/// Lays out the panes of one tab: terminals, hairlines, dimming, dividers, drop preview, and the movements between two
/// arrangements. It owns no shells. Put it where the terminal of a tab would be.
public final class SplitHostView: NSView {
    public internal(set) var tree: SplitTree?

    /// The user changed the tree here: a divider, a double click, focus by click, a pane dropped inside the tab.
    public var onTreeChange: ((SplitTree) -> Void)?
    /// A pane is dragged by its handle. Inside the tab the host shows the preview and does the move by itself. On `ended`
    /// with `target == nil` the pane was dropped outside: call `completePaneDrag(accepted:)` from here if you took it.
    public var onPaneDrag: ((PaneDrag) -> Void)?
    /// The close mark next to a pane's handle was clicked. The host removes nothing by itself.
    public var onClosePane: ((PaneID) -> Void)?
    /// Something else takes drops at this point of the window, the preset shelf for example.
    public var isCovered: ((CGPoint) -> Bool)?
    /// The panes one can see: all of them, or the zoomed one. Only these need to render.
    public var onVisiblePanesChange: ((Set<PaneID>) -> Void)?
    /// The name on the chip of a dragged pane.
    public var paneTitle: ((PaneID) -> String)?
    /// Numbers of every animation and divider drag, for measuring.
    public var onPacing: ((FrameStats) -> Void)?

    public var style = SplitStyle() { didSet { styleChanged() } }
    /// One character, as the terminal reports it (`cellWidthPixels` / scale). Terminals are sized in whole cells, and it
    /// gives the smallest pane and the way lines scroll during a movement.
    public var cellSize = CGSize(width: 8.5, height: 20) {
        didSet {
            guard cellSize != oldValue else { return }
            laidOutArea = .null
            needsLayout = true
        }
    }
    public static let minimumGrid = (columns: 20, rows: 4)
    /// How far the sheet goes on beyond `bounds`: hairlines and drop zones reach its edge.
    public var bleed = NSEdgeInsets() { didSet { needsLayout = true } }
    public var reduceMotionOverride: Bool?
    /// Slow motion factor for captures.
    public var animationScale = 1.0

    let panesView = FlippedView()
    let plate = DropPlateView()
    lazy var controls = SplitControlsView(host: self)
    private(set) var frames: [PaneID: PaneFrameView] = [:]
    private var leaving: [PaneFrameView] = []
    private var lines: [ObjectIdentifier: (left: CALayer, top: CALayer)] = [:]
    private var link: CADisplayLink?
    private var lastTarget: CFTimeInterval?
    private var lastTimestamp: CFTimeInterval?
    private var stats: FrameStats?
    private weak var observedWindow: NSWindow?
    private var isChangingViews = false
    private var visiblePanes: Set<PaneID> = []
    private var laidOutArea = CGRect.null

    private enum Z { static let pane: CGFloat = 0, line: CGFloat = 5, plate: CGFloat = 10, lifted: CGFloat = 20 }

    public override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        panesView.layer?.masksToBounds = false
        addSubview(panesView)
        plate.layer?.zPosition = Z.plate
        panesView.addSubview(plate)
        addSubview(controls)
        styleChanged()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(accessibilityChanged), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override var isFlipped: Bool { true }
    public override var isOpaque: Bool { false }

    /// The handle and the dividers reach into the sheet's margins, beyond `bounds`.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview, !isHidden else { return nil }
        return controls.hitTest(convert(point, from: superview)) ?? super.hitTest(point)
    }

    var reduceMotion: Bool { reduceMotionOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    var scale: CGFloat { window?.backingScaleFactor ?? 2 }

    /// The sheet's inside: `bounds` and what lies between it and the sheet's edge.
    var area: CGRect {
        CGRect(x: -bleed.left, y: -bleed.top, width: bounds.width + bleed.left + bleed.right, height: bounds.height + bleed.top + bleed.bottom)
    }

    var minimumTile: CGSize {
        CGSize(width: (cellSize.width * CGFloat(Self.minimumGrid.columns)).rounded(.up) + 2 * max(style.padding.width, bleed.left, bleed.right),
               height: (cellSize.height * CGFloat(Self.minimumGrid.rows)).rounded(.up) + 2 * max(style.padding.height, bleed.top, bleed.bottom))
    }

    /// The smallest size of this view in which every pane keeps its 20 columns and 4 rows.
    public var minimumSize: CGSize {
        let needed = tree?.minimumSize(pane: minimumTile) ?? minimumTile
        return CGSize(width: needed.width - bleed.left - bleed.right, height: needed.height - bleed.top - bleed.bottom)
    }

    func layout(of tree: SplitTree) -> SplitLayout {
        tree.layout(in: area, minimum: minimumTile, scale: scale, expanding: tree.zoomed)
    }

    /// Margins around the text of a pane. Where it touches the sheet's edge they are the sheet's own.
    private func insets(for tile: CGRect) -> NSEdgeInsets {
        func touches(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) < 0.75 }
        return NSEdgeInsets(
            top: touches(tile.minY, area.minY) ? bleed.top : style.padding.height, left: touches(tile.minX, area.minX) ? bleed.left : style.padding.width,
            bottom: touches(tile.maxY, area.maxY) ? bleed.bottom : style.padding.height, right: touches(tile.maxX, area.maxX) ? bleed.right : style.padding.width)
    }

    // MARK: - Showing a tree

    /// - Parameter views: the terminals. A view that is in another tab's host right now can be given here; it moves over
    ///   with its surface, shell and scrollback.
    public func show(_ new: SplitTree, views: [PaneID: NSView], animated: Bool) {
        let old = tree, panes = new.panes, names = Set(panes)
        // A divider in the hand works from the tree it started with; with other panes that tree is history.
        if let old, Set(old.panes) != names { controls.endDividerDrag() }
        isChangingViews = true
        let hadFocus = focusedFrame != nil || leaving.contains { $0.content === window?.firstResponder }
        let target = layout(of: new)
        let moves = animated && isOnScreen && !reduceMotion && old.map { !Set($0.panes).isDisjoint(with: names) } == true && old != nil
        let before = frames.filter { !$0.value.isLeaving }

        // Whoever left and comes back before the tile is gone gets a new tile.
        for pane in panes where frames[pane] == nil {
            let frame = PaneFrameView(pane: pane, edges: GlideRect(target.tiles[pane] ?? area))
            frame.dim.jump(to: alpha(of: pane, in: new))
            frames[pane] = frame
            panesView.addSubview(frame, positioned: .below, relativeTo: plate)
        }
        for pane in panes { if let view = views[pane] { frames[pane]?.adopt(view) } }
        let gone = frames.filter { !names.contains($0.key) }
        tree = new

        if moves, let old {
            arrange(from: old, to: new, target: target, before: before, gone: gone)
        } else {
            for (pane, frame) in gone { discard(frame); frames[pane] = nil }
            for pane in panes { if let frame = frames[pane], let tile = target.tiles[pane] { place(frame, at: tile, live: false) } }
            if animated, isOnScreen { crossFade() }
            plate.vanish(animated: animated && !reduceMotion)
            draw()
        }
        updateDimming(animated: moves)
        isChangingViews = false
        if hadFocus { focusCurrentPane() }
        reportVisiblePanes()
        controls.treeChanged()
        // l10n-scan: off (names of movements for the logs, not UI)
        run(label: "arrange")
        // l10n-scan: on
    }

    private func arrange(from old: SplitTree, to new: SplitTree, target: SplitLayout, before: [PaneID: PaneFrameView], gone: [PaneID: PaneFrameView]) {
        let response = 0.34, damping = 0.86
        let arriving = Set(new.panes).subtracting(before.keys)
        let moved = new.movedPanes(since: old)
        let landing = plate.isShown ? plate.edges : nil // a drop: the pane grows out of the plate in the user's hand

        for group in new.root.groups(of: arriving) {
            let region = group.node.panes.compactMap { target.tiles[$0] }.union
            let neighbours = group.sibling.panes.compactMap { before[$0]?.edges }
            for pane in group.node.panes {
                guard let frame = frames[pane], let tile = target.tiles[pane] else { continue }
                if let landing {
                    frame.edges = landing.part(tile, of: region)
                    rise(frame)
                } else if let side = GlideRect.union(neighbours) {
                    frame.edges = side.sliver(at: group.edge).part(tile, of: region)
                }
                frame.prepare(for: tile.size, insets: insets(for: tile), live: true, cell: cellSize)
                frame.glue = landing == nil ? group.edge.slidingGlue : .left
                frame.edges.animate(to: tile, response: response, damping: damping)
            }
        }
        for (pane, frame) in before where !gone.keys.contains(pane) {
            guard let tile = target.tiles[pane] else { continue }
            let now = frame.edges.targetRect
            let isFolded = tile.width < 1 || tile.height < 1, wasFolded = now.width < 1 || now.height < 1
            if moved.contains(pane), let landing, plateOwner == pane {
                frame.edges = landing
                rise(frame)
            }
            if isFolded {
                frame.hold(glue: foldEdge(of: tile, in: now).slidingGlue)
            } else if wasFolded, let picture = folded[pane], picture == tile.size {
                frame.hold(glue: foldEdge(of: now, in: tile).slidingGlue)
            } else {
                frame.prepare(for: tile.size, insets: insets(for: tile), live: false, cell: cellSize)
            }
            if isFolded { if folded[pane] == nil { folded[pane] = now.size } } else { folded[pane] = nil }
            frame.edges.animate(to: tile, response: response, damping: damping)
            if moved.contains(pane), !(landing != nil && plateOwner == pane) {
                frame.layer?.zPosition = Z.lifted
                frame.liftOff()
            }
        }
        for group in old.root.groups(of: Set(gone.keys)) {
            let region = group.node.panes.compactMap { gone[$0]?.edges.targetRect }.union
            let heirs = group.sibling.panes.compactMap { target.tiles[$0] }.filter { $0.width > 0 && $0.height > 0 }
            for pane in group.node.panes {
                guard let frame = gone[pane] else { continue }
                if !heirs.isEmpty {
                    let end = GlideRect(heirs.union).sliver(at: group.edge).part(frame.edges.targetRect, of: region)
                    frame.hold(glue: group.edge.slidingGlue)
                    frame.edges.animate(to: end.rect, response: response, damping: 0.95)
                } else {
                    frame.appear.animate(to: 0)
                }
            }
        }
        for (pane, frame) in gone {
            frame.isLeaving = true
            frames[pane] = nil
            leaving.append(frame)
        }
        if landing != nil, let tile = (plateOwner.map { [$0] } ?? Array(arriving)).compactMap({ target.tiles[$0] }).nonEmptyUnion {
            plate.land(on: tile, response: response, damping: damping)
        } else {
            plate.vanish(animated: true)
        }
        plateOwner = nil
    }

    /// Sizes of the tiles that are folded away by zoom, as their terminals still have them.
    private var folded: [PaneID: CGSize] = [:]
    /// The pane of this tab that the plate stands for.
    var plateOwner: PaneID?

    private func rise(_ frame: PaneFrameView) {
        frame.layer?.zPosition = Z.lifted
        frame.appear.jump(to: 0)
        frame.appear.animate(to: 1, response: 0.22)
    }

    private func foldEdge(of fold: CGRect, in tile: CGRect) -> PaneEdge {
        if fold.width < 1, tile.width >= 1 { return fold.minX <= tile.minX + 0.5 ? .left : .right }
        return fold.minY <= tile.minY + 0.5 ? .top : .bottom
    }

    private func place(_ frame: PaneFrameView, at tile: CGRect, live: Bool) {
        frame.edges.jump(to: tile)
        frame.lift.jump(to: 0)
        frame.appear.jump(to: 1)
        frame.layer?.zPosition = Z.pane
        if tile.width >= 1, tile.height >= 1 {
            frame.prepare(for: tile.size, insets: insets(for: tile), live: true, cell: cellSize)
            folded[frame.pane] = nil
        }
    }

    private func discard(_ frame: PaneFrameView) {
        frame.isLeaving = true
        frame.releaseContent()
        frame.removeFromSuperview()
        if let pair = lines.removeValue(forKey: ObjectIdentifier(frame)) {
            pair.left.removeFromSuperlayer()
            pair.top.removeFromSuperlayer()
        }
        folded[frame.pane] = nil
    }

    private func crossFade() {
        guard reduceMotion else { return }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.0
        fade.toValue = 1.0
        fade.duration = 0.18
        panesView.layer?.add(fade, forKey: "crossfade")
    }

    // MARK: - Focus

    private var focusedFrame: PaneFrameView? {
        guard let view = window?.firstResponder as? NSView else { return nil }
        return frames.values.first { view.isDescendant(of: $0) }
    }

    /// Gives the keyboard to the focused pane.
    public func focusCurrentPane() {
        guard let tree, let view = frames[tree.focused]?.content, let window, window.firstResponder !== view else { return }
        window.makeFirstResponder(view)
    }

    private func alpha(of pane: PaneID, in tree: SplitTree) -> Double {
        if controls.draggedPane == pane { return 0.34 }
        return pane == tree.focused || tree.count == 1 ? 1 : Double(style.dimmedAlpha)
    }

    func updateDimming(animated: Bool) {
        guard let tree else { return }
        for (pane, frame) in frames {
            let alpha = alpha(of: pane, in: tree)
            if animated, !reduceMotion { frame.dim.animate(to: alpha) } else { frame.dim.jump(to: alpha) }
        }
        controls.retarget() // the quiet bar goes with the focus
    }

    public override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        observedWindow?.removeObserver(self, forKeyPath: "firstResponder")
        observedWindow = newWindow
        newWindow?.addObserver(self, forKeyPath: "firstResponder", options: [], context: nil)
        if newWindow == nil { finishAtOnce() }
    }

    public override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        MainActor.assumeIsolated { firstResponderChanged() }
    }

    private func firstResponderChanged() {
        guard !isChangingViews, var tree, let frame = focusedFrame, frame.pane != tree.focused else { return }
        tree.focus(frame.pane)
        self.tree = tree
        updateDimming(animated: true)
        // l10n-scan: off (names of movements for the logs, not UI)
        run(label: "focus")
        // l10n-scan: on
        onTreeChange?(tree)
    }

    private func reportVisiblePanes() {
        guard let tree else { return }
        let now = tree.zoomed.map { [$0] } ?? Set(tree.panes)
        guard now != visiblePanes else { return }
        visiblePanes = now
        onVisiblePanesChange?(now)
    }

    // MARK: - Changes that start here

    /// Takes over a tree that differs only in sizes, focus or places of the panes already here.
    func change(to new: SplitTree, animated: Bool) {
        show(new, views: [:], animated: animated)
        onTreeChange?(new)
    }

    /// A divider under the pointer: everything follows in the same frame.
    func follow(_ new: SplitTree) {
        tree = new
        let target = layout(of: new)
        for (pane, frame) in frames { if let tile = target.tiles[pane] { place(frame, at: tile, live: true) } }
        onTreeChange?(new)
    }

    public override func layout() {
        super.layout()
        panesView.frame = bounds
        placeControls()
        guard let tree, area != laidOutArea else { return }
        laidOutArea = area
        let target = layout(of: tree)
        for (pane, frame) in frames {
            guard let tile = target.tiles[pane] else { continue }
            if frame.edges.isLive {
                if tile.width >= 1, tile.height >= 1 { frame.prepare(for: tile.size, insets: insets(for: tile), live: true, cell: cellSize) }
                frame.edges.animate(to: tile)
            } else {
                place(frame, at: tile, live: true)
            }
        }
        draw()
        controls.layoutChanged()
    }

    /// The controls cover the sheet's margins too, and the zone of a top pane's chrome above them: its tracking area must
    /// not end in the middle of a handle. Their coordinates stay the host's.
    /// The part above the host's bounds has a tracking area of its own (`SplitControlsView.placeBand`).
    private func placeControls() {
        let above = -CGFloat(PaneChromeGeometry.zone.top), area = area
        let reach = CGRect(x: area.minX, y: area.minY - above, width: area.width, height: area.height + above)
        if controls.frame != reach { controls.frame = reach }
        if controls.bounds.origin != reach.origin { controls.setBoundsOrigin(reach.origin) }
        controls.placeBand()
    }

    public override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        controls.watchAncestors()
        controls.placeBand()
    }

    private func styleChanged() {
        plate.apply(style)
        controls.styleChanged()
        draw()
    }

    @objc private func accessibilityChanged() {
        style.increaseContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }

    // MARK: - Frames

    /// A display link waits while its view cannot be seen. Nothing may wait with it: a shell can end in a hidden panel.
    /// A host whose frames a test steps (`framesByHand`) counts as seen.
    private var isOnScreen: Bool { framesByHand || window?.isVisible == true && !isHiddenOrHasHiddenAncestor }

    /// Tests and pictures: no display link; every movement waits for `advanceFrames`, also in a window that is never shown.
    var framesByHand = false
    /// The time of a host stepped by hand: it moves only in `advanceFrames`.
    private(set) var handTime: TimeInterval = 1000
    private var runsByHand = false

    /// Now, for the pane chrome's grace: the hand's clock in tests, the media clock otherwise.
    var now: TimeInterval { framesByHand ? handTime : CACurrentMediaTime() }

    /// Steps every movement by `seconds`, in frames of 1/120 s, as the display link would.
    func advanceFrames(_ seconds: Double) {
        var left = seconds
        while left > 1e-9 {
            let dt = min(left, 1.0 / 120)
            left -= dt
            handTime += dt
            controls.clockMoved()
            guard runsByHand else { continue }
            if !frame(dt) { stop() }
        }
    }

    /// Keeps the display link running until nothing moves any more.
    func run(label: String) {
        guard isOnScreen else { return finishAtOnce() }
        if stats == nil {
            stats = FrameStats(label: label, expectedMs: 1000 / Double(max(1, window?.screen?.maximumFramesPerSecond ?? 60)))
        } else if stats?.label.contains(label) == false {
            stats?.label += "+" + label
        }
        if framesByHand { runsByHand = true; return }
        guard link == nil else { return }
        let new = displayLink(target: self, selector: #selector(tick(_:)))
        new.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        new.add(to: .main, forMode: .common)
        link = new
        lastTarget = nil
        lastTimestamp = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        if let lastTimestamp { stats?.add((link.timestamp - lastTimestamp) * 1000) }
        lastTimestamp = link.timestamp
        let dt = (lastTarget.map { min(0.034, max(0.001, link.targetTimestamp - $0)) } ?? link.duration) / animationScale
        lastTarget = link.targetTimestamp
        if !frame(dt) { stop() }
    }

    /// One frame of every movement; false when nothing moves any more.
    private func frame(_ dt: Double) -> Bool {
        let controlsMove = controls.step(dt) // first: it may move a divider
        var moves = plate.step(dt)
        for frame in frames.values where frame.isLive { moves = frame.step(dt) || moves }
        for frame in leaving { _ = frame.step(dt) }
        let finished = leaving.filter { !$0.edges.isLive && !$0.appear.isLive }
        finished.forEach(discard)
        leaving.removeAll { frame in finished.contains { $0 === frame } }
        for frame in frames.values where !frame.edges.isLive && !frame.lift.isLive && !frame.appear.isLive { frame.layer?.zPosition = Z.pane }
        draw()
        return moves || controlsMove || !leaving.isEmpty
    }

    private func stop() {
        link?.invalidate()
        link = nil
        runsByHand = false
        guard var done = stats else { return }
        stats = nil
        done.durationMs = (CACurrentMediaTime() - done.startedAt) * 1000
        controls.layoutChanged()
        onPacing?(done)
    }

    private func finishAtOnce() {
        leaving.forEach(discard)
        leaving = []
        for frame in frames.values {
            if frame.edges.isLive { place(frame, at: frame.edges.targetRect, live: true) }
            frame.settle()
        }
        plate.vanish(animated: false)
        controls.finishAtOnce()
        link?.invalidate()
        link = nil
        runsByHand = false
        stats = nil
        draw()
    }

    public var isAnimating: Bool { link != nil || runsByHand }

    private func draw() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for frame in frames.values {
            frame.apply(scale: scale, style: style)
            drawLines(of: frame)
        }
        for frame in leaving {
            frame.apply(scale: scale, style: style)
            drawLines(of: frame)
        }
        plate.apply(scale: scale)
        controls.draw()
        CATransaction.commit()
    }

    /// Every boundary inside the tab is the left or the upper edge of some tile, so the lines need no bookkeeping of
    /// their own: they are right in every moment of every movement.
    private func drawLines(of frame: PaneFrameView) {
        let key = ObjectIdentifier(frame)
        let pair = lines[key] ?? {
            let new = (left: CALayer(), top: CALayer())
            for line in [new.left, new.top] {
                line.zPosition = Z.line
                panesView.layer?.addSublayer(line)
            }
            lines[key] = new
            return new
        }()
        let tile = frame.frame, area = area, half = (0.5 * scale).rounded(.down) / scale
        /// Lines fade out where they run into the sheet's edge.
        func presence(_ position: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { min(1, max(0, min(position - low, high - position) / 14)) }
        let shown = (1 - min(1, CGFloat(frame.lift.value) * 2)) * frame.alphaValue
        pair.left.frame = CGRect(x: tile.minX - half, y: tile.minY, width: 1, height: tile.height)
        pair.top.frame = CGRect(x: tile.minX, y: tile.minY - half, width: tile.width, height: 1)
        pair.left.backgroundColor = style.line.cgColor
        pair.top.backgroundColor = style.line.cgColor
        pair.left.opacity = Float(shown * presence(tile.minX, area.minX, area.maxX))
        pair.top.opacity = Float(shown * presence(tile.minY, area.minY, area.maxY))
    }

    // MARK: - Dropping

    var zones: DropZones? { tree.map { DropZones(tree: $0, area: area, minimum: minimumTile) } }

    /// Where a drop at this point would go; nil outside the terminal area and where there is no room.
    /// - Parameter pane: the dragged pane when it belongs to this tab.
    public func dropTarget(atWindowPoint point: CGPoint, moving pane: PaneID? = nil) -> DropTarget? {
        if isCovered?(point) == true { return nil }
        dropPoint = convert(point, from: nil)
        return zones?.target(at: convert(point, from: nil), moving: pane, current: plate.target)
    }

    /// The last point somebody asked for: the light in the glass follows it.
    private var dropPoint: CGPoint?

    /// Shows the space the drop would take; nil takes the preview away.
    public func showDrop(_ target: DropTarget?, label: String?) { showDrop(target, label: label, moving: nil, pointer: dropPoint) }

    func showDrop(_ target: DropTarget?, label: String?, moving pane: PaneID?, pointer: CGPoint? = nil) {
        guard let target, let tile = zones?.preview(of: target, moving: pane) else {
            plateOwner = nil
            dropPoint = nil
            plate.vanish(animated: !reduceMotion)
            // l10n-scan: off (names of movements for the logs, not UI)
            run(label: "drop preview")
            // l10n-scan: on
            return
        }
        plateOwner = pane
        plate.show(target, tile: tile, label: label ?? target.label(moving: pane != nil), pointer: pointer, animated: !reduceMotion)
        // l10n-scan: off (names of movements for the logs, not UI)
        run(label: "drop preview")
        // l10n-scan: on
    }

    // MARK: - Reading

    /// Frames of the tiles in window coordinates, as the user sees them at this moment.
    public var paneFramesInWindow: [PaneID: CGRect] { frames.mapValues { convert($0.frame, to: nil) } }

    /// How far below the top of its tile a pane's chrome takes the presses and the pointer (its handle, its close mark and
    /// the gap between them, in the middle 90.5 pt of the tile). Content of a pane gets no click there: the agents'
    /// dashboard keeps its tabs and buttons below it, in its own view (which starts 8 pt below a top-row tile's top and
    /// `SplitStyle.padding.height` below the others) from `paneChromeDepth - 8` down.
    public static let paneChromeDepth = CGFloat(PaneChromeGeometry.strip.bottom)

    /// How far below the top of its tile a pane's chrome comes out when the pointer gets there (the lower end of its zone,
    /// 68.5 pt either side of the middle; the part that takes presses ends at `paneChromeDepth`). A pane's content that
    /// wants clicks starts below it, so aiming at it neither brings the chrome out nor lands beside "close pane": the agents'
    /// dashboard puts its tabs there (`AgentDashboardView.stripTop(belowChromeReaching:from:)`, pack9).
    public static let paneChromeReach = CGFloat(PaneChromeGeometry.zone.bottom)

    /// The least room between a tile's top and its pane's view: the bleed for a top-row tile, the padding for the others.
    public var paneContentInset: CGFloat { min(bleed.top, style.padding.height) }

    /// Whether a pane's chrome owns the pointer at this point (window coordinates): its handle, its close mark or the gap
    /// between them. A terminal under them takes no move there: the program hears nothing of it and the pointer's shape is
    /// the chrome's. Everywhere else nothing changes.
    public func claimsPointer(atWindowPoint point: CGPoint) -> Bool {
        !isHiddenOrHasHiddenAncestor && controls.claims(controls.convert(point, from: nil))
    }

    /// The same question from a view anywhere inside a split (a terminal): its host answers. Outside a split, nothing is claimed.
    @MainActor public static func claimsPointer(over view: NSView, atWindowPoint point: CGPoint) -> Bool {
        var parent = view.superview
        while let current = parent {
            if let host = current as? SplitHostView { return host.claimsPointer(atWindowPoint: point) }
            parent = current.superview
        }
        return false
    }

    /// The dividers in window coordinates: the middle of each line.
    public var dividerCentresInWindow: [(path: SplitPath, axis: SplitAxis, centre: CGPoint, length: CGFloat)] {
        guard let tree else { return [] }
        return layout(of: tree).dividers.map { ($0.path, $0.axis, convert(CGPoint(x: $0.line.midX, y: $0.line.midY), to: nil), max($0.line.width, $0.line.height)) }
    }
}

extension PaneEdge {
    /// A tile that grows from (or folds into) this edge moves with its other edge, and the text goes along like a drawer.
    var slidingGlue: PaneEdge { self == .left ? .right : self == .top ? .bottom : .left }
}

extension [CGRect] {
    var union: CGRect { dropFirst().reduce(first ?? .zero) { $0.union($1) } }
    var nonEmptyUnion: CGRect? { isEmpty ? nil : union }
}

extension SplitTree.Node {
    struct Group { var node: SplitTree.Node, edge: PaneEdge, sibling: SplitTree.Node }

    /// The largest parts that consist only of these panes, and the side of their neighbour on which each one sits.
    func groups(of wanted: Set<PaneID>) -> [Group] {
        guard case let .split(axis, _, first, second) = self else { return [] }
        let a = first.panes.allSatisfy(wanted.contains), b = second.panes.allSatisfy(wanted.contains)
        switch (a, b) {
        case (true, true): return []
        case (true, false): return [Group(node: first, edge: axis == .sideBySide ? .left : .top, sibling: second)] + second.groups(of: wanted)
        case (false, true): return [Group(node: second, edge: axis == .sideBySide ? .right : .bottom, sibling: first)] + first.groups(of: wanted)
        case (false, false): return first.groups(of: wanted) + second.groups(of: wanted)
        }
    }
}

extension SplitTree {
    /// The panes that changed their place, not just their size.
    func movedPanes(since old: SplitTree) -> Set<PaneID> {
        let common = Set(panes).intersection(old.panes)
        guard common.count > 1 else { return [] }
        func reduced(_ tree: SplitTree, without extra: PaneID? = nil) -> SplitTree {
            var tree = tree
            for pane in tree.panes where !common.contains(pane) || pane == extra { tree.remove(pane) }
            return tree
        }
        let was = reduced(old), now = reduced(self)
        guard was.arrangement != now.arrangement else { return [] }
        for pane in [focused] + now.panes where common.contains(pane) {
            if reduced(old, without: pane).arrangement == reduced(self, without: pane).arrangement { return [pane] }
        }
        return Set(zip(was.panes, now.panes).filter { $0 != $1 }.flatMap { [$0, $1] })
    }
}
