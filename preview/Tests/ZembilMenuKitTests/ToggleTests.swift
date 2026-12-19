import AccountViewKit
import AppKit
import Testing
@testable import ZembilMenuKit

/// The item behaves as a menu bar extra: a click opens the panel, the same click again closes it and it stays closed,
/// a click elsewhere or Esc closes it, the other item's click closes it.
@Suite("Zembil menu: toggle", .serialized)
@MainActor
struct ToggleTests {
    @Test func aClickOpensThePanelWithTheKeyboard() {
        let rig = Rig()
        rig.clickItem()
        #expect(rig.controller.isOpen)
        #expect(rig.controller.openCount == 1)
        #expect(rig.keyboard.taken.count == 1 && rig.keyboard.taken.first === rig.controller.windowForTesting)
    }

    /// The root cause of a toggle that reopens: the outside-click monitor sees the press on the item's own button first
    /// and closes the panel, then the button's action finds it closed and opens it again.
    @Test func theSameClickAgainClosesItAndItStaysClosed() {
        let rig = Rig()
        rig.clickItem()
        rig.clickItem()
        #expect(!rig.controller.isOpen)
        #expect(rig.controller.openCount == 1, "the panel was opened again by the click that closed it")
        rig.clickItem()
        #expect(rig.controller.isOpen && rig.controller.openCount == 2)
    }

    /// A second display: AppKit keeps one window per menu bar and puts the button in only one of them, so a press on the
    /// item's copy comes from another window at the status bar's level. The monitor closes the panel on that press; the
    /// action the same press triggers must leave it closed. Opened from the copy, the panel hangs under the copy.
    @Test func theItemsCopyOnAnotherDisplayTogglesToo() throws {
        let rig = Rig()
        let copy = barWindow(x: -26000)
        rig.click(in: copy)
        #expect(rig.controller.isOpen)
        let frame = try #require(rig.controller.windowForTesting?.frame)
        #expect(abs(frame.midX - copy.frame.midX) < 1, "the panel hangs under the main display's item, not the copy that was pressed")
        #expect(frame.maxY <= copy.frame.minY + 0.5)
        rig.click(in: copy)
        #expect(!rig.controller.isOpen)
        #expect(rig.controller.openCount == 1, "the press that closed it opened it again")
        rig.click(in: copy)
        #expect(rig.controller.isOpen && rig.controller.openCount == 2)
        // From the copy to the item and back: each press on the other one closes it.
        rig.clickItem()
        #expect(!rig.controller.isOpen && rig.controller.openCount == 2)
    }

    /// The panel loses the keyboard to the very press on the item (the menu bar's window took it) before the button's
    /// action runs: that press closed it, so it stays closed.
    @Test func losingTheKeyboardToTheItemsOwnPressStaysClosed() throws {
        let rig = Rig()
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting)
        let event = press(in: rig.buttonWindow)
        rig.controller.currentEvent = { event }
        rig.controller.mouseDown(event, in: rig.buttonWindow)
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel)
        #expect(!rig.controller.isOpen)
        rig.item.click(event)
        #expect(!rig.controller.isOpen && rig.controller.openCount == 1)
        // Only that press: the next one opens it.
        rig.clickItem()
        #expect(rig.controller.isOpen && rig.controller.openCount == 2)
    }

    /// A click elsewhere that closed the panel is remembered for that click only: a later press on the item opens it.
    @Test func aClickElsewhereIsRememberedOnlyForItself() {
        let rig = Rig()
        rig.clickItem()
        let other = barWindow(x: -28000, level: .normal)
        let elsewhere = press(in: other)
        #expect(rig.controller.mouseDown(elsewhere, in: other))
        #expect(rig.controller.closingClick?.time == elsewhere.timestamp)
        rig.clickItem()
        #expect(rig.controller.isOpen && rig.controller.openCount == 2 && rig.controller.closingClick == nil)
    }

    /// The press that opened the panel, seen late by a monitor, does not close it.
    @Test func theOpeningPressIsNotAClickElsewhere() {
        let rig = Rig()
        let opening = press(in: barWindow(x: -27000, level: .normal))
        rig.controller.currentEvent = { opening }
        rig.item.click(opening)
        #expect(rig.controller.isOpen)
        #expect(!rig.controller.mouseDown(opening, in: nil))
        #expect(rig.controller.isOpen)
    }
}

@Suite("Zembil menu: closing and the keyboard", .serialized)
@MainActor
struct CloseTests {
    @Test func aClickElsewhereClosesIt() {
        let rig = Rig()
        rig.clickItem()
        let other = NSWindow(contentRect: NSRect(x: -30000, y: 0, width: 40, height: 40), styleMask: .borderless, backing: .buffered, defer: true)
        #expect(rig.controller.mouseDownElsewhere(in: other))
        #expect(!rig.controller.isOpen)
        rig.clickItem()
        // Another app: the global monitor knows no window.
        #expect(rig.controller.mouseDownElsewhere(in: nil))
        #expect(!rig.controller.isOpen)
    }

