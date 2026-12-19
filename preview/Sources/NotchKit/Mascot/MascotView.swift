import AppKit
import QuartzCore

/// Where the character stands inside its host: the point of its support line (x centre, y of the ear's top) and its size.
struct MascotPlace: Equatable {
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat = 1
    /// The ear's lower edge is free below it.
    var ledge = true
    /// A card: there is room below the ear's height.
    var room = false
    /// What is free around it, and whether it sits on black.
    var stance = MascotStance()
    /// It hangs from the island's lower edge and can pull itself up behind it.
    var below = false

    init(x: CGFloat, y: CGFloat, scale: CGFloat = 1, ledge: Bool = true) {
        self.x = x; self.y = y; self.scale = scale; self.ledge = ledge
    }

    init(x: CGFloat, y: CGFloat, stance: MascotStance, ledge: Bool = true, room: Bool = false, below: Bool = false) {
        self.init(x: x, y: y, scale: stance.scale, ledge: ledge)
        self.stance = stance
        self.room = room
        self.below = below
    }
}

/// Draws one living character. Between gestures nothing runs here: no display link, no Core Animation, only one pending
/// timer for the scheduler's next appointment, and not even that while paused.
@MainActor
final class MascotView: NSView {
    let kind: MascotKind
    private(set) var brain: MascotBrain
    private var rig: MascotRig
    private let art: MascotArt
    private let mover = CALayer()
    private var place = MascotPlace(x: 0, y: 0)
    private var look = MascotLook()
    private var drawn: MascotPose?

    private var link: CADisplayLink?
    private var timer: Timer?
    private var lastStep: CFTimeInterval = 0
    private var burst = 0

    /// Offset of the pointer from the character in points, y down. Asked only when the scheduler wakes up.
    var pointerOffset: (() -> (dx: Double, dy: Double)?)?
    /// Asked right before a gesture starts: false cancels it and pauses (a full-screen app may hide the menu bar silently).
    var mayMove: (() -> Bool)?
    var onGesture: ((String) -> Void)?
    /// Asked when it wakes for its next gesture: true means it went out for a stroll instead.
    var onWake: (() -> Bool)?

    /// What it cost so far, for the measurements.
    private(set) var stats = (steps: 0, bursts: 0, wakes: 0)

