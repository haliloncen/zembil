import AccountKit
import AppKit
import Foundation
import Testing
@testable import AccountViewKit

// The accounts panel behaves like a menu bar extra (fix/v2-accounts-menubar, the owner 2026-12-18: "clicking the icon again
// does not close it; it tries to open again"). A click on the item opens it, a second click on the same item closes it,
// a click elsewhere or Esc closes it. Everything here runs off the screen: the item's "menu bar" is a borderless window at
// x -30000, the panel is ordered in there too, clicks are NSEvents posted to this process's own queue (never CGEvent), and
// the panel never takes the keyboard (its `takeKey` is recorded instead).

/// A service on two made-up accounts whose clock stands at `t0`; Work is active.
@MainActor
private func toggleService() -> AccountService {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-toggle-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.test.toggle", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"),
                                 clock: { t0 })
    let service = AccountService(environment: env)
    var state = AccountsState()
    state.settings.enabled = true
    state.accounts = [Account(id: AccountID("work"), name: "Work", identity: AccountIdentity(email: "w@example.com")),
                      Account(id: AccountID("personal"), name: "Personal", identity: AccountIdentity(email: "p@example.com"))]
    service.setStateForTesting(state)
    service.setActiveForTesting(AccountID("work"))
    return service
}

/// A borderless window far off the screen, at the status bar's level, holding one view.
@MainActor
func offscreenWindow(_ view: NSView, x: CGFloat = -30000, level: NSWindow.Level = .statusBar) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: x, y: 400, width: view.frame.width, height: view.frame.height), styleMask: [.borderless],
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.level = level
    window.contentView = view
    window.orderBack(nil)
    return window
}

/// A menu bar off the screen: each slot's button lives in its own borderless window, as AppKit puts a status item's button
/// into an NSStatusBarWindow.
@MainActor
final class WindowedStatusBar: StatusBarHost {
    final class Slot: StatusBarSlot {
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 40, height: 24))
        let window: NSWindow
        var slotButton: NSButton? { button }
        init(x: CGFloat) { window = offscreenWindow(button, x: x) }
    }

    private(set) var slots: [Slot] = []

    func addSlot() -> StatusBarSlot {
        let slot = Slot(x: -30000 + CGFloat(slots.count) * 300)
        slots.append(slot)
        return slot
    }

    func removeSlot(_ slot: StatusBarSlot) { (slot as? Slot)?.window.orderOut(nil) }

    func close() { for s in slots { s.window.orderOut(nil); s.window.close() } }
}

/// Clicks handed out the way AppKit hands out a real one, without the event queue (a nested `nextEvent` in a test stops
/// the test runner's run loop): the panel's local monitor sees the mouse-down first, as AppKit calls local monitors when
/// it takes an event off the queue, then the window gives it to the view, which acts on mouse-down (a status item's
/// button) or on mouse-up (the panel's own buttons).
@MainActor
enum Clicks {
    private static var number = 100

    /// A mouse event; `of` gives a mouse-up the number of its mouse-down, as AppKit does for the two halves of a click.
    static func event(_ type: NSEvent.EventType, in window: NSWindow, at point: NSPoint, time: TimeInterval, count: Int = 1, of down: NSEvent? = nil) -> NSEvent {
        number += 1
        return NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: time, windowNumber: window.windowNumber, context: nil,
                                  eventNumber: down?.eventNumber ?? number, clickCount: count, pressure: type == .leftMouseDown ? 1 : 0)!
    }
}