    @Test func aClickInThePanelLeavesItOpen() throws {
        let rig = Rig()
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting)
        #expect(!rig.controller.mouseDownElsewhere(in: panel))
        #expect(rig.controller.isOpen)
    }

    /// The accounts' item is another window of the menu bar: its press closes Zembil's panel before its own opens.
    @Test func theOtherItemsClickClosesThisOne() {
        let rig = Rig()
        let accountsBar = FakeStatusBar(x: -29000)
        let accountsSlot = accountsBar.addSlot() as! FakeStatusBar.Slot
        rig.clickItem()
        #expect(rig.controller.mouseDownElsewhere(in: accountsSlot.window))
        #expect(!rig.controller.isOpen)
        #expect(rig.controller.openCount == 1)
    }

    @Test func escClosesItOncePerPress() throws {
        let rig = Rig()
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting as? HangingPanel)
        panel.keyDown(with: key(53, "\u{1b}", repeat: true))
        #expect(rig.controller.isOpen, "a held Esc from before acts no more")
        panel.keyDown(with: key(53, "\u{1b}"))
        #expect(!rig.controller.isOpen)
    }

    @Test func aRightClickOrControlClickShowsTheClassicMenu() {
        let rig = Rig()
        var shown = 0
        rig.item.classicMenu = { NSMenu() }
        rig.item.presentMenu = { _, _ in shown += 1 }
        rig.clickItem()
        rig.clickItem(.rightMouseDown)
        #expect(!rig.controller.isOpen && shown == 1)
        rig.clickItem(.leftMouseDown, flags: .control)
        #expect(!rig.controller.isOpen && shown == 2)
        #expect(rig.controller.openCount == 1)
    }

    /// Opened by a click it takes the keyboard without activating Zembil; closed, the keyboard goes back to the window
    /// that had it, which is not brought forward.
    @Test func theKeyboardGoesBackWhereItWas() throws {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.clickItem()
        #expect(rig.keyboard.taken.count == 1)
        #expect(rig.controller.tookKey)
        rig.clickItem()
        #expect(rig.keyboard.givenBack.count == 1 && rig.keyboard.givenBack.first === terminal)
        // A hidden terminal panel is not given the keyboard (that would bring it out).
        terminal.orderOut(nil)
        rig.keyboard.key = terminal
        rig.clickItem()
        rig.clickItem()
        #expect(rig.keyboard.givenBack.count == 1)
    }

    @Test func aScriptOpensItWithoutTheKeyboard() {
        let rig = Rig()
        rig.controller.open(below: NSRect(x: -30000, y: 900, width: 30, height: 22), screen: nil, takeKey: false)
        #expect(rig.controller.isOpen && !rig.controller.tookKey && rig.keyboard.taken.isEmpty)
        rig.controller.close(animated: false)
        #expect(rig.keyboard.givenBack.isEmpty)
    }

    @Test func losingTheKeyboardClosesIt() throws {
        let rig = Rig()
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting)
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel)
        #expect(!rig.controller.isOpen)
    }

    @Test func theItemsHighlightFollowsThePanel() {
        let rig = Rig()
        rig.clickItem()
        #expect(rig.button.isHighlighted)
        rig.clickItem()
        #expect(!rig.button.isHighlighted)
    }

    /// A real menu bar button may let go of its highlight when its click ends: the item takes it again on the next turn.
    @Test func theHighlightIsTakenAgainAfterTheClickEnds() async throws {
        let rig = Rig()
        rig.clickItem()
        rig.button.highlight(false)
        try await Task.sleep(for: .milliseconds(30))
        #expect(rig.button.isHighlighted)
        rig.clickItem()
        try await Task.sleep(for: .milliseconds(30))
        #expect(!rig.button.isHighlighted, "closed, nothing takes it again")
    }

    @Test func removingTheItemClosesThePanel() {
        let rig = Rig()
        rig.clickItem()
        rig.item.show(false)
        #expect(!rig.controller.isOpen && rig.bar.removed == 1)
    }

    /// Off every screen the panel hangs where it was asked, never pulled onto a display (agent runs, pictures).
    @Test func offScreenItStaysOffScreen() throws {
        let rig = Rig()
        rig.clickItem()
        let frame = try #require(rig.controller.windowForTesting?.frame)
        #expect(!NSScreen.screens.contains { $0.frame.intersects(frame) })
        #expect(frame.width == ZembilMenuView.width)
    }
}
