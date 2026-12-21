import AppKit

/// The time of the bar's fade; tests bring their own.
struct MediaClock {
    var now: @MainActor () -> Double
    /// Calls back after so many seconds; the result cancels it.
    var after: @MainActor (Double, @escaping @MainActor () -> Void) -> @MainActor () -> Void

    @MainActor static let system = MediaClock(now: { CACurrentMediaTime() }, after: { seconds, act in
        let work = DispatchWorkItem { MainActor.assumeIsolated { act() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
        return { work.cancel() }
    })
}

/// What the bar under a film or a sound does, without any view: play, pause, the place, the sound, and when the bar shows.
/// Nothing runs while paused.
@MainActor
final class MediaControls {
    let player: any MediaPlaying
    /// A film's bar fades while it plays; a sound's stays.
    let fades: Bool
    private let clock: MediaClock
    /// The place, the state or the sound changed.
    var onChange: (() -> Void)?
    var onBar: ((Bool) -> Void)?
    private(set) var barShown = true
    private(set) var isScrubbing = false
    private var playsAfterScrub = false
    /// Stopped at the end: playing starts again from the beginning.
    private var ended = false
    private var stirred = 0.0
    private var cancelFade: (@MainActor () -> Void)?

    static let fadeAfter = 2.5
    static let step = 5.0

    init(player: any MediaPlaying, fades: Bool, clock: MediaClock) {
        self.player = player
        self.fades = fades
        self.clock = clock
        player.onTick = { [weak self] in self?.onChange?() }
        player.onChange = { [weak self] in self?.changed() }
        player.onEnd = { [weak self] in
            guard let self, !isScrubbing else { return }
            ended = true
            player.pause()
            changed()
        }
    }

    var duration: Double { player.duration }
    var time: Double { ended ? duration : player.time }
    var isPlaying: Bool { player.isPlaying }
    var isMuted: Bool { player.isMuted }

    func toggle() { isPlaying ? pause() : play() }

    func play() {
        if ended || player.time >= duration - 0.05 { player.seek(to: 0) }
        ended = false
        player.play()
        stir()
        changed()
    }

    func pause() {
        player.pause()
        changed()
    }

    func toggleMute() {
        player.isMuted.toggle()
        stir()
        onChange?()
    }

    /// ← and →, and VoiceOver's increment and decrement.
    func step(_ seconds: Double) {
        move(to: time + seconds)
        stir()
        changed()
    }

    /// The picture stands still under the pointer and follows it; the playing goes on where it is let go.
    func beginScrub() {
        guard !isScrubbing else { return }
        isScrubbing = true
        playsAfterScrub = isPlaying
        player.pause()
        changed()
    }

    func scrub(to fraction: Double) {
        guard isScrubbing else { return }
        move(to: duration * min(1, max(0, fraction)))
        onChange?()
    }

    func endScrub() {
        guard isScrubbing else { return }
        isScrubbing = false
        if playsAfterScrub, !ended { player.play() }
        playsAfterScrub = false
        stir()
        changed()
    }

    private func move(to time: Double) {
        let place = min(duration, max(0, time))
        ended = place >= duration
        if ended { player.pause() }
        player.seek(to: place)
    }

    /// The card is out of sight or going: paused where it was, whatever the pointer holds.
    func stop() {
        isScrubbing = false
        playsAfterScrub = false
        pause()
    }

    func close() {
        stop()
        onChange = nil
        onBar = nil
        player.close()
    }

    // MARK: the bar's fade

    /// The pointer moved over the card, or a key did something: the bar comes back.
    func stir() {
        stirred = clock.now()
        settleBar()
    }

    private func changed() {
        settleBar()
        onChange?()
    }

    private func settleBar() {
        let rests = fades && isPlaying && !isScrubbing
        let left = stirred + Self.fadeAfter - clock.now()
        if !rests || left > 0.01 {
            show(true)
            if !rests { cancelFade?(); cancelFade = nil }
            // One timer for many moves of the pointer: it looks again when it fires.
            else if cancelFade == nil {
                cancelFade = clock.after(left) { [weak self] in
                    self?.cancelFade = nil
                    self?.settleBar()
                }
            }
        } else {
            show(false)
        }
        settleTicks()
    }

    private func show(_ on: Bool) {
        guard on != barShown else { return }
        barShown = on
        onBar?(on)
        if on { onChange?() }
    }

    private var ticking = false
    private func settleTicks() {
        let wants = isPlaying && barShown
        guard wants != ticking else { return }
        ticking = wants
        // Often enough for the knob to glide on a short clip, four times a second at most on a long one.
        player.tick(every: wants ? min(0.25, max(1.0 / 30, duration / 600)) : nil)
    }
}

/// The bar under a film or a sound, in the card's glass: play, the time, the track, the length, the sound. AppKit's own
/// player controls stay invisible in an app that is never active, so these are ours; every one takes the first click.
@MainActor
final class MediaBar: NSView {
    let surface = GlassSurface()
    let play = IconButton("play", symbol: "play.fill", label: Strings.play)
    let mute = IconButton("mute", symbol: "speaker.wave.2.fill", label: Strings.mute)
    let elapsed = NSTextField(labelWithString: "")
    let length = NSTextField(labelWithString: "")
    let track = MediaTrack()
    static let height: CGFloat = 40
    private var style: CardStyle?
    private var digits: CGFloat = 0
    /// Out of sight, the bar lets clicks through to the picture.
    private(set) var isShown = true

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        surface.cornerRadius = Self.height / 2
        surface.tintAlpha = 0.7
        addSubview(surface)
        for label in [elapsed, length] {
            label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            label.setAccessibilityElement(false) // the track says both
        }
        elapsed.alignment = .right
        for v in [play, elapsed, track, length, mute] as [NSView] { addSubview(v) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard isShown, let hit = super.hitTest(point) else { return nil }
        // A press between the controls is the bar's: it neither plays nor pauses the picture under it.
        return hit is NSTextField ? self : hit
    }
    override func mouseDown(with _: NSEvent) {}

    func apply(_ style: CardStyle, still: Bool) {
        self.style = style
        surface.apply(style, still: still)
        play.style = style
        mute.style = style
        track.style = style
        elapsed.textColor = style.label
        length.textColor = style.label2
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = style.dark ? 0.35 : 0.16
        layer?.shadowRadius = 8
        layer?.shadowOffset = CGSize(width: 0, height: -2)
    }

    func show(_ controls: MediaControls) {
        let hours = controls.duration >= 3600
        play.symbol = controls.isPlaying ? "pause.fill" : "play.fill"
        play.set(label: controls.isPlaying ? Strings.pause : Strings.play)
        mute.symbol = controls.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
        mute.set(label: controls.isMuted ? Strings.unmute : Strings.mute, key: "M")
        let total = Strings.clock(controls.duration, hours: hours)
        if length.stringValue != total {
            length.stringValue = total
            // Digits of equal width and room for the longest time: nothing moves while it plays.
            digits = ceil(length.intrinsicContentSize.width) + 2
            needsLayout = true
        }
        let now = Strings.clock(controls.time, hours: hours)
        if elapsed.stringValue != now { elapsed.stringValue = now }
        track.set(time: controls.time, of: controls.duration)
    }

    /// Fades, or with Reduce Motion is simply there or gone.
    func setShown(_ on: Bool) {
        guard on != isShown, let layer else { return }
        isShown = on
        let from = layer.presentation()?.opacity ?? layer.opacity
        alphaValue = on ? 1 : 0
        layer.removeAnimation(forKey: "bar")
        guard !CardAccessibility.reduceMotion, window != nil else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = from
        a.toValue = on ? 1 : 0
        a.duration = on ? 0.14 : 0.3
        a.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(a, forKey: "bar")
    }

    override func layout() {
        super.layout()
        let h = bounds.height
        surface.frame = bounds
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: h / 2, cornerHeight: h / 2, transform: nil)
        play.frame = CGRect(x: 6, y: (h - 28) / 2, width: 28, height: 28)
        mute.frame = CGRect(x: bounds.width - 6 - 28, y: (h - 28) / 2, width: 28, height: 28)
        let lh = ceil(elapsed.intrinsicContentSize.height), y = (h - lh) / 2
        elapsed.frame = CGRect(x: play.frame.maxX + 4, y: y, width: digits, height: lh)
        length.frame = CGRect(x: mute.frame.minX - 4 - digits, y: y, width: digits, height: lh)
        track.frame = CGRect(x: elapsed.frame.maxX + 6, y: 0, width: max(0, length.frame.minX - elapsed.frame.maxX - 12), height: h)
    }
}

/// How far it has played: a click anywhere on it goes there, a drag takes the knob along.
@MainActor
final class MediaTrack: NSView {
    static let knob: CGFloat = 12
    var style: CardStyle? { didSet { paint() } }
    var onScrub: ((CardDragPhase, Double) -> Void)?
    var onStep: ((Double) -> Void)?
    private(set) var fraction = 0.0
    private let groove = CALayer(), played = CALayer(), knob = CALayer()
    private var held = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for l in [groove, played, knob] {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull()]
            layer?.addSublayer(l)
        }
        groove.cornerRadius = 2
        played.cornerRadius = 2
        knob.cornerRadius = Self.knob / 2
        knob.shadowOpacity = 0.3
        knob.shadowRadius = 2
        knob.shadowOffset = CGSize(width: 0, height: -0.5)
        setAccessibilityElement(true)
        setAccessibilityRole(.slider)
        setAccessibilityLabel(Strings.playbackPosition)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    private func paint() {
        guard let style else { return }
        groove.backgroundColor = style.fill2.cgColor
        played.backgroundColor = style.mint.cgColor
        knob.backgroundColor = NSColor.white.cgColor
    }

