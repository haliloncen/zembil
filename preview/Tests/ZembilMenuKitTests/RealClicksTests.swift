import AccountKit
import AppKit
import Testing
@testable import AccountViewKit
@testable import ZembilMenuKit

// The owner after installing pack8 (2026-12-18): "When I click the menu bar item it opens. When I click again it does not
// close. Both panels do this." The tests before assumed one event per click. The main session measured the real order on
// the owner's Mac (macOS 27.3) with a probe (an accessory app, a status item acting on mouse-down, a borderless
// non-activating panel at .popUpMenu made key on open, a local and a global mouse-down monitor; the owner clicked it,
// log kept outside the repository). Every time:
//
// - A click on our own item arrives TWICE. First the GLOBAL monitor sees a left mouse-down in a foreign window (the
//   system's menu bar host, window 16603 there) with a real event number (#3665) at time T; 7–15 ms later the LOCAL
//   monitor sees a left mouse-down in our NSStatusBarWindow with event number 0 at a NEW time T + δ; then the button's
//   action runs with that local event as the current event. In the probe the panel lost the keyboard during that local
//   press, but only because the probe's own monitor had just closed it (the log: "-> monitor closes", then
//   "panel.resignKey"); whether the panel loses it to a press on the item without such a close is not known. So each
//   sequence is replayed both ways: with the keyboard leaving during the local press, and without (`resign: false`).
//   No mouse-up of an item click ever reached the probe's local monitor.
// - A click on the desktop: the panel loses the keyboard first (the current event is not a mouse event, window 0), then
//   the global mouse-down comes (the desktop's window, 4998 there).
// - The first open: global, then local (#0), then the action.
//
// Here those sequences are replayed exactly, event kind, window, number and the measured gaps, on both panels: the
// item's own press twice, three and four quick clicks, the other item while one panel is open, the desktop, the item's
// copy on a second display, a press held on the item, a click on a control inside the panel, Esc. The pointer moves with
// each click (`Desk.pointer`, what `NSEvent.mouseLocation` would say). Everything stays off the screen; the keyboard is
// counted, never taken; the pointer is never read or moved; no event is posted to the system.

/// A menu bar off every screen: each item's button in a window of its own at the status bar's level that cannot become
/// key, as AppKit puts a status item's button into an NSStatusBarWindow.
@MainActor
final class MenuBarWindows: StatusBarHost {
    final class Slot: StatusBarSlot {
        let window: NSWindow
        let button: NSButton
        var slotButton: NSButton? { button }
        init(x: CGFloat, width: CGFloat) {
            window = menuBarWindow(x: x, width: width)
            button = NSButton(frame: NSRect(x: 0, y: 0, width: width, height: 24))
            window.contentView = button
        }
    }

    private(set) var slots: [Slot] = []
    let x: CGFloat
    init(x: CGFloat) { self.x = x }

    func addSlot() -> StatusBarSlot {
        let slot = Slot(x: x + CGFloat(slots.count) * 60, width: 36)
        slots.append(slot)
        return slot
    }

    func removeSlot(_ slot: StatusBarSlot) { (slot as? Slot)?.window.orderOut(nil) }
    func close() { for s in slots { s.window.orderOut(nil) } }
}

