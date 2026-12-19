import AppKit
import QuartzCore

/// How often marks that turn are drawn.
///
/// Every picture costs WindowServer about 2 ms of a core, whatever changes in it (docs/v2/busy.md), so a turning mark
/// gets no more pictures than it needs: enough that its head never moves further than `step` device pixels between two
/// of them. It breathes, so that is fewer in its slow part, and fewer on a 1x display.
public struct MarkPace: Equatable, Sendable {
    /// At most this many pictures per second while something only turns; while it changes into something else.
    public var turning: Float, changing: Float
    /// Device pixels the head may move from one picture to the next.
    public var step: Double
    /// Seconds for one turn.
    public var period: Double
    /// Nothing moves; the comet stands and its brightness rises and falls, unless `turning` is 0.
    public var isStill: Bool

    public init(turning: Float, changing: Float, step: Double, period: Double, isStill: Bool = false) {
        self.turning = turning
        self.changing = changing
        self.step = step
        self.period = period
        self.isStill = isStill
    }

    public static let normal = MarkPace(turning: 30, changing: 60, step: 2, period: 2.4)
    public static let lowPower = MarkPace(turning: 20, changing: 30, step: 3, period: 2.8)
    public static let reducedMotion = MarkPace(turning: 10, changing: 30, step: 0, period: 4, isStill: true)
    public static let reducedMotionLowPower = MarkPace(turning: 0, changing: 30, step: 0, period: 4, isStill: true)

    /// Rates a display shows evenly: every one of its refreshes or every second, third, … of them.
    static func rates(upTo hz: Int) -> [Float] {
        hz >= 120 ? [10, 12, 15, 20, 24, 30, 40, 60] : [10, 12, 15, 20, 30, 60]
    }

    /// Pictures per second for a part that moves `speed` device pixels a second, on a display of `hz`.
    func rate(forPixelsPerSecond speed: Double, hz: Int = 60) -> Float {
        guard step > 0 else { return turning }
        return min(turning, Self.rates(upTo: hz).first { Double($0) * step >= speed } ?? turning)
    }
}

/// When one display gets pictures, and which of its display links runs.
///
/// Measured on macOS 27.3 (docs/v2/busy.md): a running link whose rate is changed ticks next on the new rate's own grid,
/// within one new period, but now and then later (up to 117 ms after a change from 60 to 15); a link that is started
/// while another one runs on the same display ticks at the next refresh and then evenly. So a rate at most half the
/// running one, as at the end of every change, gets a link of its own: the old one goes on, drawing only at the new rate,
/// until the new one has ticked and takes over. That costs one picture more, so the small steps of a breathing comet
/// and every faster rate are set on the running link, and between two pictures only when a change begins (twice the
/// rate or more): a link set between its ticks may first tick a whole new period later.
struct LinkHandover: Equatable, Sendable {
    /// Rate of the running link (0 before there is one), and of the link that is starting.
    private(set) var rate: Float = 0, next: Float?
    /// Time of the last picture.
    private(set) var last = -Double.infinity

    /// Pictures are drawn at this rate now.
    var drawRate: Float { next ?? rate }

    /// The marks on the display want `r` pictures a second; asked right after a picture, or at any other moment.
    mutating func want(_ r: Float, atPicture: Bool) {
        if rate == 0 || r == rate {
            rate = r
            next = nil
        } else if rate >= 2 * r {
            next = r
        } else if atPicture || r >= 2 * rate {
            rate = r
            next = nil
        }
        // Otherwise it waits for the next picture.
    }

    /// A tick of the running link, or of the starting one (`ofNext`), for the picture at `time`: whether to draw it.
    mutating func tick(at time: Double, ofNext: Bool) -> Bool {
        var due = 0.001 // never two pictures of one moment
        if let next {
            if ofNext {
                rate = next
                self.next = nil
            } else {
                due = 1 / Double(next) - 0.5 / Double(rate)
            }
        }
        guard time - last >= due else { return false }
        last = time
        return true
    }
}

/// The one clock of all marks, on every display: they turn in step, and nothing ticks while none of them can be seen or
/// none of them moves. A pause keeps the angle, so they go on where they were.
@MainActor
public final class MarkClock: NSObject {
    public static let shared = MarkClock()

