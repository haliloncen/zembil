// The clipboard is the user's: a program may only ask to copy, and reads nothing (docs/v2/paste.md, "Programs and the
// clipboard"). The app's own configuration and wiring, the real engine in a window that is never ordered in, and a real
// program in a real terminal. Each test has a private, named pasteboard: the user's clipboard is never read or written.
import AppKit
import EngineKit
import Foundation
@testable import GhosttyTerminalFixed
import PtyKit
import SmartBench
@testable import SmartKit
import Testing
import TestWaits

@Suite("A program copies", .serialized)
@MainActor
struct ProgramCopyTests {
    nonisolated static func base64(_ text: String) -> String { Data(text.utf8).base64EncodedString() }

    static func board() -> NSPasteboard {
        let board = NSPasteboard(name: NSPasteboard.Name("works.halil.zembil.test.copy.\(UUID().uuidString)"))
        board.clearContents()
        board.setString("the user's", forType: .string)
        return board
    }

    /// A pane as the app makes it. The program prints whatever it is sent, byte for byte.
    @MainActor final class Pane {
        let controller = EngineAppearance.makeController(theme: .wombat)
        let feature = SmartFeature()
        let tab: EngineTab
        let window: NSPanel
        let board = ProgramCopyTests.board()
        /// What became of each request, without its text (the log).
        var notes: [String] = []
        var view: SmartTerminalView { tab.view as! SmartTerminalView }
        var question: CopyQuestionView? { view.copyAsker.question.flatMap { $0.isLive ? $0 : nil } }
        var copied: String? { board.string(forType: .string) }

        init(history: Data? = nil, size: NSSize = NSSize(width: 640, height: 320)) async throws {
            _ = NSApplication.shared
            let launch = ShellLaunch(executable: "/bin/sh", arguments: ["sh", "-c", "stty raw -echo; printf ready; exec cat"],
                                     environment: ["PATH": "/usr/bin:/bin", "TERM": "xterm-256color"], workingDirectory: "/tmp")
            tab = try EngineTab(controller: controller, launch: launch, makeView: SmartFeature.makeView, history: history)
            tab.view.pasteboard = board
            window = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            feature.attach(tab, paneID: "1")
            feature.router.onAction = { [unowned self] in notes.append($0) }
            view.copyAsker.quietAfterNo = 0
            window.contentView = tab.view
            window.makeFirstResponder(tab.view)
            await until { tab.screenText()?.contains("ready") == true }
        }

        /// The program prints `text` and then `mark`; returns once the mark is on the screen.
        func prints(_ text: String, mark: String = UUID().uuidString.prefix(8).lowercased()) async throws {
            tab.sendRaw(Array((text + mark).utf8))
            await until { tab.screenText()?.replacingOccurrences(of: "\n", with: "").contains(mark) == true }
            try await Task.sleep(for: .milliseconds(100))
        }

        func close() {
            tab.close()
            window.contentView = nil
            window.close()
            board.releaseGlobally()
        }
    }

    /// The ways in which programs copy; the last as tmux hands on what runs inside it.
    nonisolated static let requests = ["\u{1B}]52;c;\(base64("the program's"))\u{07}", "\u{1B}]52;;\(base64("the program's"))\u{1B}\\",
                           "\u{1B}]1337;Copy=:\(base64("the program's"))\u{07}",
                           "\u{1B}Ptmux;\u{1B}\u{1B}]52;c;\(base64("the program's"))\u{07}\u{1B}\\"]

    @Test(arguments: requests) func nothingIsCopiedBeforeTheUserSaysSo(_ request: String) async throws {
        let pane = try await Pane()
        defer { pane.close() }
        try await pane.prints(request)
        await until { pane.question != nil }
        let question = try #require(pane.question as CopyQuestionView?)
        #expect(question.text == "the program's" && question.preview.string == "the program's")
        #expect(pane.copied == "the user's")
        question.refuse.performClick(nil)
        try await Task.sleep(for: .milliseconds(200))
        #expect(pane.question == nil && pane.copied == "the user's")
    }

    @Test func allowingCopiesTheShownTextOnce() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        try await pane.prints(Self.requests[0])
        await until { pane.question?.allow.isEnabled == true }
        #expect(pane.copied == "the user's")
        pane.question?.allow.performClick(nil)
        await until { pane.copied != "the user's" }
        #expect(pane.copied == "the program's" && pane.question == nil)
        // A yes is for this text only.
        try await pane.prints("\u{1B}]52;c;\(Self.base64("something else"))\u{07}")
        await until { pane.question != nil }
        #expect(pane.question?.text == "something else" && pane.copied == "the program's")
    }

