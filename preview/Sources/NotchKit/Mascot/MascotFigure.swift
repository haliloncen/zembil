import AppKit

/// One character on a page of its own (the about page): placed by the point it holds on to, alive while its window can be
/// seen, it follows the pointer with its eyes and plays when asked. Like the picker's preview, it ticks only during a gesture.
@MainActor
public final class MascotFigureView: NSView {
    public let kind: MascotKind
    /// Design points to view points.
    public let scale: CGFloat
    private let mascot: MascotView
    private var support = CGPoint.zero
    private var onDark = true
    private var observer: NSObjectProtocol?
    private var nextTrick = 0
    private var reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    public init(kind: MascotKind, scale: CGFloat, energy: MascotEnergy = .calm) {
        self.kind = kind
        self.scale = scale
        let backing = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        mascot = MascotView(kind: kind, energy: energy, backing: backing, sharpness: max(1, scale * 1.15))
        super.init(frame: .zero)
        wantsLayer = true
        mascot.frame = bounds
        mascot.autoresizingMask = [.width, .height]
        addSubview(mascot)
        mascot.overhang = 12
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    public override var isFlipped: Bool { true }
    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    // MARK: place

    /// Where it holds on, in this view's coordinates (y down): the edge a hanging character hangs from, the ledge the others
    /// lie or stand on. `onDark`: the ground is dark, so its own dark parts get a rim of light.
    public func place(at point: CGPoint, onDark: Bool) {
        support = point
        self.onDark = onDark
        let stance = kind == .bat
            ? MascotStance(scale: scale, room: 40, depth: 23.4, onBlack: onDark)
            : MascotStance(scale: scale, room: 40, depth: 21.4, onBlack: onDark)
        mascot.move(to: MascotPlace(x: point.x, y: kind.hangs ? point.y : point.y - 32 * scale, stance: stance), animated: false)
    }

    /// Roughly what the character covers at rest, for clicks and for the pointer's offset.
    public var bodyFrame: CGRect {
        let s = scale, x = support.x, y = support.y
        switch kind {
        case .bat: return CGRect(x: x - 13 * s, y: y, width: 26 * s, height: 25 * s)
        case .zembil: return CGRect(x: x - 14 * s, y: y + 3 * s, width: 28 * s, height: 24 * s)
        case .cat: return CGRect(x: x - 17 * s, y: y - 20 * s, width: 34 * s, height: 30 * s)
        case .flame: return CGRect(x: x - 10 * s, y: y - 22 * s, width: 20 * s, height: 22 * s)
        default: return CGRect(x: x - 15 * s, y: y - 26 * s, width: 30 * s, height: 30 * s)
        }
    }

    public var bodyCenter: CGPoint { CGPoint(x: bodyFrame.midX, y: bodyFrame.midY) }

    // MARK: life

    /// Comes in the way it comes into the notch.
    public func arrive() { mascot.handle(.appeared) }
    /// A small greeting, as when the panel opens.
    public func hello() { mascot.handle(.panel(open: true)) }
    /// One of its four tricks, a different one each time.
    public func trick() {
        guard !reduceMotion else { return mascot.perform(.blink) }
        mascot.perform(.trick(nextTrick))
        nextTrick = (nextTrick + 1) % MascotMoves.trickCount
    }

    /// What it does when something worked out.
    public func celebrate() { mascot.perform(reduceMotion ? .blink : .joy) }
    /// A small tug, as when it wants attention; under Reduce Motion only a blink.
    public func nudge() { mascot.perform(reduceMotion ? .blink : .nudge) }
    /// Looks somewhere, -1...1 each way, y down.
    public func glance(x: Double, y: Double) { mascot.perform(.glance(x: x, y: y)) }
    /// The pointer is at `dx`, `dy` points from the character (y down): the eyes may follow.
    public func notice(dx: Double, dy: Double) { mascot.notice(dx: dx, dy: dy) }
    /// The pointer rests on it: after a moment it is a caress.
    public func pointer(over: Bool) { mascot.handle(.pointer(over: over)) }
    /// Asked when it wakes up on its own, so that it looks the right way.
    public var pointerOffset: (() -> (dx: Double, dy: Double)?)? {
        get { mascot.pointerOffset }
        set { mascot.pointerOffset = newValue }
    }

    /// The name of every gesture as it starts, for the demo's log and the tests.
    public var onGesture: ((String) -> Void)? {
        get { mascot.onGesture }
        set { mascot.onGesture = newValue }
    }

    /// Any gesture by name, for the demo (`MascotGesture.named`).
    @discardableResult public func perform(named name: String) -> Bool {
        guard let g = MascotGesture.named(name) else { return false }
        mascot.perform(g)
        return true
    }

    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        mascot.setConditions(lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled, reduceMotion: on)
    }

    /// Nothing moves now and no gesture is planned soon: for the cost measurements.
    public var isResting: Bool { mascot.isResting }

    // MARK: visibility

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        guard let window else { return }
        observer = NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.visibilityChanged() }
        }
        visibilityChanged()
    }

    /// Overrides the window's occlusion state for hosts that know better (a panel whose occlusion state never says
    /// visible): true lets it live, false pauses it, nil follows the window.
    public var isSeen: Bool? { didSet { if isSeen != oldValue { visibilityChanged() } } }

    private func visibilityChanged() {
        guard let window else { return }
        if isSeen ?? window.occlusionState.contains(.visible) { mascot.resume(.windowHidden) } else { mascot.pause(.windowHidden) }
    }
}
