import AppKit

/// Where the panel goes when it leaves by itself, and what of it stays there (docs/v2/body.md, "The edge it leaves").
/// Pure maths in global AppKit coordinates.
public struct EdgePlace: Equatable, Sendable {
    public enum Side: String, Sendable { case left, right }

    /// Inside the sheet's side margin (18 pt), where no text is.
    public static let strip = PanelMetrics.gap
    /// So much further out under the pointer, still inside that margin.
    public static let reach: CGFloat = 4

    var side: Side
    /// The sheet where it rests, and its display.
    var sheet: CGRect
    var screen: CGRect

    /// The left, away from the scroll bars of the windows behind it; the right for a sheet that stands there. Never the
    /// Dock's side: it lies above the strip.
    static func side(for sheet: CGRect, on screen: CGRect, dock: Side?) -> Side {
        if let dock { return dock == .left ? .right : .left }
        return sheet.midX > screen.minX + screen.width * 2 / 3 ? .right : .left
    }

    /// The side of a Dock that hides itself. It takes no room, but comes out over the strip just when the pointer goes for it.
    /// The Dock's own preferences say so; a value that is not there means it stands at the bottom, or does not hide.
    static func hiddenDockSide() -> Side? {
        let dock = "com.apple.dock" as CFString
        guard CFPreferencesCopyAppValue("autohide" as CFString, dock) as? Bool == true else { return nil }
        return (CFPreferencesCopyAppValue("orientation" as CFString, dock) as? String).flatMap(Side.init)
    }

    /// How far the sheet slides until only the strip of it is left.
    var travel: CGFloat { side == .left ? screen.minX + Self.strip - sheet.maxX : screen.maxX - Self.strip - sheet.minX }

    /// The same with the strip `out` points further out.
    func slide(out: CGFloat) -> CGFloat { side == .left ? travel + out : travel - out }

    /// What is seen of the sheet then.
    func visible(out: CGFloat = 0) -> CGRect {
        let width = Self.strip + out
        return CGRect(x: side == .left ? screen.minX : screen.maxX - width, y: sheet.minY, width: width, height: sheet.height)
    }
}

/// The sheet with nothing in it: the theme's colour, opaque, and the grip. It lies over the panel's content while that slides
/// away and stands in the edge's window: the same view, so that one takes the other's place unseen.
final class PlainSheetView: NSView {
    /// Where the strip is: at the other end of the sheet.
    var side = EdgePlace.Side.left { didSet { if side != oldValue { arrange() } } }
    var cornerRadius: CGFloat {
        get { fill.cornerRadius }
        set { fill.cornerRadius = newValue }
    }
    /// The pointer is on it.
    var isLit = false { didSet { if isLit != oldValue { shine() } } }

    private static let gripSize = CGSize(width: 4, height: 40)
    private let fill = ColorView()
    private let grip = ColorView(cornerRadius: 2)
    private var dark = true, contrast = false

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        addSubview(fill)
        addSubview(grip)
        shine()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func dress(theme: PanelTheme, contrast: Bool) {
        fill.color = NSColor(hex: theme.background)
        grip.color = theme.isDark ? .white : .black
        (dark, self.contrast) = (theme.isDark, contrast)
        shine()
    }

    /// Its strength is the view's alpha, not the colour's: that can move with the edge under the pointer.
    private func shine() { grip.alphaValue = isLit || contrast ? 0.75 : dark ? 0.42 : 0.44 }

    override func resizeSubviews(withOldSize _: NSSize) { arrange() }

    private func arrange() {
        fill.frame = bounds
        let size = Self.gripSize, air = (EdgePlace.strip - size.width) / 2
        grip.frame = CGRect(origin: CGPoint(x: side == .left ? bounds.maxX - air - size.width : air, y: ((bounds.height - size.height) / 2).rounded()), size: size)
    }

    override func hitTest(_: NSPoint) -> NSView? { nil }
}

/// What the panel leaves: a strip of its own side at the side of the display, in a window of its own, so that for everything
/// else the panel is hidden. While it stands nothing in it moves, blurs or counts time.
final class EdgeWindow: NSPanel {
    /// `nil`: it does not stand.
    private(set) var place: EdgePlace?
    var isStanding: Bool { place != nil }
    /// How far it has come out under the pointer: 0 or `EdgePlace.reach`.
    private(set) var out: CGFloat = 0
    /// The pointer is on it.
    var isLit: Bool { plain.isLit }
    var onPress: (() -> Void)?
    /// Then only the grip answers the pointer.
    var reducesMotion: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private let content = EdgeView()
    /// As large as the whole sheet. It hangs over the window's edge, so corners and rim are the panel's own.
    private let body = NSView()
    private let plain = PlainSheetView()
    private let rim = SliceView()
    private let shade = ShadowPanel()
    /// Counted, so that a fade that is out of date does not order anything out.
    private var fades = 0

    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: EdgePlace.strip + EdgePlace.reach, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        animationBehavior = .none
        level = .floating
        // In every space and still in Mission Control, but not over an app in full screen.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        shade.collectionBehavior = collectionBehavior
        // When the app gets hidden ("Hide Others" in another one), the panel comes back with the next `show()`. The edge would not.
        canHide = false
        shade.canHide = false
        isMovable = false
        isReleasedWhenClosed = false
        isExcludedFromWindowsMenu = true
        allowsToolTipsWhenApplicationIsInactive = true
        // `ignoresMouseEvents` is never set here: once true and then false, a window takes clicks in its clear parts too
        // (docs/v2/capsule.md), and those belong to the app below.
        setAccessibilitySubrole(.floatingWindow)
        body.wantsLayer = true
        body.addSubview(plain)
        body.addSubview(rim)
        content.addSubview(body)
        contentView = content
        content.onPress = { [weak self] in if self?.isStanding == true { self?.onPress?() } }
        content.onPoint = { [weak self] in self?.point($0) }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    func dress(theme: PanelTheme, radius: CGFloat, contrast: Bool, shadow: SheetArt.Slice?) {
        plain.dress(theme: theme, contrast: contrast)
        plain.cornerRadius = radius
        rim.slice = SheetArt.rim(radius: radius, dark: theme.isDark, contrast: contrast)
        shade.close = shadow
    }