    /// In a pane, as it comes up: the text from its first line, and the pane's theme also when that changes meanwhile.
    @Test func itStartsAtTheFirstLineAndFollowsTheTheme() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        // The first has a line that wraps: only then was the text laid out in another place than its beginning.
        for text in ["one\nsudo systemctl restart nginx && curl https://example.com/health\nls\npwd\nuptime\nexit\n", (1 ... 9).map { "line \($0)" }.joined(separator: "\n"),
                     String(repeating: "wide ", count: 90)] {
            try await pane.prints("\u{1B}]52;c;\(Self.base64(text))\u{07}")
            await until { pane.question?.text == text }
            let question = try #require(pane.question as CopyQuestionView?)
            pane.window.contentView?.layoutSubtreeIfNeeded()
            #expect(question.scroll.contentSize.height > 40 && question.preview.frame.height > question.scroll.contentSize.height)
            #expect(question.scroll.documentVisibleRect.minY == 0)
            // Where the user reads on, a new layout does not pull it back.
            question.preview.scroll(NSPoint(x: 0, y: 12))
            question.needsLayout = true
            pane.window.contentView?.layoutSubtreeIfNeeded()
            #expect(question.scroll.documentVisibleRect.minY == 12)
        }
        let theme: SmartTheme = pane.view.theme.dark ? .light : .dark
        pane.feature.theme = theme
        #expect(pane.question?.theme.dark == theme.dark)
    }

    /// The text changed under the pointer: a click meant for the first must not copy the second.
    @Test func aNewerTextTakesTheQuestionOverAndCopyWaitsAgain() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        try await pane.prints(Self.requests[0])
        await until { pane.question?.allow.isEnabled == true }
        let question = try #require(pane.question as CopyQuestionView?)
        try await pane.prints("\u{1B}]52;c;\(Self.base64("something else"))\u{07}")
        await until { question.text == "something else" }
        #expect(pane.question === question)
        question.ask("something else") // as at the moment of the change
        #expect(!question.allow.isEnabled)
        question.allow.performClick(nil)
        #expect(question.isLive && pane.copied == "the user's")
        await until { question.allow.isEnabled }
        question.allow.performClick(nil)
        await until { pane.copied != "the user's" }
        #expect(pane.copied == "something else")
    }

    /// Clicks beside the buttons and every key: no yes, and the keys are the program's.
    @Test func noKeyAnswers() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        try await pane.prints(Self.requests[0])
        await until { pane.question?.allow.isEnabled == true }
        for (characters, code) in [("\r", UInt16(36)), (" ", 49), ("y", 16), ("\u{1B}", 53)] {
            for type in [NSEvent.EventType.keyDown, .keyUp] {
                let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                             windowNumber: pane.window.windowNumber, context: nil, characters: characters, charactersIgnoringModifiers: characters,
                                             isARepeat: false, keyCode: code)!
                pane.window.sendEvent(event)
            }
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(pane.question != nil && pane.copied == "the user's")
        #expect(pane.window.firstResponder === pane.view)
        #expect(pane.tab.screenText()?.contains("y") == true)
    }

    @Test func aPaneOffTheScreenIsRefusedWithoutAQuestion() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        pane.tab.isSurfaceVisible = false
        try await pane.prints(Self.requests[0])
        await until { !pane.notes.isEmpty }
        #expect(pane.notes == ["copy-refused"])
        #expect(pane.question == nil && pane.copied == "the user's")
    }

    @Test func aProgramThatKeepsAskingIsQuietAfterANo() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        pane.view.copyAsker.quietAfterNo = 600
        try await pane.prints(Self.requests[0])
        await until { pane.question != nil }
        pane.question?.refuse.performClick(nil)
        for i in 0 ..< 20 { try await pane.prints("\u{1B}]52;c;\(Self.base64("again \(i)"))\u{07}") }
        await until { pane.notes.count >= 22 }
        #expect(pane.notes == ["copy-asked"] + Array(repeating: "copy-refused", count: 21))
        #expect(pane.question == nil && pane.copied == "the user's")
    }

    @Test func anUnansweredQuestionGoesAwayAsANo() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        pane.view.copyAsker.patience = 0.3
        try await pane.prints(Self.requests[0])
        await until { pane.notes.count >= 2 }
        #expect(pane.notes == ["copy-asked", "copy-refused"])
        #expect(pane.question == nil && pane.copied == "the user's")
    }

    /// Wiping the clipboard is no copy; nor may a program that is refused by the engine itself leave a trace.
    @Test(arguments: ["\u{1B}]52;c;\u{07}", "\u{1B}]52;c;!\u{07}",
                      "\u{1B}]5522;type=write\u{1B}\\\u{1B}]5522;type=wdata:mime=\(base64("text/plain"));\(base64("the program's"))\u{1B}\\\u{1B}]5522;type=wdata\u{1B}\\"])
    func theRestIsRefusedWithoutAQuestion(_ request: String) async throws {
        let pane = try await Pane()
        defer { pane.close() }
        try await pane.prints(request)
        #expect(pane.question == nil && pane.copied == "the user's")
    }

    @Test func savedTextOfARestoredTabCopiesNothing() async throws {
        let pane = try await Pane(history: Data("before \(Self.requests[0]) after\r\n".utf8))
        defer { pane.close() }
        try await pane.prints("x")
        #expect(pane.copied == "the user's")
    }

    /// No question surface at all (another view, a listener that is gone): the answer is no.
    @Test func withoutAListenerTheAnswerIsNo() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        pane.tab.onProgramCopy = nil
        try await pane.prints(Self.requests[0])
        #expect(pane.copied == "the user's")
    }

    /// A new font or theme rebuilds the engine's configuration; smart paths switched off is today's plain view.
    @Test func itStaysSoWithAnotherFontThemeAndWithoutSmartPaths() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        EngineAppearance.apply(font: EngineFont(family: "Menlo", size: 15, cellHeightAdjust: 10), to: pane.controller)
        EngineAppearance.apply(theme: .gun, to: pane.controller)
        pane.feature.settings.enabled = false
        try await pane.prints(Self.requests[0])
        await until { pane.question != nil }
        #expect(pane.copied == "the user's")
    }

    @Test func aPaneTooSmallForTheQuestionAsksInTheViewAround() async throws {
        let pane = try await Pane()
        defer { pane.close() }
        let around = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 320))
        pane.window.contentView = around
        around.addSubview(pane.view)
        pane.view.frame = NSRect(x: 400, y: 0, width: 180, height: 60)
        pane.view.copyAsker.take(.init(contents: "small", kind: .osc52Write) { _ in }, in: pane.view, isOnScreen: true)
        let question = try #require(pane.question as CopyQuestionView?)
        #expect(question.superview === around && around.bounds.contains(question.frame))
        // The pane goes: so does the question.
        pane.view.removeFromSuperview()
        #expect(pane.question == nil)
    }

    // MARK: - Reading, and the user's own copy and paste

    func bench(_ body: @MainActor (BenchHost, NSPasteboard) async throws -> Void) async throws {
        let host = try BenchHost(columns: 80, rows: 24, controller: EngineAppearance.makeController(theme: .wombat))
        let board = Self.board()
        host.view.pasteboard = board
        defer {
            host.close()
            board.releaseGlobally()
        }
        try await body(host, board)
    }

    @Test func noProgramReadsTheClipboard() async throws {
        try await bench { host, _ in
            for request in ["\u{1B}]52;c;?\u{07}", "\u{1B}]5522;type=read;\(Self.base64("."))\u{1B}\\", "\u{1B}]5522;type=read;\(Self.base64("text/plain"))\u{1B}\\"] {
                // The device status report is answered after what stands before it.
                host.feed(Data((request + "\u{1B}[5n").utf8))
                var answer = ""
                await until {
                    answer += String(decoding: host.toProgram.take(), as: UTF8.self)
                    return answer.contains("\u{1B}[0n")
                }
                // The clipboard's answer takes a turn of the main queue.
                try await Task.sleep(for: .milliseconds(200))
                host.pump(0.02)
                answer += String(decoding: host.toProgram.take(), as: UTF8.self)
                #expect(!answer.contains(Self.base64("the user's")) && !answer.contains(Self.base64("text/plain")) && !answer.contains("DATA"), "\(answer.debugDescription)")
            }
        }
    }

    @Test func theUsersOwnCopyAndPasteNeverAsk() async throws {
        try await bench { host, board in
            @MainActor func mouse(_ type: NSEvent.EventType, _ point: NSPoint) -> NSEvent {
                NSEvent.mouseEvent(with: type, location: host.view.convert(point, to: nil), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                   windowNumber: host.window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
            }
            @MainActor func command(_ character: String, _ code: UInt16) -> Bool {
                host.view.performKeyEquivalent(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime,
                                                                      windowNumber: host.window.windowNumber, context: nil, characters: character,
                                                                      charactersIgnoringModifiers: character, isARepeat: false, keyCode: code)!)
            }
            @MainActor func copies(_ body: @MainActor () -> Void) async -> String? {
                board.clearContents()
                body()
                await until { board.string(forType: .string) != nil }
                return board.string(forType: .string)
            }
            host.feed(Data("hello world\r\n".utf8))
            let start = host.center(TerminalCell(column: 0, row: 0)), end = host.center(TerminalCell(column: 4, row: 0))
            let selected = await copies {
                host.view.mouseDown(with: mouse(.leftMouseDown, NSPoint(x: start.x - 3, y: start.y)))
                host.view.mouseDragged(with: mouse(.leftMouseDragged, NSPoint(x: end.x + 3, y: end.y)))
                host.view.mouseUp(with: mouse(.leftMouseUp, NSPoint(x: end.x + 3, y: end.y)))
            }
            let byKey = await copies { _ = command("c", 8) }, byMenu = await copies { host.view.copy(nil) }
            #expect(selected == "hello" && byKey == "hello" && byMenu == "hello")
            _ = host.toProgram.take()
            #expect(command("v", 9))
            var typed: [UInt8] = []
            await until { typed += host.toProgram.take(); return typed.count >= 5 }
            #expect(String(decoding: typed, as: UTF8.self) == "hello")
        }
    }
}
