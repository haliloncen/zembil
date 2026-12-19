import AgentPanelKit
import AppKit
@testable import PanelKit
import Testing
@testable import SplitKit

/// The zone, the grace and the hand: pure parts first, then the real host, frame by frame.
@Suite struct PaneChromeHoverTests {
    private let a = PaneID("a"), b = PaneID("b")

    @Test func theZoneOpensAndTheGraceCloses() {
        var hover = PaneChromeHover()
        hover.pointer(inZoneOf: a, now: 10)
        #expect(hover.open == a && hover.closesAt == nil)
        hover.pointer(inZoneOf: nil, now: 11)
        #expect(hover.open == a && hover.closesAt == 11 + PaneChromeHover.grace)
        // Moving on outside does not push the end back.
        hover.pointer(inZoneOf: nil, now: 11.3)
        #expect(hover.closesAt == 11 + PaneChromeHover.grace)
        let early = hover.tick(now: 11.49)
        #expect(!early)
        let due = hover.tick(now: 11.5)
        #expect(due && hover.open == nil)
    }

    @Test func comingBackInTimeCancelsTheClosing() {
        var hover = PaneChromeHover()
        hover.pointer(inZoneOf: a, now: 0)
        hover.pointer(inZoneOf: nil, now: 1)
        hover.pointer(inZoneOf: a, now: 1.4)
        #expect(hover.closesAt == nil)
        let closed = hover.tick(now: 5)
        #expect(!closed && hover.open == a)
    }

    @Test func anotherZoneTakesOverAtOnce() {
        var hover = PaneChromeHover()
        hover.pointer(inZoneOf: a, now: 0)
        hover.pointer(inZoneOf: nil, now: 1)
        hover.pointer(inZoneOf: b, now: 1.1)
        #expect(hover.open == b && hover.closesAt == nil)
    }

    @Test func aHandHoldsItUntilItLetsGo() {
        var hover = PaneChromeHover()
        hover.pointer(inZoneOf: a, now: 0)
        hover.hold(a)
        hover.pointer(inZoneOf: nil, now: 1)
        hover.pointer(inZoneOf: b, now: 2)
        let closed = hover.tick(now: 9)
        #expect(hover.open == a && hover.closesAt == nil && !closed)
        hover.release(inZoneOf: nil, now: 10)
        #expect(hover.held == nil && hover.closesAt == 10 + PaneChromeHover.grace)
        hover.hold(a)
        hover.release(inZoneOf: a, now: 20)
        #expect(hover.open == a && hover.closesAt == nil)
    }

    @Test func aPaneThatLeftIsForgotten() {
        var hover = PaneChromeHover()
        hover.hold(a)
        hover.forget(a)
        #expect(hover.open == nil && hover.held == nil && hover.closesAt == nil)
    }

    @Test func theGraceIsHalfASecond() {
        #expect(PaneChromeHover.grace >= 0.4 && PaneChromeHover.grace <= 0.6)
    }
}

@Suite struct PaneChromeGeometryTests {
    private let geometry = PaneChromeGeometry(tile: CGRect(x: 100, y: -8, width: 420, height: 300))

    @Test func handleAndMarkMeetWithoutAGap() {
        #expect(geometry.close.maxX == geometry.handle.minX)
        #expect(geometry.close.intersection(geometry.handle).width == 0)
        #expect(geometry.strip == geometry.close.union(geometry.handle))
    }

    /// What one sees lies inside what one can take, and the zone reaches beyond both by a margin.
    /// What the agents' dashboard reads to keep its clicks out of the strip is the strip.
    @Test func theDepthOthersReadIsTheStrip() {
        #expect(geometry.strip.maxY - geometry.top == SplitHostView.paneChromeDepth)
        #expect(SplitHostView.paneChromeDepth == 22)
    }