    /// - Parameter sharpness: raster scale of the paths; above the display's scale where the character will be enlarged.
    init(kind: MascotKind, energy: MascotEnergy, backing: CGFloat, sharpness: CGFloat = 1, seed: UInt64? = nil) {
        self.kind = kind
        brain = MascotBrain(now: CACurrentMediaTime(), seed: seed ?? UInt64.random(in: 0 ... .max), energy: energy)
        rig = MascotRig(base: MascotMoves.pose(.idle, kind))
        art = MascotArt.make(kind, unit: 1, origin: .zero, backing: backing * sharpness)
        super.init(frame: .zero)
        let host = CALayer()
        host.isGeometryFlipped = true
        layer = host
        wantsLayer = true
        mover.anchorPoint = .zero
        mover.addSublayer(art.root)
        host.addSublayer(mover)
        brain.reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        brain.lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        draw()
    }

    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stop() } else if link == nil, timer == nil { goOn() }
    }

    // MARK: settings

    var energy: MascotEnergy {
        get { brain.energy }
        set { guard newValue != brain.energy else { return }; brain.energy = newValue }
    }

    func setConditions(lowPower: Bool, reduceMotion: Bool) {
        brain.lowPower = lowPower
        brain.reduceMotion = reduceMotion
    }

    // MARK: place

    var currentPlace: MascotPlace { place }

    /// How far below the edge it may hang, in its own units.
    var overhang: CGFloat {
        get { look.overhang }
        set { look.overhang = newValue; draw() }
    }

    /// Moves the character with the island's spring, from wherever it is on screen now.
    func move(to new: MascotPlace, animated: Bool) {
        guard new != place else { return }
        let way = new.x - place.x
        place = new
        if look.room != new.stance.room || look.depth != new.stance.depth || look.onBlack != new.stance.onBlack {
            look.room = new.stance.room
            look.depth = new.stance.depth
            look.onBlack = new.stance.onBlack
            draw()
        }
        slide(animated ? (IslandSpring.response, IslandSpring.damping) : nil)
        takeMood(animated: animated)
        if animated { trail(way) }
    }

    // MARK: teased

    /// How it holds itself while the pointer teases it; nil: as its mood wants.
    private(set) var attitude: MascotAttitude?
    /// It is out playing: another drawing stands in for it.
    private(set) var isOut = false

    func setAttitude(_ a: MascotAttitude?) {
        guard a != attitude else { return }
        // Teased, the attitude says where it looks.
        if a != nil { dropGaze() }
        let moved = a?.shift != attitude?.shift || a?.peep != attitude?.peep
        let before = attitude?.shift.x ?? 0
        attitude = a
        if isTucked {
            // Behind the edge it only shows itself to peep.
            gone?.invalidate()
            gone = nil
            if a?.peep != nil { mover.isHidden = false; mover.opacity = 1 }
            rig.snap(to: basePose)
            draw()
            if moved { slide(brain.reduceMotion ? nil : (0.3, 0.8)) }
            if a?.peep == nil { hideSoon(after: 0.42) }
            return
        }
        if moved { slide(brain.reduceMotion || window == nil ? nil : (0.34, 0.72)) }
        if brain.isPaused || window == nil || brain.reduceMotion {
            rig.snap(to: basePose)
            draw()
        } else {
            rig.setBase(basePose)
            // What hangs on a rope is left behind and swings after.
            if rig.base.roped, abs((a?.shift.x ?? 0) - before) > 2 { rig.push(.swing, speed: max(-70, min(70, ((a?.shift.x ?? 0) - before) * 1.4))) }
            run()
        }
    }

    /// Hands itself over to the drawing that goes out, or takes over again from it in `pose`.
    func goOut(_ out: Bool, from pose: MascotPose? = nil) {
        guard out != isOut else { return }
        isOut = out
        if out { dropGaze() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        art.root.isHidden = out
        CATransaction.commit()
        if out { pause(.out); return }
        if let pose { rig.snap(to: Self.handedOver(pose, base: basePose)); draw() }
        resume(.out)
        if !brain.isPaused, window != nil, rig.base != basePose { rig.setBase(basePose); run() }
    }

    /// The pose it takes over in from the drawing that comes home: the face (lids, eyes, mouth, ears) and the body as they
    /// are, so nothing jumps; what only says where it is (on a ledge, how much room) stays its own.
    nonisolated static func handedOver(_ pose: MascotPose, base: MascotPose) -> MascotPose {
        pose.with([.ledge: base[.ledge], .room: base[.room]])
    }

    /// Steps drawn while it was out, paid from the same purse as its own life.
    func spend(_ steps: Int) { if steps > 0 { _ = brain.finished(steps: steps, now: CACurrentMediaTime()) } }

    /// What it looks like right now, for the drawing that takes over.
    var pose: MascotPose { rig.pose }
    var lookForPlay: MascotLook { look }

    /// A point of its drawing (units, y down, from its own origin) on the screen, AppKit global.
    func onScreen(_ u: CGPoint) -> CGPoint? {
        guard let window else { return nil }
        let local = CGPoint(x: place.x + u.x * place.scale, y: place.y + u.y * place.scale)
        return window.convertPoint(toScreen: convert(local, to: nil))
    }

    /// Up behind the edge, or down again. A quick pull on the way up, a bounce on the way down.
    private(set) var isTucked = false
    private var gone: Timer?

    func tuck(_ up: Bool, animated: Bool = true) {
        guard up != isTucked else { return }
        isTucked = up
        gone?.invalidate()
        gone = nil
        let moves = animated && !brain.isPaused && !brain.reduceMotion && window != nil
        if up {
            if moves { slide((0.26, 0.86)) } else { fade(to: 0) }
            hideSoon(after: moves ? 0.42 : 0.2)
        } else {
            mover.isHidden = false
            if brain.reduceMotion || !animated { slide(nil); fade(to: 1) } else { mover.opacity = 1; slide((0.46, 0.62)) }
            resume(.tucked)
        }
    }

    private func hideSoon(after seconds: Double) {
        let t = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isTucked, self.attitude?.peep == nil else { return }
                // Out of sight: nothing is drawn and nothing is planned any more.
                self.slide(nil)
                self.mover.isHidden = true
                self.pause(.tucked)
            }
        }
        RunLoop.main.add(t, forMode: .common)
        gone = t
    }

    private func fade(to opacity: Float) {
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = mover.presentation()?.opacity ?? mover.opacity
        a.toValue = opacity
        a.duration = 0.18
        mover.add(a, forKey: "fade")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mover.opacity = opacity
        CATransaction.commit()
    }

    /// Brings the layer to its place, pulled up if it is tucked; on a spring (response, damping) or at once.
    private func slide(_ spring: (r: Double, d: Double)?) {
        let old = mover.presentation()?.transform ?? mover.transform
        let lift = isTucked ? (29 - (attitude?.peep ?? 0)) * place.scale : 0, shift = attitude?.shift ?? .zero
        let t = CATransform3DMakeAffineTransform(CGAffineTransform(a: place.scale, b: 0, c: 0, d: place.scale, tx: place.x + shift.x * place.scale, ty: place.y + shift.y * place.scale - lift))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let spring {
            let a = IslandSpring.caSpring(keyPath: "transform")
            a.stiffness = pow(2 * .pi / spring.r, 2)
            a.damping = 4 * .pi * spring.d / spring.r
            a.duration = a.settlingDuration
            a.fromValue = old
            a.toValue = t
            mover.add(a, forKey: "place")
        } else {
            mover.removeAnimation(forKey: "place")
        }
        mover.transform = t
        CATransaction.commit()
    }

    /// What hangs on a rope is left behind when the island carries it off, and swings after.
    private func trail(_ way: CGFloat) {
        guard rig.base.roped, abs(way) > 2, !brain.reduceMotion, !brain.isPaused, window != nil else { return }
        rig.push(.swing, speed: max(-70, min(70, way * 1.2)))
        run()
    }

    /// The pointer moves near by, `dx` right and `dy` down from the character: the eyes follow.
    func notice(dx: Double, dy: Double) {
        guard attitude == nil, !isOut, isResting, window != nil, let g = brain.follow(dx: dx, dy: dy, now: CACurrentMediaTime()) else { return }
        play(g)
    }

    // MARK: the pointer near by

    /// It watches the pointer right now.
    var isWatching: Bool { rig.gaze != nil }
    private var letGo: Timer?
    /// When the pending appointment was a held pose, and since when it waits: a movement that starts meanwhile takes the
    /// time that passed into account.
    private var holding: CFTimeInterval?

    /// The pointer is `look` units from its eyes (y down), near enough to be watched; nil: it went away. The eyes follow at
    /// once, and a little of the head, on top of whatever it plays. Not while it is teased, petted, out, hidden or asleep:
    /// others say where it looks then.
    func watch(_ look: CGPoint?) {
        let free = attitude == nil && !isOut && !brain.isPaused && window != nil && brain.mood != .asleep && !brain.isPetted
        guard let look, free else {
            // Gone: the eyes stay on where it went for a moment.
            return release(after: free ? 0.45 : 0)
        }
        letGo?.invalidate()
        letGo = nil
        let g = MascotGaze.toward(look, kind: kind, energy: brain.energy, reduceMotion: brain.reduceMotion, lowPower: brain.lowPower, open: rig.base[.open])
        // A step the eye can tell; coarser when every step counts.
        let step = brain.lowPower || brain.purse < 0 ? 0.22 : 0.09
        guard g.differs(from: rig.gaze, by: step) else { return }
        catchUpHold()
        rig.look(g)
        rig.pace(brain.lowPower ? 15 : 30)
        run()
    }

    private func release(after seconds: Double) {
        guard rig.gaze != nil else { return }
        guard seconds > 0 else {
            letGo?.invalidate()
            letGo = nil
            catchUpHold()
            rig.look(nil)
            if brain.isPaused || window == nil { rig.snap(to: basePose); draw() } else { run() }
            return
        }
        guard letGo == nil else { return }
        let t = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.letGo = nil
                self?.release(after: 0)
            }
        }
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        letGo = t
    }

    /// Lets go of the pointer now, without a movement of its own: whoever takes over moves the eyes.
    private func dropGaze() {
        letGo?.invalidate()
        letGo = nil
        if rig.gaze != nil { catchUpHold(); rig.look(nil) }
    }

    /// A small answer to the pointer, at once (a start, a click). Played over idle life, never over a status gesture.
    @discardableResult
    func react(_ r: MascotReaction) -> Bool {
        guard attitude == nil, !isOut, !isTucked || r != .boop, window != nil else { return false }
        switch brain.answer(r, now: CACurrentMediaTime()) {
        case .none: return false
        case .play(let g): catchUpHold(); play(g)
        case .react:
            catchUpHold()
            onGesture?(r.name)
            rig.play(MascotReaction.script(r, kind, energy: brain.energy, reduceMotion: brain.reduceMotion, lowPower: brain.lowPower))
            stats.bursts += 1
            run()
        }
        return true
    }

    /// Somebody is around (`MascotBrain.company`): it stays awake, and wakes up if it slept. True: it plays its waking now.
    @discardableResult
    func company() -> Bool {
        guard attitude == nil, !isOut, window != nil, let g = brain.company(now: CACurrentMediaTime()) else { return false }
        catchUpHold()
        takeMood(animated: true)
        play(g)
        return true
    }

    /// A jolt on top of the pose it takes, when teasing turns into bother (or, `strong`, it gets away): the change reads at
    /// once instead of only gliding there. `side`: where the pointer is.
    func startle(side: Double, strong: Bool) {
        guard window != nil, !brain.isPaused, !brain.reduceMotion else { return }
        catchUpHold()
        Self.jolt(&rig, kind, side: side, strong: strong)
        run()
    }

    /// The jolt itself: a push on the springs, which bring it back by themselves.
    static func jolt(_ rig: inout MascotRig, _ kind: MascotKind, side: Double, strong: Bool) {
        let k = strong ? 1.3 : 1
        rig.push(.squash, speed: -2.6 * k)
        switch kind {
        case .cat, .bat: rig.push(.earL, speed: -330 * k); rig.push(.earR, speed: -330 * k)
        case .flame: rig.push(.tail, speed: -side * 260 * k)
        case .zembil: rig.push(.swing, speed: -side * 16 * k)
        case .cursor, .drop: rig.push(.rot, speed: -side * 120 * k)
        }
    }

    /// A held pose waits for its next key without a clock; a movement that starts meanwhile must not lose that time.
    private func catchUpHold() {
        guard let since = holding else { return }
        holding = nil
        rig.skip(CACurrentMediaTime() - since)
    }

    // MARK: events

    func handle(_ event: MascotBrain.Event) {
        let now = CACurrentMediaTime()
        // Petted, its face belongs to the petting.
        if case .pointer(over: true) = event { dropGaze() }
        if case .appeared = event, !brain.reduceMotion {
            // From behind the camera, which is on its right; the basket and the bat under the edge come down from above.
            var start = kind == .bat ? MascotMoves.pose(brain.mood, kind).with(BatMoves.entrance(below: place.below)) : MascotMoves.entrance(brain.mood, kind)
            start[.ledge] = 0
            rig.snap(to: start)
        }
        let gesture = brain.handle(event, now: now)
        takeMood(animated: true)
        if let gesture { play(gesture) } else if link == nil { goOn() }
    }

    func pause(_ reason: MascotBrain.Pause) {
        guard !brain.pauses.contains(reason) else { return }
        dropGaze()
        brain.pause(reason, now: CACurrentMediaTime())
        stop()
        rig.snap(to: basePose)
        draw()
    }

    func resume(_ reason: MascotBrain.Pause) {
        guard brain.pauses.contains(reason) else { return }
        let gesture = brain.resume(reason, now: CACurrentMediaTime())
        takeMood(animated: true)
        if let gesture { play(gesture) } else if link == nil { goOn() }
    }

    /// Plays a gesture now (demo and settings).
    func perform(_ gesture: MascotGesture) {
        guard !brain.isPaused else { return }
        play(gesture)
    }

    /// Plays a script of its own like a gesture (the endings of a game with the pointer).
    func act(_ script: MascotScript, name: String) {
        guard !brain.isPaused else { return }
        onGesture?(name)
        rig.play(script)
        stats.bursts += 1
        run()
    }

    // MARK: motion

    private var basePose: MascotPose {
        MascotMoves.pose(brain.mood, kind).with([.ledge: place.ledge ? 1 : 0, .room: place.room ? 1 : 0]).with(attitude?.pose ?? [:])
    }

    private func takeMood(animated: Bool) {
        let tint = MascotSheet.tint(brain.mood)
        if brain.mood == .waiting || brain.mood == .done || brain.mood == .failed { look.tint = tint }
        let pose = basePose
        guard pose != rig.base else { return }
        let unseen = brain.isPaused || window == nil
        if brain.reduceMotion || !animated || unseen {
            stop()
            rig.snap(to: pose)
            if animated, !unseen {
                let fade = CATransition()
                fade.type = .fade
                fade.duration = 0.25
                mover.add(fade, forKey: "mood")
            }
            draw()
            arm()
        } else {
            rig.setBase(pose)
            run()
        }
    }

    private func play(_ gesture: MascotGesture) {
        onGesture?(gesture.name)
        rig.play(MascotMoves.script(gesture, kind, mood: brain.mood))
        stats.bursts += 1
        run()
    }

    private func run() {
        catchUpHold()
        timer?.invalidate()
        timer = nil
        guard window != nil, !brain.isPaused else { return }
        let rate = Float(rig.rate)
        if link == nil {
            let l = displayLink(target: self, selector: #selector(tick(_:)))
            lastStep = CACurrentMediaTime()
            l.add(to: .main, forMode: .common)
            link = l
        }
        link?.preferredFrameRateRange = CAFrameRateRange(minimum: rate, maximum: rate, preferred: rate)
    }

    @objc private func tick(_ l: CADisplayLink) {
        let dt = max(0, l.targetTimestamp - lastStep)
        lastStep = l.targetTimestamp
        let moving = rig.step(dt)
        if let d = drawn, !MascotRig.differs(d, rig.pose), moving {} else { draw(); burst += 1; stats.steps += 1 }
        if !moving {
            finish()
        } else if let hold = rig.hold, hold > 0.15 {
            // A held pose: wait for its next key without ticking.
            link?.invalidate()
            link = nil
            let started = CACurrentMediaTime()
            holding = started
            let t = Timer(timeInterval: hold, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.timer = nil
                    self.holding = nil
                    self.rig.skip(CACurrentMediaTime() - started)
                    self.run()
                }
            }
            t.tolerance = hold * 0.1
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    private func finish() {
        link?.invalidate()
        link = nil
        let changed = brain.finished(steps: burst, now: CACurrentMediaTime())
        burst = 0
        if changed { takeMood(animated: true) }
        if link == nil { arm() }
    }

    private func stop() {
        link?.invalidate()
        link = nil
        timer?.invalidate()
        timer = nil
        holding = nil
        if burst > 0 || brain.running != nil { _ = brain.finished(steps: burst, now: CACurrentMediaTime()) }
        burst = 0
    }

    /// Takes up what was going on before it went out of sight, or waits for the next thing to do.
    private func goOn() {
        if rig.isMoving { run() } else { arm() }
    }

    /// The one pending appointment. Its tolerance lets the system join it with other wake-ups.
    private func arm() {
        timer?.invalidate()
        timer = nil
        holding = nil
        guard window != nil, let at = brain.nextWake else { return }
        let delay = max(0.02, at - CACurrentMediaTime())
        let t = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.wake() }
        }
        t.tolerance = min(0.6, delay * 0.12)
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func wake() {
        timer = nil
        stats.wakes += 1
        guard mayMove?() ?? true else { return }
        if onWake?() == true { return }
        var gesture = brain.wake(now: max(CACurrentMediaTime(), brain.nextWake ?? 0), pointer: pointerOffset?())
        if attitude != nil, let g = gesture, !g.isReaction {
            // Teased, it has no mind for its own little games; a blink is all.
            switch g {
            case .blink, .doubleBlink: break
            default: brain.finished(steps: 0, now: CACurrentMediaTime()); gesture = nil
            }
        }
        takeMood(animated: true)
        if let gesture { play(gesture) } else if link == nil { arm() }
    }

    private func draw() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        art.draw(rig.pose, look)
        CATransaction.commit()
        drawn = rig.pose
    }

    var isResting: Bool { link == nil }
    var hasPendingWake: Bool { timer != nil }
}