@Suite("Accounts: the panel opens and closes like a menu", .serialized)
@MainActor
struct PanelToggleTests {
    /// The link with its item on an off-screen menu bar, and a panel that stays off the screen and never takes the keyboard.
    @MainActor
    final class Rig {
        let service = toggleService()
        let link: AccountsLink
        let bar = WindowedStatusBar()
        var keyRequests = 0
        /// The panel's alpha when it asked for the keyboard: 0 means before anything of it was drawn.
        var alphaAtKey: CGFloat?
        /// Whether the panel holds the keyboard, as the tests pretend; and who got it back.
        var pretendKey = false
        var previousKey: NSWindow?
        var givenBack: [NSWindow] = []
        /// The event AppKit would be handling now.
        var handling: NSEvent?
        /// Clicks a person makes are a good part of a second apart; the test's own clock keeps them so.
        private var clock = ProcessInfo.processInfo.systemUptime
        func nextTime() -> TimeInterval {
            clock = max(clock + 0.3, ProcessInfo.processInfo.systemUptime)
            return clock
        }

        init(menuBar: Bool = true) {
            _ = NSApplication.shared
            link = AccountsLink(service: service, mayRun: true)
            link.statusBar = bar
            link.makePanel = { [unowned self] service in
                let controller = AccountsPanelController(view: AccountsPanelView(service: service, theme: .dark))
                controller.present = { panel in
                    panel.setFrameOrigin(NSPoint(x: -30000, y: 900))
                    panel.orderBack(nil)
                }
                controller.watchesOtherApps = false
                controller.takeKey = { panel in
                    self.keyRequests += 1
                    self.alphaAtKey = panel.alphaValue
                    self.pretendKey = true
                }
                controller.keyWindow = { [unowned self] in self.previousKey }
                controller.isKey = { [unowned self] _ in self.pretendKey }
                controller.giveKeyBack = { [unowned self] window in self.givenBack.append(window) }
                controller.currentEvent = { [unowned self] in self.handling }
                // The pointer stays put, off every screen (the owner's is never read).
                controller.pointer = { NSPoint(x: -50000, y: -50000) }
                return controller
            }
            link.applyMenuBar(on: menuBar, display: .fiveHour)
            link.apply(switchOn: true)
        }

        var item: AccountStatusItem { link.statusItem! }
        var itemWindow: NSWindow { bar.slots[0].window }
        var panel: AccountsPanelController { link.panel! }
        var isOpen: Bool { link.panel?.isOpen ?? false }

        /// The panel's local monitor is installed only while it is open; it sees every mouse-down of Zembil's windows.
        func monitor(_ down: NSEvent) {
            if let panel = link.panel, panel.isOpen { panel.clickedElsewhere(down, inOtherApp: false) }
        }

        /// A click on a button that acts on mouse-down, as a status item's does.
        @discardableResult
        func click(_ button: NSButton, count: Int = 1, time: TimeInterval? = nil, seenFirstByOtherApps: Bool = false) -> NSEvent {
            let t = time ?? nextTime()
            let window = button.window!
            let point = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
            let down = Clicks.event(.leftMouseDown, in: window, at: point, time: t, count: count)
            if seenFirstByOtherApps, let panel = link.panel, panel.isOpen { panel.clickedElsewhere(down, inOtherApp: true) }
            monitor(down)
            handling = down
            if let action = button.action { NSApp.sendAction(action, to: button.target, from: button) }
            handling = Clicks.event(.leftMouseUp, in: window, at: point, time: t + 0.04, count: count, of: down)
            handling = nil
            return down
        }

        /// A click on one of the panel's own kind of buttons, which act on mouse-up; `held` long, ending `moved` away.
        func press(_ view: NSView, held: TimeInterval = 0.08, moved: CGFloat = 0) {
            let t = nextTime()
            let window = view.window!
            let point = view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil)
            let down = Clicks.event(.leftMouseDown, in: window, at: point, time: t)
            monitor(down)
            handling = down
            view.mouseDown(with: down)
            let up = Clicks.event(.leftMouseUp, in: window, at: NSPoint(x: point.x + moved, y: point.y), time: t + held, of: down)
            handling = up
            view.mouseUp(with: up)
            handling = nil
        }

        func clickItem(count: Int = 1) { click(bar.slots[0].button, count: count) }

