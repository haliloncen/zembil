import AppKit
import Testing
@testable import AccountViewKit
@testable import ZembilMenuKit

/// fix/panel-motion: Zembil's panel grows and shrinks as the accounts panel does (`PanelMotionTests`): its bottom edge
/// moves with what lies above it, on the same spring.
@Suite("Zembil menu: the height moves with the parts", .serialized)
@MainActor struct HeightTests {
    /// A problem with the shortcut comes under the header, a tab closes, another opens: at every frame the panel's foot is
    /// as far from its edge as at rest and the line of the tabs as far from the list, and the header stands still.
    @Test func theEdgeMovesWithTheParts() throws {
        let rig = Rig(state(tabs: 3), reducedMotion: false)
        rig.clickItem()
        defer { rig.controller.close(animated: false) }
        let view = rig.controller.view, window = try #require(rig.controller.windowForTesting)
        view.layoutSubtreeIfNeeded()
        var now: CFTimeInterval = 100
        view.motion.followsDisplay = false
        view.motion.clock = { now }
        let quit = try #require(view.footer.last), top = window.frame.maxY
        func foot() -> CGFloat { window.frame.height - quit.frame.maxY }
        func list() -> CGFloat { view.hairline.frame.minY - view.list.convert(view.list.bounds, to: view).maxY }
        let atRest = (foot: foot(), list: list(), header: view.header.frame)

        let states = [state(tabs: 3, problem: "Another app has F2."), state(tabs: 2, problem: "Another app has F2."), state(tabs: 4)]
        for next in states {
            let from = window.frame.height
            view.apply(next, animated: true)
            #expect(window.frame.height == from, "it starts from where it stands")
            var frames = 0
            while view.motion.isMoving, frames < 500 {
                now += 0.01
                view.motion.step(at: now)
                frames += 1
                #expect(abs(foot() - atRest.foot) < 0.51 && abs(list() - atRest.list) < 0.51, "frame \(frames): \(foot()), \(list())")
                #expect(view.header.frame == atRest.header && window.frame.maxY == top)
            }
            view.layoutSubtreeIfNeeded()
            #expect(frames > 10 && window.frame.height != from && abs(window.frame.height - view.preferredHeight()) < 0.51)
        }
    }
}
