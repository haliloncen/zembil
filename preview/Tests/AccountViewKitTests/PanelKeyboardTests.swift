import AccountKit
import AppKit
import CoreGraphics
import Foundation
import Testing
@testable import AccountViewKit

// The checker of fix/v2-accounts-menubar (2026-12-18) found three things the toggle tests could not see, because they
// never handed an event through the panel's own `sendEvent` and never pressed a key in it:
// - `HangingPanel.noteEscape` asked every event for its `keyCode`, and AppKit raises an exception for that on a click,
//   a move or a scroll: the first click in the panel crashed Zembil or was lost;
// - an Esc held past the 1.5 s wait stayed "down" for ever, so the next close by a click kept an invisible panel holding
//   the keyboard;
// - opened by a click the panel took the keyboard and AppKit gave its first switch the focus, unseen: a stray Space took
//   the active account out of auto-switch; no control drew a focus ring and the buttons could not be reached.
// Everything here stays off the screen; no window of a test ever becomes key (the panel's `takeKey` is recorded, and a
// panel that is handed a click is not allowed to become key at all).

/// A view that counts the mouse events it gets.
@MainActor
private final class EventRecorder: NSView {
    var downs = 0, ups = 0
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { downs += 1 }
    override func mouseUp(with event: NSEvent) { ups += 1 }
    override func scrollWheel(with event: NSEvent) {}
}

@MainActor
private func key(_ code: UInt16, _ characters: String, type: NSEvent.EventType = .keyDown, shift: Bool = false, repeat r: Bool = false,
                 window: NSWindow? = nil) throws -> NSEvent {
    try #require(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: shift ? [.shift] : [], timestamp: 0, windowNumber: window?.windowNumber ?? 0,
                                  context: nil, characters: characters, charactersIgnoringModifiers: characters, isARepeat: r, keyCode: code))
}

@Suite("Accounts: the panel's events and keyboard", .serialized)
@MainActor
struct PanelKeyboardTests {
    // MARK: every event goes through sendEvent

