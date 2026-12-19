import AppKit

/// Keeps a mascot that hangs below the notch out of the way. It pulls itself up when the body panel opens and when a window's
/// buttons lie under it; then it comes down at another spot of the edge or stays up. The pointer never sends it up: it hangs
/// on, so that it can be seen and teased into a game (owner, 2026-12-18: the bat was the only creature that fled), and its
/// window lets every click through anyway.
///
/// Event driven: the pointer as `PointerWatch` reports it (shared with the game and the strolls), app and space switches, and
/// one look at the windows below before every gesture. Nothing runs while the pointer rests.
@MainActor
final class PerchWatch {
    /// It should be up in the notch (`away`), or hang at this spot along the edge.
    var onChange: ((_ away: Bool, _ spot: CGFloat) -> Void)?
    /// The pointer moves in the neighbourhood.
    var onPointer: ((CGPoint) -> Void)?
    /// The middle of the island's lower edge, AppKit global; nil: nothing hangs there.
    var edge: (() -> CGPoint?)?

    private(set) var spot: CGFloat = 0
    private(set) var away = false
    private(set) var isRunning = false
    /// For the demo's log and the tests.
    private(set) var reason = ""
    private(set) var pointerEvents = 0

    /// The body panel covers the place.
    var panelOpen = false { didSet {
        guard panelOpen != oldValue else { return }
        if !panelOpen { look() }
        apply()
    } }

    /// The creature's menu is open: the pointer goes down to it right past the bat, which stays to hear what is chosen (a
    /// stroll asked for from the menu could not start from up in the notch). When it closes, the pointer counts again.
    var menuOpen = false { didSet {
        guard menuOpen != oldValue, isRunning else { return }
        if !menuOpen { apply() }
    } }

    /// The pointer as everybody at the notch sees it; the island gives it the shared one.
    var pointerWatch = PointerWatch()
    private var listening = false
    private var tokens: [NSObjectProtocol] = []
    private var blocked = false
    private var wanted: CGFloat = 0
    private var step: Task<Void, Never>?
    private var lastLook: CFTimeInterval = 0
    private var lastEdge: CGPoint?

    /// How far around the notch the eyes notice the pointer.
    private static let interest: CGFloat = 280

    /// `listening: false` leaves out the event monitors and observers (tests).
    func start(listening: Bool = true) {
        guard !isRunning else { return }
        isRunning = true
        self.listening = listening
        if listening { listen() } else { pointerWatch.listening = false }
        pointerWatch.add("perch", pause: { [weak self] p in self?.pause(at: p) ?? PerchZone.slow }, moved: { [weak self] p in self?.pointerMoved(p) })
        lastEdge = edge?()
        look()
        spot = wanted
        away = blocked || panelOpen
        // l10n-scan: off (reasons for the log, not UI)
        reason = panelOpen ? "panel" : blocked ? "window buttons" : ""
        // l10n-scan: on
        onChange?(away, spot)
    }

    private func listen() {
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            tokens.append(nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.lookSoon() }
            })
        }
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        pointerWatch.remove("perch")
        tokens.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        tokens.removeAll()
        step?.cancel(); step = nil
        away = false; blocked = false
    }

    /// The island has grown or shrunk: the place is another one now, maybe right at the pointer.
    func edgeMoved() {
        guard isRunning, let now = edge?(), now != lastEdge else { return }
        lastEdge = now
        look()
        apply()
    }

    // MARK: pointer

    private var pointer: CGPoint { pointerForTesting ?? pointerWatch.current() }
    /// Where the pointer is; the tests put their own in.
    var locate: () -> CGPoint {
        get { pointerWatch.locate }
        set { pointerWatch.locate = newValue }
    }
    var isFollowing: Bool { pointerWatch.isFollowing }

    /// Looks where the pointer is until it rests (the shared watch does it for everybody).
    func follow() {
        guard isRunning else { return }
        pointerWatch.follow()
    }

    private func pause(at p: CGPoint) -> Double {
        guard !panelOpen, let edge = edge?() else { return PerchZone.slow }
        return PerchZone(edge: edge).pause(p, spot: spot)
    }

    func pointerMoved(_ p: CGPoint) {
        pointerEvents += 1
        guard isRunning, !menuOpen, let edge = edge?() else { return }
        let p = pointerForTesting ?? p
        // Nearly every movement on the screen ends here.
        guard blocked || (abs(p.y - edge.y) < Self.interest && abs(p.x - edge.x) < Self.interest) else { return }
        if blocked {
            // Windows move with the pointer: maybe the place is free now.
            if CACurrentMediaTime() - lastLook > 2 { look(); apply() }
        } else if !away {
            onPointer?(p)
        }
    }

    /// Stands in for the pointer in the demo: nothing here ever moves the real one.
    var pointerForTesting: CGPoint? { didSet { if let p = pointerForTesting ?? (oldValue != nil ? NSEvent.mouseLocation : nil) { pointerMoved(p) } } }

    // MARK: windows

    private func lookSoon() {
        Task { @MainActor [weak self] in
            // New windows take a moment to reach their place.
            try? await Task.sleep(for: .milliseconds(350))
            guard let self, isRunning else { return }
            look()
            apply()
        }
    }

    /// Looks at the windows under the edge. Called before every gesture as well.
    func look() {
        lastLook = CACurrentMediaTime()
        guard let edge = edge?(), let mainTop = mainTopForTesting ?? NSScreen.screens.first?.frame.maxY else { return }
        // It only moves over when it has to; once it is out of sight the middle comes first again.
        let free = PerchZone(edge: edge).freeSpot(windows: windowsForTesting ?? Self.windows(), mainTop: mainTop, first: away || spot == 0 ? nil : spot)
        blocked = free == nil
        wanted = free ?? spot
    }

    var windowsForTesting: [CGRect]?
    /// The top of the main display, where the windows' y is counted from. The tests put in the display their edge and
    /// windows belong to: the machine running them may have any other.
    var mainTopForTesting: CGFloat?

    /// Frames of other apps' windows, front to back, y down. Bounds need no screen recording permission.
    private static func windows() -> [CGRect] {
        let me = getpid()
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { w in
            guard let layer = w[kCGWindowLayer as String] as? Int, (0..<20).contains(layer), w[kCGWindowOwnerPID as String] as? Int32 != me,
                  (w[kCGWindowAlpha as String] as? Double ?? 1) > 0.05, let b = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b as CFDictionary), r.width > 120, r.height > 60 else { return nil }
            return r
        }
    }

    // MARK: result

    func apply() {
        guard isRunning else { return }
        // l10n-scan: off (reasons for the log, not UI)
        reason = panelOpen ? "panel" : blocked ? "window buttons" : ""
        let up = panelOpen || blocked
        if up {
            step?.cancel(); step = nil
            if !away { away = true; onChange?(true, spot) }
        } else if wanted != spot, !away {
            // Out of sight first, then down again a little to the side.
            away = true
            reason = "other spot"
        // l10n-scan: on
            onChange?(true, spot)
            step?.cancel()
            step = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { return }
                self?.step = nil
                self?.apply()
            }
        } else if away, step == nil {
            away = false
            spot = wanted
            onChange?(false, spot)
        }
    }
}