/// A window of a menu bar: an item's, or the item's copy on another display (AppKit keeps one per menu bar).
@MainActor
func menuBarWindow(x: CGFloat, width: CGFloat = 36) -> NSWindow {
    let w = NSWindow(contentRect: NSRect(x: x, y: 900, width: width, height: 24), styleMask: .borderless, backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    w.level = .statusBar
    w.orderBack(nil)
    return w
}

/// The events of the measured sequences.
@MainActor
enum Measured {
    /// The menu bar's host process's window and the desktop's, as numbers no window of this process has.
    static let host = free(16603)
    static let desktop = free(4998)
    private static var number = 3664

    static func free(_ n: Int) -> Int {
        var n = n
        while NSApp.window(withWindowNumber: n) != nil { n += 1 }
        return n
    }

    /// What another app's window got: the global monitor's view, a screen point, a real event number.
    static func global(at point: NSPoint, window: Int = host, time: TimeInterval, _ type: NSEvent.EventType = .leftMouseDown) -> NSEvent {
        number += 1
        return NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: time, windowNumber: window, context: nil,
                                  eventNumber: number, clickCount: 1, pressure: 1)!
    }

    /// What our NSStatusBarWindow got: event number 0, a time of its own.
    static func local(in window: NSWindow, time: TimeInterval, _ type: NSEvent.EventType = .leftMouseDown) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: NSPoint(x: window.frame.width / 2, y: 12), modifierFlags: [], timestamp: time,
                           windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)!
    }

    /// A click in one of our own windows (the panel, the dashboard): a real number, the mouse-up shares it.
    static func own(_ type: NSEvent.EventType, in window: NSWindow, at point: NSPoint, time: TimeInterval, of down: NSEvent? = nil) -> NSEvent {
        if down == nil { number += 1 }
        return NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: time, windowNumber: window.windowNumber, context: nil,
                                  eventNumber: down?.eventNumber ?? number, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)!
    }

    /// The event the panel loses the keyboard with when the desktop is clicked: not a mouse event, window 0 (type 21 on the
    /// owner's Mac, which no public call makes; an AppKit-defined event stands in).
    static func notMouse(time: TimeInterval) -> NSEvent {
        NSEvent.otherEvent(with: .appKitDefined, location: .zero, modifierFlags: [], timestamp: time, windowNumber: 0, context: nil,
                           subtype: 0, data1: 0, data2: 0)!
    }
}

/// Both items on one menu bar, both panels, one counted keyboard, and the order the system hands a click out in.
@MainActor
final class Desk {
    let bar = MenuBarWindows(x: -31000)
    let keyboard = FakeKeyboard()
    let zembil: ZembilMenuController
    let zembilItem: ZembilStatusItem
    let accounts: AccountsPanelController
    let accountsItem: AccountStatusItem
    /// The event AppKit would be handling now.
    var handling: NSEvent?
    /// Where the pointer is on the screen (what `NSEvent.mouseLocation` would say): it goes where each press is.
    var pointer = NSPoint(x: -50000, y: -50000)
    /// The test's clock: the measured times are offsets from it.
    let t0 = ProcessInfo.processInfo.systemUptime + 1
    /// What each step did, for the failure messages.
    private(set) var steps: [String] = []

    init() {
        _ = NSApplication.shared
        zembil = ZembilMenuController(state: { state() }, look: PanelLook(theme: .dark, contrast: false, transparency: false, motion: true))
        zembil.lookFor = { _ in PanelLook(theme: .dark, contrast: false, transparency: false, motion: true) }
        // The system's `makeKeyAndOrderFront`, counted: the panel is ordered in off the screen (it has a window number for
        // its own clicks then), the keyboard is only pretended.
        let counted = keyboard
        zembil.keyboard = ZembilMenuController.Keyboard(current: { counted.key },
                                                        take: { w in counted.key = w; w.orderBack(nil) },
                                                        giveBack: { w in counted.key = w },
                                                        isKey: { w in counted.key === w })
        zembilItem = ZembilStatusItem(controller: zembil, host: bar)
        zembilItem.presentMenu = { _, _ in }
        zembilItem.show(true)
        let service = fakeService()
        accounts = AccountsPanelController(view: AccountsPanelView(service: service, theme: .dark))
        accountsItem = AccountStatusItem(service: service, panel: accounts, display: .automatic, host: bar)
        accountsItem.show(true)
        let keyboard = keyboard
        accounts.present = { panel in
            panel.setFrameOrigin(NSPoint(x: -30000, y: 600))
            panel.orderBack(nil)
        }
        accounts.watchesOtherApps = false
        accounts.takeKey = { keyboard.key = $0 }
        accounts.keyWindow = { keyboard.key }
        accounts.isKey = { keyboard.key === $0 }
        accounts.giveKeyBack = { keyboard.key = $0 }
        accounts.currentEvent = { [unowned self] in handling }
        zembil.currentEvent = { [unowned self] in handling }
        accounts.pointer = { [unowned self] in pointer }
        zembil.pointer = { [unowned self] in pointer }
    }

