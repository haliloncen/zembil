import AppKit
import Foundation
import Testing
@testable import AccountViewKit

// The rules both menu bar panels share (`MenuBarClicks`), and the trace of their decisions (`MenuBarTrace`), on their own:
// where a global press was, the safety net that does not depend on the order a click's two events come in, and what the
// trace writes. The two panels with the measured sequences: ZembilMenuKitTests/RealClicksTests.swift, MenuBarWaitTests.swift.

@MainActor
private enum Make {
    static var number = 9000
    static func window(level: NSWindow.Level, takesKey: Bool = false, x: CGFloat = -24000) -> NSWindow {
        let w: NSWindow = takesKey ? KeyWindow(contentRect: NSRect(x: x, y: 900, width: 36, height: 24), styleMask: .borderless, backing: .buffered, defer: false)
            : NSWindow(contentRect: NSRect(x: x, y: 900, width: 36, height: 24), styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.level = level
        w.orderBack(nil)
        return w
    }

    /// A press in our window: event number 0, as the menu bar host forwards it.
    static func local(_ type: NSEvent.EventType = .leftMouseDown, in window: NSWindow, at time: TimeInterval) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: NSPoint(x: 18, y: 12), modifierFlags: [], timestamp: time, windowNumber: window.windowNumber,
                           context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    /// A press another process's window got (the global monitor's), at a screen point.
    static func global(at point: NSPoint, time: TimeInterval) -> NSEvent {
        number += 1
        var foreign = 16603
        while NSApp.window(withWindowNumber: foreign) != nil { foreign += 1 }
        return NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: time, windowNumber: foreign,
                                  context: nil, eventNumber: number, clickCount: 1, pressure: 1)!
    }

    final class KeyWindow: NSWindow { override var canBecomeKey: Bool { true } }
}

@Suite("Menu bar panels: the shared click rules", .serialized)
@MainActor
struct MenuBarRulesTests {
    let t = ProcessInfo.processInfo.systemUptime + 5

    @Test func ourMenuBarWindowsAreKnown() {
        let bar = Make.window(level: .statusBar)
        let terminal = Make.window(level: .statusBar, takesKey: true)
        let normal = Make.window(level: .normal)
        defer { [bar, terminal, normal].forEach { $0.orderOut(nil) } }
        #expect(MenuBarClicks.isMenuBarWindow(bar), "a window at the status bar's level that cannot take the keyboard")
        #expect(!MenuBarClicks.isMenuBarWindow(terminal), "the terminal panel is at that level when shown, and takes the keyboard")
        #expect(!MenuBarClicks.isMenuBarWindow(normal))
        #expect(!MenuBarClicks.isMenuBarWindow(nil))
        #expect(MenuBarClicks.ourMenuBarFrames().contains(bar.frame))
    }

    @Test func whereAGlobalPressWas() {
        let item = NSRect(x: 1200, y: 1093, width: 30, height: 24)
        let strip = NSRect(x: 0, y: 1093, width: 1728, height: 24)
        let copy = NSRect(x: 3000, y: 1416, width: 30, height: 24)
        #expect(MenuBarClicks.place(of: NSPoint(x: 1215, y: 1105), ownItem: item, strips: [strip], ourBars: []) == .ownItem)
        #expect(MenuBarClicks.place(of: NSPoint(x: 1200, y: 1093), ownItem: item, strips: [strip], ourBars: []) == .ownItem, "its corner")
        // Just around the button: ours (the host's rectangle may differ a point) or a neighbour's item; it waits for a
        // local press, even where no strip is known.
        #expect(MenuBarClicks.place(of: NSPoint(x: 1197, y: 1105), ownItem: item, strips: [strip], ourBars: []) == .menuBar, "3 pt beside")
        #expect(MenuBarClicks.place(of: NSPoint(x: 1233, y: 1105), ownItem: item, strips: [], ourBars: []) == .menuBar, "3 pt beside, no strip")
        #expect(MenuBarClicks.place(of: NSPoint(x: 1240, y: 1105), ownItem: item, strips: [], ourBars: []) == .elsewhere, "beyond the margin")
        #expect(MenuBarClicks.place(of: NSPoint(x: 1100, y: 1105), ownItem: item, strips: [strip], ourBars: []) == .menuBar, "another item")
        #expect(MenuBarClicks.place(of: NSPoint(x: 1100, y: 1117), ownItem: item, strips: [strip], ourBars: []) == .menuBar, "the screen's top edge")
        #expect(MenuBarClicks.place(of: NSPoint(x: 3010, y: 1420), ownItem: item, strips: [strip], ourBars: [copy]) == .menuBar, "the item's copy")
        #expect(MenuBarClicks.place(of: NSPoint(x: 600, y: 500), ownItem: item, strips: [strip], ourBars: [copy]) == .elsewhere, "the desktop")
        #expect(MenuBarClicks.place(of: NSPoint(x: 1215, y: 1105), ownItem: nil, strips: [], ourBars: []) == .elsewhere, "nothing known")
    }

