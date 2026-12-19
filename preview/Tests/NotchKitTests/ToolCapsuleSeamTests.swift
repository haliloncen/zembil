import AppKit
import Testing
import ToolKit
@testable import NotchKit

/// Where the tools lane's mark meets the capsule lane's time (`RunClock.widest`, `CapsuleFit.valueWidth`) and live contrast:
/// with the system's fonts, in a window that is never shown.
@MainActor @Suite(.serialized) struct ToolCapsuleSeamTests {
    private static func running(mark: ToolMark?, what: String = "pnpm test") -> CapsuleContent {
        var m = NotchModel()
        m.apply(state: .busy, tab: "1", name: "web", text: what, progress: nil, what: what, started: 0, mark: mark, now: 0)
        return CapsuleContent(m)
    }

    private static func shape(_ f: CapsuleFit) -> CapsuleShape {
        CapsuleShape(head: f.width, body: f.width, top: 3, bottom: 3 + f.height, shoulder: 33, radius: f.height / 2, alpha: 1)
    }

    private static func view(contrast: Bool = false, _ body: (CapsuleView) -> Void) {
        let saved = CapsuleView.options
        CapsuleView.options = .init(contrast: contrast, transparency: false, motion: false)
        defer { CapsuleView.options = saved }
        let v = CapsuleView(shape: CapsuleShape(head: 54, body: 54, top: 3, bottom: 27, shoulder: 33, alpha: 0))
        let window = NSWindow(contentRect: v.bounds, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = v
        body(v)
        v.stop()
    }

    /// The mark, the name and the time stand side by side, also when the time's place was made a step early for a wider text
    /// ("59:59" laid out for "1 sa …", "9 sa 59 dk" for "10 sa …").
    @Test func theMarkAndTheTimeBothFit() {
        let c = Self.running(mark: .tests)
        Self.view { v in
            for mascot in [true, false] {
                for t in [42.0, 598, 3599, 3660, 35940, 36060] {
                    let f = CapsuleFit.make(c, height: 24, room: 260, mascot: mascot, now: t)
                    #expect(!f.isCompact && f.hasValue, "\(t) mascot \(mascot)")
                    let x = try! #require(f.toolX, "\(t) mascot \(mascot)")
                    // In the fit itself: mark, gap, name, then the value's own place from the right.
                    #expect(x + CapsuleFit.tool + CapsuleFit.toolGap <= f.leadX + 0.5)
                    let nameEnd = f.leadX + CapsuleText.width(f.lead, .lead) + (f.sub.isEmpty ? 0 : 6 + CapsuleText.width(f.sub, .sub))
                    #expect(nameEnd <= f.width - f.valueRight - f.valueWidth + 0.5, "\(RunClock.text(t)) mascot \(mascot)")
                    #expect(CapsuleText.width(RunClock.text(t), .value) <= f.valueWidth + 0.5)
                    // On screen.
                    v.show(c, f, goal: Self.shape(f), now: t, animate: false)
                    let line = try! #require(v.toolsForTesting.last)
                    let mark = try! #require(line.frame, "the mark is drawn")
                    #expect(line.mark == .tests)
                    #expect(mark.maxX <= line.lead.minX + 0.5 && !mark.intersects(line.value), "\(RunClock.text(t)) mascot \(mascot)")
                    #expect(line.lead.minX + CapsuleText.width(f.lead, .lead) <= line.value.maxX - CapsuleText.width(RunClock.text(t), .value) + 0.5)
                }
            }
        }
    }

    /// The mark asks for its 18 pt and gets them: the same words and time without a mark are that much narrower, the time's
    /// place is the same.
    @Test func theMarkTakesNoRoomFromTheTime() {
        for t in [42.0, 3599, 35940] {
            let marked = CapsuleFit.make(Self.running(mark: .tests), height: 24, room: 400, mascot: true, now: t)
            let bare = CapsuleFit.make(Self.running(mark: nil), height: 24, room: 400, mascot: true, now: t)
            #expect(marked.valueWidth == bare.valueWidth && marked.valueRoom == bare.valueRoom)
            #expect(marked.width - bare.width >= CapsuleFit.tool + CapsuleFit.toolGap - 1 && marked.width - bare.width <= CapsuleFit.tool + CapsuleFit.toolGap + 2)
        }
    }

    /// Increase Contrast switched while it shows: the mark brightens with the words, at once.
    @Test func theMarkFollowsContrastLive() {
        let c = Self.running(mark: .claude, what: "Claude Code")
        Self.view { v in
            let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 42)
            v.show(c, f, goal: Self.shape(f), now: 42, animate: false)
            #expect(abs((v.toolsForTesting.last?.ink ?? 0) - 0.86) < 0.01)
            CapsuleView.options.contrast = true
            v.matchSettings()
            #expect(abs((v.toolsForTesting.last?.ink ?? 0) - 1) < 0.01)
            CapsuleView.options.contrast = false
            v.matchSettings()
            #expect(abs((v.toolsForTesting.last?.ink ?? 0) - 0.86) < 0.01)
        }
    }
}
