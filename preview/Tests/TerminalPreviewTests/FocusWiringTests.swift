import AppKit
import SettingsKit
import Testing
@testable import PanelKit
@testable import TerminalPreview

/// "When you switch to another app", the app's side (AppController+Focus): what the setting's two values turn on in the watch and
/// in the panel, at launch and at every change, and the same by `ctl`. The app is made, not launched. Its panel lies far outside
/// every display and is stepped by hand; the Mac it watches is made up, and nothing takes the keyboard.
@MainActor @Suite(.serialized) struct FocusWiringTests {
    @MainActor final class Rig {
        let app = AppController(agentRun: true, ctlTarget: "focus-wiring-test", recordsSounds: false)
        var model: SettingsModel { app.settings.model }
        var panel: BodyPanelController { app.panel }
        private var clock = 1000.0

        init(hides: Bool, edge: Bool) {
            let panel = BodyPanelController(content: NSView(), theme: app.settings.panelTheme)
            app.panel = panel
            panel.log = { _ in }
            panel.reduceMotionOverride = false
            panel.pacesDisplay = false
            panel.panel.becomesKeyOnlyIfNeeded = true
            panel.geometryOf = { _ in
                ScreenGeometry(frame: CGRect(x: -40000, y: -40000, width: 1728, height: 1117), menuBarHeight: 33, dock: .none, notchRect: nil)
            }
            panel.hiddenDockSide = { nil }
            panel.giveKeyboard = { $0.orderFrontRegardless() }
            app.focusWatch = FocusWatch(panel: panel, system: .init(
                front: { .regular(10) }, hasKeyboard: { true }, isPressed: { false }, pointer: { .zero }, spot: { _, _ in .other }, numbers: { [] },
                windows: { _ in [] }, now: { [unowned self] in clock }, after: { _, _ in }))
            // As the launch has it: the values that were stored, the wiring, then every change.
            model.setSilently {
                $0.hideOnFocusLoss = hides
                $0.edgeOnFocusLoss = edge
            }
            app.setUpFocus()
            panel.isFullScreen = { _ in false } // else it depends on what is on the real display
            model.onChange = { [unowned app] in app.settingChanged($0) }
        }

        func settle() {
            for _ in 0 ..< 1000 where panel.isMoving {
                clock += 1.0 / 120
                panel.tick(clock)
            }
            #expect(!panel.isMoving)
            // Whoever sits at the Mac sees none of it: asked when the windows are there, AppKit may have moved them.
            let windows = [panel.panel, panel.edge] as [NSWindow]
            for window in windows + windows.flatMap({ $0.childWindows ?? [] }) where window.isVisible {
                #expect(!NSScreen.screens.contains { $0.frame.intersects(window.frame) }, "\(window.frame)")
            }
        }

        func show() {
            panel.show(makeKey: false)
            settle()
            #expect(panel.wantShown && panel.isVisible && !panel.isEdgeOut)
        }

        /// Another app comes to the front and has the keyboard.
        func switchAway() {
            for words in ["taken", "front 20", "lost"] { _ = app.focusCommand(words) }
            settle()
        }

        func close() {
            model.onChange = nil
            app.focusWatch.isOn = false
            panel.leavesEdge = false
            panel.hide()
            panel.finish()
            panel.edge.leave(fading: false)
            panel.panel.close()
            panel.edge.close()
        }
    }

    /// The watch runs while the panel is to go, and the panel leaves an edge only when both values say so: with all four pairs at
    /// launch, and after each value's change to and fro beside each of the other's.
    @Test(arguments: [(false, false), (false, true), (true, false), (true, true)]) func bothValuesReachThePanel(hides: Bool, edge: Bool) {
        let rig = Rig(hides: hides, edge: edge)
        defer { rig.close() }
        var (hides, edge) = (hides, edge)
        func look(_ when: String) {
            #expect(rig.app.focusWatch.isOn == hides && rig.panel.leavesEdge == (hides && edge), "\(when): hides \(hides), edge \(edge)")
        }
        look("at launch")
        for _ in 0 ..< 2 {
            edge.toggle()
            rig.model.edgeOnFocusLoss = edge
            look("the edge changed")
            hides.toggle()
            rig.model.hideOnFocusLoss = hides
            look("the hiding changed")
        }
    }

    /// An edge that stands goes with either value, and the panel stays hidden. The next time the panel does what was chosen; an
    /// edge that is wanted again is there when the panel has left again, not before.
    @Test func anEdgeThatStandsGoesWithTheSetting() {
        for (name, answer, change) in [
            ("Hide", .hide, { $0.model.onFocusLoss = .hide }), ("Stay open", .stay, { $0.model.onFocusLoss = .stay }),
            ("ctl edge off", .hide, { _ = $0.app.focusCommand("edge off") }), ("ctl off", .stay, { _ = $0.app.focusCommand("off") }),
        ] as [(String, SettingsFocusLoss, (Rig) -> Void)] {
            let rig = Rig(hides: true, edge: true)
            defer { rig.close() }
            rig.show()
            rig.switchAway()
            #expect(rig.panel.isEdgeOut && !rig.panel.isVisible, "\(name)")
            change(rig)
            #expect(rig.model.onFocusLoss == answer && !rig.panel.isEdgeOut && !rig.panel.wantShown && !rig.panel.isVisible, "\(name)")

            rig.show()
            rig.switchAway()
            #expect(rig.panel.isVisible == (answer == .stay) && !rig.panel.isEdgeOut, "\(name)")
            rig.panel.hide()
            rig.settle()

            rig.model.onFocusLoss = .edge
            #expect(!rig.panel.isEdgeOut, "\(name)")
            rig.show()
            rig.switchAway()
            #expect(rig.panel.isEdgeOut && !rig.panel.isVisible, "\(name)")
        }
    }

    /// An agent run's way through it (docs/v2/body.md): both values on, another app in front, the pointer on the edge, a click.
    /// Each word answers with the side the edge stands at.
    @Test func theSameByCtl() {
        let rig = Rig(hides: false, edge: false)
        defer { rig.close() }
        func says(_ words: String) -> String? {
            rig.app.focusCommand(words).split(separator: " ").first { $0.hasPrefix("edge=") }.map { String($0.dropFirst(5)) }
        }
        #expect(says("on") == "-" && rig.model.onFocusLoss == .hide)
        #expect(says("edge on") == "-" && rig.model.onFocusLoss == .edge)
        rig.show()
        rig.switchAway()
        #expect(says("state") == "left")
        #expect(says("edge over") == "left" && rig.panel.edge.out == EdgePlace.reach)
        #expect(says("edge away") == "left" && rig.panel.edge.out == 0)
        #expect(says("edge press") == "-" && rig.panel.wantShown)
        rig.settle()
        #expect(rig.panel.isVisible)
    }
}
