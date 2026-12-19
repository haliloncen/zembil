import AppKit
import QuartzCore

/// Where a strolling creature is drawn: its own click-through window along the menu bar, shown only while it is out, and its
/// own display link (30 steps a second walking, 60 for jumps and flight, nothing drawn while the housing hides it). Between
/// outings there is no window on screen and nothing ticks.
@MainActor
final class StrollStage {
    struct Home: Equatable {
        /// The body's origin (the middle of the edge it lives on), AppKit global.
        var point: CGPoint
        /// Points per unit.
        var scale: CGFloat
        var screen: CGRect
    }

    /// Asked every step: true when it must go home at once (the pointer comes, a menu opens).
    var shouldHurry: (() -> Bool)?
    /// It is home: the pose it came back in and the steps it drew.
    var onHome: ((MascotPose, Int) -> Void)?
    var onLog: ((String) -> Void)?
    /// Time runs this many times faster (demo).
    var speed = 1.0

    private(set) var body: (any StrollBody)?
    private(set) var home: Home?
    private(set) var kind: MascotKind = .cat
    /// Steps drawn in this outing and in all of them, and ticks without drawing.
    private(set) var drawn = 0
    private(set) var drawnTotal = 0
    private(set) var silent = 0
    var isOut: Bool { body != nil }
    var doing: String { body?.doing ?? "home" }
    // l10n-scan: off (window state for ctl, not UI)
    var windowInfo: String { "#\(panel.windowNumber) \(panel.frame) visible \(panel.isVisible) clickThrough \(panel.ignoresMouseEvents)" }
    // l10n-scan: on

    private let panel = IslandPanel()
    private let host = StrollHost()
    private var art: MascotArt?
    private var look = MascotLook()
    private var link: CADisplayLink?
    private var lastStep: CFTimeInterval = 0
    private var rate = 0
    private var wasDrawn = true
    private var doingBefore = ""
    private var closing: Task<Void, Never>?
    private var began: CFTimeInterval = 0

    init() {
        panel.ignoresMouseEvents = true
        panel.setAccessibilityElement(false)
        panel.contentView = host
    }