    var zembilWindow: NSWindow { bar.slots[0].window }
    var accountsWindow: NSWindow { bar.slots[1].window }
    var zembilPanel: NSWindow? { zembil.windowForTesting }
    var accountsPanel: NSWindow? { accounts.windowForTesting }
    var status: String { "zembil \(zembil.isOpen ? "open" : "closed"), accounts \(accounts.isOpen ? "open" : "closed")" }

    func close() {
        zembil.close(animated: false)
        accounts.close(animated: false)
        zembilPanel?.orderOut(nil)
        accountsPanel?.orderOut(nil)
        bar.close()
    }

    /// The global monitors of the open panels (they exist only while a panel is open). The pointer is where the press is
    /// (another app's event carries screen coordinates).
    func global(_ event: NSEvent) {
        pointer = event.locationInWindow
        if zembil.isOpen { zembil.mouseDown(event, in: nil) }
        if accounts.isOpen { accounts.clickedElsewhere(event, inOtherApp: true) }
    }

    /// The local monitors of the open panels. They take presses; a release only lights Zembil's item again.
    func local(_ event: NSEvent) {
        if let window = event.window { pointer = window.convertPoint(toScreen: event.locationInWindow) }
        guard [.leftMouseDown, .rightMouseDown, .otherMouseDown].contains(event.type) else { return }
        if zembil.isOpen { zembil.mouseDown(event, in: event.window) }
        if accounts.isOpen { accounts.clickedElsewhere(event, inOtherApp: false) }
    }

    /// The panel that has the keyboard loses it (to a window that cannot take it: nobody has it then).
    func loseKey(to window: NSWindow? = nil) {
        guard let key = keyboard.key, key === zembilPanel || key === accountsPanel else { return }
        keyboard.key = window
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: key)
    }

    /// A press on a window of the menu bar (an item, or its copy on another display), in the measured order: the global
    /// monitors at `at`, the local ones `gap` later with event number 0, the keyboard leaving the panel (as in the probe,
    /// where its own close took it; `resign: false`: it stays), the button's action.
    @discardableResult
    func pressMenuBar(_ window: NSWindow, at time: TimeInterval, gap: TimeInterval, resign: Bool = true, action: (NSEvent) -> Void) -> NSEvent {
        let f = window.frame
        global(Measured.global(at: NSPoint(x: f.midX, y: f.midY), time: t0 + time))
        let press = Measured.local(in: window, time: t0 + time + gap)
        handling = press
        local(press)
        if resign { loseKey() }
        action(press)
        handling = nil
        steps.append(String(format: "%.3f press %@ → %@", time, window === zembilWindow ? "zembil" : window === accountsWindow ? "accounts" : "copy", status))
        return press
    }

    /// Zembil's item (or its copy, `window`), pressed.
    @discardableResult
    func clickZembil(at time: TimeInterval, gap: TimeInterval = 0.010, in window: NSWindow? = nil, resign: Bool = true) -> NSEvent {
        pressMenuBar(window ?? zembilWindow, at: time, gap: gap, resign: resign) { zembilItem.click($0) }
    }

    /// The accounts' item (or its copy, `window`), pressed: its button's action reads the current event itself.
    @discardableResult
    func clickAccounts(at time: TimeInterval, gap: TimeInterval = 0.010, in window: NSWindow? = nil, resign: Bool = true) -> NSEvent {
        pressMenuBar(window ?? accountsWindow, at: time, gap: gap, resign: resign) { _ in
            let button = accountsItem.button!
            NSApp.sendAction(button.action!, to: button.target, from: button)
        }
    }

    /// The desktop clicked, in the measured order: the keyboard leaves the panel first (a non-mouse event), then the global
    /// monitors see the mouse-down in the desktop's window.
    func clickDesktop(at time: TimeInterval, at point: NSPoint = NSPoint(x: -60000, y: -60000)) {
        pointer = point
        handling = Measured.notMouse(time: t0 + time)
        loseKey()
        handling = nil
        global(Measured.global(at: point, window: Measured.desktop, time: t0 + time))
        steps.append(String(format: "%.3f desktop → %@", time, status))
    }

    /// A press and its release in an open panel (a control there): our own window, local only.
    func clickInside(_ panel: NSWindow, at time: TimeInterval) {
        let point = NSPoint(x: panel.frame.width / 2, y: panel.frame.height / 2)
        let down = Measured.own(.leftMouseDown, in: panel, at: point, time: t0 + time)
        handling = down
        local(down)
        handling = Measured.own(.leftMouseUp, in: panel, at: point, time: t0 + time + 0.08, of: down)
        handling = nil
        steps.append(String(format: "%.3f inside → %@", time, status))
    }

    var trail: String { steps.joined(separator: "\n") }
}

