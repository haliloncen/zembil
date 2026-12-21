import CoreGraphics
import Testing
import ToolKit
@testable import NotchKit

/// The tool's mark and state words on the island and the capsule (`ToolKit`).
@Suite struct ToolNotchTests {
    /// A tab named after an agent's topic keeps its name on the island.
    @Test func aTopicIsWholeOnTheIsland() {
        let topic = "Move the whole settings page to SwiftUI."
        var m = NotchModel()
        _ = m.apply(state: .busy, tab: "1", name: topic, text: "", progress: nil, what: "Claude Code", mark: .claude, now: 10)
        #expect(m.focus?.name == topic)
    }

    /// The capsule is narrower than a topic: the agent gives up its verb, the topic its end, and neither goes away.
    @Test func theCapsuleCutsATopicAtItsEnd() {
        let topic = "Move the whole settings page to SwiftUI."
        func content(_ state: NotchState, _ name: String, text: String = "", mark: ToolMark? = .claude) -> CapsuleContent {
            var m = NotchModel()
            _ = m.apply(state: state, tab: "1", name: name, text: text, progress: nil, headline: "Claude Code is working", what: "Claude Code", mark: mark, now: 10)
            return CapsuleContent(m)
        }
        for mascot in [true, false] {
            let f = CapsuleFit.make(content(.busy, topic), height: 24, room: 260, mascot: mascot, now: 52)
            #expect(f.lead == "Claude Code" && f.sub.hasSuffix("…") && topic.hasPrefix(f.sub.dropLast()) && f.sub.count > 4 && f.width <= 260, "\(f.sub), \(f.width)")
            #expect(f.subX + CapsuleText.width(f.sub, .sub) <= f.width - f.valueRight - f.valueWidth + 0.5)
        }
        // One that fits stays whole, and where there is hardly any room the agent is alone as before.
        #expect(CapsuleFit.make(content(.busy, "Tests"), height: 24, room: 260, mascot: true, now: 52).sub == "Tests")
        let narrow = CapsuleFit.make(content(.busy, topic), height: 24, room: 200, mascot: true, now: 52)
        #expect(narrow.lead == "Claude Code" && narrow.sub.isEmpty)
        // VoiceOver has all of it.
        #expect(content(.busy, topic).spoken(now: 52).contains(topic))
    }

    @Test func theModelKeepsTheMarkAndCleansTheWords() {
        var m = NotchModel()
        _ = m.apply(state: .done, tab: "1", name: "web", text: "pnpm test", progress: nil, headline: "pnpm test · 214 passed", what: "pnpm test",
                    mark: .tests, status: "214 passed\u{202E}\u{0007}", now: 10)
        let item = try! #require(m.focus)
        #expect(item.mark == .tests)
        #expect(item.status == "214 passed")
        // An empty status is no status.
        _ = m.apply(state: .done, tab: "1", name: "web", text: "pnpm test", progress: nil, mark: .tests, status: "\u{200B}", now: 11)
        #expect(m.focus?.status == nil)
    }

    @Test func aNewMarkIsAChange() {
        var m = NotchModel()
        _ = m.apply(state: .busy, tab: "1", name: "web", text: "", progress: nil, what: "Claude Code", mark: .claude, now: 10)
        let first = try! #require(m.focus)
        _ = m.apply(state: .busy, tab: "1", name: "web", text: "", progress: nil, what: "Claude Code", mark: .claude, now: 11)
        #expect(NotchModel.looksSame(m.focus, first))
        _ = m.apply(state: .busy, tab: "1", name: "web", text: "", progress: nil, what: "Claude Code", mark: .agent, now: 12)
        #expect(m.focus?.mark == .agent && !NotchModel.looksSame(m.focus, first))
        _ = m.apply(state: .busy, tab: "1", name: "web", text: "", progress: nil, what: "Claude Code", mark: .claude, status: "working", now: 13)
        #expect(!NotchModel.looksSame(m.focus, first))
    }

    private func item(mark: ToolMark?) -> NotchModel {
        var m = NotchModel()
        _ = m.apply(state: .busy, tab: "1", name: "web", text: "", progress: nil, what: "pnpm test", mark: mark, now: 10)
        return m
    }

    @Test func theCapsuleMakesRoomForTheMark() {
        let measure: (String, CapsuleText.Style) -> CGFloat = { s, _ in CGFloat(s.count) * 7 }
        for mascot in [false, true] {
            let bare = CapsuleFit.make(CapsuleContent(item(mark: nil)), height: 24, room: 400, mascot: mascot, measure: measure)
            let marked = CapsuleFit.make(CapsuleContent(item(mark: .tests)), height: 24, room: 400, mascot: mascot, measure: measure)
            #expect(bare.toolX == nil)
            let x = try! #require(marked.toolX)
            #expect(marked.width >= bare.width + CapsuleFit.tool + CapsuleFit.toolGap - 0.5, "mascot \(mascot)")
            // The mark sits before the words, never on the state mark or the mascot.
            #expect(x + CapsuleFit.tool + CapsuleFit.toolGap <= marked.leadX + 0.5, "mascot \(mascot)")
            // Compact, there is no room for it.
            let compact = CapsuleFit.make(CapsuleContent(item(mark: .tests)), height: 24, room: 400, mascot: mascot, wide: false, measure: measure)
            #expect(compact.toolX == nil)
        }
    }
}
