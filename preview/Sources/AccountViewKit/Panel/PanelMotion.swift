import AppKit

/// The spring a menu bar panel moves on: a card that opens, what lies under it, a page that turns, the panel's own edge.
enum PanelSpring {
    static let damping: CGFloat = 24, stiffness: CGFloat = 260
    private static let decay = damping / 2, turn = sqrt(stiffness - damping * damping / 4)

    /// How much of the way is still to go `t` seconds after the start: 1 at first, 0 at rest, a little under 0 while it
    /// swings past its place; `swings` false: the same spring held back until it no longer does.
    static func left(after t: CFTimeInterval, swings: Bool = true) -> CGFloat {
        guard t > 0 else { return 1 }
        let t = CGFloat(t)
        guard swings else { return exp(-sqrt(stiffness) * t) * (1 + sqrt(stiffness) * t) }
        return exp(-decay * t) * (cos(turn * t) + decay / turn * sin(turn * t))
    }

    /// When what goes this far stays within a quarter of a point of its place (either way).
    static func duration(_ distance: CGFloat) -> CFTimeInterval {
        CFTimeInterval(log(max(1, 4 * abs(distance) * hypot(1, decay / turn))) / decay)
    }

    /// How far it swings past its place, as a part of the way.
    static let overshoot = exp(-decay * .pi / turn)
}

/// Everything that moves in a panel that hangs from the menu bar, the window's bottom edge included, on one spring and one
/// clock (fix/panel-motion, the owner's ask: the cards opened smoothly and the panel around them jumped to its height).
///
/// The edge is the window's own, so its glass, its round clip and the window server's shadow follow it, and a click under
/// it goes to what lies there. A window's edge only this process can move, once per frame of the display. Parts that Core
/// Animation moved would run on its own clock, a frame ahead or behind: at full speed more than ten points between the edge
/// and the foot of the page. So each frame places the parts and the edge together, in one transaction, where they are at
/// that frame's time, by the same whole number of points (a window takes no others): a frame that comes late is late for
/// all of them. The parts are where they show, for a click and for AppKit too, which draws no text of a view whose place
/// lies outside the window.
@MainActor
public final class PanelMotion: NSObject {
    /// One part on its way: where it is by how much of the way is left.
    private struct Way {
        /// Held until it is there, so that its address is nobody else's meanwhile.
        var who: AnyObject
        var start: CFTimeInterval, end: CFTimeInterval
        /// How far it goes in all, and how much of that was left when it set out (the last time).
        var distance: CGFloat, share: CGFloat = 1
        var swings: Bool
        var place: (CGFloat) -> Void
        /// Where a view placed by `place(_:at:_:)` goes.
        var origin: CGPoint?
        var whenThere: (() -> Void)?

        init(who: AnyObject, start: CFTimeInterval, distance: CGFloat, swings: Bool, place: @escaping (CGFloat) -> Void) {
            (self.who, self.start, self.distance, self.swings, self.place) = (who, start, distance, swings, place)
            end = start + PanelSpring.duration(distance)
        }

        func left(at time: CFTimeInterval) -> CGFloat { time >= end ? 0 : share * PanelSpring.left(after: time - start, swings: swings) }

        /// Sets out again from where it shows (a whole number of points from its place).
        mutating func setOut(at time: CFTimeInterval) {
            guard start < time, time < end, distance != 0 else { return }
            share = (distance * left(at: time)).rounded() / distance
            start = time
            end = time + PanelSpring.duration(distance * share)
        }
    }

    /// How a new place, or a new height, is reached.
    public enum Pace: Equatable, Sendable {
        case atOnce
        /// The page's parts, which move by as much as the page grows or shrinks: also past what the screen has room for, so
        /// the edge stops there as the page goes on.
        case parts
        /// Two pages that slide past each other, their own parts standing still: only what shows of them counts, and nothing
        /// swings past its place (the edge would come up to the page's foot and go down again).
        case pages
    }