    /// A click, a move and a scroll go through `HangingPanel.sendEvent` and reach the view; none of them is asked for a key
    /// code. Before the fix the first mouse-down aborted the process ("Invalid message sent to event", the checker's probe).
    @Test func everyKindOfEventGoesThroughThePanelsSendEvent() throws {
        _ = NSApplication.shared
        let panel = HangingPanel(contentRect: NSRect(x: -30000, y: 400, width: 200, height: 100), styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.mayBecomeKey = false
        panel.becomesKeyOnlyIfNeeded = true
        let recorder = EventRecorder(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        panel.contentView = recorder
        panel.orderBack(nil)
        defer { panel.orderOut(nil); panel.close() }
        var escapes = 0
        panel.onEscape = { escapes += 1 }

        let t = ProcessInfo.processInfo.systemUptime
        panel.sendEvent(Clicks.event(.leftMouseDown, in: panel, at: NSPoint(x: 50, y: 50), time: t))
        panel.sendEvent(Clicks.event(.leftMouseUp, in: panel, at: NSPoint(x: 50, y: 50), time: t + 0.05))
        #expect(recorder.downs == 1 && recorder.ups == 1, "the click reached the view")
        panel.sendEvent(Clicks.event(.mouseMoved, in: panel, at: NSPoint(x: 60, y: 40), time: t + 0.1))
        panel.sendEvent(Clicks.event(.rightMouseDown, in: panel, at: NSPoint(x: 60, y: 40), time: t + 0.2))
        panel.sendEvent(Clicks.event(.rightMouseUp, in: panel, at: NSPoint(x: 60, y: 40), time: t + 0.25))
        let wheel = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -3, wheel2: 0, wheel3: 0))
        panel.sendEvent(try #require(NSEvent(cgEvent: wheel)))
        // Tracking events have no view to go to here; the panel only notes them.
        for type in [NSEvent.EventType.mouseEntered, .mouseExited] {
            panel.noteEscape(try #require(NSEvent.enterExitEvent(with: type, location: .zero, modifierFlags: [], timestamp: t, windowNumber: panel.windowNumber,
                                                                 context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)))
        }
        #expect(!panel.escapeIsDown)
        // Keys still count: Esc down acts once and is noted, its key-up clears it.
        panel.sendEvent(try key(53, "\u{1B}", window: panel))
        #expect(escapes == 1 && panel.escapeIsDown)
        panel.sendEvent(try key(53, "\u{1B}", type: .keyUp, window: panel))
        #expect(!panel.escapeIsDown)
        #expect(!panel.isKeyWindow && !NSApp.isActive, "no test window took the keyboard or made this process active")
    }

    /// Esc held past the 1.5 s wait: the panel gives the keyboard back and the key-up goes to the terminal. The next close
    /// by a click must not wait for a key-up that will never come (the checker's probe: an invisible panel kept the keyboard
    /// for 1.5 s and the terminal got it back late).
    @Test func aStaleEscapeDoesNotKeepTheNextCloseWaiting() async throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        final class KeyableWindow: NSWindow { override var canBecomeKey: Bool { true } }
        let terminal = KeyableWindow(contentRect: NSRect(x: -24000, y: 400, width: 80, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
        terminal.isReleasedWhenClosed = false
        terminal.orderBack(nil)
        defer { terminal.orderOut(nil); terminal.close() }
        rig.previousKey = terminal
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        let esc = try key(53, "\u{1B}")
        window.noteEscape(esc)
        window.keyDown(with: esc)
        #expect(!rig.isOpen)
        // The fade (0.14 s), then the wait for the key-up (1.5 s at most); other suites share the main thread, so this
        // waits for the end rather than for a fixed time.
        try await Task.sleep(for: .milliseconds(1700))
        for _ in 0 ..< 40 where window.isVisible { try await Task.sleep(for: .milliseconds(100)) }
        #expect(rig.givenBack == [terminal] && !window.isVisible)
        #expect(!window.escapeIsDown, "the wait ran out: the key-up went elsewhere and is not waited for again")
        rig.pretendKey = false
        rig.clickItem()
        #expect(rig.isOpen)
        rig.clickItem()
        #expect(!rig.isOpen)
        // When the fade has ended the panel is either gone, or held invisible for a key-up (the bug): it must be gone.
        for _ in 0 ..< 40 where window.isVisible && !window.ignoresMouseEvents { try await Task.sleep(for: .milliseconds(50)) }
        #expect(!window.isVisible && window.alphaValue == 1 && !window.ignoresMouseEvents, "closed by a click, the panel is gone at once")
        #expect(rig.givenBack == [terminal, terminal], "and the keyboard went back at once")
    }

    /// An Esc that went down in one opening and came up elsewhere is forgotten when the panel opens again.
    @Test func anOpeningForgetsAnEarlierEscape() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        window.noteEscape(try key(53, "\u{1B}"))
        #expect(window.escapeIsDown)
        rig.panel.close(animated: false)
        rig.clickItem()
        #expect(rig.isOpen && !window.escapeIsDown)
    }

    // MARK: the focus

    /// Opened by a click, the panel holds the keyboard but no control has the focus: a stray Space changes nothing. Before
    /// the fix AppKit gave the active account's "In auto-switch" switch the focus, and Space turned it off.
    @Test func openedByAClickNoControlHasTheFocus() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.service.setUsageForTesting(AccountID("work"), UsageReading(fiveHour: UsageWindow(percent: 40, resetsAt: nil), weekly: UsageWindow(percent: 10, resetsAt: nil), fetchedAt: Date()))
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting)
        #expect(window.firstResponder === window, "no control has the focus at open (it was \(String(describing: window.firstResponder)))")
        let rotation = rig.service.accounts.map(\.inRotation), auto = rig.service.settings.autoSwitch, showsName = rig.panel.view.showsName
        (window.firstResponder as? NSView)?.keyDown(with: try key(49, " ", window: window))
        #expect(rig.service.accounts.map(\.inRotation) == rotation && rig.service.settings.autoSwitch == auto && rig.panel.view.showsName == showsName)
        // A control that had the focus in an earlier opening has lost it in the next.
        let row = try #require(rig.panel.view.rowView(AccountID("work")))
        window.makeFirstResponder(row.rotation)
        rig.clickItem()
        #expect(!rig.isOpen)
        rig.clickItem()
        #expect(rig.isOpen && window.firstResponder === window)
    }

    /// Tab walks the controls from the top, each with a focus ring; Shift-Tab walks back. The buttons (Refresh, Settings,
    /// Switch, Rules ›, Sign in, Save) are on the way, as are the switches and the display choice.
    @Test func tabWalksTheControlsWithARing() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.service.setUsageForTesting(AccountID("work"), UsageReading(fiveHour: UsageWindow(percent: 40, resetsAt: nil), weekly: UsageWindow(percent: 10, resetsAt: nil), fetchedAt: Date()))
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        let view = rig.panel.view
        // As in the app, "Rules ›" opens the settings window's Claude accounts section (feat/v2-sw-sections-b).
        var rulesOpened = 0
        view.onOpenRules = { rulesOpened += 1 }
        view.layoutSubtreeIfNeeded()
        #expect(!view.rules.rulesDisclosure.isHiddenOrHasHiddenAncestor)
        var seen: [NSResponder] = []
        for _ in 0 ..< 40 {
            window.keyDown(with: try key(48, "\t", window: window))
            guard let r = window.firstResponder, r !== window else { break }
            if let first = seen.first, r === first { break }
            seen.append(r)
            let control = try #require(r as? FocusableControl, "Tab lands only on our controls (\(type(of: r)))")
            #expect(control.showsFocusRing && control.focusRingMaskBounds != .zero, "\(type(of: r)) shows its ring")
        }
        // From the top down (the panel's content is flipped; in the window's coordinates a lower control has a lower top).
        let tops = seen.compactMap { r -> CGFloat? in (r as? NSView).map { $0.convert($0.bounds, to: nil).maxY } }
        #expect(zip(tops, tops.dropFirst()).allSatisfy { $1 <= $0 + 1 }, "Tab goes down the panel: \(tops)")
        let personal = try #require(view.rowView(AccountID("personal")))
        let expected: [(String, NSView)] = [("Refresh", view.refreshButton), ("Settings", view.settingsButton), ("Personal's Switch", personal.switchButton),
                                            ("Personal's switch", personal.rotation), ("Rules ›", view.rules.rulesDisclosure), ("auto-switch", view.rules.toggle),
                                            ("display", view.displaySegments), ("Show account name", view.nameSwitch),
                                            ("Sign in", view.signInButton), ("Save current login", view.addButton)]
        for (name, v) in expected where !v.isHiddenOrHasHiddenAncestor {
            // Refresh waits for the read budget here (the loop read at start): a dimmed button is skipped, as on macOS.
            if let pill = v as? PillButton, !pill.isEnabled || pill.isBusy {
                #expect(!seen.contains { $0 === v }, "Tab skips the dimmed \(name)")
                continue
            }
            #expect(seen.contains { $0 === v }, "Tab reaches \(name)")
        }
        #expect(!seen.contains { ($0 as? NSView)?.isHiddenOrHasHiddenAncestor == true }, "never a hidden control")
        // Shift-Tab goes back one.
        let here = try #require(window.firstResponder)
        window.keyDown(with: try key(48, "\t", shift: true, window: window))
        let back = try #require(window.firstResponder)
        window.keyDown(with: try key(48, "\t", window: window))
        #expect(back !== here && window.firstResponder === here)
        // Return on "Rules ›" asks the app to open the rules, once.
        window.makeFirstResponder(view.rules.rulesDisclosure)
        view.rules.rulesDisclosure.keyDown(with: try key(36, "\r", window: window))
        #expect(rulesOpened == 1)
    }

    /// With the focus, Space switches a switch and Return presses a button, once per press; a held key does not repeat it.
    @Test func spaceAndReturnActOnTheFocusedControl() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting)
        let view = rig.panel.view
        var names: [Bool] = [], settings = 0
        view.onShowsName = { names.append($0) }
        view.onOpenSettings = { settings += 1 }
        window.makeFirstResponder(view.nameSwitch)
        view.nameSwitch.keyDown(with: try key(49, " ", window: window))
        view.nameSwitch.keyDown(with: try key(49, " ", repeat: true, window: window))
        #expect(names == [true])
        window.makeFirstResponder(view.settingsButton)
        #expect(view.settingsButton.showsFocusRing)
        view.settingsButton.keyDown(with: try key(36, "\r", window: window))
        view.settingsButton.keyDown(with: try key(36, "\r", repeat: true, window: window))
        view.settingsButton.keyDown(with: try key(49, " ", window: window))
        #expect(settings == 2)
    }

    /// A click shows no ring: a switch clicked keeps the keyboard (Space, as on macOS) without a ring, a button never takes
    /// the focus from a click (a stray key after a click must not press it again), and a click on a control that shows
    /// the ring hides it. Outside the accounts panel (the dashboard) a button never takes the keyboard.
    @Test func aClickShowsNoRing() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting)
        let view = rig.panel.view
        let saved = KeyboardFocus.currentEvent
        defer { KeyboardFocus.currentEvent = saved }
        let down = Clicks.event(.leftMouseDown, in: window, at: NSPoint(x: 20, y: 20), time: rig.nextTime())
        KeyboardFocus.currentEvent = { down }
        #expect(!view.settingsButton.acceptsFirstResponder && !view.signInButton.acceptsFirstResponder && !view.rules.rulesDisclosure.acceptsFirstResponder,
                "a click gives a button no focus")
        #expect(view.nameSwitch.acceptsFirstResponder)
        window.makeFirstResponder(view.nameSwitch)
        #expect(!view.nameSwitch.showsFocusRing && view.nameSwitch.focusRingMaskBounds == .zero)
        // The keyboard moves the focus: the ring shows; a click on it hides it.
        KeyboardFocus.currentEvent = { nil }
        #expect(view.settingsButton.acceptsFirstResponder)
        window.makeFirstResponder(view.displaySegments)
        #expect(view.displaySegments.showsFocusRing)
        KeyboardFocus.currentEvent = { down }
        view.displaySegments.mouseDown(with: down)
        view.displaySegments.mouseUp(with: Clicks.event(.leftMouseUp, in: window, at: NSPoint(x: 20, y: 20), time: rig.nextTime()))
        #expect(!view.displaySegments.showsFocusRing && view.displaySegments.focusRingMaskBounds == .zero)
        // The standalone section in any other window: a button never takes the keyboard.
        KeyboardFocus.currentEvent = { nil }
        let section = rig.link.makeSection(theme: .dark)
        section.frame = NSRect(x: 0, y: 0, width: 520, height: section.preferredHeight(width: 520))
        let other = offscreenWindow(section, x: -28000, level: .normal)
        defer { other.orderOut(nil); other.close() }
        #expect(!section.rulesButton.acceptsFirstResponder)
        // In the settings window (feat/acct-settings) Tab reaches them: the window takes typing.
        let cards = rig.link.makeSection(theme: .dark, presentation: .settingsWindow)
        cards.onOpenRules = { _ in }
        cards.frame = NSRect(x: 0, y: 0, width: 520, height: cards.preferredHeight(width: 520))
        let settings = offscreenWindow(cards, x: -27000, level: .floating)
        defer { settings.orderOut(nil); settings.close() }
        cards.layoutSubtreeIfNeeded()
        #expect(cards.rulesButton.acceptsFirstResponder && cards.addButton.acceptsFirstResponder)
    }
}
