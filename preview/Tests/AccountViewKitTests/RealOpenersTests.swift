import AccountKit
import AppKit
import Foundation
import Testing
@testable import AccountViewKit

// The accounts panel's other openers, the settings window's "Change order…" under the account cards (feat/acct-settings;
// before, the dashboard's Rules button) and the island's menu ("Rules and order…"), with the
// item's click in the order measured on the owner's Mac (fix/v2-menubar-real-clicks; the sequences and the probe are
// described in ZembilMenuKitTests/RealClicksTests.swift): a press on the item reaches the global monitor first, in the
// menu bar host's window with a real event number, and 7–15 ms later the local monitor, in our NSStatusBarWindow with
// event number 0 and a time of its own; here the panel loses the keyboard during that local press (as in the probe, where
// its own close took it; RealClicksTests also replays it without); then the item's action.
// The settings window and the island are Zembil's own windows: their clicks are local only, with real event numbers.

@Suite("Accounts: the other openers and the real order of a click", .serialized)
@MainActor
struct RealOpenersTests {
    typealias Rig = PanelToggleTests.Rig

    /// A window of Zembil's that takes the keyboard (the settings window, floating while Zembil is active).
    final class TerminalWindow: NSWindow { override var canBecomeKey: Bool { true } }

    /// A window number no window of this process has (the menu bar host's, 16603 on the owner's Mac).
    static let host: Int = {
        var n = 16603
        while NSApp.window(withWindowNumber: n) != nil { n += 1 }
        return n
    }()

