import AppKit
import QuartzCore

/// How show/hide moves the sheet. Only one way is left; kept for source compatibility.
public enum AnimationStyle: String, Sendable { case transform, window }

/// Owns the body panel: placement on the pointer's screen, positions and their sizes, resizing by hand, backdrop, theme,
/// and every movement of the sheet.
///
/// Three motions run on one display link and combine freely, so any of them can be interrupted by any other:
/// - *rest* is the frame the sheet has when it is open. A new position or size, or a hand on an edge, moves it.
/// - *drop* (`a` width, `b` height and fall) unfolds that frame out of the notch and back.
/// - *slide* carries it to a side of the display, where an edge of it stays when the panel left by itself, and back.
///
/// The window is as wide as the display and begins at its top edge, so its top left corner never moves. Its bottom edge
/// moves at most twice per motion: down before, up after. Where nothing is drawn, clicks fall through.
@MainActor
public final class BodyPanelController: NSObject {
    public let panel: BodyPanel
    public let sheet: SheetView
    private let root: PanelRootView
    private let shadow = ShadowPanel()

    // MARK: public settings

    public var preset: PanelPreset = .ust {
        didSet {
            guard preset != oldValue else { return }
            sheet.chrome.preset = preset
            if preset == .tam, pull == nil { beforeFull = oldValue }
            if pull == nil { settleRest(animated: true) }
            onPresetChange?(preset)
        }
    }
    public var onPresetChange: ((PanelPreset) -> Void)?

    /// Size of every arrangement and, once there was one, size and place of the free panel, in percent of the usable area.
    /// Setting the current one glides there.
    public var sizes: [PanelPreset: PanelSize] = Dictionary(uniqueKeysWithValues: PanelPreset.arrangements.map { ($0, $0.defaultSize) }) {
        didSet { if sizes[preset] != oldValue[preset], pull == nil { settleRest(animated: true) } }
    }
    /// The user pulled an edge or carried the panel: it is free now. `finished` is false while the button is still down.
    /// Back where it was taken, the free panel is what it was before, nil if there was none.
    public var onSizeChange: ((PanelPreset, PanelSize?, _ finished: Bool) -> Void)?

    /// One terminal cell in points, from the engine (`EngineTab.cellSize`). Heights snap to it.
    public var cellSize = CGSize(width: PanelMetrics.cellWidth, height: PanelMetrics.cellHeight) {
        didSet {
            guard cellSize != oldValue, cellSize.width >= 1, cellSize.height >= 1 else { return }
            guard pull == nil else { return }
            settleRest(animated: true)
            // The frame can stay the same while its number of columns changes.
            updateContentSize()
            if !isMoving { apply() }
        }
    }

    /// Corner radius of the sheet, 14…34. What lies inside follows concentrically (`PanelMetrics.concentric`).
    public var cornerRadius: CGFloat {
        get { sheet.cornerRadius }
        set {
            sheet.cornerRadius = min(PanelMetrics.cornerRadii.upperBound, max(PanelMetrics.cornerRadii.lowerBound, newValue))
            updateShadowArt()
            apply()
        }
    }

    /// Columns and rows for the readout while an edge is pulled. Without it they are computed from `cellSize`.
    public var gridSize: (() -> (columns: Int, rows: Int)?)?

