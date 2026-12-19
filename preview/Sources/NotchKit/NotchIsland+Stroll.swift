import AppKit

/// The creature's strolls along the menu bar, wired to the island.
extension NotchIsland {
    func wireStroll() {
        stroll.onLog = { [weak self] in self?.onLog?($0) }
        stroll.blocks = { [weak self] in self?.strollBlocks() ?? (busy: true, panel: false, hidden: true) }
        stroll.place = { [weak self] in self?.strollPlace() }
        stroll.panelArea = { [weak self] in
            guard let self, isPanelOpen else { return nil }
            return panelFrame?()
        }
        stroll.onHome = { [weak self] in
            guard let self, let held = heldTuck else { return }
            heldTuck = nil
            home?.tuckMascot(held.up, spot: held.spot)
        }
    }

    /// One watcher of the pointer for the perch watch, the game and the strolls: one monitor at rest, one look at a time.
    func sharePointer() {
        watch.pointerWatch = pointer
        play.pointerWatch = pointer
        stroll.pointerWatch = pointer
    }

    /// A pretended pointer that circles `around` (points from the creature's home, y down) for `seconds`, without a timer of its
    /// own: after its first movement the shared watch finds it where it is at each look, as it finds the real one. For measuring.
    public func glidePointerForTesting(around c: CGPoint, radius r: CGFloat, hz: Double, seconds: Double) -> Bool {
        guard let h = play.homePoint ?? home?.mascotCenter else { return false }
        let start = CACurrentMediaTime(), real = pointer.locate
        pointer.locate = {
            let a = 2 * Double.pi * hz * min(CACurrentMediaTime() - start, seconds)
            return CGPoint(x: h.x + c.x + r * CGFloat(cos(a)), y: h.y - c.y - r * CGFloat(sin(a)))
        }
        pointer.wakeForTesting()
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds + 0.5))
            self?.pointer.locate = real
        }
        return true
    }

    /// Who listens to the pointer, which monitors are installed, and what it cost so far; for the demo's log.
    public var pointerInfo: String {
        let m = pointer.monitors
        // l10n-scan: off (pointer state for ctl, not UI)
        return "pointer listeners \(pointer.names) monitors global \(m.global) local \(m.local) clicks \(play.hearsClicks ? 1 : 0) following \(pointer.isFollowing) wakes \(pointer.wakes) looks \(pointer.looks) told \(pointer.told)"
        // l10n-scan: on
    }

    /// A question or an error shows, a card is open; the panel; the creature is not at home to be seen.
    private func strollBlocks() -> (busy: Bool, panel: Bool, hidden: Bool) {
        let view = home?.view ?? .none
        // The pointer over the notch (`nudge`) is no news: the pointer rule says what it means for a stroll.
        let busy = toldStatus == .waiting || toldStatus == .failed || ![IslandView.none, .perch, .mini, .nudge].contains(view)
        let hidden = home?.mascotAtHome != true || play.isOut || (play.director.map { $0.stage != .calm } ?? false)
        return (busy, Self.panelKeepsHome(open: isPanelOpen, hangs: home?.mascotHangs ?? false), hidden)
    }

    /// The open panel keeps only the bat that hangs below the notch at home: it would walk where the panel drops. The others
    /// walk in the menu bar above it, where one who works in the panel all day sees them (the owner did, and saw none: 31 of
    /// 35 decisions on 2026-12-18 morning said "panel").
    nonisolated static func panelKeepsHome(open: Bool, hangs: Bool) -> Bool { open && hangs }

    /// Where the creature lives on screen and the stretch of the bar it may walk.
    private func strollPlace() -> (home: StrollStage.Home, track: StrollTrack, barBottom: CGFloat, display: CGDirectDisplayID)? {
        guard let r = resident, let p = home, let screen = r.window?.screen, let point = r.onScreen(CGPoint(x: 0, y: PlayCast.edge(r.kind))) else { return nil }
        let g = p.geometry, s = r.currentPlace.scale
        let bar = g.screenTop - max(g.menuBarHeight, g.notchHeight, 22)
        let track: StrollTrack
        if g.kind == .notch, let n = g.notchRect {
            if p.mascotHangs {
                track = .below(home: point.x, scale: s, housing: n.minX...n.maxX, blocked: Self.buttons(under: point, scale: s))
            } else {
                track = .ear(home: point.x, scale: s, housing: n.minX...n.maxX, screen: screen.frame.minX...screen.frame.maxX,
                             rightEar: max(0, p.shapeFrameGlobal.maxX - n.maxX), top: n.height, hangs: r.kind.hangs)
            }
        } else {
            track = .capsule(scale: s, hangs: r.kind.hangs, top: max(g.menuBarHeight, 22))
        }
        return (StrollStage.Home(point: point, scale: s, screen: screen.frame), track, bar, p.displayID)
    }

    /// Stretches under the edge (units from `home`) where a window's close, minimise and zoom buttons lie.
    private static func buttons(under home: CGPoint, scale s: CGFloat) -> [ClosedRange<CGFloat>] {
        guard let main = NSScreen.screens.first else { return [] }
        let me = getpid(), edge = main.frame.maxY - home.y
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { w in
            guard let layer = w[kCGWindowLayer as String] as? Int, (0..<20).contains(layer), w[kCGWindowOwnerPID as String] as? Int32 != me,
                  let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b as CFDictionary),
                  r.width > 120, r.height > 60, r.minY < edge + 30, r.minY + PerchZone.buttons.height > edge else { return nil }
            return ((r.minX - home.x) / s - 16)...((r.minX + PerchZone.buttons.width - home.x) / s + 16)
        }
    }

    // MARK: testing hooks (demo)

    /// Starts an outing by name now ("tunnel", "loop", …); `speed` 1 is real time, more is faster.
    public func strollForTesting(_ name: String, speed: Double = 1) -> Bool { stroll.start(name, speed: speed) }

    /// The outings of a creature; the last one is its rare one.
    public static func strollOutings(_ kind: MascotKind) -> [String] { StrollBook.all(kind) }

    /// Where the stroll is, what it has drawn, its window, and when the next one is due.
    public var strollInfo: String {
        let s = stroll.stage
        // l10n-scan: off (stroll state for ctl, not UI)
        return "stroll out \(s.isOut) doing \(s.doing) drawn \(s.drawnTotal) unseen \(s.silent) window \(s.windowInfo) enabled \(stroll.planner.enabled) due in \(Int(stroll.planner.due - CACurrentMediaTime())) s last refusal \(stroll.lastRefusal)"
        // l10n-scan: on
    }
}
