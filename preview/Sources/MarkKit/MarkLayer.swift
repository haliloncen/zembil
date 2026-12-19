import AppKit
import QuartzCore

/// What a mark says: shape plus colour, never colour alone.
public enum MarkShape: Equatable, Sendable {
    case prompt
    /// Something is running and nobody knows for how long.
    case working
    /// 0…1
    case progress(Double)
    case waiting, done, failed

    var isRing: Bool { goal != nil }
    var goal: RingGoal? {
        switch self {
        case .working: .working
        case let .progress(p): .progress(min(1, max(0, p)))
        default: nil
        }
    }
    /// Values that only differ in their number are the same shape.
    var kind: Int {
        switch self { case .prompt: 0; case .working: 1; case .progress: 2; case .waiting: 3; case .done: 4; case .failed: 5 }
    }
}

public struct MarkColors: Equatable {
    /// Prompt and ring.
    public var ink: NSColor
    public var waiting: NSColor, done: NSColor, failed: NSColor
    /// The signs on the three discs.
    public var onWaiting: NSColor, onDone: NSColor, onFailed: NSColor

    public init(ink: NSColor, waiting: NSColor, done: NSColor, failed: NSColor, onWaiting: NSColor, onDone: NSColor, onFailed: NSColor) {
        self.ink = ink
        self.waiting = waiting
        self.done = done
        self.failed = failed
        self.onWaiting = onWaiting
        self.onDone = onDone
        self.onFailed = onFailed
    }
}

