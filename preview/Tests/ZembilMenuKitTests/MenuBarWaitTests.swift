import AccountKit
import AppKit
import Testing
@testable import AccountViewKit
@testable import ZembilMenuKit

// Both panels with the rules of fix/v2-menubar-real-clicks that the measured sequences (RealClicksTests) do not reach on
// their own: a global press elsewhere on a menu bar waits for its local press (`MenuBarWait`), and the safety net holds
// when the order or the timing differs from the measured one (a busy Mac, the keyboard leaving first, an item whose place
// is not known). The wait runs when the test says; nothing is on the screen.

@MainActor
private final class Later {
    var work: [@MainActor () -> Void] = []
    func run() {
        let now = work
        work = []
        now.forEach { $0() }
    }
}

@MainActor
private extension Desk {
    /// The wait runs when the test says; the menu bar strips are `strips`.
    func hold(_ later: Later, strips: [NSRect] = []) {
        zembil.menuBarWait.schedule = { _, work in later.work.append(work) }
        accounts.menuBarWait.schedule = { _, work in later.work.append(work) }
        zembil.menuBarStrips = { strips }
        accounts.menuBarStrips = { strips }
    }

    func isOpen(_ panel: String) -> Bool { panel == "zembil" ? zembil.isOpen : accounts.isOpen }

    /// The item's press, step by step: the global monitors at `time`, then `between`, then the local press `gap` later, the
    /// keyboard leaving the panel, the button's action.
    func press(_ panel: String, at time: TimeInterval, gap: TimeInterval, in window: NSWindow? = nil, keyFirst: Bool = false,
               between: () -> Void = {}) {
        let item = window ?? (panel == "zembil" ? zembilWindow : accountsWindow)
        let f = item.frame
        global(Measured.global(at: NSPoint(x: f.midX, y: f.midY), time: t0 + time))
        between()
        let press = Measured.local(in: item, time: t0 + time + gap)
        if keyFirst {
            // The keyboard leaves before the local monitor sees the press (an event of the system's is being handled).
            handling = Measured.notMouse(time: t0 + time + gap - 0.002)
            loseKey()
        }
        handling = press
        local(press)
        if !keyFirst { loseKey() }
        if panel == "zembil" {
            zembilItem.click(press)
        } else {
            let button = accountsItem.button!
            NSApp.sendAction(button.action!, to: button.target, from: button)
        }
        handling = nil
    }
}

@Suite("Both menu bar panels: the wait and the safety net", .serialized)
@MainActor
struct MenuBarWaitTests {
    /// A busy Mac: the local press of a press on the item's copy comes 150 ms after the global one, after the wait ran
    /// out and closed the panel. The action still leaves it closed.
    @Test(arguments: ["zembil", "accounts"])
    func theLocalPressComesAfterTheWait(_ panel: String) {
        let desk = Desk()
        let copy = menuBarWindow(x: -26000)
        let later = Later()
        defer { desk.close(); copy.orderOut(nil) }
        desk.hold(later)
        desk.press(panel, at: 0, gap: 0.012, in: copy)
        #expect(desk.isOpen(panel))
        desk.press(panel, at: 0.8, gap: 0.15, in: copy) {
            #expect(desk.isOpen(panel), "it waits for the local press")
            later.run()
            #expect(!desk.isOpen(panel), "none came in time: it closes")
        }
        #expect(!desk.isOpen(panel), "the late press's action leaves it closed")
        desk.press(panel, at: 1.6, gap: 0.01, in: copy)
        #expect(desk.isOpen(panel), "the next click opens it")
    }

    /// Another app's item on the menu bar: no local press comes; after the wait the panel closes, and the item opens it
    /// with its next click.
    @Test(arguments: ["zembil", "accounts"])
    func anotherAppsItemClosesItAfterTheWait(_ panel: String) {
        let desk = Desk()
        let later = Later()
        defer { desk.close() }
        let strip = NSRect(x: -40000, y: 890, width: 2000, height: 40)
        desk.hold(later, strips: [strip])
        desk.press(panel, at: 0, gap: 0.01)
        let trace = MenuBarTrace()
        desk.zembil.trace = trace
        desk.accounts.trace = trace
        desk.global(Measured.global(at: NSPoint(x: -39000, y: 905), time: desk.t0 + 0.8))
        #expect(desk.isOpen(panel))
        later.run()
        #expect(!desk.isOpen(panel))
        #expect(trace.entries.map(\.decision).contains(.noLocalPress), "\(trace.text())")
        desk.press(panel, at: 2, gap: 0.01)
        #expect(desk.isOpen(panel))
    }