    /// The panel's content view: its window's edge moves, its display's frames count.
    private weak var view: NSView?
    private var ways: [ObjectIdentifier: Way] = [:]
    private var edge: Way?
    /// While the edge moves: the height the window will have, the tallest it gets on the way, and the tallest its page does.
    /// The page is laid out for the first from the start; a scroll view as tall as the second, its page as the third,
    /// neither shows a scroller nor scrolls because the edge has not come by yet.
    public private(set) var height: (target: CGFloat, room: CGFloat, page: CGFloat)?
    /// How tall the page shows, past the window's edge too where the screen has no more room.
    private var page: CGFloat = 0
    /// The page shows this tall now, on its way to another height.
    public var onPageHeight: ((CGFloat) -> Void)?
    /// The window's edge is being set for a frame: a layout that comes now is the edge's alone.
    public private(set) var isStepping = false
    public var isMoving: Bool { edge != nil || !ways.isEmpty }
    /// The time everything stands at, by `clock` and the display's frames: what starts between two frames starts together.
    private var time: CFTimeInterval = 0
    private var link: CADisplayLink?
    private var deadline: Timer?
    /// Tests turn this off and give the frames themselves (`step`); with it on nothing moves in a window that is not shown,
    /// where the display has no frames to give.
    var followsDisplay = true
    var clock: () -> CFTimeInterval = CACurrentMediaTime

    public init(view: NSView) { self.view = view }

    // MARK: parts

    /// Gives a part its place: on the spring from where it stands, or at once. One that is new to the page stands there at
    /// once, one already on its way there goes on, and one that gets another width (its text changed) moves up or down only.
    public func place(_ part: NSView, at frame: CGRect, _ pace: Pace) {
        let pace = part.frame == .zero ? .atOnce : pace
        if part.frame.width != frame.width { part.setFrameOrigin(CGPoint(x: frame.minX, y: part.frame.minY)) }
        if part.frame.size != frame.size { part.setFrameSize(frame.size) }
        let id = ObjectIdentifier(part), to = frame.origin, from = part.frame.origin
        guard (ways[id]?.origin ?? from) != to else { return }
        go(part, distance: hypot(to.x - from.x, to.y - from.y), pace) { [weak part] left in
            part?.setFrameOrigin(CGPoint(x: to.x + ((from.x - to.x) * left).rounded(), y: to.y + ((from.y - to.y) * left).rounded()))
        }
        ways[id]?.origin = to
    }

    /// Hidden parts let go of their places: one that shows again stands at its new place at once, it does not come from where
    /// it was long ago.
    public func forgetHidden(in page: NSView) {
        for part in page.subviews where part.isHidden && part.frame != .zero { place(part, at: .zero, .atOnce) }
    }

