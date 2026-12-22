// After the menu: the next key and click are the program's again, exactly as in today's view. And ⌘O with no editor
// installed goes on to the program. Replays only, a few seconds.
import AppKit
import Foundation
import GhosttyTerminalFixed
import SmartBench
import SmartKit
import Testing
import TestWaits

@Suite("Harm-free bench: after the menu", .serialized)
@MainActor
struct PopupBenchTests {
    /// The pointer's moves, as Claude Code hears them.
    static var moves: Regex<Substring> { /ESC\[<35;\d+;\d+M/ }

    struct Key {
        var code: UInt16, characters: String
        static let down = Key(code: 125, characters: "\u{F701}")
        static let enter = Key(code: 36, characters: "\r")
        static let escape = Key(code: 53, characters: "\u{1B}")
        static let j = Key(code: 38, characters: "j")
    }

    func press(_ key: Key, _ flags: NSEvent.ModifierFlags = [], on host: BenchHost) -> Bool {
        var taken = false
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                               windowNumber: host.window.windowNumber, context: nil, characters: key.characters,
                                               charactersIgnoringModifiers: key.characters, isARepeat: false, keyCode: key.code) else { continue }
            if type == .keyDown, flags.contains(.command), host.window.performKeyEquivalent(with: event) { taken = true; continue }
            host.window.sendEvent(event)
        }
        host.settle(quiet: 0.012, limit: 1)
        return taken
    }

    /// Esc held: the press, `repeats` repeats of it, the release.
    func hold(_ key: Key, repeats: Int, on host: BenchHost) {
        let now = ProcessInfo.processInfo.systemUptime
        for i in 0 ... repeats + 1 {
            let type: NSEvent.EventType = i <= repeats ? .keyDown : .keyUp
            guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: now + Double(i) * 0.033,
                                               windowNumber: host.window.windowNumber, context: nil, characters: key.characters,
                                               charactersIgnoringModifiers: key.characters, isARepeat: type == .keyDown && i > 0,
                                               keyCode: key.code) else { continue }
            host.window.sendEvent(event)
        }
        host.settle(quiet: 0.012, limit: 1)
    }

    func click(_ point: NSPoint, on host: BenchHost) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(with: type, location: host.view.convert(point, to: nil), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: host.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
                                                 pressure: type == .leftMouseUp ? 0 : 1) else { continue }
            if type == .leftMouseDown { host.view.mouseDown(with: event) } else { host.view.mouseUp(with: event) }
        }
        host.settle(quiet: 0.012, limit: 1)
    }

    /// Everything the program got, to the last byte: the engine writes on a thread of its own, so a plain key goes after it
    /// and is waited for. Only while no menu is open, which would take the key.
    func written(_ host: BenchHost) -> String {
        _ = press(.j, on: host)
        var bytes: [UInt8] = []
        runLoopUntil {
            bytes += host.toProgram.take()
            return bytes.last == UInt8(ascii: "j")
        }
        return BenchDriver.escaped(Array(bytes.dropLast()))
    }

    func host(_ fixture: String, smart: Bool) throws -> BenchHost {
        let host = try BenchHost(columns: 122, rows: 40, makeView: smart ? { SmartTerminalView(frame: $0) } : { AppTerminalView(frame: $0) })
        host.feed(try #require(BenchWorkspace.fixture(fixture)))
        host.settle(quiet: 0.02, limit: 1)
        _ = host.toProgram.take()
        return host
    }

    /// What today's view sends for a Return and for a plain click on a blank cell.
    func today(_ fixture: String) throws -> (enter: String, click: String) {
        let today = try host(fixture, smart: false)
        defer { today.close() }
        _ = press(.enter, on: today)
        let enter = written(today)
        let blank = today.center(TerminalCell(column: 120, row: 38))
        today.move(to: blank)
        _ = written(today)
        click(blank, on: today)
        return (enter, written(today))
    }

    @Test func theNextKeyAndClickAreTheProgramsAgain() throws {
        let workspace = try BenchWorkspace.make()
        let expected = try today("claude-fullscreen")
        #expect(expected.click.hasPrefix("ESC[<0;"), "Claude has the mouse: \(expected.click)")
        #expect(!expected.enter.isEmpty)

        let host = try host("claude-fullscreen", smart: true)
        defer { host.close() }
        let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true)
        let target = host.center(try #require(host.find("src/a.swift", offset: 4)))
        let blank = host.center(TerminalCell(column: 120, row: 38))

        // ⌘-right-click, Down, Return: the item runs once, the program gets nothing (the pointer's moves are not part of it).
        host.rightClick(at: target, flags: .command)
        #expect(rig.take().contains { $0.hasPrefix("menu ") })
        _ = press(.down, on: host)
        _ = press(.enter, on: host)
        let picked = rig.take()
        #expect(picked.filter { $0.hasPrefix("menu-pick") } == ["menu-pick preview"])
        // At once, while the menu still fades: the second Return is the program's, as today, and all that it got.
        _ = press(.enter, on: host)
        #expect(!rig.take().contains { $0.hasPrefix("menu-pick") || $0.hasPrefix("switched") || $0.hasPrefix("shown") })
        #expect(written(host).replacing(Self.moves, with: "") == expected.enter)

        // ⌘-right-click, Escape, then at once a plain click: the click reaches Claude whole, the Escape does not.
        host.rightClick(at: target, flags: .command)
        _ = press(.escape, on: host)
        host.move(to: blank)
        click(blank, on: host)
        #expect(written(host).replacing(Self.moves, with: "") == expected.click)
    }

    /// A held Esc that closed the menu (the checker, 2026-12-18): the press closes it, and none of its repeats reach the
    /// program, which never saw the press begin (Claude Code takes one Esc as "interrupt", a second as "rewind"). The next
    /// held Esc, with nothing open, is today's, byte for byte, repeats included.
    @Test func aHeldEscapeThatClosesTheMenuSendsNothingMore() throws {
        let workspace = try BenchWorkspace.make()
        let today = try host("claude-fullscreen", smart: false)
        hold(.escape, repeats: 12, on: today)
        let expected = written(today)
        today.close()
        #expect(!expected.isEmpty, "today's view sends the held Esc on")

        let host = try host("claude-fullscreen", smart: true)
        defer { host.close() }
        let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true)
        let target = host.center(try #require(host.find("src/a.swift", offset: 4)))
        host.rightClick(at: target, flags: .command)
        #expect(rig.take().contains { $0.hasPrefix("menu ") })
        hold(.escape, repeats: 12, on: host)
        #expect(written(host).replacing(Self.moves, with: "") == "", "not one byte of the held Esc")
        #expect(!rig.take().contains { $0.hasPrefix("menu-pick") })
        // Released; the next held Esc finds nothing open and is the program's, as today.
        hold(.escape, repeats: 12, on: host)
        #expect(written(host) == expected)
    }

    @Test func commandOWithoutAnEditorGoesOn() throws {
        let workspace = try BenchWorkspace.make()
        for installed in [true, false] {
            let host = try host("claude-classic", smart: true)
            defer { host.close() }
            let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true)
            if !installed { rig.opener.apps = ["com.apple.Preview": URL(filePath: "/System/Applications/Preview.app")] }
            let target = host.center(try #require(host.find("src/a.swift", offset: 4)))
            host.move(to: target, flags: .command)
            #expect(rig.take().contains { $0.hasPrefix("marked ") })
            let taken = press(Key(code: 31, characters: "o"), .command, on: host)
            let actions = rig.take()
            #expect(taken == installed, "installed \(installed)")
            #expect(actions.contains { $0.hasPrefix("editor ") } == installed, "\(actions)")
        }
    }
}