    /// The panel has caught the middle of the display: a tick in the trackpad.
    var onCatch: () -> Void = { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
    /// Tests answer in its place: their panels do not take the keyboard from whoever sits at the Mac.
    var giveKeyboard: (BodyPanel) -> Void = { $0.makeKeyAndOrderFront(nil) }  // a non-activating panel: the app in front stays in front
    /// What a display looks like; tests put the panel where nobody sees it.
    var geometryOf: (NSScreen) -> ScreenGeometry = { ScreenGeometry(screen: $0) }

    /// Gone by itself (`hide(byItself:)`), the panel leaves an edge at the side of its display that brings it back
    /// (docs/v2/body.md, "The edge it leaves"). For everything else the panel is hidden then.
    public var leavesEdge = false {
        didSet {
            guard !leavesEdge else { return }
            edge.leave(fading: true)
            if leavesByTheSide { hide() } // still on its way there: whole, then
        }
    }
    /// The edge stands, and where.
    public var isEdgeOut: Bool { edge.isStanding }
    public var edgeSide: EdgePlace.Side? { edge.place?.side }
    /// An app has this display for itself: the panel leaves nothing there. Asked when it leaves by itself.
    public var isFullScreen: (CGRect) -> Bool = { _ in false }
    /// The side of a Dock that hides itself; tests answer in its place.
    var hiddenDockSide: () -> EdgePlace.Side? = { EdgePlace.hiddenDockSide() }

    /// Index into `NSScreen.screens`; nil = the screen that holds the pointer.
    public var forcedScreenIndex: Int?
    public var animationStyle: AnimationStyle = .transform
    /// Slow motion factor for captures (1 = real speed).
    public var animationScale: Double = 1
    /// nil = display link default.
    public var frameRateRange: CAFrameRateRange? = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
    public var reduceMotionOverride: Bool?
    public var log: (String) -> Void = { print($0) }
    /// Called before the first frame of a show from hidden: switch the engine on here.
    public var onWillShow: (() -> Void)?
    /// Called when a hide starts.
    public var onWillHide: (() -> Void)?
    /// true when the sheet rests on screen, false when the window is gone.
    public var onSettled: ((Bool) -> Void)?
    /// Called after `setTheme`, for parts with their own palette.
    public var onThemeChange: ((PanelTheme) -> Void)?
    /// The view that takes the keyboard (the selected tab).
    public var focusView: (() -> NSView?)?
    /// Display-link frames to wait at the start of a show, so that taking the keyboard happens before anything moves.
    public var primeFrames = 0
    private var primeLeft = 0
    /// For measurements only: a tight window that follows the sheet in every frame, instead of the roomy one.
    public var resizesWindowEveryFrame = false { didSet { fitWindow() } }

    // MARK: state

    public private(set) var geometry: ScreenGeometry?
    public private(set) var wantShown = false
    public private(set) var lastStats: [FrameStats] = []
    public private(set) var frozenProgress: Double?

    /// The sheet's resting frame, around its middle. Middle and size move on the same spring, so a side that is at the same
    /// place in both frames stands still on the way. The middle goes half as far as the size, so it counts as arrived at half
    /// the distance (`scale`): else one of them would stop while the other goes on, and that side would creep.
    struct Rest {
        var midX = Spring(0, response: 0.34, damping: 0.84, scale: 400)
        var midY = Spring(0, response: 0.34, damping: 0.84, scale: 400)
        var width = Spring(800, response: 0.34, damping: 0.84, scale: 800)
        var height = Spring(500, response: 0.34, damping: 0.84, scale: 800)

        var isLive: Bool { midX.isLive || midY.isLive || width.isLive || height.isLive }
        var rect: CGRect { Self.rect(midX.value, midY.value, width.value, height.value) }
        var target: CGRect { Self.rect(midX.target, midY.target, width.target, height.target) }
        private static func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h) }

        mutating func step(_ dt: Double) -> Bool {
            let moving = [midX.step(dt), midY.step(dt), width.step(dt), height.step(dt)]
            return moving.contains(true)
        }

        mutating func jump(to r: CGRect) {
            midX.jump(to: r.midX)
            midY.jump(to: r.midY)
            width.jump(to: r.width)
            height.jump(to: r.height)
        }

