import CoreGraphics
import Foundation
import Testing
import TestWaits
@testable import NotchKit

/// The one watcher of the pointer that the perch watch, the game and the strolls share; without its event monitors, the
/// pointer is pretended.
@MainActor @Suite struct PointerWatchTests {
    private final class Heard { var perch: [CGPoint] = [], play: [CGPoint] = [] }

    @Test func everybodyHearsTheSameAtTheQuickestPace() async throws {
        let heard = Heard(), w = PointerWatch()
        w.listening = false
        var way = (0...8).map { CGPoint(x: 864, y: 700 + 40 * Double($0)) }
        w.locate = { way.count > 1 ? way.removeFirst() : way[0] }
        w.add("perch", pause: { _ in 0.25 }, moved: { heard.perch.append($0) })
        w.add("play", pause: { _ in 1.0 / 60 }, moved: { heard.play.append($0) })
        #expect(w.monitors.global == 0 && w.monitors.local == 0)
        w.setOff()
        #expect(w.isFollowing)
        await until { !w.isFollowing }
        #expect(!w.isFollowing)
        #expect(heard.perch == heard.play && heard.play.count == 9)
        // A fifth of a second of rest takes twelve looks at the quick listener's pace, one at the slow one's. The watch adds up
        // the pauses it asked for, not the time they took, so a slow machine counts the same.
        #expect(w.looks >= heard.play.count + 10, "\(w.looks) looks")
        let looks = w.looks
        try await Task.sleep(for: .milliseconds(300))
        #expect(w.looks == looks) // it rests: nobody looks any more
    }

    @Test func withoutListenersNothingRuns() async throws {
        let w = PointerWatch()
        w.listening = false
        var x = 0.0
        w.locate = { x += 1; return CGPoint(x: x, y: 0) } // a pointer that never rests
        w.add("play", pause: { _ in 1.0 / 60 }, moved: { _ in })
        w.setOff()
        await until { w.looks > 2 }
        #expect(w.isFollowing && w.looks > 2)
        w.remove("play")
        #expect(!w.isFollowing && w.names.isEmpty)
        let looks = w.looks
        try await Task.sleep(for: .milliseconds(150))
        #expect(w.looks == looks)
        // Nobody to tell: the first movement does not even start it.
        w.setOff()
        #expect(!w.isFollowing)
    }

    @Test func aPretendedPointerIsSeenLikeARealOne() async {
        let heard = Heard(), w = PointerWatch()
        w.listening = false
        w.locate = { CGPoint(x: -1, y: -1) }
        w.add("play", pause: { _ in 1.0 / 30 }, moved: { heard.play.append($0) })
        w.pretend(CGPoint(x: 10, y: 10))
        #expect(w.wakes == 1 && heard.play == [CGPoint(x: 10, y: 10)] && w.isFollowing)
        // While it follows, a movement does not wake it: only its looks see where the pointer went.
        for i in 1...20 { w.pretend(CGPoint(x: 10 + Double(i), y: 10)) }
        #expect(w.wakes == 1 && heard.play.count == 1)
        await until { !w.isFollowing }
        #expect(heard.play.last == CGPoint(x: 30, y: 10))
        w.pretend(nil)
        #expect(w.current() == CGPoint(x: -1, y: -1))
        w.remove("play")
    }
}