    /// The item's click in the measured order, `at` seconds after `t0`, the local press `gap` later.
    static func clickItem(_ rig: Rig, t0: TimeInterval, at time: TimeInterval, gap: TimeInterval = 0.010) {
        let window = rig.itemWindow
        let f = window.frame
        let global = NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: f.midX, y: f.midY), modifierFlags: [], timestamp: t0 + time,
                                        windowNumber: host, context: nil, eventNumber: 3700 + Int(time * 10), clickCount: 1, pressure: 1)!
        if rig.isOpen { rig.panel.clickedElsewhere(global, inOtherApp: true) }
        let local = NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: f.width / 2, y: 12), modifierFlags: [], timestamp: t0 + time + gap,
                                       windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        rig.handling = local
        rig.monitor(local)
        if rig.pretendKey, let panel = rig.link.panel?.windowForTesting {
            rig.pretendKey = false
            NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel)
        }
        let button = rig.bar.slots[0].button
        NSApp.sendAction(button.action!, to: button.target, from: button)
        rig.handling = nil
    }

    /// A click on a button of one of Zembil's own windows that acts on mouse-up ("Change order…"): the local monitor
    /// sees the press, the window it is in takes the keyboard (the panel loses it during the press), then the mouse-up.
    static func pressButton(_ rig: Rig, _ button: NSView, t0: TimeInterval, at time: TimeInterval, held: TimeInterval = 0.09) {
        let window = button.window!
        let point = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        let down = Clicks.event(.leftMouseDown, in: window, at: point, time: t0 + time)
        rig.handling = down
        rig.monitor(down)
        if rig.pretendKey, window.canBecomeKey, let panel = rig.link.panel?.windowForTesting {
            rig.pretendKey = false
            NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel)
        }
        button.mouseDown(with: down)
        let up = Clicks.event(.leftMouseUp, in: window, at: point, time: t0 + time + held, of: down)
        rig.handling = up
        button.mouseUp(with: up)
        rig.handling = nil
    }

    /// The cards as the settings window shows them, in a floating window far off the screen, "Change order…" wired as the
    /// app wires it (two accounts: the button shows).
    private func settingsWindow(_ rig: Rig) -> (AccountsSectionView, NSWindow) {
        let section = rig.link.makeSection(theme: .dark, presentation: .settingsWindow)
        section.onOpenRules = { [link = rig.link] rect in link.openPanel(below: rect) }
        section.frame = NSRect(x: 0, y: 0, width: 520, height: section.preferredHeight(width: 520))
        let window = TerminalWindow(contentRect: NSRect(x: -28000, y: 400, width: 520, height: section.frame.height), styleMask: [.borderless],
                                    backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.contentView = section
        window.orderBack(nil)
        section.layoutSubtreeIfNeeded()
        return (section, window)
    }

    /// Opened from the settings window's "Change order…", it hangs from the item; one click on the item closes it, and the
    /// button opens it again.
    @Test func openedFromTheSettingsWindowTheItemClosesIt() {
        let rig = Rig()
        defer { rig.close() }
        let (section, window) = settingsWindow(rig)
        defer { window.orderOut(nil) }
        #expect(section.orderButtonForTesting.shown)
        let t0 = ProcessInfo.processInfo.systemUptime + 1
        Self.pressButton(rig, section.rulesButton, t0: t0, at: 0)
        #expect(rig.isOpen)
        Self.clickItem(rig, t0: t0, at: 0.9, gap: 0.011)
        #expect(!rig.isOpen, "the item's click closes the panel the settings window opened")
        Self.pressButton(rig, section.rulesButton, t0: t0, at: 1.8)
        #expect(rig.isOpen, "the button opens it again")
        Self.pressButton(rig, section.rulesButton, t0: t0, at: 2.6)
        #expect(!rig.isOpen, "and closes it")
    }

    /// The item closed it a moment ago: the settings window's button, pressed 0.2 s later, still opens it (the guard for
    /// the item's own late press is for presses in a menu bar window only).
    @Test func theSettingsWindowRightAfterTheItem() {
        let rig = Rig()
        defer { rig.close() }
        let (section, window) = settingsWindow(rig)
        defer { window.orderOut(nil) }
        let t0 = ProcessInfo.processInfo.systemUptime + 1
        Self.clickItem(rig, t0: t0, at: 0)
        Self.clickItem(rig, t0: t0, at: 0.7)
        #expect(!rig.isOpen)
        Self.pressButton(rig, section.rulesButton, t0: t0, at: 0.9, held: 0.05)
        #expect(rig.isOpen, "a press 0.2 s after the item's opens it")
    }

    /// Opened from the island's menu ("Rules and order…", the menu item acts on its mouse-up in the menu's window); the
    /// item closes it with one click.
    @Test func openedFromTheIslandsMenuTheItemClosesIt() {
        let rig = Rig()
        defer { rig.close() }
        let t0 = ProcessInfo.processInfo.systemUptime + 1
        let menuWindow = offscreenWindow(NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 22)), x: -25000, level: .popUpMenu)
        defer { menuWindow.orderOut(nil); menuWindow.close() }
        rig.handling = Clicks.event(.leftMouseUp, in: menuWindow, at: NSPoint(x: 40, y: 10), time: t0)
        rig.link.openPanel(below: NSRect(x: 700, y: 1000, width: 220, height: 30))
        rig.handling = nil
        #expect(rig.isOpen)
        Self.clickItem(rig, t0: t0, at: 0.8, gap: 0.009)
        #expect(!rig.isOpen, "the item's click closes the panel the island's menu opened")
        // The island's line clicked while the panel hangs: it closes, and choosing the menu item opens it again.
        Self.clickItem(rig, t0: t0, at: 1.6)
        #expect(rig.isOpen)
        let island = NSButton(frame: NSRect(x: 0, y: 0, width: 220, height: 30))
        let islandWindow = offscreenWindow(island, x: -26000, level: NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3))
        defer { islandWindow.orderOut(nil); islandWindow.close() }
        let line = Clicks.event(.leftMouseDown, in: islandWindow, at: NSPoint(x: 100, y: 15), time: t0 + 2.4)
        rig.monitor(line)
        #expect(!rig.isOpen)
        rig.handling = Clicks.event(.leftMouseUp, in: menuWindow, at: NSPoint(x: 40, y: 10), time: t0 + 2.65)
        rig.link.openPanel(below: NSRect(x: 700, y: 1000, width: 220, height: 30))
        rig.handling = nil
        #expect(rig.isOpen, "the menu's choice 0.25 s after the line's press opens it")
    }
}
