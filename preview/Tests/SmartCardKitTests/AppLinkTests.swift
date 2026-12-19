import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

/// pack6 wiring (TerminalPreview): SmartKit hands the card the pane a mention was found in; `SmartCardLink` puts the card
/// in the host around every pane instead (Zembil's terminal container, below the chrome), with the mention's rectangle,
/// and closing some panes asks about the card's edits only when the file came from one of them.
@MainActor
@Suite("Smart card: the app's link", .serialized)
struct AppLinkTests {
    /// A host with a split inside: the pane sits off the host's origin, as a right-hand split does.
    @MainActor
    final class Split {
        let rig = Rig(size: CGSize(width: 1400, height: 760))
        let split = NSView(frame: CGRect(x: 18, y: 12, width: 1364, height: 696))
        let pane = Pane(frame: CGRect(x: 700, y: 0, width: 664, height: 696))
        let link: SmartCardLink

        init() {
            rig.host.addSubview(split)
            split.addSubview(pane)
            link = SmartCardLink(card: rig.presenter) { [rig] in rig.host }
        }

        func show(from rect: CGRect, in view: NSView) async {
            var ready = false
            rig.presenter.onReady = { _, _ in ready = true }
            link.show(target: rig.target, from: rect, in: view, keysToCard: false)
            await rig.until { ready }
        }
    }

    @Test func theCardLivesInTheHostAroundThePane() async throws {
        let s = Split()
        #expect(!s.link.isShowingCard)
        // A mention near the pane's left edge: in the host it lies right of the middle, so the card stands on its left.
        await s.show(from: CGRect(x: 40, y: 500, width: 160, height: 20), in: s.pane)
        #expect(s.link.isShowingCard)
        #expect(s.rig.presenter.host === s.rig.host)
        let card = try #require(s.rig.presenter.cardView)
        #expect(card.superview === s.rig.host)
        let mention = s.rig.host.convert(CGRect(x: 40, y: 500, width: 160, height: 20), from: s.pane)
        #expect(!card.frame.intersects(mention), "the card stands beside the mention: \(card.frame) \(mention)")
        #expect(card.frame.maxX <= mention.minX)
        // Inside the host's room, never in the pane alone (it would be cut by the split).
        #expect(s.rig.host.bounds.contains(card.frame))
        #expect(card.frame.minX < s.pane.convert(s.pane.bounds, to: s.rig.host).minX)
    }

    @Test func aLinkWithoutAMentionGrowsFromThePanesMiddle() async {
        let s = Split()
        await s.show(from: .zero, in: s.pane)
        #expect(s.link.isShowingCard && s.rig.presenter.host === s.rig.host)
        s.link.close()
        await s.rig.until { !s.link.isShowingCard }
        #expect(!s.link.isShowingCard)
    }

    @Test func aViewOutsideTheHostKeepsTheCard() async {
        let s = Split()
        let elsewhere = NSView(frame: CGRect(x: 0, y: 0, width: 900, height: 600))
        await s.show(from: CGRect(x: 40, y: 300, width: 100, height: 20), in: elsewhere)
        #expect(s.rig.presenter.host === elsewhere)
    }

    @Test func onlyTheSourcePanesCloseAsksAboutEdits() async {
        let s = Split()
        var ready = false
        s.rig.presenter.onReady = { _, _ in ready = true }
        s.link.show(target: s.rig.target, from: CGRect(x: 40, y: 500, width: 160, height: 20), in: s.pane, keysToCard: true)
        await s.rig.until { ready }
        #expect(s.rig.presenter.press("edit"))
        await s.rig.until { s.rig.presenter.isEditing }
        s.rig.presenter.codeView?.insertText("Y", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(s.link.isShowingUnsaved)
        // The file came from p1 (Rig.target): closing p2 goes on at once, nothing is asked.
        var answer: Bool?
        s.rig.presenter.confirmUnsaved(.closePane, closing: ["p2", "p3"]) { answer = $0 }
        #expect(answer == true)
        #expect(!s.rig.presenter.describe.contains("note=Unsaved changes"))
        // Closing p1 asks in the note; Cancel keeps the pane and the edits.
        answer = nil
        s.rig.presenter.confirmUnsaved(.closeTab, closing: ["p2", "p1"]) { answer = $0 }
        #expect(answer == nil)
        #expect(s.rig.presenter.describe.contains("note=Unsaved changes"))
        #expect(s.rig.presenter.press("cancel"))
        #expect(answer == false && s.link.isShowingUnsaved)
        // Quitting asks whatever pane it came from; Discard lets it go.
        answer = nil
        s.rig.presenter.confirmUnsaved(.quit, closing: []) { answer = $0 }
        #expect(answer == nil)
        #expect(s.rig.presenter.press("discard"))
        #expect(answer == true && !s.link.isShowingUnsaved)
    }
}