/// A character on its own, for the settings picker: alive while it is on screen, reacts to the pointer.
/// The caller draws the (dark) background.
@MainActor
final class MascotPreviewView: NSView {
    private let mascot: MascotView
    private var tracking: NSTrackingArea?
    private var observer: NSObjectProtocol?
    /// The state it acts once, when it is first seen.
    private var entrance: NotchState?

    init(kind: MascotKind, size: CGSize, state: NotchState, energy: MascotEnergy) {
        let backing = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        // The bat fills less of the box the others are drawn for, so it is drawn bigger.
        let scale = kind == .bat ? min(size.width / 34, size.height / 24.6) : min(size.width / 37, size.height / 39)
        mascot = MascotView(kind: kind, energy: energy, backing: backing, sharpness: max(1, scale * 1.15))
        super.init(frame: CGRect(origin: .zero, size: size))
        wantsLayer = true
        layer?.masksToBounds = true
        mascot.frame = bounds
        mascot.autoresizingMask = [.width, .height]
        addSubview(mascot)
        // Hanging characters hang from the top edge of the view, the others lie on its lower part.
        let free = size.height - 39 * scale
        let stance = kind == .bat ? MascotStance(scale: scale, room: size.width / 2 / scale, depth: 23.4, onBlack: true) : MascotStance(scale: scale)
        mascot.move(to: MascotPlace(x: size.width / 2, y: kind.hangs ? 0 : free, stance: stance), animated: false)
        mascot.overhang = 6.2 // the tail ends inside the view
        entrance = state
        if state != .idle { mascot.handle(.status(state, fresh: false)) }
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityLabel(kind.title)
    }

    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        guard let window else { return }
        observer = NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.visibilityChanged() }
        }
        visibilityChanged()
    }

    private func visibilityChanged() {
        guard let window else { return }
        if window.occlusionState.contains(.visible) {
            mascot.resume(.windowHidden)
            if let state = entrance, state != .idle { mascot.handle(.status(state, fresh: true)) }
            entrance = nil
        } else if window.isVisible {
            mascot.pause(.windowHidden)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { mascot.handle(.pointer(over: true)) }
    override func mouseExited(with event: NSEvent) { mascot.handle(.pointer(over: false)) }
}

extension MascotKind {
    /// Holds on to the screen's top edge instead of standing on the ear's lower edge.
    var hangs: Bool { self == .bat || self == .drop || self == .zembil }
}