    /// The item's own place is not known (its button is gone from the menu bar a moment, or the system's rectangle
    /// differs): the global press closes the panel at once, as a click elsewhere, and the safety net keeps the action's
    /// press from opening it again.
    @Test(arguments: ["zembil", "accounts"])
    func withoutTheItemsPlaceTheSafetyNetHolds(_ panel: String) {
        let desk = Desk()
        let later = Later()
        defer { desk.close() }
        desk.hold(later)
        desk.zembil.ourMenuBars = { [] }
        desk.accounts.ourMenuBars = { [] }
        desk.press(panel, at: 0, gap: 0.01)
        desk.zembil.ownButton = nil
        desk.accounts.ownButton = nil
        desk.press(panel, at: 0.8, gap: 0.011) {
            #expect(!desk.isOpen(panel), "closed at once by the global press")
        }
        #expect(!desk.isOpen(panel), "the action's press, 11 ms later, leaves it closed")
        #expect(later.work.isEmpty)
        desk.press(panel, at: 1.6, gap: 0.009)
        #expect(desk.isOpen(panel))
    }

    /// The keyboard leaves the panel before the local monitor sees the press: the same.
    @Test(arguments: ["zembil", "accounts"])
    func theKeyboardLeavingFirst(_ panel: String) {
        let desk = Desk()
        defer { desk.close() }
        desk.press(panel, at: 0, gap: 0.01)
        desk.press(panel, at: 0.8, gap: 0.012, keyFirst: true)
        #expect(!desk.isOpen(panel))
        desk.press(panel, at: 1.6, gap: 0.01, keyFirst: true)
        #expect(desk.isOpen(panel))
        desk.press(panel, at: 2.4, gap: 0.01, keyFirst: true)
        #expect(!desk.isOpen(panel))
    }

