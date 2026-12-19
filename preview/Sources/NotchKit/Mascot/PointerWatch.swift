import AppKit

/// The one watcher of the pointer at the notch. The perch watch, the game and the strolls all hear it from here, so however
/// many of them care, the pointer costs what one of them did.
///
/// Being woken for every movement on every screen costs far more than handling it. So while the pointer rests there is one
/// global monitor for its first movement and nothing else; once it sets off, the monitor goes and `follow` looks where it is,
/// as often as the most eager listener asks for at that distance; 0.2 s after it rests the monitor comes back. Without
/// listeners nothing is installed at all.
@MainActor
final class PointerWatch {
    struct Listener {
        /// Seconds until the next look at a moving pointer at `p` (AppKit global); the shortest of all listeners wins.
        var pause: (CGPoint) -> Double
        /// The pointer is at `p` (AppKit global): its first movement, and every look that finds it moved.
        var moved: (CGPoint) -> Void
    }

    /// False: no event monitors; `setOff` and `follow` are called by hand (tests).
    var listening = true
    /// Where the pointer is; the tests put their own in.
    var locate: () -> CGPoint = { NSEvent.mouseLocation }
    /// A pointer the demo pretends, seen exactly the way the real one is (`pretend(_:)`); nil: the real one.
    private(set) var pretended: CGPoint?
    /// Where the pointer is now, pretended or real.
    func current() -> CGPoint { pretended ?? locate() }

    /// How often the first movement woke it, how often it looked, and how many movements it was told of, for the demo's log
    /// and the tests.
    private(set) var wakes = 0
    private(set) var looks = 0
    private(set) var told = 0
    var isFollowing: Bool { following != nil }
    var names: [String] { listeners.map(\.name) }
    /// Monitors for movements installed right now: the global one waits only while the pointer rests.
    var monitors: (global: Int, local: Int) { (globalMonitor == nil ? 0 : 1, localMonitor == nil ? 0 : 1) }

    private var listeners: [(name: String, listener: Listener)] = []
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var following: Task<Void, Never>?

    /// A pointer that has not moved for this long is at rest.
    static let rest = 0.2
    /// Never slower than this while it moves, never quicker than a frame.
    nonisolated static let slowest = 0.25
    nonisolated static let quickest = 1.0 / 60
    static let movements: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged]

    /// Starts telling `name`, or tells it differently from now on.
    func add(_ name: String, pause: @escaping (CGPoint) -> Double, moved: @escaping (CGPoint) -> Void) {
        let l = Listener(pause: pause, moved: moved)
        if let i = listeners.firstIndex(where: { $0.name == name }) { listeners[i].listener = l } else { listeners.append((name, l)) }
        install()
    }

    func remove(_ name: String) {
        guard let i = listeners.firstIndex(where: { $0.name == name }) else { return }
        listeners.remove(at: i)
        if listeners.isEmpty { uninstall() }
    }

    func has(_ name: String) -> Bool { listeners.contains { $0.name == name } }

    private func install() {
        guard listening else { return }
        // The island's own windows take some movements themselves; the global monitor does not hear those.
        if localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: Self.movements) { [weak self] e in MainActor.assumeIsolated { self?.setOff() }; return e }
        }
        if following == nil { waitForFirstMovement() }
    }

    private func uninstall() {
        following?.cancel()
        following = nil
        if let m = globalMonitor { NSEvent.removeMonitor(m); globalMonitor = nil }
        if let m = localMonitor { NSEvent.removeMonitor(m); localMonitor = nil }
    }

    private func waitForFirstMovement() {
        guard listening, globalMonitor == nil, !listeners.isEmpty else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: Self.movements) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.wakes += 1
                self?.setOff()
            }
        }
    }

    /// The pointer has started to move (the monitor, our own windows, a pretended pointer).
    func setOff() {
        guard !listeners.isEmpty, following == nil else { return }
        let p = current()
        tell(p)
        follow(from: p)
    }

    /// The demo's pointer moves to `p`, nil: the real one again. It reaches the listeners the way a real movement would: the
    /// first one wakes the watch as the monitor does, the rest only through its looks.
    func pretend(_ p: CGPoint?) {
        guard p != pretended else { return }
        pretended = p
        guard p != nil, following == nil, !listeners.isEmpty else { return }
        wakes += 1
        setOff()
    }

    /// The monitor's first movement, for a pointer the demo moves without events.
    func wakeForTesting() {
        guard following == nil, !listeners.isEmpty else { return }
        wakes += 1
        setOff()
    }

    /// Looks where the pointer is until it rests, then waits for its next movement. Switching the monitor costs as much as
    /// several looks, hence once per journey and not once per look.
    func follow() { follow(from: current()) }

    /// `from`: where the pointer was last told to be; whatever it does after that is seen.
    private func follow(from first: CGPoint) {
        guard !listeners.isEmpty, following == nil else { return }
        if let m = globalMonitor { NSEvent.removeMonitor(m); globalMonitor = nil }
        following = Task { @MainActor [weak self] in
            var last = first, still = 0.0
            while still < Self.rest {
                guard let pause = self?.pause(at: last) else { return }
                try? await Task.sleep(for: .seconds(pause), tolerance: .seconds(pause / 5))
                guard !Task.isCancelled, let self else { return }
                let now = current()
                looks += 1
                if now == last { still += pause; continue }
                still = 0
                last = now
                tell(now)
            }
            guard let self, !Task.isCancelled else { return }
            following = nil
            waitForFirstMovement()
            // It may have set off again just before the monitor was there.
            if current() != last { setOff() }
        }
    }

    /// Stops looking now (nobody may need it any more, or the pointer is pretended).
    func stopFollowing() {
        guard following != nil else { return }
        following?.cancel()
        following = nil
        if !listeners.isEmpty { waitForFirstMovement() }
    }

    private func pause(at p: CGPoint) -> Double {
        let wanted = listeners.map { $0.listener.pause(p) }.min() ?? Self.slowest
        return min(Self.slowest, max(Self.quickest, wanted))
    }

    private func tell(_ p: CGPoint) {
        told += 1
        for l in listeners { l.listener.moved(p) }
    }
}