    func set(time: Double, of duration: Double) {
        let new = duration > 0 ? min(1, max(0, time / duration)) : 0
        if new != fraction { fraction = new; place() }
        // The number for a client that computes, the words for the one that speaks.
        setAccessibilityMinValue(0)
        setAccessibilityMaxValue(duration)
        setAccessibilityValue(NSNumber(value: time))
        setAccessibilityValueDescription(Strings.spoken(time))
    }

    /// Where the knob's middle goes from and to.
    private var run: ClosedRange<CGFloat> { Self.knob / 2 ... max(Self.knob / 2, bounds.width - Self.knob / 2) }
    var knobCentre: CGPoint { CGPoint(x: run.lowerBound + (run.upperBound - run.lowerBound) * fraction, y: bounds.midY) }

    private func place() {
        let y = bounds.midY, x = knobCentre.x
        groove.frame = CGRect(x: 0, y: y - 2, width: bounds.width, height: 4)
        played.frame = CGRect(x: 0, y: y - 2, width: x, height: 4)
        knob.frame = CGRect(x: x - Self.knob / 2, y: y - Self.knob / 2, width: Self.knob, height: Self.knob)
    }

    override func layout() {
        super.layout()
        place()
    }

    private func fraction(at event: NSEvent) -> Double {
        let x = convert(event.locationInWindow, from: nil).x
        guard run.upperBound > run.lowerBound else { return 0 }
        return Double(min(1, max(0, (x - run.lowerBound) / (run.upperBound - run.lowerBound))))
    }

    override func mouseDown(with event: NSEvent) {
        held = true
        onScrub?(.began, fraction(at: event))
    }
    override func mouseDragged(with event: NSEvent) { if held { onScrub?(.changed, fraction(at: event)) } }
    override func mouseUp(with event: NSEvent) {
        guard held else { return }
        held = false
        onScrub?(.ended, fraction(at: event))
    }

    override func accessibilityPerformIncrement() -> Bool { onStep?(MediaControls.step); return onStep != nil }
    override func accessibilityPerformDecrement() -> Bool { onStep?(-MediaControls.step); return onStep != nil }
}