    /// The safety net: the panel closed from outside (a global press, wherever it was), and the action of a press on the
    /// menu bar comes 7–350 ms later with an event of its own (number 0, its own time): it stays closed, once.
    @Test func aPressOnTheMenuBarRightAfterAClosingStaysClosed() {
        let bar = Make.window(level: .statusBar)
        defer { bar.orderOut(nil) }
        var clicks = MenuBarClicks()
        clicks.opened(during: nil)
        for gap in [0.007, 0.015, 0.2, 0.34] {
            clicks.closed(by: Make.global(at: NSPoint(x: 10, y: 10), time: t), local: false)
            #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + gap)) == .stayClosed, "\(gap) s later")
            #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + gap + 0.01)) == .open, "once")
        }
        clicks.closed(by: Make.global(at: NSPoint(x: 10, y: 10), time: t))
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.36)) == .open, "later: a click of its own")
        // Its release, for an opener that acts then.
        clicks.closed(by: Make.global(at: NSPoint(x: 10, y: 10), time: t))
        #expect(clicks.toggle(isOpen: false, event: Make.local(.leftMouseUp, in: bar, at: t + 0.1)) == .stayClosed)
    }

    /// The keyboard left the panel first (no mouse event to show for it), then the item's press: the same.
    @Test func losingTheKeyboardFirstWorksTheSame() {
        let bar = Make.window(level: .statusBar)
        defer { bar.orderOut(nil) }
        var clicks = MenuBarClicks()
        let notMouse = NSEvent.otherEvent(with: .appKitDefined, location: .zero, modifierFlags: [], timestamp: t, windowNumber: 0, context: nil,
                                          subtype: 0, data1: 0, data2: 0)!
        clicks.closedByLosingKey(during: notMouse)
        #expect(clicks.closing?.located == false)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.012)) == .stayClosed)
        // And with the press itself as the current event.
        let press = Make.local(in: bar, at: t + 1)
        clicks.closedByLosingKey(during: press)
        #expect(clicks.closing?.located == true && clicks.closing?.local == true)
        #expect(clicks.toggle(isOpen: false, event: press) == .stayClosed)
    }

    /// Only presses on the menu bar: the dashboard's button (in the terminal panel, which takes the keyboard) or the
    /// island's menu right after a closing open the panel. A press in one of our windows that closed it is known exactly:
    /// another menu bar window's press opens.
    @Test func elsewhereTheNetDoesNotReach() {
        let bar = Make.window(level: .statusBar)
        let other = Make.window(level: .statusBar, x: -23000)
        let terminal = Make.window(level: .statusBar, takesKey: true)
        let menu = Make.window(level: .popUpMenu)
        defer { [bar, other, terminal, menu].forEach { $0.orderOut(nil) } }
        var clicks = MenuBarClicks()
        clicks.closed(by: Make.global(at: NSPoint(x: 10, y: 10), time: t), local: false)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: terminal, at: t + 0.05)) == .open)
        clicks.closed(by: Make.global(at: NSPoint(x: 10, y: 10), time: t), local: false)
        #expect(clicks.toggle(isOpen: false, event: Make.local(.leftMouseUp, in: menu, at: t + 0.05)) == .open)
        clicks.closed(by: Make.local(in: other, at: t))
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.05)) == .open, "the other item's press closed it")
        #expect(clicks.toggle(isOpen: false, event: nil) == .open, "a script")
    }

    /// One click cannot be in two places (fix/v2-menubar-real-clicks' checker): the safety net keeps the panel closed only
    /// when the pointer was on the action's item when the panel closed, or has hardly moved since.
    @Test func theSafetyNetNeedsTheSamePlace() {
        let bar = Make.window(level: .statusBar)
        defer { bar.orderOut(nil) }
        let onItem = NSPoint(x: bar.frame.midX, y: bar.frame.midY)
        var clicks = MenuBarClicks()
        // The keyboard left first (the desktop's order), the pointer on the desktop; the item 0.15 s later: opens.
        let notMouse = NSEvent.otherEvent(with: .appKitDefined, location: .zero, modifierFlags: [], timestamp: t, windowNumber: 0, context: nil,
                                          subtype: 0, data1: 0, data2: 0)!
        clicks.closedByLosingKey(during: notMouse, pointer: NSPoint(x: 600, y: 400))
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.15), pointer: onItem) == .open, "the desktop, then the item")
        // The same with the pointer on the item: the item's own click.
        clicks.closedByLosingKey(during: notMouse, pointer: onItem)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.012), pointer: onItem) == .stayClosed)
        // A global press elsewhere on the menu bar (another app's item, 60 pt away): opens.
        let away = NSPoint(x: onItem.x - 60, y: onItem.y)
        clicks.closed(by: Make.global(at: away, time: t), local: false, pointer: away)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.25), pointer: onItem) == .open, "another item, then ours")
        // The pointer drifted 8 pt off the item's window (its frame not where the pointer is): the same click still.
        let off = NSPoint(x: onItem.x + 500, y: onItem.y)
        clicks.closed(by: Make.global(at: off, time: t), local: false, pointer: off)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.011), pointer: NSPoint(x: off.x + 8, y: off.y)) == .stayClosed)
        clicks.closed(by: Make.global(at: off, time: t), local: false, pointer: off)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.011), pointer: NSPoint(x: off.x + 30, y: off.y)) == .open, "30 pt")
        // Where the pointer was is not known (an old caller): as before, the time alone.
        clicks.closed(by: Make.global(at: away, time: t), local: false)
        #expect(clicks.toggle(isOpen: false, event: Make.local(in: bar, at: t + 0.1), pointer: onItem) == .stayClosed)
    }

    @Test func samePlace() {
        let item = NSRect(x: 1200, y: 1093, width: 30, height: 24)
        #expect(MenuBarClicks.samePlace(closedAt: NSPoint(x: 1215, y: 1100), item: item, now: NSPoint(x: 1800, y: 100)), "on the item")
        #expect(MenuBarClicks.samePlace(closedAt: NSPoint(x: 1198.5, y: 1100), item: item, now: nil), "2 pt around it")
        #expect(!MenuBarClicks.samePlace(closedAt: NSPoint(x: 1190, y: 1100), item: item, now: nil), "off it, the pointer now unknown")
        #expect(MenuBarClicks.samePlace(closedAt: NSPoint(x: 1190, y: 1100), item: item, now: NSPoint(x: 1199, y: 1105)), "9.4 pt")
        #expect(!MenuBarClicks.samePlace(closedAt: NSPoint(x: 1180, y: 1100), item: item, now: NSPoint(x: 1199, y: 1105)), "19.6 pt")
        #expect(MenuBarClicks.samePlace(closedAt: nil, item: item, now: NSPoint(x: 0, y: 0)), "not known: as before")
    }

    @Test func theWaitFiresOnceAndCancels() {
        let wait = MenuBarWait()
        var later: [@MainActor () -> Void] = []
        wait.schedule = { delay, work in
            #expect(delay == MenuBarClicks.menuBarWait)
            later.append(work)
        }
        var fired: [NSEvent] = []
        let a = Make.global(at: .zero, time: t)
        wait.start(a) { fired.append($0) }
        #expect(wait.pending === a)
        #expect(wait.cancel())
        later.forEach { $0() }
        #expect(fired.isEmpty, "cancelled: nothing")
        #expect(!wait.cancel())
        let b = Make.global(at: .zero, time: t + 1)
        wait.start(b) { fired.append($0) }
        later.forEach { $0() }
        #expect(fired.count == 1 && fired.first === b && wait.pending == nil)
    }
}