    /// Overrides the system settings: tests and demos.
    public var paceForTesting: MarkPace? { didSet { conditionsChanged() } }
    /// Measuring only: marks in covered windows (behind the lock screen, say) count as seen, so that the clock can be
    /// measured while the screen is locked.
    public var countsCoveredAsSeenForTesting = false { didSet { look() } }
    /// Called with the time of every picture that was drawn, and the display: measuring only.
    public var onTick: ((_ display: CGDirectDisplayID, _ time: CFTimeInterval, _ marks: Int) -> Void)?
    public private(set) var pace = MarkPace.normal

    private struct Weak { weak var mark: MarkLayer? }
    private var marks: [ObjectIdentifier: Weak] = [:]
    private struct Display { var handover = LinkHandover(), link: CADisplayLink?, next: CADisplayLink? }
    private var displays: [CGDirectDisplayID: Display] = [:]
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []
    private var displaysAsleep = false, sessionAway = false
    private var anchor = (phase: 0.0, time: 0.0), last = 0.0
    private var recheck: Timer?

    /// Displays with a running link.
    public var ticking: [CGDirectDisplayID] { Array(displays.keys) }

    private override init() {
        super.init()
        pace = wantedPace
        let workspace = NSWorkspace.shared.notificationCenter, local = NotificationCenter.default
        func on(_ center: NotificationCenter, _ name: Notification.Name, _ run: @escaping @MainActor () -> Void) {
            tokens.append((center, center.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { () -> Void in run() } }))
        }
        for name in [NSWindow.didChangeOcclusionStateNotification, NSWindow.didChangeScreenNotification, NSApplication.didChangeScreenParametersNotification] {
            on(local, name) { [weak self] in self?.look() }
        }
        on(local, .NSProcessInfoPowerStateDidChange) { [weak self] in self?.conditionsChanged() }
        on(workspace, NSWorkspace.accessibilityDisplayOptionsDidChangeNotification) { [weak self] in self?.conditionsChanged() }
        on(workspace, NSWorkspace.screensDidSleepNotification) { [weak self] in self?.displaysAsleep = true; self?.look() }
        on(workspace, NSWorkspace.screensDidWakeNotification) { [weak self] in self?.displaysAsleep = false; self?.look() }
        on(workspace, NSWorkspace.sessionDidResignActiveNotification) { [weak self] in self?.sessionAway = true; self?.look() }
        on(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { [weak self] in self?.sessionAway = false; self?.look() }
        // Not documented by Apple; without them a locked screen still changes the windows' occlusion state.
        let distributed = DistributedNotificationCenter.default()
        on(distributed, Notification.Name("com.apple.screenIsLocked")) { [weak self] in self?.sessionAway = true; self?.look() }
        on(distributed, Notification.Name("com.apple.screenIsUnlocked")) { [weak self] in self?.sessionAway = false; self?.look() }
    }

    // MARK: conditions

    private var wantedPace: MarkPace {
        if let paceForTesting { return paceForTesting }
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, low = ProcessInfo.processInfo.isLowPowerModeEnabled
        return still ? (low ? .reducedMotionLowPower : .reducedMotion) : (low ? .lowPower : .normal)
    }
    var track: Double { NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? 0.34 : 0 }

    private func conditionsChanged() {
        let new = wantedPace
        if new != pace {
            // The angle stays, only the speed changes.
            let now = CACurrentMediaTime()
            anchor = (phase(at: now), now)
            pace = new
        }
        for m in all { m.redraw(at: CACurrentMediaTime()) }
        look()
    }

    // MARK: time

    /// Turns since the start, the same for every mark.
    func phase(at time: CFTimeInterval) -> Double {
        displays.isEmpty ? anchor.phase : anchor.phase + max(0, time - anchor.time) / pace.period
    }

    /// For tests: where the marks are and how they go on.
    func setPhaseForTesting(_ p: Double) { anchor = (p, CACurrentMediaTime()) }

    // MARK: marks

    private var all: [MarkLayer] { marks.values.compactMap(\.mark) }

    func add(_ mark: MarkLayer) { marks[ObjectIdentifier(mark)] = Weak(mark: mark) }
    func remove(_ id: ObjectIdentifier) { marks[id] = nil }

    /// Starts and stops the links to fit what can be seen and moves. Cheap; call it when something scrolled or was hidden.
    public func look() { look(atPicture: false) }

