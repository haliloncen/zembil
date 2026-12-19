import AppKit
import QuartzCore

/// The one place where a creature is away from home. It owns the larger click-through window around the home, the drawing
/// that goes out, its clock while it is out, and the way back: `leave`, `callBack` (at once, by its own means), `moveHome`
/// when the island moves meanwhile, and `onHome` when it is back. Plays use it now; a stroll along the menu bar is one more
/// `PlayBody` that leaves through here.
///
/// Nothing runs while nobody is out: no window on screen, no display link.
@MainActor
final class MascotOuting {
    /// Where it lives, on the screen it lives on.
    struct Home: Equatable {
        /// The body's origin (the middle of where it rests on its edge), AppKit global.
        var point: CGPoint
        /// Points per unit.
        var scale: CGFloat
        /// The screen, to keep the window on it.
        var screen: CGRect
    }

    /// The pointer, AppKit global.
    var pointer: () -> CGPoint = { NSEvent.mouseLocation }
    /// It is home: whether the move caught the pointer, and the pose it came back in.
    var onHome: ((_ caught: Bool, _ pose: MascotPose) -> Void)?
    var onLog: ((String) -> Void)?

    private(set) var body: (any PlayBody)?
    private(set) var home: Home?
    /// Steps drawn so far, for the measurements.
    private(set) var steps = 0
    var isOut: Bool { body != nil }
    var doing: String { body?.doing ?? "home" }
    // l10n-scan: off (window state for ctl, not UI)
    var windowInfo: String { "\(panel.frame) visible \(panel.isVisible) clickThrough \(panel.ignoresMouseEvents)" }
    // l10n-scan: on

    private let panel = IslandPanel()
    private let host = StageView()
    private var art: MascotArt?
    private var look = MascotLook()
    private var link: CADisplayLink?
    private var lastStep: CFTimeInterval = 0
    /// Where the window's origin is in units from home, and the body's home in its own units.
    private var origin = CGPoint.zero
    private var last: (p: CGPoint, t: CFTimeInterval)?
    private var velocity = CGPoint.zero
    private var closing: Task<Void, Never>?
    private var doingBefore = ""

    /// Room around home in units: as far as a move may go, and the creature's own size.
    static let room = CGSize(width: PlayBrain.Limits.reach + 70, height: PlayBrain.Limits.reach + 60)

    init() {
        panel.ignoresMouseEvents = true
        panel.setAccessibilityElement(false)
        panel.contentView = host
    }

    /// Sends it out to do `move`. It starts in `pose`, exactly where the creature at home is. `above`: its window lies over
    /// the island's (it sits on the black), else under it (what goes up behind the edge is covered).
    @discardableResult
    /// `lifted`: units it is pulled up behind its edge right now.
    func leave(_ kind: MascotKind, move: PlayMove, pose: MascotPose, look: MascotLook, home: Home, lifted: CGFloat = 0, island: NSWindow, above: Bool, seed: UInt64) -> Bool {
        guard body == nil else { return false }
        guard var b = PlayCast.body(kind, pose: pose, seed: seed) else { return false }
        if var bat = b as? BatPlayer {
            bat.start(lifted: lifted)
            b = bat
        }
        closing?.cancel()
        closing = nil
        self.home = home
        self.look = look
        let s = home.scale, room = Self.room
        var frame = CGRect(x: home.point.x - room.width * s, y: home.point.y - room.height * s, width: 2 * room.width * s, height: 0)
        frame.size.height = home.screen.maxY - frame.minY
        frame = frame.intersection(home.screen)
        guard !frame.isEmpty else { return false }
        origin = CGPoint(x: (frame.minX - home.point.x) / s, y: (home.point.y - frame.maxY) / s)
        panel.level = island.level
        panel.setFrame(frame, display: false)
        host.frame = CGRect(origin: .zero, size: frame.size)

        art?.root.removeFromSuperlayer()
        let backing = NSScreen.screens.first { $0.frame.contains(home.point) }?.backingScaleFactor ?? 2
        let a = PlayCast.art(kind, unit: s, origin: CGPoint(x: -origin.x * s, y: -origin.y * s), backing: backing)
        host.layer?.addSublayer(a.root)
        art = a

        last = nil
        velocity = .zero
        b.begin(move, sample())
        body = b
        draw()
        panel.order(above ? .above : .below, relativeTo: island.windowNumber)
        onLog?("outing: \(kind.rawValue) leaves for \(move.name)")
        lastStep = CACurrentMediaTime()
        let l = host.displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
        l.add(to: .main, forMode: .common)
        link = l
        return true
    }

    /// Home now, by its own means and in a hurry: something more important is waiting.
    func callBack() {
        guard body != nil else { return }
        body?.comeHome(hurry: true)
        onLog?("outing: called back while \(doing)")
    }

    /// The island moved its home meanwhile; it goes back to the new one.
    func moveHome(_ new: Home) {
        guard let old = home, body != nil, new.point != old.point else { return }
        body?.home = CGPoint(x: (new.point.x - old.point.x) / old.scale, y: (old.point.y - new.point.y) / old.scale)
    }

    /// Stops at once without a way back (the creature itself is gone).
    func end() {
        link?.invalidate()
        link = nil
        body = nil
        panel.orderOut(nil)
    }

    // MARK: time

    /// The pointer in the body's units, and how fast it goes.
    private func sample() -> PlayPointer {
        guard let home else { return PlayPointer(p: .zero) }
        let g = pointer(), now = CACurrentMediaTime()
        let p = CGPoint(x: (g.x - home.point.x) / home.scale, y: (home.point.y - g.y) / home.scale)
        if let last, now - last.t > 1e-3 {
            let v = (p - last.p) * CGFloat(1 / (now - last.t))
            // A little smoothing: the system reports the pointer in steps.
            velocity = velocity * 0.4 + v * 0.6
        }
        if last.map({ now - $0.t > 0.004 }) ?? true { last = (p, now) }
        return PlayPointer(p: p, v: velocity)
    }

    @objc private func tick(_ l: CADisplayLink) {
        guard var b = body else { return }
        let dt = min(0.05, max(0, l.targetTimestamp - lastStep))
        lastStep = l.targetTimestamp
        b.step(dt, sample())
        body = b
        draw()
        steps += 1
        if b.doing != doingBefore { doingBefore = b.doing; if !b.isHome { onLog?("outing: \(b.doing)") } }
        if b.isHome { finish(b) }
    }

    private func draw() {
        guard let body else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let art { PlayCast.draw(body, art, look) }
        CATransaction.commit()
    }

    private func finish(_ b: any PlayBody) {
        link?.invalidate()
        link = nil
        body = nil
        onLog?("outing: home\(b.caught ? ", caught it" : "")")
        onHome?(b.caught, b.pose)
        // The creature at home draws itself in this same turn; the window goes a moment later, so that there is no gap.
        closing = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(40))
            guard !Task.isCancelled, let self, self.body == nil else { return }
            self.panel.orderOut(nil)
            self.art?.root.removeFromSuperlayer()
            self.art = nil
        }
    }
}

/// Hosts the drawing that is out: y down, like the creature's own view, and never hit.
private final class StageView: NSView {
    init() {
        super.init(frame: .zero)
        let l = CALayer()
        l.isGeometryFlipped = true
        l.masksToBounds = true
        layer = l
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