    /// Sends it out on `outing`, starting exactly in `pose` where the creature at home is. Its window lies over the island's.
    @discardableResult
    func leave(_ kind: MascotKind, outing: StrollOuting, pose: MascotPose, look: MascotLook, home: Home, track: StrollTrack, island: NSWindow, seed: UInt64) -> Bool {
        guard body == nil, var b = StrollCast.body(kind, pose: pose, track: track, seed: seed) else { return false }
        closing?.cancel()
        closing = nil
        self.home = home
        self.kind = kind
        self.look = look
        let s = home.scale
        // From one end of its stretch to the other, from the top of the screen to as deep as it may go.
        var frame = CGRect(x: home.point.x + (track.left - 40) * s, y: home.point.y - (track.depth + 12) * s, width: (track.right - track.left + 80) * s, height: 0)
        frame.size.height = home.screen.maxY - frame.minY
        frame = frame.intersection(home.screen)
        guard !frame.isEmpty else { return false }
        panel.level = island.level
        panel.setFrame(frame, display: false)
        host.frame = CGRect(origin: .zero, size: frame.size)

        art?.root.removeFromSuperlayer()
        let backing = NSScreen.screens.first { $0.frame.contains(home.point) }?.backingScaleFactor ?? 2
        let o = CGPoint(x: home.point.x - frame.minX, y: frame.maxY - home.point.y - (kind == .cat ? 0 : PlayCast.edge(kind) * s))
        let a = StrollSheet.art(kind, unit: s, origin: o, backing: backing)
        host.layer?.addSublayer(a.root)
        art = a
        b.begin(outing)
        body = b
        drawn = 0
        silent = 0
        draw()
        panel.order(.above, relativeTo: island.windowNumber)
        onLog?("stroll: \(kind.rawValue) sets out on \(outing.name)\(outing.rare ? " (rare)" : "")")
        lastStep = CACurrentMediaTime()
        began = lastStep
        let l = host.displayLink(target: self, selector: #selector(tick(_:)))
        link = l
        setRate(b.rate)
        l.add(to: .main, forMode: .common)
        return true
    }

    /// Home now, by its own quickest way.
    func callBack() {
        guard var b = body, !b.hurrying else { return }
        b.comeHome(hurry: true)
        body = b
        onLog?("stroll: called back while \(b.doing)")
    }

    /// Stops at once without a way back (the creature itself is gone).
    func end() {
        link?.invalidate()
        link = nil
        body = nil
        panel.orderOut(nil)
        art?.root.removeFromSuperlayer()
        art = nil
    }

    private func setRate(_ r: Int) {
        let want = max(30, r)
        guard want != rate else { return }
        rate = want
        link?.preferredFrameRateRange = CAFrameRateRange(minimum: Float(want), maximum: Float(want), preferred: Float(want))
    }

    @objc private func tick(_ l: CADisplayLink) {
        guard var b = body else { return }
        let dt = min(0.05, max(0, l.targetTimestamp - lastStep)) * speed
        lastStep = l.targetTimestamp
        if !b.hurrying, shouldHurry?() == true {
            onLog?("stroll: hurries home from \(b.doing)")
            b.comeHome(hurry: true)
        }
        var left = dt
        // Fast demo time: several small steps, never one big one.
        while left > 1e-6 { let h = min(left, 0.05); b.step(h); left -= h }
        body = b
        setRate(b.rate)
        // While the housing hides it, one last picture and then nothing.
        if b.rate > 0 || wasDrawn { draw(); drawn += 1; drawnTotal += 1; wasDrawn = b.rate > 0 } else { silent += 1 }
        if b.doing != doingBefore { doingBefore = b.doing; if !b.isHome { onLog?("stroll: \(b.doing)") } }
        if b.isHome { finish(b) } else if CACurrentMediaTime() - began > 45 {
            // Never more than this, whatever went wrong: home as it is.
            onLog?("stroll: too long, home at once")
            var pose = b.pose
            pose[.x] = 0
            finish(b, pose: pose)
        }
    }

    private func draw() {
        guard let body, let art else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        StrollSheet.paint(art, body, look)
        CATransaction.commit()
    }

    private func finish(_ b: any StrollBody, pose: MascotPose? = nil) {
        link?.invalidate()
        link = nil
        body = nil
        onLog?("stroll: home after \(drawn) drawn steps, \(silent) unseen")
        onHome?(pose ?? b.pose, drawn)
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

/// Hosts the drawing: y down like the creature's own view, and never hit.
private final class StrollHost: NSView {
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

/// When a stroll must end at once. Pure; AppKit global coordinates.
enum StrollGuard {
    /// The pointer comes this close to the bar's lower edge from below…
    static let bar: CGFloat = 110
    /// …anywhere above the stretch or this far beside it; or this close to the creature itself.
    static let beside: CGFloat = 260
    static let creature: CGFloat = 130
    /// Inside the open panel, which drops right below the bar, the pointer counts as near the bar only this close to it: one
    /// who works in the panel is not about to click the bar (2026-12-18: with the panel no longer keeping ear creatures home,
    /// the pointer at work in it would have been the next thing to). A pointer on its way up to the bar passes this strip.
    static let inPanel: CGFloat = 28
    /// …and near the creature walking above it only this close.
    static let creatureInPanel: CGFloat = 60

    /// The pointer works in the open `panel`, well below the bar.
    static func inPanel(_ p: CGPoint, panel: CGRect?, barBottom: CGFloat) -> Bool {
        guard let panel, panel.contains(p) else { return false }
        return barBottom - p.y >= inPanel
    }

    /// - Parameters:
    ///   - barBottom: y of the menu bar's lower edge
    ///   - span: the stretch it strolls along (x)
    ///   - panel: the open panel, if any
    static func hurry(pointer p: CGPoint, creature c: CGPoint, barBottom: CGFloat, span: ClosedRange<CGFloat>, panel: CGRect? = nil) -> Bool {
        if inPanel(p, panel: panel, barBottom: barBottom) { return hypot(p.x - c.x, p.y - c.y) < creatureInPanel }
        if hypot(p.x - c.x, p.y - c.y) < creature { return true }
        return p.y > barBottom - bar && p.x > span.lowerBound - beside && p.x < span.upperBound + beside
    }
}
