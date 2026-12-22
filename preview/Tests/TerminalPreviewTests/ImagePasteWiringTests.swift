import AppKit
import EngineKit
import Foundation
import GhosttyTerminalFixed
import PtyKit
import SmartBench
import SplitKit
import Testing
import TestWaits
@testable import TerminalPreview
import ToolKit

/// ⌘V of a picture with the app's own answer (`AppController.wirePaste`, docs/v2/paste.md), real programs in a real
/// terminal and the real engine: Claude Code reading the terminal gets Ctrl+V; a shell, or an editor Claude Code runs on
/// the terminal, gets nothing; text is text.
///
/// The programs are stand-ins: copies of `/bin/cat` and `/bin/bash` under the names the kernel then gives them (`claude`,
/// `nvim`, `micro`), so that the process table shows what it shows for the real ones. A copy of bash named `claude` runs
/// another program as Claude Code runs its editor: a child in its own process group, on the terminal. Claude Code
/// itself is never run. Every test has its own private, named pasteboard; no window is ever ordered in.
@MainActor @Suite(.serialized) struct ImagePasteWiringTests {
    @MainActor final class Rig {
        let folder: URL
        let host: BenchHost
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("works.halil.zembil.test.paste.\(UUID().uuidString)"))

        /// `program`: "claude" for the stand-in, or a shell's path.
        convenience init(program: String) throws {
            if program == "claude" {
                try self.init(copies: ["claude": "/bin/cat"], run: "claude")
            } else {
                try self.init(copies: [:], run: program, arguments: ["-f"])
            }
        }

        /// `copies`: programs copied into the test's folder, by the names they get. `run`: one of those names, or a path.
        init(copies: [String: String], run: String, arguments: [String] = []) throws {
            folder = try ImagePasteWiringTests.makeFolder(copies: copies)
            let executable = copies[run] != nil ? folder.appendingPathComponent(run).path : run
            host = try BenchHost(columns: 80, rows: 24, program: BenchProgram(executable: executable, arguments: arguments, folder: folder.path,
                                                                             environment: BenchProgram.environment(home: folder.path)))
            host.view.pasteboard = pasteboard
            let fd = host.pty?.masterFD
            // The closure the app installs on every pane's view.
            AppController.wirePaste(host.view, name: "bench") { fd }
            host.settle(quiet: 0.15, limit: 3)
            _ = host.toProgram.take()
        }

        var fd: Int32 { host.pty?.masterFD ?? -1 }

        /// Waits until `name` reads the terminal (a program its stand-in starts needs a moment).
        func waitForReader(_ name: String) -> String? {
            ImagePasteWiringTests.waitForReader(name, terminal: fd)
        }

        /// Waits until the program has printed `text`.
        func waitForOutput(_ text: String) {
            var printed: [UInt8] = []
            runLoopUntil {
                printed += host.fromProgram.take()
                return String(decoding: printed, as: UTF8.self).contains(text)
            }
        }

        func putPicture() { ImagePasteWiringTests.putPicture(on: pasteboard) }

        func putText(_ text: String) {
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
        }

