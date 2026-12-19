import AppKit
import Testing
@testable import NotchKit

/// The app's own notices with pills (an update that is ready, docs/v2/updates.md): a result with at most two actions of
/// its own, shown as the question card's pills; a click names the notice and the action.
@MainActor @Suite(.serialized) struct NoticeActionTests {
    private let pills = [NotchAction(id: "restart", title: "Restart Now"), NotchAction(id: "notes", title: "Release Notes")]

    private func notice(_ state: NotchState = .done, actions: [NotchAction]) -> NotchModel {
        var m = NotchModel()
        m.apply(state: state, tab: "update", name: "It installs when you quit.", text: "", progress: nil, headline: "Zembil 0.3 is ready",
                actions: actions, now: 0)
        return m
    }

    @Test func aResultWithActionsOpensAsTheQuestionCard() {
        let m = notice(actions: pills)
        #expect(m.focus?.actions == pills)
        #expect(m.view(hover: false, peek: true, suppressed: false) == .ask)
        #expect(m.view(hover: false, peek: false, suppressed: false) == .dot)
        // Without actions a result stays the plain toast.
        #expect(notice(actions: []).view(hover: false, peek: true, suppressed: false) == .toast)
    }

    @Test func onlyResultsCarryActionsAndAtMostTwo() {
        #expect(notice(.busy, actions: pills).focus?.actions.isEmpty == true)
        #expect(notice(.waiting, actions: pills).focus?.actions.isEmpty == true)
        let three = pills + [NotchAction(id: "x", title: "X")]
        #expect(notice(.failed, actions: three).focus?.actions == pills)
        let long = NotchAction(id: "long", title: String(repeating: "a", count: 80))
        #expect(notice(actions: [long]).focus?.actions.first?.title.count ?? 0 <= 32)
    }

    @Test func newActionsAreAChange() {
        var m = notice(actions: [])
        let changed = m.apply(state: .done, tab: "update", name: "It installs when you quit.", text: "", progress: nil,
                              headline: "Zembil 0.3 is ready", actions: pills, now: 1)
        #expect(changed)
        #expect(m.focus?.actions == pills)
    }

    private static func presenter(plain: Bool) -> IslandPresenter {
        let screen = plain ? CGRect(x: -40000, y: 0, width: 1920, height: 1080) : CGRect(x: -40000, y: 0, width: 1512, height: 982)
        let bar: CGFloat = plain ? 30 : 37
        let visible = CGRect(x: screen.minX, y: 0, width: screen.width, height: screen.height - bar)
        let geometry = plain
            ? ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 0, left: nil, right: nil)
            : ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 32,
                                  left: CGRect(x: screen.minX, y: screen.maxY - 32, width: 664, height: 32),
                                  right: CGRect(x: screen.minX + 664 + 185, y: screen.maxY - 32, width: 663, height: 32))
        let p: IslandPresenter = plain ? CapsulePresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
            : IslandPresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
        p.offscreen = true
        return p
    }

    /// In the notch's card and the capsule's alike: the two pills side by side, the first one the primary, inside the card;
    /// a click says which notice and which action, and nothing else (no tab opens, no answer is sent).
    @Test func thePillsAreTheNoticesOwn() throws {
        for plain in [false, true] {
            let note: Comment = plain ? "capsule" : "notch"
            let p = Self.presenter(plain: plain)
            defer { p.tearDown() }
            var actions: [String] = []
            var other: [String] = []
            p.onAction = { actions.append("\($0) \($1)") }
            p.onOpenRow = { other.append("open \($0)") }
            p.onAnswer = { other.append("answer \($0) \($1)") }
            var scene = IslandScene(model: notice(actions: pills))
            scene.peek = true
            scene.answers = true
            p.update(scene, animated: false)
            #expect(p.view == .ask, note)
            #expect(Set(p.buttons.keys) == ["restart", "notes"], note)
            let restart = try #require(p.buttons["restart"], note)
            let notes = try #require(p.buttons["notes"], note)
            #expect(restart.frame.maxX < notes.frame.minX, note)
            #expect(abs(restart.frame.width - notes.frame.width) < 0.5, note)
            #expect(restart.frame.minY == notes.frame.minY, note)
            let card = try #require(restart.superview, note)
            #expect(card.bounds.contains(restart.frame) && card.bounds.contains(notes.frame), note)
            restart.performClick()
            notes.performClick()
            #expect(actions == ["update restart", "update notes"], note)
            #expect(other.isEmpty, note)
        }
    }
}
