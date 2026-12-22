// Hints on hover, one rule at a time, on Claude Code's recorded screens (replays, a few seconds): nothing is looked up
// while the pointer moves, nothing runs while it rests, the hint goes at once, ⌘ turns it into the mark, and it never
// shows during a drag, without a key window or when switched off. Synthetic events straight to the view; nothing posted.
import AppKit
import Foundation
import GhosttyTerminalFixed
import SmartBench
@testable import SmartKit
import Testing
import TestWaits

@Suite("Hints on hover", .serialized)
@MainActor
struct HoverHintTests {
    @MainActor final class Setup {
        let host: BenchHost
        let rig: BenchRig
        init(_ fixture: String = "claude-classic", hints: SmartHoverHints = .underlineAndTip) throws {
            host = try BenchHost(columns: 122, rows: 40, makeView: { SmartTerminalView(frame: $0) })
            host.feed(try #require(BenchWorkspace.fixture(fixture)))
            host.settle(quiet: 0.02, limit: 1)
            rig = BenchRig(host: host, program: .claude, workspace: try BenchWorkspace.make(), enabled: true, hints: hints)
            _ = host.toProgram.take()
        }

        var view: SmartTerminalView { rig.view }
        func point(_ needle: String, offset: Int = 3) throws -> NSPoint { host.center(try #require(host.find(needle, offset: offset))) }
        var blank: NSPoint { host.center(TerminalCell(column: 120, row: 38)) }

        func event(_ type: NSEvent.EventType, _ point: NSPoint, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: view.convert(point, to: nil), modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                               windowNumber: host.window.windowNumber, context: nil, eventNumber: 0, clickCount: type == .mouseMoved ? 0 : 1,
                               pressure: type == .leftMouseUp ? 0 : 1)!
        }

        /// A move without waiting: the view gets it, the run loop does not turn.
        func move(_ point: NSPoint, _ flags: NSEvent.ModifierFlags = []) { view.mouseMoved(with: event(.mouseMoved, point, flags)) }

        func flags(_ flags: NSEvent.ModifierFlags) {
            view.flagsChanged(with: NSEvent.keyEvent(with: .flagsChanged, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                                     windowNumber: host.window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
                                                     isARepeat: false, keyCode: 0x37)!)
        }

        /// Rests until the view has stopped waiting; at once where it does not wait at all, and then nothing can come.
        func rest() { runLoopUntil { !view.isWaitingToRest } }

        /// The mark comes a moment after ⌘ went down over a hint.
        func untilMarked() { runLoopUntil { view.found != nil } }

        var hinted: String? { view.hinted.map { found in if case let .path(p) = found.kind { (p.path as NSString).lastPathComponent } else { "web" } } }

        func close() { host.close() }
    }

    @Test func nothingIsLookedUpWhileThePointerMoves() throws {
        let s = try Setup()
        defer { s.close() }
        let target = try s.point("src/a.swift", offset: 4), beside = try s.point("src/a.swift", offset: 6)
        // A move every 20 ms, over the target and beside it: a hundred at least, for two seconds at least. Where the machine
        // stands still for a rest between two of them, the pointer has rested, and a look is right.
        let rest = SmartTerminalView.restSeconds, start = ProcessInfo.processInfo.systemUptime
        var moves = 0, stalls = 0, longest = 0.0, last = start
        while moves < 100 || last - start < 2 {
            s.move(moves.isMultiple(of: 2) ? target : beside)
            moves += 1
            s.host.pump(0.02)
            let now = ProcessInfo.processInfo.systemUptime
            if now - last < rest * 0.9 { longest = max(longest, now - last) } else { stalls += 1 }
            last = now
        }
        #expect(s.view.hoverLooks <= stalls && (stalls > 0 || s.view.hinted == nil), "\(s.view.hoverLooks) looks, \(stalls) stalls")
        // One timer at a time: each waits what is left of a rest since the last move.
        let most = (last - start) / (rest - longest) + 2 + Double(stalls)
        #expect(Double(s.view.restTimersArmed) <= most, "\(s.view.restTimersArmed) timers, at most \(most)")
        // A move only pushes the moment back. The run loop does not turn between these, so that no timer fires.
        let armed = s.view.restTimersArmed
        for move in 0 ..< 50 { s.move(move.isMultiple(of: 2) ? target : beside) }
        #expect(s.view.restTimersArmed <= armed + 1)
        s.rest()
        #expect(s.view.hoverLooks == 1)
        #expect(s.hinted == "a.swift")
        #expect(s.view.tipShown == "file")
    }

    @Test func nothingRunsWhileThePointerRests() throws {
        let s = try Setup()
        defer { s.close() }
        s.move(try s.point("src/a.swift", offset: 4))
        s.rest()
        #expect(s.hinted == "a.swift")
        let looks = s.view.hoverLooks, timers = s.view.restTimersArmed
        s.host.pump(1.5)
        #expect(s.view.hoverLooks == looks && s.view.restTimersArmed == timers && !s.view.isWaitingToRest)
        // Moving within the target looks up nothing new and keeps the hint.
        s.move(try s.point("src/a.swift", offset: 6))
        #expect(s.hinted == "a.swift")
        s.rest()
        #expect(s.view.hoverLooks == looks)
    }

    @Test func movingOffTakesItAwayAtOnce() throws {
        let s = try Setup()
        defer { s.close() }
        s.move(try s.point("src/a.swift", offset: 4))
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == "file" && !s.view.tip.isHidden && !s.view.hintLine.frames.isEmpty)
        s.move(s.blank)
        // In the same turn: no run loop has turned since the move.
        #expect(s.view.hinted == nil && s.view.tipShown == nil && s.view.tip.isHidden && s.view.hintLine.frames.isEmpty)
        s.rest()
        #expect(s.view.hinted == nil)
        // The pointer leaves the view: gone too.
        s.move(try s.point("README.md"))
        s.rest()
        #expect(s.hinted == "README.md")
        s.view.mouseExited(with: s.event(.mouseMoved, s.blank))
        #expect(s.view.hinted == nil && s.view.tip.isHidden)
    }