@Suite("Both menu bar panels: the real order of a click", .serialized)
@MainActor
struct RealClicksTests {
    /// The probe's first clicks: open at 39.082 (global 39.064), then the same item at 39.680/39.690: it closes and stays
    /// closed. Before the fix the global press closed it and the local press's action opened it again.
    @Test func zembilsItemTwiceClosesIt() {
        let desk = Desk()
        defer { desk.close() }
        desk.clickZembil(at: 0, gap: 0.018)
        #expect(desk.zembil.isOpen)
        desk.clickZembil(at: 0.616, gap: 0.010)
        #expect(!desk.zembil.isOpen, "the second click closes it\n\(desk.trail)")
        #expect(desk.zembil.openCount == 1, "and nothing opened it again\n\(desk.trail)")
    }

    @Test func theAccountsItemTwiceClosesIt() {
        let desk = Desk()
        defer { desk.close() }
        desk.clickAccounts(at: 0, gap: 0.018)
        #expect(desk.accounts.isOpen)
        desk.clickAccounts(at: 0.616, gap: 0.010)
        #expect(!desk.accounts.isOpen, "the second click closes it\n\(desk.trail)")
    }

    /// 72.755, 73.123, 73.463, 73.710, 73.956 in the probe's log (gaps 0.011, 0.007, 0.010, 0.015, 0.008): open, closed,
    /// open, closed, open.
    @Test(arguments: ["zembil", "accounts"])
    func quickClicksAlternate(_ panel: String) {
        let desk = Desk()
        defer { desk.close() }
        let clicks: [(TimeInterval, TimeInterval)] = [(0, 0.011), (0.368, 0.007), (0.708, 0.010), (0.955, 0.015), (1.201, 0.008)]
        var seen: [Bool] = []
        for (time, gap) in clicks {
            if panel == "zembil" { desk.clickZembil(at: time, gap: gap) } else { desk.clickAccounts(at: time, gap: gap) }
            seen.append(panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen)
        }
        #expect(Array(seen.prefix(3)) == [true, false, true], "three quick clicks\n\(desk.trail)")
        #expect(Array(seen.prefix(4)) == [true, false, true, false], "four quick clicks\n\(desk.trail)")
        #expect(seen == [true, false, true, false, true], "five\n\(desk.trail)")
    }

    /// The other item while a panel hangs: this one closes, that one opens, once; that item again closes its panel, and
    /// back.
    @Test func theOtherItemWhileOnePanelIsOpen() {
        let desk = Desk()
        defer { desk.close() }
        desk.clickZembil(at: 0)
        desk.clickAccounts(at: 0.8, gap: 0.012)
        #expect(!desk.zembil.isOpen && desk.accounts.isOpen, "the accounts' item closes Zembil's panel and opens its own\n\(desk.trail)")
        #expect(desk.keyboard.key === desk.accountsPanel)
        desk.clickAccounts(at: 1.6, gap: 0.009)
        #expect(!desk.accounts.isOpen, "its own item again closes it\n\(desk.trail)")
        desk.clickAccounts(at: 2.4, gap: 0.013)
        desk.clickZembil(at: 3.2, gap: 0.010)
        #expect(desk.zembil.isOpen && !desk.accounts.isOpen, "Zembil's item closes the accounts' panel and opens its own\n\(desk.trail)")
        desk.clickZembil(at: 4.0, gap: 0.008)
        #expect(!desk.zembil.isOpen && !desk.accounts.isOpen, "and closes it again\n\(desk.trail)")
        #expect(desk.zembil.openCount == 2)
    }