        /// ⌘V, and what the program was given: the `count` bytes expected, and a moment more for what must not come.
        func commandV(_ count: Int) -> [UInt8] {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime,
                                         windowNumber: host.window.windowNumber, context: nil, characters: "v", charactersIgnoringModifiers: "v",
                                         isARepeat: false, keyCode: 9)!
            #expect(host.view.performKeyEquivalent(with: event))
            var bytes: [UInt8] = []
            runLoopUntil {
                bytes += host.toProgram.take()
                return bytes.count >= count
            }
            host.pump(0.1)
            return bytes + host.toProgram.take()
        }

        func close() {
            host.close()
            pasteboard.releaseGlobally()
            try? FileManager.default.removeItem(at: folder)
        }
    }

    static func makeFolder(copies: [String: String]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-paste-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, source) in copies {
            try FileManager.default.copyItem(at: URL(fileURLWithPath: source), to: folder.appendingPathComponent(name))
        }
        return folder
    }

    static func waitForReader(_ name: String, terminal fd: Int32) -> String? {
        runLoopUntil { ForegroundProbe.reader(terminal: fd)?.name == name }
        return ForegroundProbe.reader(terminal: fd)?.name
    }

    static func putPicture(on pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        pasteboard.setData(png, forType: .png)
    }

    static let png: Data = {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        return rep.representation(using: .png, properties: [:])!
    }()

    // MARK: - Claude Code reading the terminal

    @Test("Claude Code reads the terminal: ⌘V of a picture presses Ctrl+V (0x16 without the kitty protocol)")
    func claudeInFrontGetsControlV() throws {
        let rig = try Rig(program: "claude")
        defer { rig.close() }
        #expect(rig.waitForReader("claude") == "claude")
        rig.putPicture()
        #expect(rig.commandV(1) == [0x16])
    }

    @Test("Claude Code reads the terminal, in the modes it asks of Zembil: Ctrl+V as ESC [118;5u, nothing of ⌘V")
    func claudeModesGetKittyControlV() throws {
        let rig = try Rig(program: "claude")
        defer { rig.close() }
        #expect(rig.waitForReader("claude") == "claude")
        // The modes Claude Code sets (SmartBench fixtures), shown to the engine as the program's output would.
        rig.host.feed(Data("\u{1b}[?2004h\u{1b}[>5u\u{1b}[>4;2m".utf8))
        _ = rig.host.toProgram.take()
        rig.putPicture()
        #expect(rig.commandV(8) == Array("\u{1b}[118;5u".utf8))
    }

    @Test("Claude Code reads the terminal with text on the pasteboard: the text is pasted, as always")
    func claudeInFrontPastesText() throws {
        let rig = try Rig(program: "claude")
        defer { rig.close() }
        #expect(rig.waitForReader("claude") == "claude")
        rig.putText("merhaba")
        #expect(rig.commandV(7) == Array("merhaba".utf8))
    }

    @Test("A wrapper the catalogue does not know starts Claude Code: Claude Code reads the terminal below it and gets Ctrl+V")
    func wrapperStartsClaude() throws {
        let rig = try Rig(copies: ["ccwrap": "/bin/bash", "claude": "/bin/cat"], run: "ccwrap", arguments: ["-c", "./claude; :"])
        defer { rig.close() }
        #expect(rig.waitForReader("claude") == "claude")
        #expect(ForegroundProbe.read(terminal: rig.fd)?.name == "ccwrap", "the wrapper leads the group")
        rig.putPicture()
        #expect(rig.commandV(1) == [0x16])
    }

    @Test("A helper of Claude Code's whose input is not the terminal does not count: Claude Code still reads it")
    func helperWithoutTerminalInput() throws {
        // A child in Claude Code's own process group whose input is /dev/null (bash gives a background job that), as a
        // language server or a hook would run if it were not in a session of its own.
        let rig = try Rig(copies: ["claude": "/bin/bash", "node": "/bin/sleep"], run: "claude", arguments: ["-c", "./node 20 & echo started; wait"])
        defer { rig.close() }
        // Claude Code reads the terminal before the helper is there, too.
        rig.waitForOutput("started")
        #expect(rig.waitForReader("claude") == "claude")
        rig.putPicture()
        #expect(rig.commandV(1) == [0x16])
    }

    // MARK: - Something else reading the terminal

    @Test("A shell at its prompt: ⌘V of a picture writes nothing, as before")
    func shellInFrontGetsNothing() throws {
        let rig = try Rig(program: "/bin/zsh")
        defer { rig.close() }
        // At its prompt: zsh's line editor has asked for bracketed paste.
        rig.waitForOutput("\u{1b}[?2004h")
        _ = rig.host.session.waitForPendingOutput()
        #expect(ForegroundProbe.reader(terminal: rig.fd) == nil)
        rig.putPicture()
        #expect(rig.commandV(0) == [])
        // Text still pastes into the shell, framed.
        rig.putText("echo merhaba")
        let framed = Array("\u{1b}[200~echo merhaba\u{1b}[201~".utf8)
        #expect(rig.commandV(framed.count) == framed)
    }

    /// Before this check the leader of the foreground group decided: Claude Code, so Ctrl+V reached the editor (visual
    /// block in vim, paste in micro, a literal next key in kak) whatever the catalogue knew of it.
    @Test("Claude Code runs an editor on the terminal (Ctrl+G), in its own process group: the editor gets no Ctrl+V",
          arguments: ["nvim", "micro"])
    func editorChildOfClaude(_ editor: String) throws {
        let rig = try Rig(copies: ["claude": "/bin/bash", editor: "/bin/cat"], run: "claude", arguments: ["-c", "./\(editor); :"])
        defer { rig.close() }
        #expect(rig.waitForReader(editor) == editor)
        #expect(ForegroundProbe.read(terminal: rig.fd)?.name == "claude", "Claude Code still leads the group")
        rig.putPicture()
        #expect(rig.commandV(0) == [])
    }

    @Test("An editor the catalogue does not know leads the group itself: no Ctrl+V either")
    func unknownEditorLeadsTheGroup() throws {
        let editor = "micro"
        let rig = try Rig(copies: [editor: "/bin/cat"], run: editor)
        defer { rig.close() }
        #expect(rig.waitForReader(editor) == editor)
        rig.putPicture()
        #expect(rig.commandV(0) == [])
    }

    // MARK: - The app's own pane

    /// `wirePaste(pane)` on a pane as the app makes it (an `EngineTab` on a real terminal), its installed answer asked as
    /// the engine asks it. No window: the answer needs none.
    @Test("wirePaste(pane) installs the answer on the pane's own view and reads the pane's own terminal")
    func paneIsWired() throws {
        let folder = try Self.makeFolder(copies: ["claude": "/bin/cat"])
        defer { try? FileManager.default.removeItem(at: folder) }
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("works.halil.zembil.test.paste.\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }

        func pane(_ executable: String, _ arguments: [String]) throws -> Pane {
            let launch = ShellLaunch(executable: executable, arguments: arguments, environment: BenchProgram.environment(home: folder.path),
                                     workingDirectory: folder.path)
            let engine = try EngineTab(controller: BenchHost.controller, launch: launch)
            return Pane(id: PaneID("paste-\(UUID().uuidString.prefix(6))"), engine: engine, opened: 0)
        }

        let claude = try pane(folder.appendingPathComponent("claude").path, ["claude"])
        defer { claude.engine.close() }
        #expect(claude.engine.view.keyForPasteWithoutText == nil)
        AppController.wirePaste(claude)
        let answer = try #require(claude.engine.view.keyForPasteWithoutText)
        #expect(Self.waitForReader("claude", terminal: claude.engine.pty.masterFD) == "claude")
        Self.putPicture(on: pasteboard)
        #expect(answer(pasteboard) == TerminalKeyPress(.v, modifiers: .ctrl))
        pasteboard.clearContents()
        pasteboard.setString("merhaba", forType: .string)
        #expect(answer(pasteboard) == nil)

        let shell = try pane("/bin/zsh", ["zsh", "-f"])
        defer { shell.engine.close() }
        AppController.wirePaste(shell)
        Self.putPicture(on: pasteboard)
        #expect(shell.engine.view.keyForPasteWithoutText?(pasteboard) == nil)
    }

    /// `makePane` is private and writes zsh integration to the folder the running app uses (`ZshIntegration.defaultDirectory`),
    /// so it is not run here; its source must keep wiring every pane, or ⌘V of a picture silently does nothing again.
    @Test("makePane wires every pane it makes")
    func makePaneWiresPaste() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/TerminalPreview/AppController+Tabs.swift")
        let text = try String(contentsOf: file, encoding: .utf8)
        let start = try #require(text.range(of: "func makePane("))
        let end = try #require(text.range(of: "\n    }\n", range: start.upperBound ..< text.endIndex))
        let body = text[start.upperBound ..< end.lowerBound]
        #expect(body.contains("Self.wirePaste(pane)"))
        // Before the pane is handed out: wired on every way out that returns it.
        let wired = try #require(body.range(of: "Self.wirePaste(pane)"))
        let returned = try #require(body.range(of: "return pane"))
        #expect(wired.upperBound <= returned.lowerBound)
    }
}
