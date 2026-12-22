import AppKit
import Testing
@testable import PanelKit

/// The panel itself under the pointer, on a display that does not exist: far outside the real ones, so nothing is seen.
@MainActor
struct PanelPlaceTests {
    @MainActor private final class Rig {
        let panel = BodyPanelController(content: NSView(), theme: PanelTheme(background: 0x17_17_17, isDark: true))
        var dock = DockRoom.none
        var stored: [PanelSize] = []
        var ticks = 0

        init() {
            panel.log = { _ in }
            panel.reduceMotionOverride = true // at its place at once
            panel.wantsShadow = false
            panel.onCatch = { [unowned self] in ticks += 1 }
            panel.onSizeChange = { [unowned self] _, size, finished in if finished { stored.append(size) } }
            panel.geometryOf = { [unowned self] _ in
                ScreenGeometry(frame: CGRect(x: -40000, y: -40000, width: 1728, height: 1117), menuBarHeight: 33, dock: dock, notchRect: nil)
            }
            panel.show(makeKey: false)
        }

        /// Through the window's own event handling, as from a mouse.
        func pull(_ side: CGFloat, by dx: CGFloat, _ modifiers: NSEvent.ModifierFlags = []) {
            panel.relayout(on: panel.targetScreen()) // no frames are drawn out there: the sheet takes its place now
            let r = panel.restingRect, from = CGPoint(x: side < 0 ? r.minX + 5 : r.maxX - 5, y: r.midY)
            panel.sendPull(.leftMouseDown, at: from, modifiers: modifiers)
            panel.sendPull(.leftMouseDragged, at: CGPoint(x: from.x + dx, y: from.y), modifiers: modifiers)
            panel.sendPull(.leftMouseUp, at: CGPoint(x: from.x + dx, y: from.y), modifiers: modifiers)
        }
    }

    @Test func aPulledSideMovesAloneAndIsStored() {
        let rig = Rig()
        defer { rig.panel.panel.close() }
        let start = rig.panel.restingRect
        rig.pull(1, by: -600)
        #expect(rig.panel.restingRect.minX == start.minX && abs(rig.panel.restingRect.maxX - (start.maxX - 600)) <= 1)
        #expect(rig.stored.last?.place == 0 && rig.panel.sizes[.ust] == rig.stored.last)
        rig.pull(1, by: -100, .option)
        #expect(abs(rig.panel.restingRect.minX - (start.minX + 100)) <= 1 && abs(rig.panel.restingRect.maxX - (start.maxX - 700)) <= 1)
        #expect(rig.stored.count == 2 && rig.ticks == 0)
        // As far from the right as from the left: centred, and felt once.
        rig.pull(1, by: 595)
        #expect(rig.stored.last?.place == 50 && rig.ticks == 1)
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

    /// A width that changes little by little (the slider in the settings) leaves the side the panel stands at in its place,
    /// also on a display far from the first one's corner.
    @Test(arguments: [0.0, 1728, -2560]) func theStillSideStandsStillOnTheWay(display x: Double) {
        for isLeft in [true, false] {
            for speed in [10.0, 60, 120, 240] {
                func frame(_ width: Double) -> CGRect { CGRect(x: isLeft ? x + 12 : x + 2548 - width, y: 500, width: width, height: 500) }
                var rest = BodyPanelController.Rest(), worst = 0.0
                rest.jump(to: frame(1000))
                for step in 1 ... 480 {
                    if step <= 240 { rest.glide(to: frame(1000 + speed * Double(step) / 120), response: 0.34, damping: 0.84) }
                    _ = rest.step(1 / 120)
                    worst = max(worst, isLeft ? abs(rest.rect.minX - (x + 12)) : abs(rest.rect.maxX - (x + 2548)))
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