    /// The trace of one open and close on the item, in the measured order.
    @Test func theTraceShowsEachStep() {
        let desk = Desk()
        defer { desk.close() }
        let trace = MenuBarTrace()
        desk.zembil.trace = trace
        desk.clickZembil(at: 0, gap: 0.018)
        desk.clickZembil(at: 0.616, gap: 0.010)
        let steps = trace.entries.map { "\($0.source.rawValue): \($0.decision.rawValue)" }
        #expect(steps == [
            "action: closed: opens",
            "open: opens with the keyboard",
            "global: on its own item: the item's press decides",
            "local: on its own item: the item's action decides",
            "resign: lost the keyboard: closes",
            "action: the press that closed it: stays closed",
        ], "\(trace.text())")
        #expect(!trace.text().contains("Zembil "), "no titles")
    }

    /// Another app's menu bar item right next to ours (3 pt beside our button, within `ownItemMargin`): it is not ours, no
    /// local press follows, and the panel closes after the wait (the margin around our button waits, it never swallows).
    @Test(arguments: ["zembil", "accounts"])
    func anotherAppsItemRightNextToOursClosesIt(_ panel: String) {
        let desk = Desk()
        let later = Later()
        defer { desk.close() }
        desk.hold(later, strips: [NSRect(x: -40000, y: 890, width: 20000, height: 40)])
        desk.press(panel, at: 0, gap: 0.01)
        let item = panel == "zembil" ? desk.zembilWindow : desk.accountsWindow
        for (i, x) in [item.frame.maxX + 3, item.frame.minX - 3].enumerated() {
            let t = TimeInterval(i) * 2
            if !desk.isOpen(panel) { desk.press(panel, at: t + 0.5, gap: 0.01) }
            desk.global(Measured.global(at: NSPoint(x: x, y: item.frame.midY), time: desk.t0 + t + 1))
            #expect(desk.isOpen(panel), "it waits")
            later.run()
            #expect(!desk.isOpen(panel), "a press 3 pt beside our button, on another app's item\n\(desk.trail)")
        }
        // Without any menu bar strip known, the margin still waits rather than closing at once or staying open.
        desk.hold(later, strips: [])
        desk.press(panel, at: 5, gap: 0.01)
        desk.global(Measured.global(at: NSPoint(x: item.frame.maxX + 3, y: item.frame.midY), time: desk.t0 + 6))
        #expect(desk.isOpen(panel) && later.work.count == 1)
        later.run()
        #expect(!desk.isOpen(panel))
    }

    /// Another app's menu bar item closes the panel (after the wait), then ours 0.25 s later: it opens (the checker of
    /// fix/v2-menubar-real-clicks: the safety net took the item's click for the one that closed it).
    @Test(arguments: ["zembil", "accounts"])
    func anotherAppsItemThenOursSoonOpensIt(_ panel: String) {
        let desk = Desk()
        let later = Later()
        defer { desk.close() }
        desk.hold(later, strips: [NSRect(x: -40000, y: 890, width: 20000, height: 40)])
        desk.press(panel, at: 0, gap: 0.01)
        desk.global(Measured.global(at: NSPoint(x: -39000, y: 905), time: desk.t0 + 0.8))
        later.run()
        #expect(!desk.isOpen(panel))
        desk.press(panel, at: 1.05, gap: 0.01)
        #expect(desk.isOpen(panel), "ours 0.25 s after another app's item\n\(desk.trail)")
    }

    /// Zembil → accounts → Zembil within 0.2 s while nothing tells where a global press was (no strips, no menu bar
    /// windows, no own button): each item still opens its own panel; the pointer moved from one item to the other.
    @Test func switchingBackQuicklyWithoutAnyPlace() {
        let desk = Desk()
        defer { desk.close() }
        desk.zembil.ourMenuBars = { [] }
        desk.accounts.ourMenuBars = { [] }
        desk.zembil.menuBarStrips = { [] }
        desk.accounts.menuBarStrips = { [] }
        desk.clickZembil(at: 0)
        desk.zembil.ownButton = nil
        desk.accounts.ownButton = nil
        desk.clickAccounts(at: 0.8)
        #expect(!desk.zembil.isOpen && desk.accounts.isOpen, "\(desk.trail)")
        desk.clickZembil(at: 1.0)
        #expect(desk.zembil.isOpen && !desk.accounts.isOpen, "Zembil's item 0.2 s later\n\(desk.trail)")
        desk.clickAccounts(at: 1.15)
        #expect(!desk.zembil.isOpen && desk.accounts.isOpen, "and the accounts' 0.15 s after that\n\(desk.trail)")
    }

    /// The item's own click while its place is not known: the pointer drifts a few points between the global press and the
    /// action (a hurried click), and the safety net still keeps the panel closed; the item's window may also not be where
    /// the pointer is (its frame on another display's menu bar), the pointer alone decides then.
    @Test(arguments: ["zembil", "accounts"])
    func aHurriedClickOnTheItemStillCloses(_ panel: String) {
        let desk = Desk()
        let later = Later()
        defer { desk.close() }
        desk.hold(later)
        desk.zembil.ourMenuBars = { [] }
        desk.accounts.ourMenuBars = { [] }
        desk.press(panel, at: 0, gap: 0.01)
        desk.zembil.ownButton = nil
        desk.accounts.ownButton = nil
        let item = panel == "zembil" ? desk.zembilWindow : desk.accountsWindow
        // The global press lands well off the item's window (another display's copy of the item, say), the pointer is
        // there, then moves 8 pt by the action.
        let off = NSPoint(x: item.frame.midX + 900, y: item.frame.midY)
        desk.global(Measured.global(at: off, time: desk.t0 + 0.8))
        #expect(!desk.isOpen(panel), "closed at once: nothing says where it was")
        desk.pointer = NSPoint(x: off.x + 8, y: off.y)
        let press = Measured.local(in: item, time: desk.t0 + 0.812)
        desk.handling = press
        // The local monitors are gone with the panel; only the button's action runs, the pointer where it is.
        if panel == "zembil" {
            desk.zembilItem.click(press)
        } else {
            let button = desk.accountsItem.button!
            NSApp.sendAction(button.action!, to: button.target, from: button)
        }
        desk.handling = nil
        #expect(!desk.isOpen(panel), "the same click: it stays closed\n\(desk.trail)")
    }
}