    /// A machine that stands still while the mark waits: it comes all the same.
    @Test func aStallInTheWaitLosesNothing() throws {
        let s = try Setup()
        defer { s.close() }
        s.move(try s.point("src/a.swift", offset: 4))
        s.rest()
        #expect(s.hinted == "a.swift")
        s.flags(.command)
        RunLoop.main.add(Timer(timeInterval: 0.02, repeats: false) { _ in usleep(300_000) }, forMode: .common)
        s.untilMarked()
        #expect(s.view.found != nil && s.view.hinted == nil)
    }

    @Test func commandTurnsItIntoTheMark() throws {
        let s = try Setup()
        defer { s.close() }
        let target = try s.point("src/a.swift", offset: 4)
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift")
        s.flags(.command)
        // The tip goes at once; the underline waits as a mark does elsewhere (so that ⌘C flashes nothing), then it is the mark.
        #expect(s.view.found == nil && s.view.hinted != nil && s.view.tip.isHidden)
        s.untilMarked()
        #expect(s.view.found != nil && s.view.hinted == nil)
        s.flags([])
        #expect(s.view.found == nil)
        // ⌘ and a key at once (⌘C): the underline goes, no mark comes.
        s.rest()
        #expect(s.hinted == "a.swift")
        s.flags(.command)
        let copy = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: s.host.window.windowNumber, context: nil, characters: "c", charactersIgnoringModifiers: "c",
                                                 isARepeat: false, keyCode: 8))
        s.host.window.makeFirstResponder(s.view)
        _ = s.view.performKeyEquivalent(with: copy)
        #expect(s.view.hinted == nil)
        s.host.pump(0.2)
        #expect(s.view.found == nil && s.view.hinted == nil)
        s.flags([])
        // Let go, the pointer still resting: the underline comes back after a rest.
        s.rest()
        #expect(s.hinted == "a.swift")
        // ⌘ moves never hint.
        s.move(s.blank)
        s.move(try s.point("README.md"), .command)
        s.rest()
        #expect(s.view.hinted == nil && s.view.found != nil)
        s.flags([])
        // Nor ⇧, ⌥ or ⌃ held.
        for other in [NSEvent.ModifierFlags.shift, .option, .control] {
            s.move(s.blank, other)
            s.move(target, other)
            s.rest()
            #expect(s.view.hinted == nil, "\(other)")
        }
    }

    @Test func neverDuringADragNorWithoutAKeyWindowNorWhenOff() throws {
        let s = try Setup()
        defer { s.close() }
        let target = try s.point("src/a.swift", offset: 4), beside = try s.point("src/a.swift", offset: 9)
        // A selection drag: the press takes away a hint and a waiting rest; drags never start one.
        s.move(target)
        s.view.mouseDown(with: s.event(.leftMouseDown, target))
        s.view.mouseDragged(with: s.event(.leftMouseDragged, beside))
        s.rest()
        #expect(s.view.hinted == nil && s.view.hoverLooks == 0)
        s.view.mouseUp(with: s.event(.leftMouseUp, beside))
        s.rest()
        #expect(s.view.hinted == nil)
        // A key goes down: gone, and nothing until the pointer moves again.
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift")
        s.view.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: s.host.window.windowNumber,
                                              context: nil, characters: "j", charactersIgnoringModifiers: "j", isARepeat: false, keyCode: 38)!)
        #expect(s.view.hinted == nil)
        s.rest()
        #expect(s.view.hinted == nil)

        // As in the app: only while the window is key and on screen. The bench's window is neither.
        s.view.hoverAllowed = nil
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil)
        s.view.hoverAllowed = { true }

        // Underline only: no tip. Off, or the whole feature off: nothing.
        s.view.hoverHints = .underline
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == nil && s.view.tip.isHidden)
        s.view.hoverHints = .off
        #expect(s.view.hinted == nil)
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil)
        s.view.hoverHints = .underlineAndTip
        s.view.isSmartEnabled = false
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil && s.view.hoverLooks == 2)
    }

    @Test func newTextTakesItAway() throws {
        let s = try Setup()
        defer { s.close() }
        var notices: [Bool] = []
        s.view.onMarkChange = { notices.append($0) }
        s.move(try s.point("src/a.swift", offset: 4))
        s.rest()
        #expect(s.hinted == "a.swift")
        // While a hint is on screen the tab reports output, as for a mark.
        #expect(notices == [true])
        s.host.feed(Data("\u{1B}[2J\u{1B}[H".utf8))
        s.view.outputDidArrive()
        #expect(s.view.hinted == nil)
        #expect(notices == [true, false])
    }

    @Test func theSameRulesAsCommand() throws {
        // Plain text, a path that does not exist and Claude's "← back" stay without a hint, as they stay without a mark.
        let pane = try Setup("claude-fullscreen")
        defer { pane.close() }
        for (needle, offset) in [("plain sentences", 3), ("CokUzun", 2)] {
            pane.move(pane.blank)
            pane.move(try pane.point(needle, offset: offset))
            pane.rest()
            #expect(pane.view.hinted == nil, "\(needle)")
        }
        // A web link: its own words.
        let classic = try Setup()
        defer { classic.close() }
        classic.move(try classic.point("example.com"))
        classic.rest()
        #expect(classic.hinted == "web" && classic.view.tipShown == "link")
        #expect(classic.view.tip.content?.hint == SmartKitStrings.tipLink)
    }

    @Test func thePointerIsLeftAlone() throws {
        let s = try Setup()
        defer { s.close() }
        for needle in ["src/a.swift", "README.md", "example.com"] {
            s.move(s.blank)
            s.move(try s.point(needle))
            s.rest()
            s.move(s.blank)
        }
        #expect(s.rig.cursors.isEmpty, "\(s.rig.cursors)")
        #expect(s.host.toProgram.take().isEmpty)
    }

    /// The settings surface and the card lie over the panes in the same window, and AppKit still sends the tracking area's
    /// moves to the pane under them. A pointer resting there looks at nothing: no underline under the glass, no tip counted
    /// as read that nobody saw, and no ⌘ mark either. Uncovered again, it is as before.
    @Test func nothingUnderWhatCoversThePane() throws {
        let s = try Setup()
        defer { s.close() }
        // The pane inside a content view, with a sibling over it, as the chrome's surface or the card stand.
        let container = NSView(frame: s.view.frame)
        s.host.window.contentView = container
        container.addSubview(s.view)
        s.host.pump(0.1)
        let target = try s.point("src/a.swift", offset: 4)
        let cover = NSView(frame: NSRect(x: target.x - 60, y: target.y - 30, width: 240, height: 60))
        container.addSubview(cover)
        #expect(!s.view.isUncovered(at: s.view.convert(target, to: nil)) && s.view.isUncovered(at: s.view.convert(s.blank, to: nil)))
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil && s.view.tipShown == nil && s.view.hoverLooks == 0)
        s.move(s.blank)
        #expect(s.rig.tips.ledger.seen.isEmpty)
        // ⌘ under the cover: no mark, no hand.
        s.move(target, .command)
        #expect(s.view.found == nil && s.rig.cursors.isEmpty)
        s.flags([])
        s.move(s.blank)
        // The cover goes: the hint and the mark come as before.
        cover.removeFromSuperview()
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == "file")
        s.move(s.blank)
        s.move(target, .command)
        #expect(s.view.found != nil)
        s.flags([])
    }

    /// Another window of ours over the pane (the accounts' panel hanging from the dashboard's button, the creature's menu, an
    /// island card; pack7 integration): the window server would give a click there to that window, so the pane under it
    /// shows no underline, no tip and no ⌘ mark. Gone again, it is as before. A window that is not on screen (this one, the
    /// bench's) is never covered, so the bench's view is unchanged.
    @Test func nothingUnderAnotherWindow() throws {
        let s = try Setup()
        defer { s.close() }
        #expect(!SmartTerminalView.anotherWindowIsOnTop(of: s.host.window, at: .zero))
        var covered = true
        var asked: [NSPoint] = []
        s.view.coveredByAnotherWindow = { window, point in
            asked.append(point)
            return window === s.host.window && covered
        }
        let target = try s.point("src/a.swift", offset: 4)
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil && s.view.tipShown == nil && s.view.hintLine.frames.isEmpty)
        // In screen coordinates: the window's own origin plus the point in it.
        let expected = s.host.window.convertPoint(toScreen: s.view.convert(target, to: nil))
        #expect(asked.last.map { abs($0.x - expected.x) < 0.5 && abs($0.y - expected.y) < 0.5 } == true, "\(asked)")
        s.move(s.blank)
        s.move(target, .command)
        #expect(s.view.found == nil && s.rig.cursors.isEmpty)
        s.flags([])
        s.move(s.blank)
        covered = false
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == "file")
        s.move(s.blank)
        s.move(target, .command)
        #expect(s.view.found != nil)
        s.flags([])
    }

    /// A split pane that does not have the keys gets no flagsChanged; `SmartFeature` passes the modifiers on. ⌘ down there
    /// takes the hint and the tip away (no mark until the pointer moves, as before), a rest armed just before a modifier
    /// shows nothing while it is held, and after ⌘ is let go the underline comes back without the tip. The pane with the
    /// keys is left to its own flagsChanged.
    @Test func modifiersReachAPaneWithoutTheKeys() throws {
        let s = try Setup()
        defer { s.close() }
        let feature = SmartFeature()
        feature.attachForTesting(s.view)
        s.host.window.makeFirstResponder(nil)
        let target = try s.point("src/a.swift", offset: 4)
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == "file")
        feature.modifiersChanged(.command, keysIn: s.host.window)
        #expect(s.view.hinted == nil && s.view.tipShown == nil && s.view.tip.isHidden && s.view.hintLine.frames.isEmpty)
        s.host.pump(0.2)
        #expect(s.view.found == nil && s.view.hinted == nil)
        feature.modifiersChanged([], keysIn: s.host.window)
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == nil)
        // A rest armed, then ⌥ goes down before it is due: nothing while it is held.
        s.move(s.blank)
        s.move(try s.point("README.md"))
        feature.modifiersChanged(.option, keysIn: s.host.window)
        s.rest()
        #expect(s.view.hinted == nil)
        feature.modifiersChanged([], keysIn: s.host.window)
        s.rest()
        #expect(s.hinted == "README.md" && s.view.tipShown == "file")
        // The pane with the keys: its own flagsChanged speaks, the feature leaves it alone.
        s.host.window.makeFirstResponder(s.view)
        feature.modifiersChanged(.command, keysIn: s.host.window)
        #expect(s.hinted == "README.md" && s.view.tipShown == "file")
        // Another window of ours has the keys (the accounts' panel, for a rule's slider; pack7 integration): flagsChanged
        // goes there, and the pane that is still its own window's first responder hears of it here.
        let other = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        feature.modifiersChanged(.command, keysIn: other)
        #expect(s.view.hinted == nil && s.view.tipShown == nil)
        feature.modifiersChanged([], keysIn: other)
        s.rest()
        #expect(s.hinted == "README.md")
    }

    /// The keys held now, besides the last event's: a rest while ⌘ is down (another view had the flagsChanged) shows nothing.
    @Test func noHintWhileAKeyIsHeldNow() throws {
        let s = try Setup()
        defer { s.close() }
        var held: NSEvent.ModifierFlags = .command
        s.view.currentModifiers = { held }
        let target = try s.point("src/a.swift", offset: 4)
        s.move(target)
        s.rest()
        #expect(s.view.hinted == nil && s.view.hoverLooks == 0)
        held = []
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift")
    }

    /// ⌘ over a hint, let go without a click: the underline comes back after a rest, the tip does not (whoever pressed ⌘
    /// knows), until the pointer has left the target. A tip counts as read after 0.4 s on screen; a glance does not count.
    @Test func theTipStaysAwayOnceCommandWasPressed() throws {
        let s = try Setup()
        defer { s.close() }
        let target = try s.point("src/a.swift", offset: 4)
        s.move(target)
        s.view.restHoverNow()
        #expect(s.view.tipShown == "file")
        s.move(s.blank)
        // Gone again in the same turn: not read, however slow the machine.
        #expect(s.rig.tips.ledger.seen.isEmpty)
        s.move(target)
        s.rest()
        s.host.pump(HintTipLedger.readSeconds)
        s.flags(.command)
        #expect(s.rig.tips.ledger.seen == ["file": 1])
        s.untilMarked()
        #expect(s.view.found != nil)
        s.flags([])
        s.rest()
        #expect(s.hinted == "a.swift" && s.view.tipShown == nil && s.rig.tips.ledger.seen == ["file": 1])
        // Moving within the target keeps it quiet; leaving it and coming back brings the tip again.
        s.move(try s.point("src/a.swift", offset: 6))
        s.rest()
        #expect(s.view.tipShown == nil)
        s.move(s.blank)
        s.move(target)
        s.rest()
        #expect(s.view.tipShown == "file")
    }

    /// The middle button (the program's, here Claude's fullscreen view holds the mouse): the hint goes, the press goes on.
    @Test func theMiddleButtonTakesItAway() throws {
        let s = try Setup("claude-fullscreen")
        defer { s.close() }
        #expect(s.view.isMouseCaptured)
        let target = try s.point("src/a.swift", offset: 4)
        s.move(target)
        s.rest()
        #expect(s.hinted == "a.swift")
        _ = s.host.toProgram.take()
        s.view.otherMouseDown(with: s.event(.otherMouseDown, target))
        #expect(s.view.hinted == nil && s.view.tip.isHidden)
        s.view.otherMouseUp(with: s.event(.otherMouseUp, target))
        var bytes: [UInt8] = []
        func pressed() -> Bool { BenchDriver.escaped(bytes).contains("ESC[<1;") }
        runLoopUntil {
            bytes += s.host.toProgram.take()
            return pressed()
        }
        #expect(pressed(), "the program got its press")
        s.rest()
        #expect(s.view.hinted == nil)
    }

    /// The cost of a look at rest, on Claude's fullscreen and classic screens. The target, under 1 ms per look, is measured
    /// in a release build (`smart-bench cost`); this debug build has three times that room.
    @Test(.enabled(if: measuresSpeed)) func aLookCostsLittle() throws {
        var times: [Double] = [], rests: [Double] = []
        for fixture in ["claude-fullscreen", "claude-classic"] {
            let s = try Setup(fixture)
            defer { s.close() }
            let needles = fixture == "claude-classic" ? ["src/a.swift", "README.md", "example.com"] : ["src/a.swift", "README.md", "plain sentences", "CokUzun"]
            for _ in 0 ..< 10 {
                for needle in needles {
                    s.move(s.blank)
                    s.move(try s.point(needle, offset: 2))
                    s.view.restHoverNow()
                }
            }
            times += s.view.hoverLookSeconds
            rests += s.view.hoverRestSeconds
        }
        times.sort()
        rests.sort()
        func ms(_ x: Double) -> String { String(format: "%.3f", x * 1000) }
        let median = times[times.count / 2], worst = times[times.count * 9 / 10]
        print("hover look: \(times.count) looks, median \(ms(median)) ms, 90th \(ms(worst)) ms; the whole rest (look, kind, tip): median \(ms(rests[rests.count / 2])) ms, 90th \(ms(rests[rests.count * 9 / 10])) ms")
        #expect(median < 0.003, "median \(median * 1000) ms")
    }
}
