// The split's pane chrome (the handle and its close mark) lies over the first rows of a terminal. AppKit sends the engine's
// tracking area every move whatever lies on top, so the terminal under the handle kept taking them: a program with the
// mouse heard of moves over the handle, and a hand of ours that went when the pointer moved onto the handle was replaced
// by the arrow, after the handle had set its open hand. Real engine, synthetic events straight to the view.
import AppKit
import Foundation
import GhosttyTerminalFixed
import SmartBench
@testable import SmartKit
import Testing
import TestWaits

@Suite("The pane chrome owns the pointer over the handle", .serialized)
@MainActor
struct PaneChromeClaimTests {
    @MainActor final class Setup {
        let host: BenchHost
        let rig: BenchRig
        let container: NSView
        /// Where the handle would lie: over the row of `src/a.swift`, a little to its right.
        let handle: NSView

        init() throws {
            host = try BenchHost(columns: 122, rows: 40, makeView: { SmartTerminalView(frame: $0) })
            host.feed(try #require(BenchWorkspace.fixture("claude-classic")))
            host.settle(quiet: 0.02, limit: 1)
            rig = BenchRig(host: host, program: .claude, workspace: try BenchWorkspace.make(), enabled: true)
            container = NSView(frame: host.view.frame)
            host.window.contentView = container
            container.addSubview(host.view)
            host.pump(0.1)
            let target = host.center(try #require(host.find("src/a.swift", offset: 4)))
            let inWindow = host.view.convert(target, to: nil)
            handle = NSView(frame: NSRect(x: inWindow.x + 60, y: inWindow.y - 9, width: 90, height: 24))
            container.addSubview(handle)
            // As the app wires it, with this view standing for the split's handle.
            let claimed = handle
            rig.view.pointerClaimed = { [weak claimed] point in claimed.map { $0.frame.contains(point) } ?? false }
            _ = host.toProgram.take()
        }

        var view: SmartTerminalView { rig.view }

        /// A point in the handle and one beside it, in the view's coordinates.
        var onHandle: NSPoint { view.convert(NSPoint(x: handle.frame.midX, y: handle.frame.midY), from: nil) }
        var beside: NSPoint { view.convert(NSPoint(x: handle.frame.maxX + 80, y: handle.frame.midY), from: nil) }

        func move(_ point: NSPoint, _ flags: NSEvent.ModifierFlags = []) {
            view.mouseMoved(with: NSEvent.mouseEvent(with: .mouseMoved, location: view.convert(point, to: nil), modifierFlags: flags,
                                                     timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: host.window.windowNumber, context: nil,
                                                     eventNumber: 0, clickCount: 0, pressure: 0)!)
            host.pump(0.03)
        }

        /// A program that wants every move (any-event tracking, SGR reports), as a full-screen tool with the mouse does.
        func programTakesTheMouse() {
            host.feed(Data("\u{1b}[?1003h\u{1b}[?1006h".utf8))
            host.settle(quiet: 0.02, limit: 1)
            _ = host.toProgram.take()
        }

        /// What the program got, waited for: the engine writes on a thread of its own. One move is one report.
        func written() -> [UInt8] {
            var bytes: [UInt8] = []
            runLoopUntil {
                bytes += host.toProgram.take()
                return bytes.last == UInt8(ascii: "M")
            }
            return bytes
        }

        func close() { host.close() }
    }

    /// Over the handle the program hears nothing; beside it, exactly what it hears without the handle in between.
    @Test func aProgramHearsNoMoveOverTheHandle() throws {
        let s = try Setup()
        defer { s.close() }
        s.programTakesTheMouse()
        let other = NSPoint(x: s.beside.x + 40, y: s.beside.y + 30)
        s.move(s.beside)
        #expect(!s.written().isEmpty, "the program has the mouse")
        s.move(s.onHandle)
        s.move(other)
        let afterHandle = s.written()
        s.move(s.beside)
        _ = s.written()
        s.move(other)
        let direct = s.written()
        #expect(!direct.isEmpty && afterHandle == direct, "a move over the handle reached the program")
    }

    /// The hand over a ⌘ target goes when the pointer moves onto the handle, without the arrow: the handle's open hand stays.
    @Test func noArrowOverTheHandle() throws {
        let s = try Setup()
        defer { s.close() }
        let target = s.host.center(try #require(s.host.find("src/a.swift", offset: 4)))
        s.move(target, .command)
        #expect(s.view.found != nil)
        #expect(s.rig.cursors == ["hand"])
        s.move(s.onHandle, .command)
        #expect(s.view.found == nil)
        #expect(s.rig.cursors == ["hand"], "\(s.rig.cursors)")
    }
}
