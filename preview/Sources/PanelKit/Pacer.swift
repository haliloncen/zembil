import AppKit
import QuartzCore

/// The clock of the sheet's movements. Three things a plain `CADisplayLink` callback does not give on a ProMotion
/// display next to a second one (all measured with xctrace, docs/v2/body.md):
///
/// - **Full rate.** The window server composes all displays in turn. While something moves on a second display at 60 Hz,
///   its frame can fall right before ours; ours misses its slot, and the window server stays at 60 Hz for the rest of the
///   movement although the link still calls at 120 Hz. An animation that the window server runs by itself (`dot`) keeps
///   it on every slot.
/// - **Distance from the composite.** The window server composes 1…3.5 ms after each refresh, and that is also when a
///   link callback has committed. Which of the two comes first changes from frame to frame: one composite then shows two
///   of our frames and the next one none. Frames are made `phase` after the refresh instead.
/// - **A steady clock.** After a pause the link often runs half a frame beside the real refresh and corrects itself about
///   90 ms later, with one interval of 12.5 or 20.8 ms, although the display did not skip anything. This clock goes on by
///   itself, takes only small corrections from the link, and its phase is safe on either half.
@MainActor
final class Pacer: NSObject {
    /// Off = frames are made in the link callback, for before/after measurements.
    var isEnabled = true
    /// When a frame is committed, after the refresh; on the other half that is 0.2 ms before it.
    static let phase = 0.0040

    private let dot = CALayer()
    private var link: CADisplayLink?
    private var timer: DispatchSourceTimer?
    /// When the next frame is to be committed, and how long before that its work begins.
    private var due: CFTimeInterval = 0
    private var lead: CFTimeInterval = 0.001
    private var frame: CFTimeInterval = 1.0 / 120
    private var make: (CFTimeInterval) -> Void = { _ in }
    private(set) var skipped = 0
    private var lastStamp: CFTimeInterval?

    var isRunning: Bool { link != nil }

    override init() {
        super.init()
        dot.bounds = CGRect(x: 0, y: 0, width: 1, height: 1)
        dot.backgroundColor = CGColor(gray: 0, alpha: 1)
        dot.opacity = 0.01
        dot.zPosition = -1
    }

    /// Calls `make` once per frame with the time of that frame, until `stop`. `across`: where in the view the dot walks. It
    /// must stay in the window all the time.
    func start(in view: NSView, frame: CFTimeInterval, range: CAFrameRateRange?, across: ClosedRange<CGFloat> = 40 ... 80, make: @escaping (CFTimeInterval) -> Void) {
        guard link == nil else { return }
        self.make = make
        self.frame = frame
        skipped = 0
        lastStamp = nil
        let link = view.displayLink(target: self, selector: #selector(refresh(_:)))
        if let range { link.preferredFrameRateRange = range }
        link.add(to: .main, forMode: .common)
        self.link = link
        guard isEnabled else { return }

        let walk = CABasicAnimation(keyPath: "position.x")
        walk.fromValue = across.lowerBound
        walk.toValue = across.upperBound
        walk.duration = 0.6
        walk.autoreverses = true
        walk.repeatCount = .infinity
        if let range { walk.preferredFrameRateRange = range }
        view.layer?.addSublayer(dot)
        dot.add(walk, forKey: "walk")

        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        timer.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.fire() } }
        self.timer = timer
        schedule(CACurrentMediaTime() + 0.002 + lead)
        timer.resume()
    }

    private func schedule(_ time: CFTimeInterval) {
        due = time
        timer?.schedule(deadline: .now() + max(0, time - lead - CACurrentMediaTime()), repeating: frame, leeway: .nanoseconds(0))
    }

    @objc private func refresh(_ link: CADisplayLink) {
        if let last = lastStamp, link.timestamp - last > frame * 1.4 { skipped += 1 }
        lastStamp = link.timestamp
        guard isEnabled else { return make(link.targetTimestamp) }
        frame = max(1.0 / 240, link.targetTimestamp - link.timestamp)
        // Follow the link to the nearest half frame only.
        let half = frame / 2
        let off = (link.timestamp + Self.phase - due).remainder(dividingBy: half)
        if abs(off) > 0.0003 { schedule(due + off) }
    }

    private func fire() {
        let begun = CACurrentMediaTime(), time = due
        // When the main thread was busy, go on with the next slot; never make two frames at once.
        let behind = max(0, ((begun - due) / frame).rounded(.down))
        due += frame * (behind + 1)
        make(time + frame * behind)
        CATransaction.flush()
        // Glass that appears half way costs a millisecond more per frame: begin earlier then.
        let work = min(0.0035, CACurrentMediaTime() - begun + 0.0002)
        if abs(work - lead) > 0.0004, timer != nil {
            lead += (work - lead) * (work > lead ? 0.6 : 0.2)
            schedule(due)
        }
    }

    func stop() {
        link?.invalidate()
        link = nil
        timer?.cancel()
        timer = nil
        dot.removeAllAnimations()
        dot.removeFromSuperlayer()
        make = { _ in }
    }
}
