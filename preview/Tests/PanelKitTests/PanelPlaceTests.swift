import AppKit
import Testing
@testable import PanelKit

/// The panel itself under the pointer, on a display that does not exist: far outside the real ones, so nothing is seen.
@MainActor
struct PanelPlaceTests {
    @MainActor private final class Rig {
        let panel: BodyPanelController
        var dock = DockRoom.none
        var stored: [PanelSize] = []
        var ticks = 0
        var settled = 0

        init(sizes: [PanelPreset: PanelSize] = [:], preset: PanelPreset = .ust) {
            panel = BodyPanelController(content: NSView(), theme: PanelTheme(background: 0x17_17_17, isDark: true), sizes: sizes, preset: preset)
            panel.log = { _ in }
            panel.reduceMotionOverride = true // at its place at once
            panel.wantsShadow = false
            panel.onCatch = { [unowned self] in ticks += 1 }
            panel.onSizeChange = { [unowned self] _, size, finished in if finished, let size { stored.append(size) } }
            panel.onSettled = { [unowned self] shown in if shown { settled += 1 } }
            panel.geometryOf = { [unowned self] _ in
                ScreenGeometry(frame: CGRect(x: -40000, y: -40000, width: 1728, height: 1117), menuBarHeight: 33, dock: dock, notchRect: nil)
            }
            panel.show(makeKey: false)
        }

        /// The second press of a double click.
        func doubleClick(_ at: (CGRect) -> CGPoint) {
            panel.relayout(on: panel.targetScreen())
            let p = at(panel.restingRect)
            panel.sendPull(.leftMouseDown, at: p, clicks: 2)
            panel.sendPull(.leftMouseUp, at: p, clicks: 2)
        }

        /// Through the window's own event handling, as from a mouse. No frames are drawn out there: before and after, the sheet
        /// takes its place at once.
        func drag(from at: (CGRect) -> CGPoint, by d: CGVector, _ modifiers: NSEvent.ModifierFlags = []) {
            panel.relayout(on: panel.targetScreen())
            let from = at(panel.restingRect), to = CGPoint(x: from.x + d.dx, y: from.y + d.dy)
            panel.sendPull(.leftMouseDown, at: from, modifiers: modifiers)
            panel.sendPull(.leftMouseDragged, at: to, modifiers: modifiers)
            panel.sendPull(.leftMouseUp, at: to, modifiers: modifiers)
        }

        static func right(_ r: CGRect) -> CGPoint { CGPoint(x: r.maxX - 5, y: r.midY) }
        static func top(_ r: CGRect) -> CGPoint { CGPoint(x: r.midX, y: r.maxY - 3) }
        /// The empty part of the top bar, left of the tools.
        static func bar(_ r: CGRect) -> CGPoint { CGPoint(x: r.maxX - 120, y: r.maxY - 26) }
    }