        mutating func glide(to r: CGRect, response: Double, damping: Double) {
            midX.animate(to: r.midX, response: response, damping: damping)
            midY.animate(to: r.midY, response: response, damping: damping)
            width.animate(to: r.width, response: response, damping: damping)
            height.animate(to: r.height, response: response, damping: damping)
        }
    }

    private struct Pull {
        var way: PanelPull
        let freeBefore: PanelSize?
        /// The last event, until its frame comes.
        var pointer: (at: CGPoint, bothSides: Bool)?
        var movedAt: CFTimeInterval = 0
    }

    private var rest = Rest()         // global coordinates
    private var a = Spring(0)         // drop: width and horizontal travel
    private var b = Spring(0)         // drop: height and fall
    /// Points from its place, to the left below 0. The scale makes the last step a third of a point: nothing jumps when the
    /// edge takes the sheet's place.
    private var slide = Spring(0, response: 0.30, damping: 0.90, scale: 400)
    private var fade = Spring(1)      // Reduce Motion: opacity instead of movement
    let edge = EdgeWindow()
    /// Where the sheet slides to, or comes from.
    private var aside: EdgePlace?
    /// This way out ends at the side, with the edge in the panel's place.
    private var leavesByTheSide = false
    private var pull: Pull?
    /// How the panel stood before it filled the display: a double click brings that back. nil after a launch in Tam; then it
    /// is the free panel, to which nothing else leads back.
    private var beforeFull: PanelPreset?
    private var contentSize = CGSize.zero
    private var origin = CGRect.zero  // the notch or the capsule, global

    private let pacer = Pacer()
    private var lastFrame: CFTimeInterval?
    /// Keeps the display at full rate during a movement (docs/v2/body.md, late frames). Off only for measurements.
    public var pacesDisplay: Bool {
        get { pacer.isEnabled }
        set { pacer.isEnabled = newValue }
    }
    private var stats: FrameStats?
    /// Time the priming frames of the last show took.
    public private(set) var primedMs = 0.0

    public var reduceMotion: Bool {
        reduceMotionOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// - Parameters:
    ///   - stored: `sizes` as they were stored; an arrangement that is missing has the size it comes with.
    ///   - last: how the panel stood when Zembil was last used.
    public init(content: NSView, theme: PanelTheme, sizes stored: [PanelPreset: PanelSize] = [:], preset last: PanelPreset = .ust) {
        panel = BodyPanel(contentRect: CGRect(x: 0, y: 0, width: 800, height: 500))
        root = PanelRootView(frame: CGRect(x: 0, y: 0, width: 800, height: 500))
        sheet = SheetView(content: content, theme: theme)
        sizes.merge(stored) { $1 }
        preset = last
        super.init()
        sheet.chrome.preset = last
        panel.contentView = root
        panel.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        root.addSubview(sheet)
        sheet.onBackdropChange = { [weak self] in self?.updateShadowArt() }
        sheet.chrome.onPreset = { [weak self] p in self?.preset = p }
        sheet.chrome.positionPreview = { [weak self] p in
            guard let self, let geometry, let area else { return nil }
            return PositionPreview(screen: geometry.frame, menuBarHeight: geometry.menuBarHeight, notch: geometry.notchRect,
                                   sheet: area.frame(sizes[p] ?? p.defaultSize, preset: p))
        }
        sheet.grips.onBegin = { [weak self] grip, point in self?.beginPull(grip, at: point) }
        sheet.grips.onPull = { [weak self] point, bothSides in self?.pull(to: point, bothSides: bothSides) }
        sheet.grips.onEnd = { [weak self] in self?.endPull() }
        sheet.grips.onDoubleClick = { [weak self] in
            guard let self else { return }
            preset = preset != .tam ? .tam : beforeFull ?? (sizes[.free] == nil ? .ust : .free)
        }
        panel.onPressWhileLeaving = { [weak self] in
            guard let self, leavesByTheSide else { return false }
            show(makeKey: true, behind: nil, on: edgeScreen())
            return true
        }
        edge.onPress = { [weak self] in self?.showFromEdge() }
        edge.reducesMotion = { [weak self] in self?.reduceMotion ?? false }
        dressEdge()
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(lookAtDock), name: NSWindow.didBecomeKeyNotification, object: panel)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(spaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(accessibilityChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        // Lay out before anything is shown: the first shell then starts with the real grid size.
        relayout(on: targetScreen())
    }

    public var isVisible: Bool { panel.isVisible }
    /// A hand holds the panel by an edge or its top bar.
    public var isHeld: Bool { pull != nil }
    /// The panel is being carried: `onSizeChange` tells of its place, not of a new size.
    public var isCarried: Bool { pull?.way.grip == .body }
    /// The sheet is moving or held by the pointer.
    public var isMoving: Bool { pacer.isRunning }
    public var progress: Double { min(a.value, b.value) }
    /// Where the sheet rests, or will rest, in window coordinates.
    public var sheetRectInWindow: CGRect { local(rest.target) }
    public var originRectInWindow: CGRect { local(origin) }

    private func local(_ r: CGRect) -> CGRect { r.offsetBy(dx: -panel.frame.minX, dy: -panel.frame.minY) }

    // MARK: theme

    /// Switches background, rim, shadow, ink and the glass to another theme, live. The engine's colours are set with
    /// `EngineAppearance.apply`.
    public func setTheme(_ theme: PanelTheme) {
        guard theme != sheet.theme else { return }
        sheet.theme = theme
        panel.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        updateShadowArt()
        onThemeChange?(theme)
    }

    // MARK: screens and frames

    /// nil only while no display is connected (lid closed, cable just pulled).
    public func targetScreen() -> NSScreen? {
        if let i = forcedScreenIndex, i >= 0, i < NSScreen.screens.count { return NSScreen.screens[i] }
        return screenForPointer() ?? NSScreen.screens.first
    }

    private func currentScreenOrPointer() -> NSScreen? {
        // By name and not by index: unplugging a display renumbers the list.
        if let g = geometry, forcedScreenIndex == nil || forcedScreenIndex == g.index,
           let same = NSScreen.screens.first(where: { $0.localizedName == g.name }) { return same }
        return targetScreen()
    }

    private var area: PanelArea? { geometry?.area(cell: cellSize) }

    private func restingFrame() -> CGRect? { area.map { $0.frame(sizes[preset] ?? preset.defaultSize, preset: preset) } }

    /// Puts the sheet on a display at once, without a movement.
    public func relayout(on screen: NSScreen?) {
        guard let screen else { return log("layout skipped: no display") }
        // The display changes under a hand: what it has done counts.
        if pull?.way.moved == true { publish(finished: true) }
        let g = geometryOf(screen)
        geometry = g
        origin = g.dropOrigin
        pull = nil
        sheet.grips.showReadout(nil)
        guard let frame = restingFrame() else { return }
        rest.jump(to: frame)
        updateContentSize()
        fitWindow()
        apply()
        placeEdge()
        log("layout screen=\(g.index) \(g.name) notch=\(g.hasNotch) maxFPS=\(g.maxFPS) sheet=\(fmt(GlobalCoords.topLeft(frame))) window=\(fmt(GlobalCoords.topLeft(panel.frame)))")
    }

    /// Position, size or cell size changed: glide to the new resting frame, from wherever the sheet is now.
    private func settleRest(animated: Bool) {
        guard geometry != nil, let frame = restingFrame(), frame != rest.target else { return }
        guard animated, panel.isVisible, frozenProgress == nil else {
            rest.jump(to: frame)
            updateContentSize()
            fitWindow()
            apply()
            placeEdge()
            return
        }
        if reduceMotion {
            rest.jump(to: frame)
            if wantShown { // else it goes on fading out
                fade.jump(to: 0.25)
                fade.animate(to: 1, response: 0.22 * animationScale, damping: 1)
            }
        } else {
            rest.glide(to: frame, response: 0.34 * animationScale, damping: 0.84)
        }
        placeEdge()
        updateContentSize()
        // l10n-scan: off (names of movements and log lines, not UI)
        start(label: "glide")
        // l10n-scan: on
    }

    /// The grid gets its new size once per movement and the sheet moves around it; a shell then redraws once and not in
    /// every frame. While an edge is pulled it follows live in whole cells, as often as the engine can draw it.
    private func updateContentSize() {
        guard let area else { return }
        let size = pull?.way.settled(in: area).size ?? rest.target.size
        let grid = area.grid(size)
        let full = CGSize(width: CGFloat(grid.columns) * cellSize.width, height: CGFloat(grid.rows) * cellSize.height)
        guard full != contentSize else { return }
        let now = CACurrentMediaTime()
        if pull != nil, now - gridChangedAt < Self.gridInterval { return } // the next frame asks again
        gridChangedAt = now
        contentSize = full
    }
    private var gridChangedAt: CFTimeInterval = 0
    /// An engine frame of a large grid takes 4…10 ms on the GPU; one that arrives after the next size is thrown away.
    private static let gridInterval = 0.028

    /// The window reaches from the top of the display to below everything the sheet covers until it rests.
    private func fitWindow() {
        guard let g = geometry else { return }
        let air = PanelMetrics.gap
        var bottom = min(rest.target.minY, rest.rect.minY)
        if pull != nil { bottom = g.frame.minY }
        var frame = CGRect(x: g.frame.minX, y: bottom - air, width: g.frame.width, height: g.frame.maxY - bottom + air)
        if resizesWindowEveryFrame {
            let now = currentRect().insetBy(dx: -air, dy: 0)
            frame = CGRect(x: now.minX, y: now.minY - air, width: now.width, height: now.height + air)
        }
        frame = frame.intersection(g.frame).integral
        guard frame != panel.frame else { return }
        panel.setFrame(frame, display: false)
        root.frame = CGRect(origin: .zero, size: frame.size)
    }

    @objc private func screensChanged() {
        // A show in flight places itself again when it settles; geometry may still change after this one.
        log("screen parameters changed: rebuilding")
        // The edge goes with its display, and so does a panel on its way there: it is not at the side of another one.
        if edge.isStanding || leavesByTheSide, edgeScreen() == nil {
            edge.leave(fading: false)
            if leavesByTheSide {
                leavesByTheSide = false
                finish()
            }
        }
        relayout(on: edge.isStanding ? edgeScreen() : panel.isVisible ? currentScreenOrPointer() : targetScreen())
    }

    /// macOS tells of a Dock that moves, grows or hides as of a changed display (`screensChanged`; tried on macOS 27.3), but
    /// does not promise it: a look also when the user comes back to the panel and when the space changes.
    @objc private func lookAtDock() {
        let isOut = panel.isVisible && (wantShown || leavesByTheSide)
        guard isOut || edge.isStanding, pull == nil, let old = geometry, let screen = edge.isStanding ? edgeScreen() : currentScreenOrPointer() else { return }
        let now = geometryOf(screen)
        placeEdge() // a Dock that hides itself takes no room, before and after: only its side can have changed
        guard now.frame == old.frame, now.dock != old.dock else { return }
        // Over an app in full screen the Dock is away and the edge not seen: it would be on the Dock's side when the user is back.
        if edge.isStanding, isFullScreen(now.frame) { return }
        log("the Dock's room changed: \(old.dock) → \(now.dock)")
        geometry = now
        settleRest(animated: true)
        placeEdge() // its side can change where the panel's place does not
    }

    /// On the way into a full-screen app the Dock's window is back for a tenth of a second just when the word comes
    /// (macOS 27.3), so there is a second look when that is over.
    @objc private func spaceChanged() {
        lookAtDock()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.lookAtDock() }
    }

    @objc private func accessibilityChanged() {
        log("accessibility options changed: rt=\(sheet.reduceTransparency) ic=\(sheet.increaseContrast) rm=\(reduceMotion)")
        sheet.rebuildBackdrop()
        apply()
    }

    // MARK: show / hide

    public func toggle() { wantShown ? hide() : show() }

    /// `behind`: a window of ours that has the keyboard and stays in front. The sheet comes down behind it, not raised above
    /// the menu bar on its way; with an edge there it comes from the edge, wherever the pointer is.
    public func show(makeKey: Bool = true, behind front: NSWindow? = nil) {
        show(makeKey: makeKey, behind: front, on: (front != nil && edge.isStanding ? edgeScreen() : nil) ?? targetScreen())
    }

    /// The edge was clicked, or pressed by VoiceOver with the pointer anywhere.
    func showFromEdge() { show(makeKey: true, behind: nil, on: edgeScreen()) }

    private func show(makeKey: Bool, behind front: NSWindow?, on screen: NSScreen?) {
        let thawed = frozenProgress != nil
        frozenProgress = nil
        let wasHidden = !panel.isVisible
        // From the edge, if it stands on the display the panel is wanted on. On another one the panel comes out of the notch.
        let back = wasHidden && edge.isStanding && screen.map { geometryOf($0).id == geometry?.id } ?? false
        if !wasHidden, wantShown, !isMoving, !thawed {
            if makeKey { takeKeyboard() }
            return  // already open and at rest
        }
        if wasHidden {
            if !back { edge.leave(fading: true) } // where it is, before the layout goes to the other display
            relayout(on: screen)
            aside = back ? edge.place : nil
            sheet.plainSheet.isLit = back && edge.isLit
            if reduceMotion {
                a.jump(to: 1)
                b.jump(to: 1)
                fade.jump(to: 0)
            } else if let aside {
                a.jump(to: 1)
                b.jump(to: 1)
                fade.jump(to: 1)
                slide.jump(to: aside.slide(out: edge.out))
            } else {
                a.jump(to: 0)
                b.jump(to: 0)
                fade.jump(to: 1)
            }
            apply()
            primeLeft = primeFrames
            onWillShow?()
        } else {
            logRetarget("show")
            onWillShow?()
        }
        wantShown = true
        leavesByTheSide = false
        // Above the menu bar while it leaves the notch. On its way from or to the side it stays among the windows.
        if back { raise(false) } else if front != nil || slide.value == 0 { raise(front == nil) }
        func order() {
            if let front { panel.order(.below, relativeTo: front.windowNumber) } else { panel.orderFrontRegardless() }
        }
        if back, !reduceMotion {
            // Both windows in one turn of the main loop, and nothing that flushes between them: else there are frames with two
            // of them or none. The keyboard comes after.
            order()
            shadow.follow(panel, shown: true)
            edge.leave(fading: false)
            if makeKey { takeKeyboard() }
        } else {
            if makeKey { takeKeyboard() } else { order() }
            shadow.follow(panel, shown: true)
            edge.leave(fading: true)
        }
        slide.animate(to: 0, response: 0.30 * animationScale, damping: 0.90)
        a.animate(to: 1, response: 0.26 * animationScale, damping: 0.88)
        b.animate(to: 1, response: 0.31 * animationScale, damping: 0.80)
        fade.animate(to: 1, response: 0.24 * animationScale, damping: 1)
        // l10n-scan: off (names of movements and log lines, not UI)
        start(label: wasHidden ? "show" : "show(retarget)")
        // l10n-scan: on
    }

    private func takeKeyboard() {
        giveKeyboard(panel)
        if let view = focusView?() { panel.makeFirstResponder(view) }
    }

    /// `byItself`: nobody sent it away, the keyboard went to another app. With `leavesEdge` it slides to a side of its display
    /// then and leaves an edge there. Sent away on purpose it goes whole, and an edge that is there goes too.
    public func hide(byItself: Bool = false) {
        frozenProgress = nil
        guard panel.isVisible else {
            wantShown = false
            if !byItself { edge.leave(fading: true) }
            return
        }
        if byItself, !wantShown { return } // on its way already
        endPull()
        if wantShown { onWillHide?() }
        if isMoving { logRetarget("hide") }
        wantShown = false
        sheet.chrome.setPositionMenu(open: false)
        sheet.plainSheet.isLit = false
        leavesByTheSide = byItself && leavesEdge && geometry.map { !isFullScreen($0.frame) } ?? false
        if leavesByTheSide { aside = placeOfEdge() }
        raise(!leavesByTheSide)  // the user has moved on: it must not jump over the menu bar and the Dock
        if reduceMotion {
            fade.animate(to: 0, response: 0.20 * animationScale, damping: 1)
        } else if leavesByTheSide, let aside {
            a.animate(to: 1)
            b.animate(to: 1)
            slide.animate(to: aside.travel, response: 0.30 * animationScale, damping: 0.90)
        } else {
            a.animate(to: 0, response: 0.21 * animationScale, damping: 1)
            b.animate(to: 0, response: 0.19 * animationScale, damping: 1)
            slide.animate(to: 0, response: 0.21 * animationScale, damping: 1)
        }
        // l10n-scan: off (names of movements and log lines, not UI)
        start(label: leavesByTheSide ? "aside" : "hide")
        // l10n-scan: on
    }

    private func raise(_ up: Bool) {
        panel.level = up ? .statusBar : .floating
        shadow.level = panel.level
    }

    // MARK: the edge it leaves

    private func placeOfEdge() -> EdgePlace? {
        guard let g = geometry else { return nil }
        let dock = g.dock.left > 0 ? .left : g.dock.right > 0 ? .right : hiddenDockSide(), sheet = rest.target.integral
        return EdgePlace(side: EdgePlace.side(for: sheet, on: g.frame, dock: dock), sheet: sheet, screen: g.frame)
    }

    /// The display the panel left, nil when it is not connected any more.
    private func edgeScreen() -> NSScreen? { NSScreen.screens.first { geometryOf($0).id == geometry?.id } }

    /// The panel's frame, its display or the Dock changed: the edge goes to its new place, and a panel on its way there too.
    private func placeEdge() {
        guard edge.isStanding || leavesByTheSide, let place = placeOfEdge() else { return }
        if edge.isStanding { return edge.move(to: place) }
        aside = place
        if !fadesOut { slide.animate(to: place.travel) }
    }

    /// It leaves without moving. Reduce Motion says so when it sets out, not later: it can change on the way.
    private var fadesOut: Bool { fade.target == 0 }

    /// The edge under a made-up pointer, through its own handlers (`ctl`).
    public func clickEdge() { edge.sendClick() }
    public func pointAtEdge(_ over: Bool) { edge.sendHover(over) }

    /// Holds the sheet at a fixed progress (for mid-animation captures).
    public func freeze(_ q: Double, makeKey: Bool = false) {
        pacer.stop()
        sheet.grips.isDriven = false
        edge.leave(fading: false)
        slide.jump(to: 0)
        aside = nil
        leavesByTheSide = false
        if !panel.isVisible {
            relayout(on: targetScreen())
            onWillShow?()
            raise(true)
            if makeKey { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
            shadow.follow(panel, shown: true)
        }
        frozenProgress = q
        wantShown = true
        a.jump(to: q)
        b.jump(to: q)
        fade.jump(to: 1)
        apply()
    }

    /// Interruption keeps position and velocity; logged so tests can prove there is no jump.
    private func logRetarget(_ to: String) {
        // l10n-scan: off (names of movements and log lines, not UI)
        log(String(format: "retarget → %@ at width=%.3f (v %.2f) drop=%.3f (v %.2f) slide=%.1f (v %.0f)", to, a.value, a.velocity, b.value, b.velocity, slide.value, slide.velocity))
        // l10n-scan: on
    }

    // MARK: a hand on the panel

    private func beginPull(_ grip: PanelGrip, at point: CGPoint) {
        guard geometry != nil, panel.isVisible, wantShown, frozenProgress == nil else { return }
        // From where the sheet rests, or will rest: taken on its way there, the other side must not stay half way.
        pull = Pull(way: PanelPull(grip, at: point, sheet: rest.target, before: sizes[preset] ?? preset.defaultSize, preset: preset),
                    freeBefore: sizes[.free])
        showReadout()
    }

    /// Pointer events come as they like; the sheet follows once per frame.
    private func pull(to point: CGPoint, bothSides: Bool) {
        guard pull != nil else { return }
        pull?.pointer = (point, bothSides)
        pull?.movedAt = CACurrentMediaTime()
        // l10n-scan: off (names of movements and log lines, not UI)
        start(label: "pull")
        // l10n-scan: on
    }

    /// Brings the sheet under the pointer. Called once per frame while it is held.
    func followPointer() {
        guard let p = pull, let pointer = p.pointer, let area else { return }
        var way = p.way
        let isMoving = way.follow(pointer.at, bothSides: pointer.bothSides, in: area)
        pull?.pointer = nil
        guard isMoving else { return }
        if way.caught > p.way.caught { onCatch() }
        pull?.way = way
        fitWindow()
        let frame = way.drawn(in: area)
        if reduceMotion {
            rest.jump(to: frame)
        } else {
            switch way.grip {
            case .body:
                rest.midX.jump(to: frame.midX)
                rest.midY.jump(to: frame.midY)
            case let .edge(edge):
                // The pulled side sticks to the pointer. The height clicks from row to row on a short spring.
                if edge.movesWidth {
                    rest.midX.jump(to: frame.midX)
                    rest.width.jump(to: frame.width)
                }
                if edge.movesHeight {
                    rest.height.animate(to: frame.height, response: 0.11 * animationScale, damping: 0.86)
                    rest.midY.animate(to: frame.midY, response: 0.11 * animationScale, damping: 0.86)
                }
            }
        }
        publish(finished: false)
        showReadout()
    }

    /// Nothing glides here: the panel is still held.
    private func publish(finished: Bool) {
        guard let pull, let area else { return }
        let (now, size) = pull.way.result(in: area)
        let free = now == .free ? size : pull.freeBefore
        if now == .free || sizes[.free] != free {
            sizes[.free] = free
            onSizeChange?(.free, free, finished)
        }
        preset = now
    }

    private func endPull() {
        followPointer() // the last event may still wait for its frame
        guard let moved = pull?.way.moved else { return }
        if moved { publish(finished: true) }
        pull = nil
        sheet.grips.showReadout(nil)
        defer { lookAtDock() } // it may have come or gone meanwhile
        guard moved, let frame = restingFrame() else {
            // The panel came to rest under a finger that did not move: said now.
            if !isMoving { onSettled?(true) }
            return
        }
        rest.glide(to: frame, response: 0.28 * animationScale, damping: 0.72) // also back from past a limit
        updateContentSize()
        // l10n-scan: off (names of movements and log lines, not UI)
        start(label: "release")
        // l10n-scan: on
    }

    private func showReadout() {
        guard let area, let way = pull?.way, way.grip != .body else { return }
        sheet.grips.showReadout(gridSize?() ?? area.grid(way.settled(in: area).size))
    }

    // MARK: the clock

    private func start(label: String) {
        let expected = 1000.0 / Double(max(1, geometry?.maxFPS ?? 60))
        if !pacer.isRunning || stats == nil {
            stats = FrameStats(label: label, expectedMs: expected)
        } else if stats?.label.hasSuffix(label) == false {
            stats?.label += "→" + label
        }
        fitWindow() // also in the middle of a movement: the new way may lead further down
        guard !pacer.isRunning else { return }
        lastFrame = nil
        sheet.grips.isDriven = true
        // On the way to the side only the end of the sheet stays in the window.
        let width = rest.target.width, end: ClosedRange<CGFloat>? = aside.map { $0.side == .left ? width - 10 ... width - 2 : 2 ... 10 }
        pacer.start(in: sheet, frame: expectedFrame, range: frameRateRange, across: end ?? 40 ... 80) { [weak self] time in self?.tick(time) }
    }

    private var expectedFrame: Double { 1 / Double(max(1, geometry?.maxFPS ?? 60)) }

    func tick(_ time: CFTimeInterval) {
        if primeLeft > 0, wantShown {
            primeLeft -= 1
            primedMs = (CACurrentMediaTime() - (stats?.startedAt ?? CACurrentMediaTime())) * 1000
            return
        }
        if let last = lastFrame { stats?.add((time - last) * 1000) }
        let dt = lastFrame.map { min(0.034, time - $0) } ?? expectedFrame
        guard dt > 0.0005 else { return }
        lastFrame = time
        followPointer()
        if pull != nil { updateContentSize() }
        var live = a.step(dt)
        live = b.step(dt) || live
        live = fade.step(dt) || live
        live = rest.step(dt) || live
        live = slide.step(dt) || live
        if stats?.visualMs == nil, abs(a.target - a.value) < 0.01, abs(b.target - b.value) < 0.01, abs(slide.target - slide.value) < 2,
           abs(rest.width.target - rest.width.value) < 2, abs(rest.height.target - rest.height.value) < 2, let s = stats {
            stats?.visualMs = (time - s.startedAt) * 1000
        }
        apply()
        sheet.grips.step(dt)
        // A hand that rests on an edge for a moment does not stop the clock; one that stays there does.
        if !live, let pull, CACurrentMediaTime() - pull.movedAt < 0.25 { return }
        if !live { finish() }
    }

    func finish() {
        pacer.stop()
        sheet.grips.isDriven = false
        if var s = stats {
            s.linkSkips = pacer.skipped
            s.durationMs = (CACurrentMediaTime() - s.startedAt) * 1000
            lastStats.append(s)
            if lastStats.count > 20 { lastStats.removeFirst() }
            log(s.line)
        }
        stats = nil
        if wantShown {
            raise(false)
            aside = nil
            fitWindow()
            apply()
            panel.invalidateCursorRects(for: sheet.grips)
            if pull == nil { onSettled?(true) }
        } else {
            // First the edge, then the panel, in this one turn of the main loop: every frame has one of them, and only one.
            if leavesByTheSide, let place = placeOfEdge() { edge.stand(at: place, fading: fadesOut, over: panel) }
            leavesByTheSide = false
            panel.orderOut(nil)
            shadow.follow(panel, shown: false)
            a.jump(to: 0)
            b.jump(to: 0)
            slide.jump(to: 0)
            aside = nil
            fade.jump(to: 1)
            apply()
            onSettled?(false)
        }
    }

    // MARK: drawing one state

    /// The frame on screen now (global): the resting frame, as far as it has come out of the notch (design B `drawSheet`).
    private func currentRect() -> CGRect { Self.unfold(origin, home, CGFloat(a.value), CGFloat(b.value)) }

    /// The resting frame, as far as it has slid. The slide comes before `unfold`, so a sheet that folds away in the middle of it
    /// needs no rule of its own.
    private var home: CGRect { rest.rect.offsetBy(dx: slide.value, dy: 0) }

    /// How far the sheet has turned into the edge. All of it a little before the end of the way: when the edge takes its place
    /// both look the same, and no text is ever in the strip.
    private var plain: CGFloat {
        guard let aside, aside.travel != 0 else { return 0 }
        return clamp01((slide.value / aside.travel - 0.70) / 0.25)
    }

    nonisolated static func unfold(_ o: CGRect, _ f: CGRect, _ a: CGFloat, _ b: CGFloat) -> CGRect {
        let w = max(o.width, lerp(o.width, f.width, a))
        let h = max(o.height, lerp(o.height, f.height, b))
        let x = lerp(o.midX, f.midX, a) - w / 2
        let top = lerp(o.maxY, f.maxY, b)
        return CGRect(x: x, y: top - h, width: w, height: h)
    }

    /// Current animated sheet rect in global top-left coordinates (for captures).
    public var animatedRectTopLeft: CGRect { GlobalCoords.topLeft(currentRect()) }

    private func apply() {
        guard let g = geometry else { return }
        if resizesWindowEveryFrame { fitWindow() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let q = CGFloat(progress)
        let home = home, plain = plain
        var rect = currentRect()
        if q == 1, !isMoving {
            rect = rect.integral
        } else if q == 1, aside != nil {
            // The edge stands in whole points, and a cell can be half a one off: the sheet has the edge's height all the way.
            let whole = rect.integral
            rect = CGRect(x: rect.minX, y: whole.minY, width: rect.width, height: whole.height)
        }
        sheet.frame = local(rect)
        sheet.place(grid: contentSize, shift: home.minX - rect.minX, progress: q, cut: isMoving, inkTop: g.hasNotch ? 10 : nil,
                    plain: plain, side: aside?.side ?? .left)
        panel.alphaValue = clamp01(CGFloat(fade.value))
        shadow.place(around: rect, on: g.frame, alpha: clamp01((q - 0.12) / 0.5) * clamp01(CGFloat(fade.value)), closed: plain)
        CATransaction.commit()
    }

    // MARK: shadow

    /// Our own shadow, in a window of its own that never takes a click. The system's shadow is cut from the window's pixels,
    /// so it could not follow a moving sheet, and it leaves a broken outline around glass.
    public var wantsShadow = true { didSet { updateShadowArt() } }

    private func updateShadowArt() {
        shadow.slice = shadowArt(deep: true)
        shadow.close = shadowArt(deep: false)
        dressEdge()
    }

    private func shadowArt(deep: Bool) -> SheetArt.Slice? {
        wantsShadow ? SheetArt.shadow(radius: sheet.cornerRadius, dark: sheet.theme.isDark, contrast: sheet.increaseContrast, deep: deep) : nil
    }

    private func dressEdge() {
        edge.dress(theme: sheet.theme, radius: sheet.cornerRadius, contrast: sheet.increaseContrast, shadow: shadowArt(deep: false))
    }

    // MARK: test input

    /// A hand on the panel through the real mouse handlers, with events made here and sent to our window only.
    public func sendPull(_ phase: NSEvent.EventType, at point: CGPoint, clicks: Int = 1, modifiers: NSEvent.ModifierFlags = []) {
        let inWindow = CGPoint(x: point.x - panel.frame.minX, y: point.y - panel.frame.minY)
        guard let event = NSEvent.mouseEvent(
            with: phase, location: inWindow, modifierFlags: modifiers, timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: phase == .leftMouseUp ? 0 : 1)
        else { return }
        // Tracking areas do not see made-up moves.
        if phase == .mouseMoved { sheet.grips.mouseMoved(with: event) } else { panel.sendEvent(event) }
    }

    /// The resting sheet in global coordinates.
    public var restingRect: CGRect { rest.target }

    // MARK: state for tools

    public func stateDictionary() -> [String: Any] {
        let wf = panel.frame
        var d: [String: Any] = [
            "visible": panel.isVisible,
            "wantShown": wantShown,
            "isKey": panel.isKeyWindow,
            "appActive": NSApp.isActive,
            "keyWindowIsPanel": NSApp.keyWindow === panel,
            "firstResponder": panel.firstResponder.map { String(describing: type(of: $0)) } ?? "nil",
            "firstResponderIsTab": panel.firstResponder != nil && panel.firstResponder === focusView?(),
            "level": panel.level.rawValue,
            "alpha": panel.alphaValue,
            "progress": progress,
            "moving": isMoving,
            "edge": edge.place.map { ["side": $0.side.rawValue, "stripTL": rectArray(GlobalCoords.topLeft($0.visible(out: edge.out))), "out": edge.out] as Any } ?? NSNull(),
            "slide": round2(slide.value),
            "frozen": frozenProgress.map { $0 as Any } ?? NSNull(),
            "preset": preset.rawValue,
            "sizes": Dictionary(uniqueKeysWithValues: sizes.map { ($0.key.rawValue, [$0.value.width, $0.value.height, $0.value.place, $0.value.drop].map(round2)) }),
            "cell": [cellSize.width, cellSize.height],
            "content": [contentSize.width, contentSize.height],
            "grid": area.map { let g = $0.grid(rest.target.size); return [g.columns, g.rows] } ?? [],
            "cornerRadius": sheet.cornerRadius,
            "isDark": sheet.theme.isDark,
            "requestedMode": sheet.requestedMode.rawValue,
            "effectiveMode": sheet.effectiveMode.rawValue,
            "opacity": sheet.opacity,
            "effectiveOpacity": sheet.effectiveOpacity,
            "reduceTransparency": sheet.reduceTransparency,
            "increaseContrast": sheet.increaseContrast,
            "reduceMotion": reduceMotion,
            "primeFrames": primeFrames, "primedMs": round2(primedMs),
            "animationScale": animationScale,
            "frameRateRange": frameRateRange.map { [$0.minimum, $0.maximum, $0.preferred ?? 0] as Any } ?? NSNull(),
            "sheetTL": rectArray(GlobalCoords.topLeft(rest.target)),
            "windowTL": rectArray(GlobalCoords.topLeft(wf)),
            "animatedTL": rectArray(animatedRectTopLeft),
            "lastPacing": lastStats.suffix(6).map { $0.summary },
        ]
        if let g = geometry {
            d["screen"] = ["index": g.index, "name": g.name, "hasNotch": g.hasNotch, "maxFPS": g.maxFPS,
                           "menuBar": g.menuBarHeight, "dock": [g.dock.left, g.dock.right, g.dock.bottom], "scale": g.scale, "frameTL": rectArray(GlobalCoords.topLeft(g.frame))]
        }
        return d
    }
}

func rectArray(_ r: CGRect) -> [Double] { [r.minX, r.minY, r.width, r.height].map { round2(Double($0)) } }
func fmt(_ r: CGRect) -> String { "\(Int(r.minX)),\(Int(r.minY)) \(Int(r.width))x\(Int(r.height))" }