@Suite("Menu bar panels: the trace of their clicks", .serialized)
@MainActor
struct MenuBarTraceTests {
    private func scratch() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("menubar-trace-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// The start of 1970 in this Mac's time zone, as the trace writes it ("1970-01-01 02:00:00.000 ").
    static var stamp: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS "
        return f.string(from: Date(timeIntervalSince1970: 0))
    }

    @Test func theOwnersRunWritesToItsLogsAgentRunsOnlyWhereTold() {
        let home = URL(fileURLWithPath: "/Users/someone")
        #expect(MenuBarTrace.fileURL(agentRun: false, environment: [:], home: home)?.path == "/Users/someone/Library/Logs/Zembil/menubar.log")
        #expect(MenuBarTrace.fileURL(agentRun: true, environment: [:], home: home) == nil)
        #expect(MenuBarTrace.fileURL(agentRun: true, environment: ["ZEMBIL_MENUBAR_LOG": "/tmp/x/menubar.log"], home: home)?.path == "/tmp/x/menubar.log")
        #expect(MenuBarTrace.fileURL(agentRun: false, environment: ["ZEMBIL_MENUBAR_LOG": "/tmp/x/menubar.log"], home: home)?.path
            == "/Users/someone/Library/Logs/Zembil/menubar.log", "the owner's run keeps its own")
    }

    @Test func itKeepsTheLast400() {
        let trace = MenuBarTrace()
        var i = 0.0
        trace.now = { Date(timeIntervalSince1970: i) }
        for n in 0 ..< 450 {
            i = Double(n)
            trace.note(.zembil, .local, nil, open: n % 2 == 0, .elsewhere)
        }
        #expect(trace.entries.count == 400)
        #expect(trace.entries.first?.wall == Date(timeIntervalSince1970: 50) && trace.entries.last?.wall == Date(timeIntervalSince1970: 449))
    }

    @Test func aLineHoldsTheEventAndTheDecisionOnly() throws {
        let window = Make.window(level: .statusBar)
        defer { window.orderOut(nil) }
        let trace = MenuBarTrace()
        trace.now = { Date(timeIntervalSince1970: 0) }
        let global = Make.global(at: NSPoint(x: 5, y: 5), time: 39.064)
        trace.note(.accounts, .global, global, open: true, .ownItemGlobal)
        trace.note(.accounts, .local, Make.local(in: window, at: 39.074), open: true, .elsewhere)
        let lines = trace.text().split(separator: "\n").map(String.init)
        #expect(lines.count == 2)
        #expect(lines[0] == "\(Self.stamp)accounts global lDown win=\(global.windowNumber)(other) ev=\(global.eventNumber) p=5,5 t=39.064 open=1 -> on its own item: the item's press decides",
                "\(lines[0])")
        #expect(lines[1].contains("accounts local lDown win=\(window.windowNumber)(NSWindow) ev=0 p=\(Int(window.frame.minX) + 18),912 t=39.074 open=1 -> elsewhere: closes"), "\(lines[1])")
        // Where the pointer was and the own item's place, when the panel gives them (screen points, nothing personal).
        trace.note(.zembil, .global, global, open: true, .waits, at: NSPoint(x: 1214.6, y: 1104.2), item: NSRect(x: 1200, y: 1093, width: 30, height: 24))
        #expect(trace.text().split(separator: "\n").last?.hasSuffix("p=5,5 t=39.064 open=1 at=1215,1104 item=1200,1093,30x24 -> on a menu bar: waits 100 ms for a local press") == true,
                "\(trace.text())")
    }

    @Test func theFileIsWrittenAndTurnedOver() throws {
        let dir = try scratch()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("Logs/menubar.log")
        let trace = MenuBarTrace()
        trace.fileURL = url
        trace.fileLimit = 2000
        for i in 0 ..< 60 { trace.note(i == 59 ? .accounts : .zembil, .action, nil, open: false, .toggleOpens) }
        let size = try #require(try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
        #expect(size > 0 && size <= 2000, "capped: \(size)")
        let old = dir.appendingPathComponent("Logs/menubar.1.log")
        #expect(FileManager.default.fileExists(atPath: old.path), "the full one is kept once")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(text.hasSuffix("accounts action - open=0 -> closed: opens\n"), "the last line is in the new file")
        #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("Logs/menubar.1.1.log").path))
    }

    /// A write that fails must never take Zembil down (the checker of fix/v2-menubar-real-clicks: the old FileHandle calls
    /// raise an Objective-C exception on a full disk or a bad descriptor, which ends the app). The descriptor is spoilt
    /// under the trace (made read-only: a write to it fails as one to a full disk does); the trace carries on in memory,
    /// leaves the file alone for `retryDelay`, then opens it again and writes.
    @Test func aFailingWriteNeverCrashesAndIsTriedAgainLater() throws {
        let dir = try scratch()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("menubar.log")
        let trace = MenuBarTrace()
        var clock = Date(timeIntervalSince1970: 1_000_000)
        trace.now = { clock }
        trace.fileURL = url
        trace.note(.zembil, .action, nil, open: false, .toggleOpens)
        let fd = try #require(trace.fileDescriptorForTesting)
        let readOnly = open("/dev/null", O_RDONLY)
        #expect(readOnly >= 0)
        #expect(dup2(readOnly, fd) == fd)
        close(readOnly)
        trace.note(.zembil, .action, nil, open: true, .toggleCloses)
        #expect(trace.writeFailures == 1, "the write failed, as an error")
        #expect(trace.fileDescriptorForTesting == nil, "and the file was let go")
        trace.note(.accounts, .esc, nil, open: true, .escape)
        #expect(trace.writeFailures == 1 && trace.fileDescriptorForTesting == nil, "left alone for a while")
        #expect(trace.entries.count == 3, "memory goes on")
        clock = clock.addingTimeInterval(trace.retryDelay + 1)
        trace.note(.accounts, .open, nil, open: false, .opens)
        #expect(trace.fileDescriptorForTesting != nil)
        let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
        #expect(lines.count == 2 && lines.last?.hasSuffix("accounts open - open=0 -> opens") == true, "\(lines)")
    }

    /// A folder that cannot be made (a file in its way): nothing is written, nothing crashes.
    @Test func aFileThatCannotBeOpened() throws {
        let dir = try scratch()
        defer { try? FileManager.default.removeItem(at: dir) }
        let blocker = dir.appendingPathComponent("Logs")
        FileManager.default.createFile(atPath: blocker.path, contents: Data("x".utf8))
        let trace = MenuBarTrace()
        trace.fileURL = blocker.appendingPathComponent("menubar.log")
        trace.note(.zembil, .action, nil, open: false, .toggleOpens)
        #expect(trace.writeFailures == 1 && trace.entries.count == 1)
    }

    /// Two copies of Zembil write the same log (the owner's and, say, a second build): the size is the file's own, so one
    /// turning it over neither lets the other write past the cap into the old file nor wipes the other's lines twice.
    @Test func twoWritersShareTheCap() throws {
        let dir = try scratch()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("menubar.log")
        let old = dir.appendingPathComponent("menubar.1.log")
        let a = MenuBarTrace(), b = MenuBarTrace()
        for t in [a, b] {
            t.fileURL = url
            t.fileLimit = 3000
        }
        for i in 0 ..< 200 { (i % 3 == 0 ? b : a).note(i % 2 == 0 ? .zembil : .accounts, .global, nil, open: true, .lateAction) }
        let size = { (u: URL) in (try? FileManager.default.attributesOfItem(atPath: u.path)[.size] as? Int) ?? -1 }
        #expect(size(url) > 0 && size(url) <= 3000, "\(size(url))")
        #expect(size(old) > 0 && size(old) <= 3000, "\(size(old))")
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted() == ["menubar.1.log", "menubar.log"])
        #expect(a.writeFailures == 0 && b.writeFailures == 0)
        // Every line whole: two writers append, never overwrite each other.
        for file in [url, old] {
            for line in try String(contentsOf: file, encoding: .utf8).split(separator: "\n") {
                #expect(line.hasSuffix("-> closed from outside just before this press on the menu bar: stays closed"), "\(line)")
            }
        }
    }
}