    /// The desktop (44.051 in the log: the keyboard leaves first, then the global press); the item opens it again with one
    /// click and closes it with the next.
    @Test(arguments: ["zembil", "accounts"])
    func theDesktopClosesItAndTheItemStillToggles(_ panel: String) {
        let desk = Desk()
        defer { desk.close() }
        let click = { (t: TimeInterval, g: TimeInterval) in panel == "zembil" ? desk.clickZembil(at: t, gap: g) : desk.clickAccounts(at: t, gap: g) }
        let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
        click(0, 0.011)
        desk.clickDesktop(at: 0.696)
        #expect(!isOpen(), "a click on the desktop closes it\n\(desk.trail)")
        click(1.537, 0.011)
        #expect(isOpen(), "the item opens it\n\(desk.trail)")
        click(1.907, 0.007)
        #expect(!isOpen(), "and closes it\n\(desk.trail)")
    }

    /// The item's copy on a second display's menu bar: another NSStatusBarWindow, the same order.
    @Test(arguments: ["zembil", "accounts"])
    func theItemsCopyOnASecondDisplay(_ panel: String) {
        let desk = Desk()
        let copy = menuBarWindow(x: -26000)
        defer { desk.close(); copy.orderOut(nil) }
        let click = { (t: TimeInterval, g: TimeInterval) in
            panel == "zembil" ? desk.clickZembil(at: t, gap: g, in: copy) : desk.clickAccounts(at: t, gap: g, in: copy)
        }
        let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
        click(0, 0.012)
        #expect(isOpen())
        click(0.7, 0.009)
        #expect(!isOpen(), "the copy's second click closes it\n\(desk.trail)")
        click(1.4, 0.014)
        #expect(isOpen(), "the third opens it\n\(desk.trail)")
    }

    /// A press held on the item while the panel hangs: it closes on the press and stays closed through the release 2.5 s
    /// later. The release is not from the probe (no item click's mouse-up reached its local monitor): it stands for one
    /// that might, in the item's window with event number 0, and must change nothing (the monitors take presses only).
    @Test(arguments: ["zembil", "accounts"])
    func aPressHeldOnTheItem(_ panel: String) {
        let desk = Desk()
        defer { desk.close() }
        let window = panel == "zembil" ? desk.zembilWindow : desk.accountsWindow
        let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
        if panel == "zembil" { desk.clickZembil(at: 0) } else { desk.clickAccounts(at: 0) }
        if panel == "zembil" { desk.clickZembil(at: 0.9, gap: 0.010) } else { desk.clickAccounts(at: 0.9, gap: 0.010) }
        #expect(!isOpen(), "the press closes it\n\(desk.trail)")
        // A release, if one ever reached us: in the item's window, event number 0; the button acts on the press only.
        desk.handling = Measured.local(in: window, time: desk.t0 + 3.4, .leftMouseUp)
        desk.local(desk.handling!)
        desk.handling = nil
        #expect(!isOpen(), "and it stays closed after the release\n\(desk.trail)")
        // Held while closed: it opens on the press and stays open after the release.
        if panel == "zembil" { desk.clickZembil(at: 4.2) } else { desk.clickAccounts(at: 4.2) }
        desk.handling = Measured.local(in: window, time: desk.t0 + 6.7, .leftMouseUp)
        desk.local(desk.handling!)
        desk.handling = nil
        #expect(isOpen())
    }