    /// Under the tab capsule the strip stops at the sheet's inside; the zone does not.
    @Test func theCeilingCutsTheStripOnly() {
        let capped = PaneChromeGeometry(tile: geometry.tile, ceiling: geometry.top)
        #expect(capped.strip.minY == geometry.top && capped.strip.maxY == geometry.strip.maxY)
        #expect(capped.zone == geometry.zone)
        let lower = PaneChromeGeometry(tile: geometry.tile.offsetBy(dx: 0, dy: 200), ceiling: geometry.top)
        #expect(lower.strip.minY == lower.top - 2, "a pane lower down keeps its 2 pt above the top")
    }

    @Test func whatOneSeesIsInsideWhatOneCanTake() {
        let top = geometry.top, mid = geometry.mid
        let capsule = CGRect(x: mid - 27, y: top + 1.5, width: 54, height: 17)
        let mark = CGRect(x: mid - PaneCloseView.offset - PaneCloseView.side / 2, y: top + 0.5, width: PaneCloseView.side, height: PaneCloseView.side)
        #expect(geometry.handle.contains(capsule))
        #expect(geometry.close.contains(mark))
        let zone = geometry.zone, strip = geometry.strip
        #expect(zone.contains(strip))
        #expect(strip.minX - zone.minX >= 12 && zone.maxX - strip.maxX >= 12 && zone.maxY - strip.maxY >= 10)
        #expect(zone.minY < top)
    }
}

@MainActor @Suite struct PaneChromeBehaviourTests {
    private func arrive(_ rig: PaneRig, _ pane: PaneID, at point: CGPoint = PaneRig.handle) {
        rig.glide(pane, from: CGPoint(x: point.x, y: 90), to: point, steps: 8)
        rig.step(0.4)
    }

    @Test func leavingClosesAfterTheGraceAndNotBefore() {
        let rig = PaneRig(.pair)
        arrive(rig, rig.b)
        #expect(rig.chrome(rig.b).handle > 0.99 && rig.chrome(rig.b).close > 0.99)
        rig.pointer.move(to: rig.at(rig.b, 0, 140))
        rig.step(0.45)
        #expect(rig.chrome(rig.b).handle > 0.99 && rig.chrome(rig.b).close > 0.99, "still there within the grace")
        rig.step(0.6)
        #expect(rig.chrome(rig.b) == (0, 0))
    }

    @Test func theFocusedPaneKeepsAQuietBar() {
        let rig = PaneRig(.pair)
        rig.step(0.5)
        #expect(abs(rig.chrome(rig.a).handle - SplitControlsView.quietHint) < 0.01 && rig.chrome(rig.a).close == 0)
        #expect(rig.chrome(rig.b) == (0, 0))
        rig.focus(rig.b)
        rig.step(0.5)
        #expect(rig.chrome(rig.a) == (0, 0))
        #expect(abs(rig.chrome(rig.b).handle - SplitControlsView.quietHint) < 0.01)
        // Open, then closed again: back to the quiet bar, not away.
        arrive(rig, rig.b)
        rig.pointer.move(to: rig.at(rig.b, 0, 160))
        rig.step(1.2)
        #expect(abs(rig.chrome(rig.b).handle - SplitControlsView.quietHint) < 0.01 && rig.chrome(rig.b).close == 0)
    }

    @Test func aLonePaneHasNoChrome() {
        let rig = PaneRig(.pair)
        rig.host.show(SplitTree(rig.a), views: [:], animated: false)
        rig.pointer.move(to: rig.at(rig.a, 0, 10))
        rig.step(0.5)
        #expect(rig.chrome(rig.a) == (0, 0))
        #expect(!rig.host.claimsPointer(atWindowPoint: rig.at(rig.a, 0, 10)))
        #expect(rig.host.controls.cursorRegions.isEmpty)
        #expect(rig.pointer.cursor == "arrow")
    }

    @Test func reduceMotionShowsWithoutAFade() {
        let rig = PaneRig(.pair)
        rig.host.reduceMotionOverride = true
        rig.pointer.move(to: rig.at(rig.b, 0, 10))
        #expect(rig.chrome(rig.b).handle == 1 && rig.chrome(rig.b).close == 1)
        rig.pointer.move(to: rig.at(rig.b, 0, 200))
        rig.step(PaneChromeHover.grace - 0.05)
        #expect(rig.chrome(rig.b).handle == 1)
        rig.step(0.1)
        #expect(rig.chrome(rig.b) == (0, 0))
    }