    /// A pulled side moves alone, also the top one; from then on the panel is free, and Üst keeps the size it had.
    @Test func aPulledSideMovesAloneAndFreesThePanel() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let start = rig.panel.restingRect, ust = rig.panel.sizes[.ust]
        rig.drag(from: Rig.right, by: CGVector(dx: -600, dy: 0))
        #expect(rig.panel.restingRect.minX == start.minX && abs(rig.panel.restingRect.maxX - (start.maxX - 600)) <= 1)
        #expect(rig.panel.preset == .free && rig.panel.sheet.chrome.preset == .free && rig.panel.sizes[.ust] == ust)
        #expect(rig.stored.last?.place == 0 && rig.panel.sizes[.free] == rig.stored.last)
        rig.drag(from: Rig.right, by: CGVector(dx: -100, dy: 0), .option)
        #expect(abs(rig.panel.restingRect.minX - (start.minX + 100)) <= 1 && abs(rig.panel.restingRect.maxX - (start.maxX - 700)) <= 1)
        rig.drag(from: Rig.top, by: CGVector(dx: 0, dy: -100))
        #expect(rig.panel.restingRect.minY == start.minY && rig.panel.restingRect.maxY == start.maxY - 100)
        #expect(rig.stored.count == 3 && rig.ticks == 0)
        // As far from the right as from the left: centred, and felt once.
        rig.drag(from: Rig.right, by: CGVector(dx: 595, dy: 0))
        #expect(rig.stored.last?.place == 50 && rig.ticks == 1)
        // A click on Üst brings Üst.
        rig.panel.sheet.chrome.onPreset?(.ust)
        #expect(rig.panel.restingRect == start)
    }

    /// The empty part of the top bar carries the panel; the tabs and the tools in it do not.
    @Test func theTopBarCarriesThePanel() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        rig.panel.preset = .orta
        let start = rig.panel.restingRect
        rig.drag(from: Rig.bar, by: CGVector(dx: -150, dy: 120))
        #expect(rig.panel.restingRect == start.offsetBy(dx: -150, dy: 120) && rig.panel.preset == .free && rig.stored.count == 1)
        #expect(!rig.panel.isCarried)
        for x in [30.0, start.width - 60] { // a tab, the position button
            rig.drag(from: { CGPoint(x: $0.minX + x, y: $0.maxY - 26) }, by: CGVector(dx: 0, dy: -80))
            rig.panel.sheet.chrome.setPositionMenu(open: false)
        }
        #expect(rig.panel.restingRect == start.offsetBy(dx: -150, dy: 120) && rig.stored.count == 1)
    }

    /// Nobody meant to move it: the panel goes back, and is what it was.
    @Test func aNudgeLeavesTheArrangement() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let start = rig.panel.restingRect
        rig.drag(from: Rig.bar, by: CGVector(dx: 6, dy: -7))
        #expect(rig.panel.preset == .ust && rig.panel.restingRect == start && rig.stored.isEmpty)
    }

    /// A double click on the top or the bottom edge fills the display; the next one brings back how the panel stood.
    @Test func aDoubleClickGoesToFullAndBack() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        rig.panel.preset = .orta
        rig.drag(from: Rig.bar, by: CGVector(dx: 90, dy: -40))
        let free = rig.panel.restingRect
        rig.doubleClick(Rig.top)
        #expect(rig.panel.preset == .tam)
        rig.doubleClick { CGPoint(x: $0.midX, y: $0.minY + 5) }
        #expect(rig.panel.preset == .free && rig.panel.restingRect == free)
        // The same when Tam came from the menu, and when it was something else in between.
        rig.panel.sheet.chrome.onPreset?(.tam)
        rig.doubleClick(Rig.top)
        #expect(rig.panel.restingRect == free)
        for preset in [PanelPreset.orta, .tam] { rig.panel.sheet.chrome.onPreset?(preset) }
        rig.doubleClick(Rig.top)
        #expect(rig.panel.preset == .orta)
    }

    /// Started in Tam: nothing but the double click leads back to a free panel. Without one there is Üst.
    @Test func afterALaunchInFullTheFreePanelComesBack() {
        for free in [PanelSize(width: 40, height: 50, place: 100, drop: 100), nil] {
            let rig = Rig(sizes: free.map { [.free: $0] } ?? [:], preset: .tam)
            defer { rig.panel.panel.close() }
            rig.doubleClick(Rig.top)
            #expect(rig.panel.preset == (free == nil ? .ust : .free))
        }
    }

    /// Pulled and put back within one hold: Tam again, and nothing of the way there is left in the free panel's place.
    @Test func aPullTakenBackLeavesTheFreePanel() {
        for free in [PanelSize(width: 40, height: 50, place: 100, drop: 100), nil] {
            let rig = Rig(sizes: free.map { [.free: $0] } ?? [:], preset: .tam)
            defer { rig.panel.panel.close() }
            var told: [PanelSize?] = []
            rig.panel.onSizeChange = { _, size, _ in told.append(size) }
            let r = rig.panel.restingRect, from = CGPoint(x: r.midX, y: r.minY + 5)
            rig.panel.sendPull(.leftMouseDown, at: from)
            rig.panel.sendPull(.leftMouseDragged, at: CGPoint(x: from.x, y: from.y + 200))
            rig.panel.followPointer()
            #expect(rig.panel.preset == .free)
            rig.panel.sendPull(.leftMouseDragged, at: from)
            rig.panel.sendPull(.leftMouseUp, at: from)
            #expect(rig.panel.preset == .tam && rig.panel.sizes[.free] == free && told.last == free)
        }
    }

    /// The display changes while the panel is held (a cable, the Dock): what the hand has done is stored.
    @Test func aPullEndsWithTheDisplay() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let r = rig.panel.restingRect, from = Rig.right(r)
        rig.panel.sendPull(.leftMouseDown, at: from)
        rig.panel.sendPull(.leftMouseDragged, at: CGPoint(x: from.x - 400, y: from.y))
        rig.panel.followPointer()
        rig.dock = DockRoom(left: 80)
        NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: NSApp)
        #expect(rig.stored.count == 1 && rig.panel.sizes[.free] == rig.stored.last && rig.panel.restingRect.minX == r.minX + 80)
        rig.panel.sendPull(.leftMouseUp, at: CGPoint(x: from.x - 400, y: from.y))
        #expect(rig.stored.count == 1)
    }

    /// The Dock comes while the panel is held and nobody tells: let go, the panel stands beside it.
    @Test func theDockIsSeenWhenThePanelIsLetGo() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        rig.panel.preset = .orta
        rig.panel.relayout(on: rig.panel.targetScreen())
        let from = Rig.bar(rig.panel.restingRect), to = CGPoint(x: from.x, y: from.y - 900)
        rig.panel.sendPull(.leftMouseDown, at: from)
        rig.panel.sendPull(.leftMouseDragged, at: to)
        rig.dock = DockRoom(bottom: 79)
        rig.panel.sendPull(.leftMouseUp, at: to)
        #expect(rig.panel.restingRect.minY == -39909)
    }

    /// The top bar pressed while the panel comes down, and let go when it is down: it has settled, and says so.
    @Test func aPressDuringTheDropDoesNotHideThatItSettled() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let p = Rig.bar(rig.panel.restingRect)
        rig.panel.sendPull(.leftMouseDown, at: p)
        rig.panel.finish()
        let before = rig.settled
        rig.panel.sendPull(.leftMouseUp, at: p)
        #expect(rig.settled == before + 1 && rig.panel.preset == .ust)
    }

    /// The menu's small screens show what a click brings, also at a size of the user's own.
    @Test func theSmallScreensShowTheRealSizes() throws {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        rig.panel.sizes[.orta] = PanelSize(width: 40, height: 50)
        let shown = try #require(rig.panel.sheet.chrome.positionPreview?(.orta)?.sheet)
        rig.panel.sheet.chrome.onPreset?(.orta)
        #expect(rig.panel.restingRect == shown && shown.width < 700)
    }

    /// An edge taken while the panel glides to another position: the other side goes on to its place there.
    @Test func aPullOnTheWayKeepsTheNewPlace() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        rig.panel.reduceMotionOverride = false
        let seen = rig.panel.restingRect
        rig.panel.preset = .orta
        let goal = rig.panel.restingRect, from = CGPoint(x: seen.maxX - 5, y: seen.midY)
        #expect(goal.minX > seen.minX + 100)
        rig.panel.sendPull(.leftMouseDown, at: from)
        rig.panel.sendPull(.leftMouseDragged, at: CGPoint(x: from.x - 60, y: from.y))
        rig.panel.sendPull(.leftMouseUp, at: CGPoint(x: from.x - 60, y: from.y))
        #expect(rig.stored.count == 1 && rig.panel.restingRect.minX == goal.minX && abs(rig.panel.restingRect.maxX - (goal.maxX - 60)) <= 1)
    }

    /// A size that changes little by little (the slider in the settings) leaves the side the panel stands at in its place,
    /// also on a display far from the first one's corner.
    @Test(arguments: [0.0, 1728, -2560]) func theStillSideStandsStillOnTheWay(display x: Double) {
        for isLeft in [true, false] {
            for speed in [10.0, 60, 120, 240] {
                func frame(_ width: Double) -> CGRect { CGRect(x: isLeft ? x + 12 : x + 2548 - width, y: isLeft ? 500 : 2000 - width, width: width, height: width) }
                var rest = BodyPanelController.Rest(), worst = 0.0
                rest.jump(to: frame(1000))
                for step in 1 ... 480 {
                    if step <= 240 { rest.glide(to: frame(1000 + speed * Double(step) / 120), response: 0.34, damping: 0.84) }
                    _ = rest.step(1 / 120)
                    worst = max(worst, isLeft ? abs(rest.rect.minX - (x + 12)) : abs(rest.rect.maxX - (x + 2548)))
                    worst = max(worst, isLeft ? abs(rest.rect.minY - 500) : abs(rest.rect.maxY - 2000))
                }
                #expect(worst < 0.1, "\(isLeft ? "left" : "right") \(speed)")
                #expect(!rest.isLive)
            }
        }
    }

    /// The Dock comes, moves or goes while the panel is out: at the latest when the panel gets the keyboard it has its place.
    @Test func aDockThatChangesMovesThePanel() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let start = rig.panel.restingRect
        for (dock, left, right) in [(DockRoom(left: 70), 70.0, 0.0), (DockRoom(right: 64), 0, 64), (.none, 0, 0)] {
            rig.dock = dock
            NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: rig.panel.panel)
            #expect(rig.panel.restingRect.minX == start.minX + left && rig.panel.restingRect.maxX == start.maxX - right)
        }
        rig.dock = DockRoom(bottom: 80)
        rig.panel.preset = .tam
        rig.panel.hide()
        rig.panel.relayout(on: rig.panel.targetScreen())
        #expect(rig.panel.restingRect.minY == -39908) // 80 and the margin above the display's bottom
    }
}