    private func look(atPicture: Bool) {
        var wanted: [CGDirectDisplayID: (screen: NSScreen, rate: Float)] = [:]
        let now = CACurrentMediaTime()
        var growing = false
        if !displaysAsleep, !sessionAway || countsCoveredAsSeenForTesting {
            for (id, entry) in marks {
                guard let m = entry.mark else { marks[id] = nil; continue }
                let rate = m.wantedRate(at: now, pace: pace)
                guard rate > 0 else { continue }
                guard let screen = m.visibleScreen, let display = screen.displayNumber else {
                    // Its card may still be opening around it; nobody says when it is through.
                    if now - m.changedAt < 1.5, m.isInShownWindow { growing = true }
                    continue
                }
                wanted[display] = (screen, max(rate, wanted[display]?.rate ?? 0))
            }
        }
        if growing, recheck == nil {
            recheck = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.recheck = nil; self?.look() }
            }
        }
        if displays.isEmpty, !wanted.isEmpty { anchor.time = now }
        if !displays.isEmpty, wanted.isEmpty { anchor = (phase(at: max(last, anchor.time)), now) }
        for (display, d) in displays where wanted[display] == nil {
            d.link?.invalidate()
            d.next?.invalidate()
            displays[display] = nil
        }
        for (display, want) in wanted {
            var d = displays[display] ?? Display()
            d.handover.want(want.rate, atPicture: atPicture)
            if let link = d.link { Self.set(link, d.handover.rate) } else { d.link = makeLink(want.screen, d.handover.rate) }
            if let rate = d.handover.next {
                if d.next.map({ $0.preferredFrameRateRange.maximum != rate }) ?? true {
                    d.next?.invalidate()
                    d.next = makeLink(want.screen, rate)
                }
            } else if let next = d.next {
                next.invalidate()
                d.next = nil
            }
            displays[display] = d
        }
    }

    private func makeLink(_ screen: NSScreen, _ rate: Float) -> CADisplayLink {
        let l = screen.displayLink(target: self, selector: #selector(tick(_:)))
        Self.set(l, rate)
        l.add(to: .main, forMode: .common)
        return l
    }

    private static func set(_ link: CADisplayLink, _ rate: Float) {
        let range = CAFrameRateRange(minimum: rate, maximum: rate, preferred: rate)
        if link.preferredFrameRateRange != range { link.preferredFrameRateRange = range }
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard let (display, found) = displays.first(where: { $0.value.link === link || $0.value.next === link }) else { return }
        var d = found
        let ofNext = d.next === link
        // The picture shows at the next refresh, whatever the link's rate. Its target timestamp lies one period of the
        // link ahead, so with the rate the light would jump by the difference.
        let time = link.timestamp + link.duration
        let draws = d.handover.tick(at: time, ofNext: ofNext)
        if ofNext {
            d.link?.invalidate()
            d.link = link
            d.next = nil
        }
        displays[display] = d
        guard draws else { return }
        last = max(last, time)
        var drawn = 0
        // One commit for all of them.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for m in all where m.wantedRate(at: time, pace: pace) > 0 && m.visibleScreen?.displayNumber == display {
            m.draw(at: time, frame: 1 / Double(max(1, d.handover.drawRate)))
            drawn += 1
        }
        CATransaction.commit()
        if drawn > 0 { onTick?(display, time, drawn) }
        look(atPicture: true)
    }

    // MARK: pictures

    private struct Key: Hashable { var pose: SIMD4<Double>, pixels: Int, ink: SIMD4<Double>, soft: Double }
    private var images: [Key: CGImage] = [:]

    /// Marks of one size and colour share the picture of the moment, and a turning comet repeats its pictures every round.
    func image(_ pose: RingPose, pixels: Int, ink: SIMD4<Double>, soft: Double) -> CGImage? {
        let key = Key(pose: pose.v, pixels: pixels, ink: ink, soft: soft)
        if let i = images[key] { return i }
        let i = RingArt.image(pose, pixels: pixels, ink: ink, soft: soft)
        if images.count >= 600 { images.removeAll(keepingCapacity: true) }
        images[key] = i
        return i
    }

    /// The comet's phase within its round, on a grid fine enough that nobody sees it (a fifth of a device pixel at
    /// 17 pt): the same moments, and so the same pictures, come back every round.
    static func grid(_ phase: Double) -> Double {
        let k = (phase * 360).rounded()
        return (k - 360 * (k / 360).rounded(.down)) / 360
    }
}

extension NSScreen {
    var displayNumber: CGDirectDisplayID? { deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID }
}