    /// The handle in the hand, the pane carried to the other side: the chrome stays until the drop, then goes after the grace
    /// when the pointer is not in its zone.
    @Test func aDragHoldsTheChromeAndTheDropLetsItGo() throws {
        let rig = PaneRig(.pair)
        arrive(rig, rig.a)
        let view = try #require(rig.pointer.press())
        #expect(rig.pointer.cursor == "closedHand")
        for index in 1 ... 40 {
            rig.pointer.drag(view, to: rig.at(rig.a, CGFloat(index) * 12, 10 + CGFloat(index) * 5))
            rig.step(1.0 / 60)
            #expect(rig.chrome(rig.a).handle > 0.99)
            #expect(rig.pointer.cursor == "closedHand")
        }
        rig.pointer.release(view)
        rig.step(0.3)
        #expect(rig.chrome(rig.a).handle > 0.9)
        rig.step(1.0)
        #expect(rig.chrome(rig.a).close == 0)
    }

    @Test func pressingTheMarkClosesThePane() throws {
        let rig = PaneRig(.pair)
        var closed: [PaneID] = []
        rig.host.onClosePane = { closed.append($0) }
        arrive(rig, rig.b, at: PaneRig.close)
        let view = try #require(rig.pointer.press())
        rig.pointer.release(view)
        #expect(closed == [rig.b])
    }

    /// The mark is not taken before it is there.
    @Test func noCloseByAPressBeforeTheMarkShows() throws {
        let rig = PaneRig(.pair)
        var closed: [PaneID] = []
        rig.host.onClosePane = { closed.append($0) }
        rig.pointer.move(to: rig.at(rig.b, -41.5, 10))
        let view = try #require(rig.pointer.press())
        rig.pointer.release(view)
        #expect(closed.isEmpty)
    }

    /// The band above the host has its area on the window's content view, exactly over the part of the controls above the
    /// host, one area and no more; it leaves with the host and comes back with it in another window.
    @Test func theBandFollowsTheHost() {
        let rig = PaneRig(.pair, sheet: true)
        let controls = rig.host.controls
        let above = CGRect(x: controls.bounds.minX, y: controls.bounds.minY, width: controls.bounds.width, height: rig.host.bounds.minY - controls.bounds.minY)
        #expect(above.height == 12)
        #expect(controls.bandInWindow == controls.convert(above, to: nil))
        #expect(rig.root.trackingAreas.filter { $0.owner === controls }.count == 1)
        rig.host.removeFromSuperview()
        #expect(controls.bandInWindow == nil && rig.root.trackingAreas.allSatisfy { $0.owner !== controls })
        let other = CursorWindow(contentRect: CGRect(x: -30000, y: 700, width: 900, height: 560), styleMask: .borderless, backing: .buffered, defer: true)
        other.isReleasedWhenClosed = false
        let otherRoot = NSView(frame: CGRect(origin: .zero, size: PaneRig.size))
        other.contentView = otherRoot
        otherRoot.addSubview(rig.host)
        rig.host.frame = CGRect(x: 18, y: 12, width: PaneRig.grid.width, height: PaneRig.grid.height)
        rig.host.layoutSubtreeIfNeeded()
        #expect(otherRoot.trackingAreas.filter { $0.owner === controls }.count == 1)
        #expect(controls.bandInWindow == controls.convert(above, to: nil))
    }