    /// A click on a control inside the panel keeps it open; the item still closes it afterwards.
    @Test(arguments: ["zembil", "accounts"])
    func aClickInsideKeepsItOpen(_ panel: String) throws {
        let desk = Desk()
        defer { desk.close() }
        let click = { (t: TimeInterval) in panel == "zembil" ? desk.clickZembil(at: t) : desk.clickAccounts(at: t) }
        let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
        click(0)
        let window = try #require(panel == "zembil" ? desk.zembilPanel : desk.accountsPanel)
        desk.clickInside(window, at: 0.8)
        #expect(isOpen(), "a click on a control inside leaves it open\n\(desk.trail)")
        click(1.6)
        #expect(!isOpen(), "the item closes it\n\(desk.trail)")
    }

    /// Esc closes it; the item opens it again with one click and closes it with the next.
    @Test(arguments: ["zembil", "accounts"])
    func escapeThenTheItem(_ panel: String) throws {
        let desk = Desk()
        defer { desk.close() }
        let click = { (t: TimeInterval) in panel == "zembil" ? desk.clickZembil(at: t) : desk.clickAccounts(at: t) }
        let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
        click(0)
        let window = try #require((panel == "zembil" ? desk.zembilPanel : desk.accountsPanel) as? HangingPanel)
        window.keyDown(with: key(53, "\u{1b}"))
        #expect(!isOpen(), "Esc closes it")
        click(0.9)
        #expect(isOpen(), "the item opens it\n\(desk.trail)")
        click(1.7)
        #expect(!isOpen(), "and closes it\n\(desk.trail)")
    }

    /// The same sequences without the keyboard leaving the panel during the item's press (the probe's resign came from its
    /// own close): the item's second click closes, quick clicks alternate, the other item switches.
    @Test(arguments: ["zembil", "accounts"])
    func withoutTheKeyboardLeaving(_ panel: String) {
        let desk = Desk()
        defer { desk.close() }
        let clicks: [(TimeInterval, TimeInterval)] = [(0, 0.018), (0.616, 0.010), (0.984, 0.007), (1.324, 0.010), (1.571, 0.015)]
        var seen: [Bool] = []
        for (time, gap) in clicks {
            if panel == "zembil" { desk.clickZembil(at: time, gap: gap, resign: false) } else { desk.clickAccounts(at: time, gap: gap, resign: false) }
            seen.append(panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen)
        }
        #expect(seen == [true, false, true, false, true], "\(desk.trail)")
        // The other item while this one hangs: this closes, that opens.
        if panel == "zembil" { desk.clickAccounts(at: 2.4, gap: 0.012, resign: false) } else { desk.clickZembil(at: 2.4, gap: 0.012, resign: false) }
        #expect(desk.zembil.isOpen == (panel == "accounts") && desk.accounts.isOpen == (panel == "zembil"), "\(desk.trail)")
    }

    /// A real click elsewhere, then the item soon after (fix/v2-menubar-real-clicks' checker): one click cannot be both on
    /// the desktop and on our item, so the item opens the panel however soon it comes. The desktop's press is in the
    /// measured order (the keyboard leaves first, no mouse event to show where); the pointer says where it was. Also just
    /// below the item, as close as a click on the desktop can be.
    @Test(arguments: ["zembil", "accounts"], [0.15, 0.25, 0.34, 0.40, 0.60])
    func theDesktopThenTheItemSoonOpensIt(_ panel: String, _ delay: TimeInterval) {
        for below in [false, true] {
            let desk = Desk()
            defer { desk.close() }
            let item = panel == "zembil" ? desk.zembilWindow : desk.accountsWindow
            let click = { (t: TimeInterval) in panel == "zembil" ? desk.clickZembil(at: t) : desk.clickAccounts(at: t) }
            let isOpen = { panel == "zembil" ? desk.zembil.isOpen : desk.accounts.isOpen }
            click(0)
            desk.clickDesktop(at: 1.0, at: below ? NSPoint(x: item.frame.midX, y: item.frame.minY - 16) : NSPoint(x: -60000, y: -60000))
            #expect(!isOpen())
            click(1.0 + delay)
            #expect(isOpen(), "the item \(delay) s after the desktop\(below ? " just below it" : "")\n\(desk.trail)")
        }
    }
}
