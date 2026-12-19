// Issue #128 regression tests for our patched TerminalWakeupGate.schedule:
// a wakeup reported from inside a draw must never tick inline.
import Foundation
@testable import GhosttyTerminalFixed
import Testing

/// Stands in for libghostty: `draw` calls wakeup synchronously, as ghostty_surface_draw does.
private final class FakeEngine: @unchecked Sendable {
    let gate = TerminalWakeupGate()
    var queue: [@Sendable () -> Void] = []
    var ticks = 0
    var insideDraw = false
    var ticksInsideDraw = 0
    var wakeupDuringNextTick = false

    func wakeup() {
        gate.schedule(enqueue: { [self] in queue.append($0) }) { [self] in
            ticks += 1
            if insideDraw { ticksInsideDraw += 1 }
            if wakeupDuringNextTick {
                wakeupDuringNextTick = false
                wakeup()
            }
        }
    }

    func draw(wakeups: Int = 1) {
        insideDraw = true
        for _ in 0 ..< wakeups { wakeup() }
        insideDraw = false
    }

    func runQueue() {
        while !queue.isEmpty { queue.removeFirst()() }
    }
}

@Suite("#128 wakeup never ticks inline")
struct WakeupNeverInlineTests {
    @Test func wakeupInsideDrawWaitsForTheQueue() {
        let engine = FakeEngine()
        engine.draw()
        #expect(engine.ticks == 0)
        engine.runQueue()
        #expect(engine.ticks == 1)
        #expect(engine.ticksInsideDraw == 0)
    }

    @Test func manyWakeupsInOneDrawCoalesce() {
        let engine = FakeEngine()
        engine.draw(wakeups: 50)
        #expect(engine.queue.count == 1)
        engine.runQueue()
        #expect(engine.ticks == 1)
    }

    @Test func wakeupDuringTickIsNotLost() {
        let engine = FakeEngine()
        engine.wakeupDuringNextTick = true
        engine.wakeup()
        engine.runQueue()
        #expect(engine.ticks == 2)
    }
}