    /// The grace on the real timer (frames not stepped by hand), in a window ordered in at x −30000, on no screen and never
    /// key. A timer that fires before the grace is over (its clock is not the media clock) sets a new one for the rest;
    /// before, it was lost and the chrome stayed open.
    @Test func anEarlyTimerWaitsForTheRest() throws {
        let rig = PaneRig(.pair)
        rig.host.framesByHand = false
        rig.window.orderFrontRegardless()
        defer {
            rig.host.removeFromSuperview()
            rig.window.orderOut(nil)
        }
        func spin(_ seconds: TimeInterval) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
        rig.pointer.move(to: rig.at(rig.b, 0, 60))
        rig.pointer.move(to: rig.at(rig.b, 0, 10))
        spin(0.1)
        #expect(rig.host.controls.chromeState.open == rig.b)
        rig.pointer.move(to: rig.at(rig.b, 0, 250))
        let early = try #require(rig.host.controls.pendingGrace)
        early.fire()
        #expect(rig.host.controls.chromeState.open == rig.b, "not before the grace is over")
        #expect(rig.host.controls.pendingGrace?.isValid == true, "a timer for the rest")
        spin(0.25)
        #expect(rig.host.controls.chromeState.open == rig.b)
        spin(0.5)
        #expect(rig.host.controls.chromeState.open == nil)
    }