    // MARK: coming and going

    /// `panel`: the window whose place it takes, also among the others. A panel behind the settings leaves its edge there.
    func stand(at place: EdgePlace, fading: Bool, over panel: NSWindow? = nil) {
        if fading, !isVisible { (alphaValue, shade.alphaValue) = (0, 0) }
        self.place = place
        rest()
        content.say(PanelKitStrings.showZembil)
        if let panel, panel.isVisible { order(.above, relativeTo: panel.windowNumber) } else { orderFrontRegardless() }
        shade.follow(self, shown: true)
        fade(to: 1, fading)
    }

    /// The panel's frame, its display or the Dock changed.
    func move(to place: EdgePlace) {
        guard isStanding, place != self.place else { return }
        self.place = place
        rest() // the pointer is somewhere else now
    }

    /// It stands no more from this moment on. Its picture stays as it is until it is gone.
    func leave(fading: Bool) {
        let stood = isStanding
        place = nil
        out = 0
        if !fading { goOut() } else if stood { fade(to: 0, true) }
    }

    private func goOut() {
        fades += 1
        shade.follow(self, shown: false)
        orderOut(nil)
    }

    private func fade(to alpha: CGFloat, _ slowly: Bool) {
        fades += 1
        guard slowly else { return (alphaValue, shade.alphaValue) = (alpha, alpha) } // ends a fade that is still running
        let number = fades
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            animator().alphaValue = alpha
            shade.animator().alphaValue = alpha
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, number == self.fades, !self.isStanding else { return }
                self.goOut()
            }
        }
    }

    // MARK: one state of it

    private func rest() {
        out = 0
        plain.isLit = false
        arrange()
    }

    private func arrange() {
        guard let place else { return }
        // As wide as it gets, whatever the pointer does: the window never moves for it.
        let room = place.visible(out: EdgePlace.reach)
        if frame != room { setFrame(room, display: false) }
        let sheet = place.sheet.offsetBy(dx: place.slide(out: out), dy: 0)
        body.frame = sheet.offsetBy(dx: -room.minX, dy: -room.minY)
        plain.frame = body.bounds
        plain.side = place.side
        rim.frame = body.bounds
        content.strip = place.visible(out: out).offsetBy(dx: -room.minX, dy: -room.minY)
        // Tight around the strip. A window over the whole display counts as an app in full screen (`MascotEnvironment.isCovered`).
        let air = SheetArt.closeReach
        shade.place(around: sheet, on: room.insetBy(dx: -air, dy: -air).intersection(place.screen), alpha: 1, closed: 1)
    }

    private func point(_ over: Bool) {
        guard isStanding, over != isLit else { return }
        out = over && !reducesMotion() ? EdgePlace.reach : 0
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            context.allowsImplicitAnimation = true
            plain.isLit = over
            arrange()
        }
    }

    // MARK: test input

    /// A click in the middle of the strip through the real mouse handlers, with events made here and sent to this window only.
    func sendClick() {
        for phase in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { sendMouse(phase, at: CGPoint(x: content.strip.midX, y: content.strip.midY)) }
    }

    func sendMouse(_ phase: NSEvent.EventType, at point: CGPoint) {
        let event = NSEvent.mouseEvent(
            with: phase, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: windowNumber,
            context: nil, eventNumber: 0, clickCount: 1, pressure: phase == .leftMouseUp ? 0 : 1)
        if let event { sendEvent(event) }
    }

    /// The pointer comes or goes. Tracking areas do not see made-up moves.
    func sendHover(_ over: Bool) {
        let event = NSEvent.enterExitEvent(
            with: over ? .mouseEntered : .mouseExited, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: windowNumber, context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)
        if let event { over ? content.mouseEntered(with: event) : content.mouseExited(with: event) }
    }
}

/// Takes the mouse for the edge. One button for VoiceOver.
private final class EdgeView: NSView {
    var onPress: (() -> Void)?
    var onPoint: ((Bool) -> Void)?
    /// What is seen of the edge, where the pointer counts as on it: while it is out as far as it is out, so nothing flickers.
    var strip = CGRect.zero { didSet { if strip != oldValue { updateTrackingAreas() } } }
    private var tracking: NSTrackingArea?
    private var isPressed = false

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func say(_ words: String) {
        toolTip = words
        setAccessibilityLabel(words)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: strip, options: [.mouseEnteredAndExited, .activeAlways], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { onPoint?(true) }
    override func mouseExited(with event: NSEvent) { onPoint?(false) }
    override func mouseDown(with event: NSEvent) { isPressed = true }
    override func mouseUp(with event: NSEvent) {
        defer { isPressed = false }
        if isPressed, bounds.contains(convert(event.locationInWindow, from: nil)) { onPress?() }
    }

    override func accessibilityPerformPress() -> Bool {
        onPress?()
        return true
    }
}
