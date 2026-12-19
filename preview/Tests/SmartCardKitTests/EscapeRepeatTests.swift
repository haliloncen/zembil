import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

/// A held Esc does one thing, at its first press (the owner, 2026-12-18: held, it closed the language list and then the
/// settings): leave editing and keep the card, or close the card beside the list and keep the list. Its repeats do
/// nothing more, and once the card or the list it closed is gone they do not reach the program either (the checker: the
/// program never saw the press begin; Claude Code takes one Esc as "interrupt"); the key watch stays to the end of the
/// press. Without the keys the card takes no Esc at all, held or not, as before.
@MainActor
@Suite("Smart card: a held Esc", .serialized)
struct CardEscapeRepeatTests {
    func held(_ r: Rig) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                         characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: true, keyCode: 53)!
    }

    func released(_ r: Rig) -> NSEvent {
        NSEvent.keyEvent(with: .keyUp, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                         characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53)!
    }

    /// The app's way with a key: the presenter's monitor first, then the focused view (the pane logs what it gets).
    func route(_ e: NSEvent, _ r: Rig) {
        if !r.presenter.handle(key: e), e.type == .keyDown { r.window.firstResponder?.keyDown(with: e) }
    }

    @Test func leavingEditingKeepsTheCard() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isEditing && r.presenter.isCardOpen)
        for _ in 0 ..< 20 { #expect(r.presenter.handle(key: held(r))) }
        #expect(r.presenter.isCardOpen, "the repeats do not close the card")
        #expect(r.pane.keys.isEmpty)
        #expect(!r.presenter.handle(key: released(r)), "the release goes on")
        // A new press closes it; its repeats stay here, the card is gone and the pane gets nothing.
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isCardOpen)
        for _ in 0 ..< 20 { route(held(r), r) }
        #expect(r.pane.keys.isEmpty)
        #expect(r.presenter.watchesKeys, "the key watch stays to the end of the press")
        route(released(r), r)
        #expect(!r.presenter.watchesKeys)
        // No card, no keys: a new press and its repeats are the program's, as any key without the card.
        for e in [r.escape, held(r), held(r)] { route(e, r) }
        #expect(r.pane.keys == ["\u{1b}", "\u{1b}", "\u{1b}"])
    }

    /// The checker's case: the card has the keys, Esc held for 30 repeats. The press closes the card; the pane gets nothing.
    @Test func aHeldEscapeThatClosesTheCardSendsTheProgramNothing() async {
        let r = Rig()
        await r.open(keys: true)
        route(r.escape, r)
        #expect(!r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        for _ in 0 ..< 30 { route(held(r), r) }
        route(released(r), r)
        #expect(r.pane.keys.isEmpty)
        #expect(!r.presenter.watchesKeys)
        // The card again while the watch was still on: it comes back whole, keys and clicks.
        await r.open(keys: true)
        route(r.escape, r)
        #expect(!r.presenter.isCardOpen)
        await r.open(keys: true)
        #expect(r.presenter.watchesKeys && r.presenter.hasKeys)
        route(released(r), r) // the first press's release: the open card keeps its watch
        #expect(r.presenter.watchesKeys)
        #expect(!r.click(r.cardCentre), "the click reaches the card")
        route(r.space, r)
        #expect(!r.presenter.isCardOpen && r.pane.keys.isEmpty)
    }

    /// Another key pressed ends the held Esc (macOS repeats only the newest key): that key and its repeats are the program's.
    @Test func anotherKeyEndsIt() async {
        let r = Rig()
        await r.open(keys: true)
        route(r.escape, r)
        #expect(!r.presenter.isCardOpen)
        route(held(r), r)
        let letter = r.key("q", code: 12)
        route(letter, r)
        #expect(r.pane.keys == ["q"])
        #expect(!r.presenter.watchesKeys)
    }

    /// ⌥Esc with the keys closes the card and goes on to the program (as every other key does); so may its repeats.
    @Test func aModifiedEscapeIsNotHeldBack() async {
        let r = Rig()
        await r.open(keys: true)
        route(r.key("\u{1b}", code: 53, .option), r)
        #expect(!r.presenter.isCardOpen)
        #expect(r.pane.keys == ["\u{1b}"])
        #expect(!r.presenter.watchesKeys)
    }

    @Test func closingTheCardKeepsTheList() async {
        let r = Rig()
        let other = r.scratch.put("README.md", "# x\n")
        r.presenter.showList(targets: [r.target, SmartTarget(url: other, sourcePaneID: "p1")])
        #expect(r.presenter.handle(key: r.space))
        await r.settle(120)
        #expect(r.presenter.isCardOpen && r.presenter.isListOpen)
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isCardOpen && r.presenter.isListOpen)
        for _ in 0 ..< 20 { #expect(r.presenter.handle(key: held(r))) }
        #expect(r.presenter.isListOpen, "the repeats do not close the list")
        #expect(!r.presenter.handle(key: released(r)))
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isListOpen)
        for _ in 0 ..< 20 { route(held(r), r) }
        #expect(r.pane.keys.isEmpty)
    }

    @Test func withoutTheKeysEscIsTheProgramsHeldOrNot() async {
        let r = Rig()
        await r.open()
        #expect(!r.presenter.hasKeys)
        #expect(!r.presenter.handle(key: held(r)))
        #expect(!r.presenter.handle(key: r.escape))
        #expect(r.presenter.isCardOpen)
    }
}