    /// Zoomed: the rectangles, the moves and the presses agree everywhere but on the zoom map. It has no rectangle: it comes
    /// with a move and goes when the pointer rests, and giving the rectangles again at each of its comings and goings would
    /// throw the shape over the text under a resting pointer. Its pointing hand comes from the moves.
    @Test func zoomedEverythingAgreesButTheMap() {
        let rig = PaneRig(.trio)
        guard var tree = rig.host.tree else { return }
        tree.zoom(rig.b)
        rig.host.show(tree, views: [:], animated: false)
        rig.pointer.move(to: rig.at(rig.b, 200, 100))
        rig.step(0.5)
        let controls = rig.host.controls, regions = controls.cursorRegions
        var onMap = 0, wrong: [String] = []
        for x in stride(from: CGFloat(-17.75), through: 880, by: 3) {
            for y in stride(from: CGFloat(-11.75), through: 506, by: 3) {
                let point = CGPoint(x: x, y: y)
                let region = regions.first { $0.rect.contains(point) }.map { PanePointer.name($0.cursor) }
                let decision = controls.cursorDecision(at: point).map { PanePointer.name($0.cursor) }
                guard region != decision else { continue }
                if region == nil, decision == "pointingHand" { onMap += 1 } else { wrong.append("\(point): \(region ?? "-") \(decision ?? "-")") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(4))")
        #expect(onMap > 0)
    }

    // MARK: Pointer shape

    /// handle → gap → mark → out and back, slowly, with AppKit's changes before or after the views' moves.
    @Test(arguments: PanePointer.Order.allCases)
    func theShapeFollowsThePlace(_ order: PanePointer.Order) {
        let rig = PaneRig(.pair, order: order)
        arrive(rig, rig.b)
        var seen: [String: Set<String>] = [:]
        for x in stride(from: CGFloat(30), through: -120, by: -1) {
            rig.pointer.move(to: rig.at(rig.b, x, 10))
            rig.step(1.0 / 60)
            rig.pointer.turn()
            let place = x > -29.5 ? "handle" : x > -54.5 ? "mark" : "text"
            seen[place, default: []].insert(rig.pointer.cursor)
        }
        #expect(seen["handle"] == ["openHand"])
        #expect(seen["mark"] == ["arrow"])
        #expect(seen["text"] == ["arrow"])
        // The fades of the whole trip never threw the cursor rectangles away.
        let before = rig.window.invalidations
        rig.glide(rig.b, from: CGPoint(x: -120, y: 10), to: CGPoint(x: 0, y: 10), steps: 30)
        rig.step(1.5)
        #expect(rig.window.invalidations == before, "\(rig.window.invalidated.suffix(rig.window.invalidations - before))")
        #expect(rig.pointer.cursor == "openHand")
    }

    /// Wherever the pointer is, the rectangles AppKit has, the shape a move sets and the view a press goes to agree.
    @Test(arguments: [PaneRig.Layout.pair, .stacked, .trio])
    func rectanglesMovesAndPressesAgree(_ layout: PaneRig.Layout) {
        let rig = PaneRig(layout)
        let controls = rig.host.controls
        let regions = controls.cursorRegions
        for (i, first) in regions.enumerated() {
            for second in regions[(i + 1)...] { #expect(first.rect.intersection(second.rect).width * first.rect.intersection(second.rect).height < 0.001) }
        }
        for x in stride(from: CGFloat(-20), through: 880, by: 3) {
            for y in stride(from: CGFloat(-12), through: 520, by: 3) {
                let point = CGPoint(x: x, y: y)
                let region = regions.first { $0.rect.contains(point) }.map { PanePointer.name($0.cursor) }
                let decision = controls.cursorDecision(at: point).map { PanePointer.name($0.cursor) }
                guard region == decision else {
                    Issue.record("\(point): rectangle \(region ?? "none"), move \(decision ?? "none")")
                    return
                }
                let isHit = controls.hitTest(point) === controls
                #expect(isHit == (decision != nil), "\(point)")
            }
        }
    }

    /// A terminal under the handle that sets a shape of its own on every move, as one following its program's would. Asking
    /// the split first, it leaves the strip to the chrome; beside the strip it has its moves as before.
    @Test(arguments: PanePointer.Order.allCases)
    func aTerminalThatAsksLeavesTheHandleAlone(_ order: PanePointer.Order) {
        let rig = PaneRig(.pair, order: order)
        rig.wireClaims()
        let text = rig.text(rig.b)
        text.ownCursor = .iBeam
        arrive(rig, rig.b)
        for x in stride(from: CGFloat(30), through: -54, by: -2) {
            rig.pointer.move(to: rig.at(rig.b, x, 12))
            rig.step(1.0 / 60)
            #expect(rig.pointer.cursor == (x > -29.5 ? "openHand" : "arrow"), "x \(x): \(rig.pointer.cursorLog.suffix(3))")
        }
        // Off the strip: its own moves and its own shape again (it sets it on every move; AppKit may put the arrow on leaving the
        // mark's rectangle once).
        let taken = text.moves.count
        rig.pointer.move(to: rig.at(rig.b, -60, 70))
        rig.pointer.move(to: rig.at(rig.b, -61, 71))
        #expect(text.moves.count == taken + 2 && rig.pointer.cursor == "iBeam", "\(rig.pointer.cursorLog.suffix(4))")
        #expect(text.claimedMoves > 20)
    }

    @Test func theStripIsClaimedAndNothingElse() {
        let rig = PaneRig(.trio)
        for pane in [rig.a, rig.b, rig.c] {
            #expect(rig.host.claimsPointer(atWindowPoint: rig.at(pane, 0, 10)))
            #expect(rig.host.claimsPointer(atWindowPoint: rig.at(pane, -29.5, 10)), "the gap")
            #expect(rig.host.claimsPointer(atWindowPoint: rig.at(pane, -41.5, 10)))
            #expect(!rig.host.claimsPointer(atWindowPoint: rig.at(pane, 0, 40)))
            #expect(!rig.host.claimsPointer(atWindowPoint: rig.at(pane, 80, 10)))
        }
        rig.host.isHidden = true
        #expect(!rig.host.claimsPointer(atWindowPoint: rig.at(rig.a, 0, 10)))
    }

    // MARK: Nothing blinks

    /// A count of times the chrome came back after it had started to go: a blink.
    private func blinks(_ alphas: [CGFloat]) -> Int {
        var count = 0, low = false
        for alpha in alphas {
            if alpha < 0.85 { low = true } else if low, alpha > 0.95 { count += 1; low = false }
        }
        return count
    }

    @Test func resizingUnderARestingPointer() {
        let rig = PaneRig(.pair)
        arrive(rig, rig.a)
        var alphas: [CGFloat] = []
        for step in 0 ..< 40 {
            var frame = rig.host.frame
            frame.size.width -= step < 20 ? 3 : -3
            rig.host.frame = frame
            rig.host.layoutSubtreeIfNeeded()
            rig.pointer.settle()
            rig.step(1.0 / 60)
            alphas.append(rig.chrome(rig.a).handle)
        }
        #expect(blinks(alphas) == 0, "\(alphas)")
        #expect(alphas.allSatisfy { $0 > 0.95 })
    }

    /// The dashboard opens at the right while the pointer rests on the handle of the pane that gives it room. The tile and
    /// its zone slide away under the pointer: the chrome goes once, after the grace, and does not come back.
    @Test func theDashboardOpening() {
        let rig = PaneRig(.pair)
        arrive(rig, rig.b)
        guard var tree = rig.host.tree else { return }
        _ = tree.insert(PaneID("agents"), at: .root(.right))
        rig.host.show(tree, views: [PaneID("agents"): AgentDashboardView()], animated: true)
        var alphas: [CGFloat] = []
        for _ in 0 ..< 120 {
            rig.step(1.0 / 60)
            alphas.append(rig.chrome(rig.b).handle)
        }
        #expect(blinks(alphas) == 0, "\(alphas)")
    }

    /// A tab's title and its busy ring change in the strip above while the pointer rests on the handle below it.
    @Test func titleAndBusyRingAbove() {
        let rig = PaneRig(.pair)
        let chrome = ChromeView(dark: true)
        chrome.frame = CGRect(x: 0, y: PaneRig.size.height - 52, width: PaneRig.size.width, height: 52)
        rig.root.addSubview(chrome)
        chrome.onSplit = { _ in }
        chrome.tabStrip.update([TabItem("zsh", id: "t0", paneCount: 2), TabItem("vim", id: "t1")], selected: 0, animated: false)
        chrome.layoutSubtreeIfNeeded()
        rig.pointer.settle()
        arrive(rig, rig.a)
        let exits = rig.pointer.log.filter { $0 == "exit SplitControlsView" }.count
        var alphas: [CGFloat] = []
        for step in 0 ..< 60 {
            let accessory: TabItem.Accessory = step % 20 < 10 ? .text("…") : .progress(Double(step % 10) / 10)
            chrome.tabStrip.update([TabItem("derleme \(step)", accessory: accessory, id: "t0", paneCount: 2), TabItem("vim", id: "t1")], selected: 0, animated: true)
            chrome.layoutSubtreeIfNeeded()
            rig.pointer.move(to: rig.at(rig.a, CGFloat(step % 3), 10))
            rig.step(1.0 / 60)
            alphas.append(rig.chrome(rig.a).handle)
        }
        #expect(alphas.allSatisfy { $0 > 0.99 })
        #expect(rig.pointer.log.filter { $0 == "exit SplitControlsView" }.count == exits)
        #expect(rig.pointer.cursor == "openHand")
    }

    // MARK: Every pane

    /// The agents dashboard is a pane like a terminal: the same zone, the same grace, the same hand.
    @Test func theDashboardPaneIsTheSame() {
        let dashboard = AgentDashboardView()
        let rig = PaneRig(.pair, contents: [PaneID("b"): dashboard])
        arrive(rig, rig.b)
        #expect(rig.chrome(rig.b).handle > 0.99 && rig.chrome(rig.b).close > 0.99)
        rig.pointer.move(to: rig.at(rig.b, 4, 11))
        rig.pointer.turn()
        #expect(rig.pointer.cursor == "openHand")
        #expect(rig.pointer.hit(at: rig.at(rig.b, 4, 11)) === rig.host.controls)
        #expect(rig.pointer.hit(at: rig.at(rig.b, 4, 60)).map { $0.isDescendant(of: dashboard) } == true)
        rig.pointer.move(to: rig.at(rig.b, 0, 200))
        rig.step(0.3)
        #expect(rig.chrome(rig.b).handle > 0.99)
        rig.step(0.8)
        #expect(rig.chrome(rig.b) == (0, 0))
    }

    @Test func aZoomedPaneKeepsItsChromeAndTheFoldedOnesHaveNone() {
        let rig = PaneRig(.trio)
        guard var tree = rig.host.tree else { return }
        tree.zoom(rig.b)
        rig.host.show(tree, views: [:], animated: false)
        arrive(rig, rig.b)
        #expect(rig.chrome(rig.b).handle > 0.99)
        #expect(rig.host.controls.geometry(of: rig.a) == nil && rig.host.controls.geometry(of: rig.c) == nil)
        #expect(rig.chrome(rig.a) == (0, 0) && rig.chrome(rig.c) == (0, 0))
    }
}