/// One status mark: prompt, ring of light, or a disc with a sign. It changes from any of them to any other in a short,
/// interruptible movement, and asks `MarkClock` for pictures only while its ring moves.
///
/// Set `view` to the view it is drawn in: that is how it knows its display and whether it can be seen.
@MainActor
public final class MarkLayer: CALayer {
    public weak var view: NSView? {
        didSet {
            guard view !== oldValue else { return }
            let center = NotificationCenter.default
            center.removeObserver(self, name: NSView.frameDidChangeNotification, object: nil)
            if let view { center.addObserver(self, selector: #selector(viewMoved(_:)), name: NSView.frameDidChangeNotification, object: view) }
            placed()
        }
    }
    public private(set) var shape: MarkShape?
    /// A black disc behind it that cuts it out of what it sits on.
    public var halo = false { didSet { if halo != oldValue { quietly { haloDisc.isHidden = !halo } } } }

    private let side: CGFloat
    private let haloDisc = CAShapeLayer(), ring = CALayer(), prompt = CAShapeLayer()
    private let disc = CALayer(), fill = CAShapeLayer(), sign = CAShapeLayer(), dot = CAShapeLayer()
    private var flow = RingFlow(.working)
    private var ink = SIMD4<Double>(1, 1, 1, 1)
    /// The ring still shows until then, on its way out.
    private var ringLeaves = -Double.infinity
    private var scale: CGFloat = 2

    public init(side: CGFloat) {
        self.side = side
        super.init()
        bounds = CGRect(x: 0, y: 0, width: side, height: side)
        isGeometryFlipped = true
        let unit = side / 18
        for l in [haloDisc, prompt, fill, sign, dot] {
            l.bounds = CGRect(x: 0, y: 0, width: 18, height: 18)
            l.position = CGPoint(x: side / 2, y: side / 2)
            l.setAffineTransform(CGAffineTransform(scaleX: unit, y: unit))
            l.fillColor = nil
            l.lineCap = .round
            l.lineJoin = .round
        }
        haloDisc.path = MarkPaths.halo
        haloDisc.fillColor = .black
        haloDisc.isHidden = true
        prompt.path = MarkPaths.prompt
        prompt.lineWidth = 1.5
        fill.path = MarkPaths.disc
        dot.path = MarkPaths.questionDot
        disc.frame = bounds
        ring.frame = bounds
        for l in [fill, sign, dot] { disc.addSublayer(l) }
        for l in [prompt, ring, disc] { l.opacity = 0 }
        for l in [haloDisc, prompt, ring, disc] { addSublayer(l) }
        setScale(2)
        MarkClock.shared.add(self)
    }

    public override init(layer: Any) {
        side = (layer as? MarkLayer)?.side ?? 18
        super.init(layer: layer)
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    // MARK: showing

    public func show(_ new: MarkShape, colors: MarkColors, animated: Bool = true) {
        let old = shape, now = CACurrentMediaTime(), clock = MarkClock.shared
        changedAt = now
        let still = clock.pace.isStill
        // Before anything else has been on screen there is nothing to change from.
        let moves = animated && old != nil && view?.window != nil
        shape = new
        let newInk = Self.components(colors.ink)
        let recolored = newInk != ink
        ink = newInk
        paint(colors, animated: moves)

        if let goal = new.goal {
            let comesBack = ringLeaves > now
            ringLeaves = -.infinity
            if moves, !still, old?.isRing == true || comesBack {
                if case let .progress(a) = flow.goal, case let .progress(b) = goal, !glides(from: a, to: b, at: now) { flow.step(to: b) } else {
                    flow.go(to: goal, at: now, phase: clock.phase(at: now), rate: 1 / clock.pace.period, track: clock.track)
                }
            } else {
                flow = RingFlow(goal)
                if moves, !still, goal == .working { flow.sprout(at: now) }
            }
            let fades = moves && old?.isRing == true && (recolored || still && old?.kind != new.kind)
            let before = ring.contents
            redraw(at: now)
            if fades { crossfadeRing(from: before) }
        } else if let old, old.isRing, moves {
            // It finishes its round under the sign that takes its place.
            ringLeaves = now + 0.2
            if new == .done, !still { flow.go(to: .progress(1), at: now, phase: clock.phase(at: now), rate: 1 / clock.pace.period, track: clock.track, response: 0.28) }
        } else if recolored { redraw(at: now) }

        let changed = old?.kind != new.kind
        if changed || old == nil {
            fade(prompt, to: new == .prompt ? 1 : 0, animated: moves)
            fade(ring, to: new.isRing ? 1 : 0, animated: moves)
            fade(disc, to: new.isRing || new == .prompt ? 0 : 1, animated: moves)
            if moves, !still, !(new.isRing && old?.isRing == true) { pop(new.isRing ? ring : new == .prompt ? prompt : disc) }
        }
        clock.look()
    }

    /// Takes over what another mark of the same place was showing; the next `show` then changes from that.
    public func adopt(_ other: MarkLayer) {
        guard let was = other.shape else { return }
        shape = was
        flow = other.flow
        ink = other.ink
        ringLeaves = other.ringLeaves
        quietly {
            for (mine, theirs) in [(prompt, other.prompt), (fill, other.fill), (sign, other.sign), (dot, other.dot)] {
                mine.path = theirs.path
                mine.lineWidth = theirs.lineWidth
                mine.strokeColor = theirs.strokeColor
                mine.fillColor = theirs.fillColor
                mine.isHidden = theirs.isHidden
            }
            for (mine, theirs) in [(prompt as CALayer, other.prompt as CALayer), (ring, other.ring), (disc, other.disc)] {
                mine.removeAllAnimations()
                mine.opacity = theirs.presentation()?.opacity ?? theirs.opacity
            }
        }
        redraw(at: CACurrentMediaTime())
    }

    /// Less than a device pixel further is a step nobody sees, and many small steps in a row are a movement of their own:
    /// gliding there would only keep the clock busy.
    private func glides(from a: Double, to b: Double, at now: Double) -> Bool {
        let way = abs(a - b) * 2 * .pi * RingArt.radius * Double(side * scale / 18)
        return way > 4 || way > 1.3 && now - flow.began > 1
    }

    private func paint(_ c: MarkColors, animated: Bool) {
        CATransaction.begin()
        if animated { CATransaction.setAnimationDuration(0.16) } else { CATransaction.setDisableActions(true) }
        prompt.strokeColor = c.ink.cgColor
        CATransaction.commit()
        quietly {
            switch shape {
            case .waiting: set(c.waiting, c.onWaiting, MarkPaths.question, 1.6)
            case .done: set(c.done, c.onDone, MarkPaths.check, 1.7)
            case .failed: set(c.failed, c.onFailed, MarkPaths.cross, 1.7)
            default: break
            }
        }
    }

    private func set(_ color: NSColor, _ on: NSColor, _ path: CGPath, _ width: CGFloat) {
        fill.fillColor = color.cgColor
        sign.path = path
        sign.lineWidth = width
        sign.strokeColor = on.cgColor
        dot.fillColor = on.cgColor
        dot.isHidden = shape != .waiting
    }

    private nonisolated static func components(_ c: NSColor) -> SIMD4<Double> {
        guard let c = c.usingColorSpace(.sRGB) else { return [1, 1, 1, 1] }
        return [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent]
    }

    // MARK: pictures of the ring

    /// Pictures per second it needs now.
    func wantedRate(at time: Double, pace: MarkPace) -> Float {
        if ringLeaves > time { return pace.changing }
        guard let goal = shape?.goal else { return 0 }
        if !flow.isSettled(at: time) { return pace.changing }
        guard goal == .working else { return 0 }
        if pace.isStill { return pace.turning }
        return pace.rate(forPixelsPerSecond: headSpeed(phase: MarkClock.shared.phase(at: time), pace: pace), hz: view?.window?.screen?.maximumFramesPerSecond ?? 60)
    }

    /// Device pixels per second of the comet's head.
    func headSpeed(phase: Double, pace: MarkPace) -> Double {
        RingPose.speed(phase) / pace.period * 2 * .pi * RingArt.radius / 18 * Double(ring.bounds.width * scale)
    }

    var visibleScreen: NSScreen? {
        guard isInShownWindow, !view!.visibleRect.isEmpty else { return nil }
        return view?.window?.screen
    }

    /// In a window that can be seen, though perhaps still outside its clip view.
    var isInShownWindow: Bool {
        guard let view, let window = view.window, window.isVisible,
              window.occlusionState.contains(.visible) || MarkClock.shared.countsCoveredAsSeenForTesting else { return false }
        return !view.isHiddenOrHasHiddenAncestor
    }

    /// When it last got a new shape or place: a container may still be growing around it.
    private(set) var changedAt = -Double.infinity

    func redraw(at time: Double) {
        guard shape?.isRing == true || ringLeaves > time else { return }
        quietly { draw(at: time, frame: 0) }
    }

    /// - Parameter frame: seconds until the next picture, 0 for one that stands alone.
    func draw(at time: Double, frame: Double) {
        let clock = MarkClock.shared, pace = clock.pace
        let phase = flow.isSettled(at: time) ? MarkClock.grid(clock.phase(at: time)) : clock.phase(at: time)
        alignRing()
        let pixels = Int((ring.bounds.width * scale).rounded())
        if pace.isStill {
            guard shape?.isRing == true else { return }
            var color = ink
            if flow.goal == .working, pace.turning > 0 { color.w *= 0.8 + 0.2 * cos(2 * .pi * phase) }
            let pose = flow.goal == .working ? RingPose(RingPose.still.v + [0, 0, 0, clock.track]) : flow.pose(at: time, phase: phase)
            ring.contents = clock.image(pose, pixels: pixels, ink: color, soft: 0)
            return
        }
        let pose = flow.pose(at: time, phase: phase, track: clock.track)
        // Half of the way to the next picture, like a film camera's shutter.
        let soft = flow.goal == .working ? min(1.5, (headSpeed(phase: phase, pace: pace) * frame / 2 * 4).rounded() / 4) : 0
        ring.contents = clock.image(pose, pixels: pixels, ink: ink, soft: soft)
    }

    func setScaleForTesting(_ s: CGFloat) { setScale(s); alignRing() }
    var ringImageForTesting: CGImage? { ring.contents.map { $0 as! CGImage } }
    func ringAnimationForTesting(_ key: String) -> CAAnimation? { ring.animation(forKey: key) }
    /// Where the ring's corner is in its window, in device pixels.
    var ringPixelForTesting: CGPoint? {
        guard let view, let host = view.layer else { return nil }
        let at = view.convert(host.convert(ring.frame.origin, from: self), to: nil)
        return CGPoint(x: at.x * scale, y: at.y * scale)
    }

    /// Puts a ring that stands back on whole device pixels (a turning one gets there with its next picture). Done when
    /// its view moves; call it when something else moved it.
    public func realign() {
        guard shape?.isRing == true || ringLeaves > CACurrentMediaTime() else { return }
        quietly { alignRing() }
    }

    @objc private func viewMoved(_ note: Notification) { realign() }

    /// On whole device pixels, with an even number of them: the bitmap is shown as it was drawn.
    private func alignRing() {
        let n = (side * scale / 2).rounded() * 2 / scale
        var origin = CGPoint(x: (side - n) / 2, y: (side - n) / 2)
        if let view, view.window != nil, let host = view.layer, affineTransform().isIdentity {
            let at = view.convert(host.convert(origin, from: self), to: nil)
            let dx = (at.x * scale).rounded() / scale - at.x, dy = (at.y * scale).rounded() / scale - at.y
            origin.x += dx
            origin.y -= dy
        }
        let frame = CGRect(origin: origin, size: CGSize(width: n, height: n))
        if abs(frame.minX - ring.frame.minX) + abs(frame.minY - ring.frame.minY) + abs(n - ring.bounds.width) > 0.01, !isPopping { ring.frame = frame }
    }

    // MARK: place

    /// Call when the view has got or changed its window, or was hidden or shown.
    public func placed() {
        changedAt = CACurrentMediaTime()
        setScale(view?.window?.backingScaleFactor ?? scale)
        redraw(at: CACurrentMediaTime())
        MarkClock.shared.look()
    }

    private func setScale(_ s: CGFloat) {
        scale = s
        let unit = side / 18
        quietly {
            contentsScale = s
            ring.contentsScale = s
            for l in [haloDisc, prompt, fill, sign, dot] { l.contentsScale = s * max(1, unit) }
        }
    }

    // MARK: short movements

    private func quietly(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    private func fade(_ l: CALayer, to value: Float, animated: Bool) {
        let from = l.presentation()?.opacity ?? l.opacity
        quietly { l.opacity = value }
        l.removeAnimation(forKey: "fade")
        guard animated, from != value else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = from
        a.toValue = value
        a.duration = value > from ? 0.22 : 0.18
        a.timingFunction = CAMediaTimingFunction(name: .easeOut)
        l.add(a, forKey: "fade")
    }

    /// From the picture that was there, given as it is: a layer that has just taken over another one's look (`adopt`)
    /// has never been on screen, and a transition would have nothing to fade from.
    private func crossfadeRing(from before: Any?) {
        guard let before else { return }
        let a = CABasicAnimation(keyPath: "contents")
        a.fromValue = before
        a.duration = 0.18
        ring.add(a, forKey: "cross")
    }

    private var isPopping: Bool { ring.animation(forKey: "pop") != nil }

    private func pop(_ l: CALayer) {
        let a = CASpringAnimation(perceptualDuration: 0.3, bounce: 0.3)
        a.keyPath = "transform.scale"
        let rest = l === prompt ? side / 18 : 1
        a.fromValue = 0.66 * rest
        a.toValue = rest
        a.duration = a.settlingDuration
        l.add(a, forKey: "pop")
    }

    // MARK: pictures for elsewhere

    /// The same mark drawn once, for menus: y down, in the square `rect`.
    public nonisolated static func draw(_ shape: MarkShape, colors: MarkColors, in ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.translateBy(x: rect.minX, y: rect.minY)
        if let goal = shape.goal {
            let n = max(1, Int((rect.width * abs(ctx.ctm.a == 0 ? ctx.ctm.b : ctx.ctm.a)).rounded()))
            let pose: RingPose = if case let .progress(p) = goal { .progress(p) } else { .still }
            guard let image = RingArt.image(pose, pixels: n, ink: components(colors.ink)) else { return }
            ctx.translateBy(x: 0, y: rect.height)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
            return
        }
        ctx.scaleBy(x: rect.width / 18, y: rect.height / 18)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        func stroke(_ p: CGPath, _ c: NSColor, _ w: CGFloat) { ctx.addPath(p); ctx.setStrokeColor(c.cgColor); ctx.setLineWidth(w); ctx.strokePath() }
        func fill(_ p: CGPath, _ c: NSColor) { ctx.addPath(p); ctx.setFillColor(c.cgColor); ctx.fillPath() }
        switch shape {
        case .waiting: fill(MarkPaths.disc, colors.waiting); stroke(MarkPaths.question, colors.onWaiting, 1.6); fill(MarkPaths.questionDot, colors.onWaiting)
        case .done: fill(MarkPaths.disc, colors.done); stroke(MarkPaths.check, colors.onDone, 1.7)
        case .failed: fill(MarkPaths.disc, colors.failed); stroke(MarkPaths.cross, colors.onFailed, 1.7)
        default: stroke(MarkPaths.prompt, colors.ink, 1.6)
        }
    }
}