        func close() {
            link.panel?.close(animated: false)
            link.apply(switchOn: false)
            service.stop()
            bar.close()
            link.panel?.windowForTesting?.close()
        }
    }

    @Test func aClickOpensASecondClosesAThirdOpens() throws {
        let rig = Rig()
        defer { rig.close() }
        #expect(!rig.isOpen)
        rig.clickItem()
        #expect(rig.isOpen)
        rig.clickItem()
        #expect(!rig.isOpen, "a second click on the item closes the panel")
        rig.clickItem()
        #expect(rig.isOpen)
        #expect(!NSApp.isActive, "no click made this process the active app")
    }

    /// The root cause, as it happens on a Mac with two displays (measured on the owner's Mac, 2026-12-18: one status item
    /// had six NSStatusBarWindows, one per display's menu bar and spares; its button sits in only one of them). A click on
    /// the item's copy on the other display lands in a window that is not the button's: the outside-click monitor closed
    /// the panel on that mouse-down, and the item's action, sent for the same mouse-down, opened it again.
    @Test func aSecondClickOnTheOtherDisplaysCopyCloses() throws {
        let rig = Rig()
        defer { rig.close() }
        let copy = NSButton(frame: NSRect(x: 0, y: 0, width: 40, height: 24))
        copy.target = rig.item.button?.target
        copy.action = rig.item.button?.action
        copy.sendAction(on: [.leftMouseDown, .rightMouseDown])
        let copyWindow = offscreenWindow(copy, x: -29000)
        defer { copyWindow.orderOut(nil); copyWindow.close() }
        rig.click(copy)
        #expect(rig.isOpen)
        rig.click(copy)
        #expect(!rig.isOpen, "the click that closed the panel must not open it again")
    }

    /// Opened from the settings window's "Change order…" (the item turned off): a second click on that button closes the
    /// panel. The button acts on mouse-up, after the monitor saw the mouse-down.
    @Test func aSecondClickOnTheSettingsWindowsButtonCloses() throws {
        let rig = Rig(menuBar: false)
        defer { rig.close() }
        let section = rig.link.makeSection(theme: .dark, presentation: .settingsWindow)
        section.onOpenRules = { [link = rig.link] rect in link.openPanel(below: rect) }
        section.frame = NSRect(x: 0, y: 0, width: 520, height: section.preferredHeight(width: 520))
        let window = offscreenWindow(section, x: -28000, level: .floating)
        defer { window.orderOut(nil); window.close() }
        section.layoutSubtreeIfNeeded()
        #expect(!section.rulesButton.isHidden)
        rig.press(section.rulesButton)
        #expect(rig.isOpen)
        rig.press(section.rulesButton)
        #expect(!rig.isOpen, "a second click on the button that opened it closes it")
        rig.press(section.rulesButton)
        #expect(rig.isOpen)
    }

    /// A slow press or a small drag on the settings window's "Change order…" closes the panel and leaves it closed: its
    /// mouse-up is known by the click's number, not by time and distance (the checker: a press of 2.5 s reopened it).
    @Test func aSlowPressOrASmallDragOnTheSettingsWindowsButtonLeavesItClosed() throws {
        let rig = Rig(menuBar: false)
        defer { rig.close() }
        let section = rig.link.makeSection(theme: .dark, presentation: .settingsWindow)
        section.onOpenRules = { [link = rig.link] rect in link.openPanel(below: rect) }
        section.frame = NSRect(x: 0, y: 0, width: 520, height: section.preferredHeight(width: 520))
        let window = offscreenWindow(section, x: -28000, level: .floating)
        defer { window.orderOut(nil); window.close() }
        section.layoutSubtreeIfNeeded()
        rig.press(section.rulesButton)
        #expect(rig.isOpen)
        rig.press(section.rulesButton, held: 2.5)
        #expect(!rig.isOpen, "a press of 2.5 s closes it and leaves it closed")
        rig.press(section.rulesButton)
        #expect(rig.isOpen)
        let room = min(10, section.rulesButton.bounds.width / 2 - 1)
        rig.press(section.rulesButton, moved: room)
        #expect(!rig.isOpen, "a drag of \(room) pt inside the button too")
        rig.press(section.rulesButton)
        #expect(rig.isOpen, "the next click opens it")
    }

    /// The island's menu chosen by one press-drag-release from the line: the mouse-up is the closing click's, but in the
    /// menu's window, and it opens the panel (the user asked for it).
    @Test func aMenuItemChosenByDraggingFromTheLineOpensIt() throws {
        let rig = Rig(menuBar: false)
        defer { rig.close() }
        let line = NSRect(x: 700, y: 1000, width: 220, height: 30)
        rig.link.openPanel(below: line)
        let island = NSButton(frame: NSRect(x: 0, y: 0, width: 220, height: 30))
        let islandWindow = offscreenWindow(island, x: -26000)
        defer { islandWindow.orderOut(nil); islandWindow.close() }
        let down = rig.click(island)
        #expect(!rig.isOpen)
        let menuWindow = offscreenWindow(NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 22)), x: -25000, level: .popUpMenu)
        defer { menuWindow.orderOut(nil); menuWindow.close() }
        rig.handling = Clicks.event(.leftMouseUp, in: menuWindow, at: NSPoint(x: 40, y: 10), time: down.timestamp + 0.9, of: down)
        rig.link.openPanel(below: line)
        rig.handling = nil
        #expect(rig.isOpen)
    }

    /// Whichever monitor sees the click first, the item's own action for that click does not open the panel again: here the
    /// monitor for other apps reports the mouse-down before the item handles it.
    @Test func aClickReportedByTheOtherAppsMonitorFirstDoesNotReopen() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.clickItem()
        #expect(rig.isOpen)
        rig.click(rig.bar.slots[0].button, seenFirstByOtherApps: true)
        #expect(!rig.isOpen)
    }

    /// Outside the panel a click closes it; inside it does not; a click whose action is someone else's opens nothing.
    @Test func aClickElsewhereClosesAndOneInsideDoesNot() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.clickItem()
        let panelWindow = try #require(rig.panel.windowForTesting)
        let inside = Clicks.event(.leftMouseDown, in: panelWindow, at: NSPoint(x: 100, y: 60), time: rig.nextTime())
        rig.monitor(inside)
        #expect(rig.isOpen, "a click inside the panel keeps it")
        let other = NSButton(frame: NSRect(x: 0, y: 0, width: 60, height: 24))
        let otherWindow = offscreenWindow(other, x: -27000, level: .normal)
        defer { otherWindow.orderOut(nil); otherWindow.close() }
        var otherActions = 0
        let target = ActionCounter { otherActions += 1 }
        other.target = target
        other.action = #selector(ActionCounter.fire)
        rig.click(other)
        #expect(!rig.isOpen && otherActions == 1)
        // The next click on the item opens it again: only the click that closed it is forgotten.
        rig.clickItem()
        #expect(rig.isOpen)
    }

    @Test func escapeClosesIt() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        let esc = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                                characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53))
        window.keyDown(with: esc)
        #expect(!rig.isOpen)
        rig.clickItem()
        #expect(rig.isOpen, "a click after Esc opens it again")
    }

    /// A double click is two clicks: open, then closed. A third opens again. Every state in between is defined.
    @Test func aRapidDoubleClickEndsClosed() throws {
        let rig = Rig()
        defer { rig.close() }
        let t = rig.nextTime()
        rig.click(rig.bar.slots[0].button, count: 1, time: t)
        rig.click(rig.bar.slots[0].button, count: 2, time: t + 0.12)
        #expect(!rig.isOpen)
        rig.click(rig.bar.slots[0].button, count: 3, time: t + 0.24)
        #expect(rig.isOpen)
        // Even while it still fades out, a click opens it again and it stays.
        rig.panel.close(animated: true)
        rig.clickItem()
        #expect(rig.isOpen)
    }

    /// Opened from the island's menu ("Rules and order…") while the item is off: a click on the island's line closes the
    /// panel (the menu opens there), and choosing the menu item again opens it: that is a new click, not the closing one.
    @Test func theIslandsMenuOpensItAgainAfterAClickOnTheLine() throws {
        let rig = Rig(menuBar: false)
        defer { rig.close() }
        let line = NSRect(x: 700, y: 1000, width: 220, height: 30)
        rig.link.openPanel(below: line)
        #expect(rig.isOpen)
        let island = NSButton(frame: NSRect(x: 0, y: 0, width: 220, height: 30))
        let islandWindow = offscreenWindow(island, x: -26000)
        defer { islandWindow.orderOut(nil); islandWindow.close() }
        rig.click(island)
        #expect(!rig.isOpen)
        // The menu item acts on its own mouse-up, in the menu, a moment later and somewhere else.
        let menuWindow = offscreenWindow(NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 22)), x: -25000, level: .popUpMenu)
        defer { menuWindow.orderOut(nil); menuWindow.close() }
        rig.handling = Clicks.event(.leftMouseUp, in: menuWindow, at: NSPoint(x: 40, y: 10), time: rig.nextTime())
        rig.link.openPanel(below: line)
        rig.handling = nil
        #expect(rig.isOpen)
    }

    /// A choice somewhere else that means "show the accounts" (the accounts row of Zembil's own menu bar panel, pack8) only
    /// opens: chosen while the panel is open it stays open, and the click that chose it is never taken for a closing one.
    @Test func showPanelOnlyOpens() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.link.showPanel()
        #expect(rig.isOpen)
        rig.link.showPanel()
        #expect(rig.isOpen)
        // The accounts' own openers still toggle.
        rig.clickItem()
        #expect(!rig.isOpen)
        // Closed by a click elsewhere, the choice made with that very click opens it all the same.
        rig.link.showPanel()
        let elsewhere = offscreenWindow(NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 22)), x: -25000, level: .popUpMenu)
        defer { elsewhere.orderOut(nil); elsewhere.close() }
        let down = Clicks.event(.leftMouseDown, in: elsewhere, at: NSPoint(x: 40, y: 10), time: rig.nextTime())
        rig.monitor(down)
        #expect(!rig.isOpen)
        rig.handling = Clicks.event(.leftMouseUp, in: elsewhere, at: NSPoint(x: 40, y: 10), time: down.timestamp + 0.05, of: down)
        rig.link.showPanel()
        rig.handling = nil
        #expect(rig.isOpen)
    }

    // MARK: the first frame (the faded look)

    /// The owner saw the panel faded at first, still faded after a click inside it, and dark after a click on a switch. A
    /// panel that is not key draws the inactive look of a window (the system's glass and shadow); it became key only when
    /// a control that takes the keyboard was clicked, because AppKit's `needsPanelToBecomeKey` follows
    /// `acceptsFirstResponder` (the switches, the choices, the sliders) and a card or the panel's ground do not.
    @Test func onlyAControlMadeThePanelKeyBefore() throws {
        let (service, _) = (toggleService(), ())
        let view = AccountsPanelView(service: service, theme: .dark)
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        let row = try #require(view.rowView(AccountID("personal")))
        #expect(row.rotation.needsPanelToBecomeKey, "a click on a card's switch makes the panel key")
        #expect(!row.needsPanelToBecomeKey, "a click on the card does not")
        #expect(!view.needsPanelToBecomeKey, "a click on the panel's ground does not")
    }

    /// Opened by a click, the panel asks for the keyboard at once, before its first frame is drawn (it fades in from 0), so
    /// the first frame has the look the owner saw only after clicking a switch. It never activates Zembil.
    @Test func openedByAClickItIsKeyFromTheFirstFrame() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.clickItem()
        #expect(rig.keyRequests == 1 && rig.alphaAtKey == 0)
        let window = try #require(rig.panel.windowForTesting)
        #expect(window.styleMask.contains(.nonactivatingPanel) && window.canBecomeKey && !window.canBecomeMain)
        // From the dashboard's button too.
        let dash = Rig(menuBar: false)
        defer { dash.close() }
        dash.link.openPanel(below: NSRect(x: 600, y: 900, width: 30, height: 24))
        #expect(dash.keyRequests == 1)
        #expect(!NSApp.isActive)
    }

    /// Closed by the item or by Esc, the keyboard goes back to the window of Zembil that had it; closed by a click in
    /// another app (the panel no longer holds the keyboard then) it stays where that click put it.
    @Test func theKeyboardGoesBackWhereItWas() async throws {
        let rig = Rig()
        defer { rig.close() }
        final class KeyableWindow: NSWindow { override var canBecomeKey: Bool { true } }
        let terminal = KeyableWindow(contentRect: NSRect(x: -24000, y: 400, width: 80, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
        terminal.isReleasedWhenClosed = false
        terminal.orderBack(nil)
        defer { terminal.orderOut(nil); terminal.close() }
        rig.previousKey = terminal
        rig.clickItem()
        rig.clickItem()
        // The fade's completion runs on the main actor, late on a busy machine: wait until the panel has gone.
        let window = try #require(rig.panel.windowForTesting)
        try await until(seconds: 5) { !window.isVisible }
        #expect(rig.givenBack == [terminal])
        // A click in another app took the keyboard before the panel went: nothing is given back.
        rig.clickItem()
        rig.pretendKey = false
        rig.panel.clickedElsewhere(Clicks.event(.leftMouseDown, in: terminal, at: .zero, time: rig.nextTime()), inOtherApp: true)
        try await until(seconds: 5) { !window.isVisible }
        #expect(rig.givenBack == [terminal])
    }

    /// Closed by Esc while the key is still down: the panel is gone from sight but keeps the keyboard until the key comes up,
    /// so its repeats never reach the terminal behind it; then the keyboard goes back.
    @Test func aHeldEscapeDoesNotTypeIntoTheTerminal() async throws {
        let rig = Rig()
        defer { rig.close() }
        final class KeyableWindow: NSWindow { override var canBecomeKey: Bool { true } }
        let terminal = KeyableWindow(contentRect: NSRect(x: -24000, y: 400, width: 80, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
        terminal.isReleasedWhenClosed = false
        terminal.orderBack(nil)
        defer { terminal.orderOut(nil); terminal.close() }
        rig.previousKey = terminal
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        func key(_ type: NSEvent.EventType, repeat r: Bool = false) throws -> NSEvent {
            try #require(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                          characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: r, keyCode: 53))
        }
        window.noteEscape(try key(.keyDown))
        window.keyDown(with: try key(.keyDown))
        #expect(!rig.isOpen)
        // The 0.14 s fade ends in a completion handler on the main actor, late on a busy machine: wait for its state, not
        // for a fixed time. The 1.5 s wait for the key-up only starts there, so nothing below races it.
        try await until(seconds: 5) { window.ignoresMouseEvents && window.alphaValue == 0 }
        #expect(window.isVisible && window.ignoresMouseEvents && window.alphaValue == 0 && rig.givenBack.isEmpty)
        for _ in 0 ..< 5 { window.keyDown(with: try key(.keyDown, repeat: true)) }
        window.noteEscape(try key(.keyUp))
        #expect(!window.isVisible && !window.ignoresMouseEvents && rig.givenBack == [terminal])
    }
}

/// Waits, 10 ms at a time, until `condition` holds or `seconds` have passed. The caller's `#expect` judges the state;
/// this only replaces a fixed sleep that a slow machine can outlast.
@MainActor
func until(seconds: Double, _ condition: () -> Bool) async throws {
    let deadline = ProcessInfo.processInfo.systemUptime + seconds
    while !condition(), ProcessInfo.processInfo.systemUptime < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
}

/// A target for a plain button's action.
@MainActor
final class ActionCounter: NSObject {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
    @objc func fire() { run() }
}
