import AccountViewKit
import AppKit
import Testing
@testable import ZembilMenuKit

/// A responder at the end of the chain that counts the keys that reach it (a beep, in the app).
@MainActor
private final class KeyCounter: NSResponder {
    var keys: [UInt16] = []
    override func keyDown(with event: NSEvent) { keys.append(event.keyCode) }
}

/// The keys work as in a menu: ↑ ↓ go from line to line, ← → along a line, Tab and ⇧Tab through every item, Return or
/// Space chooses, ⌘Q quits; nothing is chosen until a key or the pointer chooses.
@Suite("Zembil menu: keyboard", .serialized)
@MainActor
struct KeyboardTests {
    let up: UInt16 = 126, down: UInt16 = 125, left: UInt16 = 123, right: UInt16 = 124, tab: UInt16 = 48, ret: UInt16 = 36, space: UInt16 = 49

    @Test func theFocusWalksTheLines() {
        var f = ZembilMenuFocus(lines: [[.toggle], [.newTab, .settings, .agents], [.open(row: "t1", pane: nil)], [.about, .tour, .quit]])
        #expect(f.current == nil)
        f.move(.down)
        #expect(f.current == .toggle)
        f.move(.down)
        #expect(f.current == .newTab)
        f.move(.right)
        f.move(.right)
        #expect(f.current == .agents)
        f.move(.right)
        #expect(f.current == .agents, "the end of a line stays")
        f.move(.down)
        #expect(f.current == .open(row: "t1", pane: nil))
        f.move(.down)
        #expect(f.current == .about)
        f.move(.up)
        f.move(.up)
        #expect(f.current == .newTab, "up into a line of three takes its first")
        f.move(.up)
        f.move(.up)
        #expect(f.current == .toggle, "the top stays")
    }

    @Test func tabGoesThroughEverythingAndAround() {
        var f = ZembilMenuFocus(lines: [[.toggle], [.newTab, .settings, .agents], [.about, .tour, .quit]])
        var seen: [ZembilMenuAction] = []
        for _ in 0 ..< 8 {
            f.move(.next)
            seen.append(f.current!)
        }
        #expect(seen == [.toggle, .newTab, .settings, .agents, .about, .tour, .quit, .toggle])
        f.move(.previous)
        #expect(f.current == .quit)
        var g = ZembilMenuFocus(lines: [[.toggle], [.about, .tour, .quit]])
        g.move(.previous)
        #expect(g.current == .quit, "⇧Tab first takes the last item")
    }

    @Test func theChosenItemStaysWhenTheTabsChange() {
        var f = ZembilMenuFocus(lines: [[.toggle], [.open(row: "t1", pane: nil)], [.open(row: "t2", pane: nil)]])
        f.choose(.open(row: "t2", pane: nil))
        f.update(lines: [[.toggle], [.open(row: "t2", pane: nil)]])
        #expect(f.current == .open(row: "t2", pane: nil))
        f.update(lines: [[.toggle]])
        #expect(f.current == nil)
    }

    @Test func returnChoosesWhatTheArrowsReached() {
        let rig = Rig(state(tabs: 3))
        rig.clickItem()
        let view = rig.controller.view
        view.keyDown(with: key(down))
        view.keyDown(with: key(down))
        view.keyDown(with: key(right))
        #expect(view.focusedForTesting == .settings)
        #expect(view.ringShowsForTesting)
        #expect(view.item(.settings)?.isChosen == true)
        view.keyDown(with: key(ret, "\r"))
        #expect(rig.chosen == [.settings])
        #expect(!rig.controller.isOpen, "a choice closes the panel")
        // Further down are the tabs, and Space chooses too.
        rig.clickItem()
        for _ in 0 ..< 4 { view.keyDown(with: key(down)) }
        view.keyDown(with: key(space, " "))
        #expect(rig.chosen == [.settings, .open(row: "t2", pane: "4")])
    }

    @Test func aHeldReturnChoosesOnce() {
        let rig = Rig()
        rig.clickItem()
        let view = rig.controller.view
        view.keyDown(with: key(down))
        view.keyDown(with: key(ret, "\r", repeat: true))
        #expect(rig.chosen.isEmpty)
        view.keyDown(with: key(ret, "\r"))
        #expect(rig.chosen == [.toggle])
    }

    @Test func commandKeysWorkAtOnce() {
        let rig = Rig()
        rig.clickItem()
        #expect(rig.controller.view.handleKey(key(12, "q", flags: .command)))
        #expect(rig.chosen == [.quit])
        rig.clickItem()
        #expect(rig.controller.view.handleKey(key(17, "t", flags: .command)))
        rig.clickItem()
        #expect(rig.controller.view.handleKey(key(43, ",", flags: .command)))
        #expect(rig.chosen == [.quit, .newTab, .settings])
    }

    /// Letters typed in the panel are swallowed quietly, as in a menu; Esc and ⌘ keys the panel does not use go on.
    @Test func unusedKeysAreSwallowedQuietly() {
        let view = ZembilMenuView(state: state(), look: PanelLook(theme: .dark, motion: true))
        let counter = KeyCounter()
        view.nextResponder = counter
        view.keyDown(with: key(0, "a"))
        view.keyDown(with: key(122, "\u{F704}"))
        #expect(counter.keys.isEmpty)
        view.keyDown(with: key(53, "\u{1b}"))
        view.keyDown(with: key(7, "x", flags: .command))
        #expect(counter.keys == [53, 7])
    }

    @Test func thePointerChoosesWithoutARing() {
        let rig = Rig()
        rig.clickItem()
        let view = rig.controller.view
        view.keyDown(with: key(down))
        #expect(view.ringShowsForTesting)
        view.item(.agents)?.mouseEntered(with: press())
        #expect(view.focusedForTesting == .agents && !view.ringShowsForTesting)
        view.item(.agents)?.mouseExited(with: press())
        #expect(view.focusedForTesting == nil)
    }

    @Test func itOpensWithNothingChosenAndTheViewHasTheKeys() throws {
        let rig = Rig()
        rig.clickItem()
        rig.controller.view.keyDown(with: key(down))
        rig.clickItem()
        rig.clickItem()
        #expect(rig.controller.view.focusedForTesting == nil)
        #expect(rig.controller.windowForTesting?.firstResponder === rig.controller.view)
    }

    /// VoiceOver: a group named Zembil with labelled buttons; the tiles say their shortcuts too (they were tooltips only).
    @Test func voiceOverReadsLabelledButtons() {
        let rig = Rig(state(tabs: 2, accounts: ZembilMenuAccounts(name: "Work", fiveHour: 10, weekly: 20, usage: "u", spoken: "Claude accounts: Work")))
        rig.clickItem()
        let view = rig.controller.view
        #expect(view.accessibilityRole() == .group && view.accessibilityLabel() == "Zembil")
        for item in view.allItems where !item.isHidden {
            #expect(item.accessibilityRole() == .button)
            #expect(!(item.accessibilityLabel() ?? "").isEmpty, "\(item.action)")
        }
        #expect(view.item(.accounts)?.accessibilityLabel() == "Claude accounts: Work")
        #expect(view.item(.open(row: "t1", pane: "2"))?.accessibilityValue() as? String == "waiting for you, current tab")
        #expect(view.tiles.allSatisfy { $0.accessibilityHelp()?.isEmpty == false })
        #expect(view.item(.quit)?.accessibilityPerformPress() == true)
        #expect(rig.chosen == [.quit])
    }
}