    /// A part that comes to the page fades in from nothing once the others have made most of its room: before that its words
    /// would lie over theirs. `instead`: it takes the place of one that went, and begins at once.
    public static func fadeIn(_ part: NSView, instead: Bool = false) {
        guard let layer = part.layer else { return }
        let a = CAKeyframeAnimation(keyPath: "opacity")
        a.values = instead ? [0, 1] : [0, 0, 1]
        a.keyTimes = instead ? [0, 1] : [0, 0.4, 1]
        a.duration = instead ? 0.22 : 0.32
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: instead ? 1 : 2)
        layer.add(a, forKey: "opacity")
    }

    /// Anything else that moves with the parts (a plate that grows): `place` is told how much of the way is left, from 1 to
    /// 0; at once 0.
    public func go(_ who: AnyObject, distance: CGFloat, _ pace: Pace, place: @escaping (CGFloat) -> Void) {
        let id = ObjectIdentifier(who)
        guard pace != .atOnce, canMove, distance != 0 else {
            stop(who)
            return place(0)
        }
        begin()
        ways[id] = Way(who: who, start: time, distance: distance, swings: pace == .parts, place: place)
        wait()
    }

    /// The height of something inside a part (its plate, its list), whose top may be on its way at the same time: rounded with
    /// the top, so that what lies under it is never a point nearer or farther. `place` is told the height that shows, nil when
    /// it is the whole one.
    ///
    /// What is on its way already sets out again with it, from where it shows: a top that slows down on an earlier start and
    /// a height that only begins would let go of what lies under them (a card opened while the one above it still closes).
    public func grow(_ who: AnyObject, in part: NSView, from: CGFloat, to: CGFloat, _ pace: Pace, place: @escaping (CGFloat?) -> Void) {
        if pace == .parts, canMove, from != to {
            for (id, way) in ways where way.swings { ways[id]?.setOut(at: time) }
            if edge?.swings == true { edge?.setOut(at: time) }
        }
        let rise = ways[ObjectIdentifier(part)]?.origin.map { part.frame.minY - $0.y } ?? 0
        go(who, distance: from - to, pace) { left in
            place(left == 0 ? nil : to + ((rise + from - to) * left).rounded() - (rise * left).rounded())
        }
        // Until the first frame it is as tall as it was, for a layout and a click that come before it too.
        if ways[ObjectIdentifier(who)] != nil { place(from) }
    }

    /// Runs `body` when the part has come to its place: now if it stands. Forgotten when the part is sent elsewhere first.
    public func whenThere(_ who: AnyObject, _ body: @escaping () -> Void) {
        let id = ObjectIdentifier(who)
        if ways[id] == nil { body() } else { ways[id]?.whenThere = body }
    }

    /// Lets go of a part where it is (a card the pointer takes).
    public func stop(_ who: AnyObject) {
        ways[ObjectIdentifier(who)] = nil
        restIfStill()
    }

    // MARK: the edge

    /// The panel opens at once, its page this tall, also where the screen has room for less: the edge's next way starts from
    /// here, not from the page the panel closed on.
    public func stands(at height: CGFloat) { page = height }

    /// Sends the window's bottom edge to a new height, its top staying where it is; at most to `limit`, what the screen has
    /// room for.
    public func setHeight(_ height: CGFloat, limit: CGFloat, _ pace: Pace) {
        guard let view, let window = view.window else { return }
        let shown = window.frame.height
        let from = pace == .parts && abs(min(page, limit) - shown) < 1 ? page : shown
        let to = pace == .pages ? min(height, limit) : height
        guard pace != .atOnce, canMove, from != to else {
            edgeStands()
            page = height
            return resize(min(height, limit))
        }
        begin()
        let tallest = max(from, to) + (pace == .parts ? ceil(abs(to - from) * PanelSpring.overshoot) : 0)
        self.height = (min(to, limit), min(tallest, limit), tallest)
        edge = Way(who: self, start: time, distance: to - from, swings: pace == .parts, place: { [weak self] left in
            guard let self else { return }
            self.page = left == 0 ? height : to + ((from - to) * left).rounded()
            self.resize(min(self.page, limit))
            self.onPageHeight?(self.page)
        })
        view.needsLayout = true
        wait()
    }

    private func resize(_ height: CGFloat) {
        guard let window = view?.window, abs(height - window.frame.height) > 0.5 else { return }
        window.setFrame(NSRect(x: window.frame.minX, y: window.frame.maxY - height, width: window.frame.width, height: height), display: true, animate: false)
    }

    private func edgeStands() {
        guard edge != nil else { return }
        edge = nil
        height = nil
        // The page takes its place in the window as it stands from now on.
        view?.needsLayout = true
        restIfStill()
    }

    // MARK: the clock

    private var canMove: Bool { !followsDisplay || view?.window.map { $0.isVisible && $0.screen != nil } == true }

    /// The clock starts with the first part that moves.
    private func begin() {
        if !isMoving { time = clock() }
        guard followsDisplay, link == nil, let l = view?.displayLink(target: self, selector: #selector(frame)) else { return }
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        // Common modes: also while a card is carried or the page scrolled.
        l.add(to: .main, forMode: .common)
        link = l
    }

    /// The display may give no frames (asleep): everything is in its place soon after it should be, all the same.
    private func wait() {
        guard followsDisplay else { return }
        deadline?.invalidate()
        let last = max(edge?.end ?? 0, ways.values.map(\.end).max() ?? 0)
        let t = Timer(timeInterval: last - time + 0.25, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.finish() } }
        RunLoop.main.add(t, forMode: .common)
        deadline = t
    }

    @objc private func frame(_ link: CADisplayLink) { step(at: link.targetTimestamp) }

    /// One frame: everything where it is at `moment`.
    func step(at moment: CFTimeInterval) {
        guard isMoving else { return }
        // What changed on the page meanwhile is laid out first; then only what moves is.
        view?.layoutSubtreeIfNeeded()
        time = max(time, moment)
        var there: [() -> Void] = []
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (id, way) in ways {
            if time >= way.end {
                ways[id] = nil
                if let done = way.whenThere { there.append(done) }
            }
            way.place(way.left(at: time))
        }
        if let edge {
            isStepping = true
            edge.place(edge.left(at: time))
            isStepping = false
            if time >= edge.end { edgeStands() }
        }
        CATransaction.commit()
        restIfStill()
        there.forEach { $0() }
    }

    /// Nothing asks for a frame, and no timer waits, once the last part stands.
    private func restIfStill() {
        guard !isMoving else { return }
        link?.invalidate()
        link = nil
        deadline?.invalidate()
        deadline = nil
    }

    /// For tests and the demo: a display link or a timer is alive.
    public var isRunning: Bool { link != nil || deadline != nil }

    /// Everything to its place at once (the panel closed).
    public func finish() { step(at: .infinity) }
}
