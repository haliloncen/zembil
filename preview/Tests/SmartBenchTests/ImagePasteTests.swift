// ⌘V with a picture on the pasteboard (docs/v2/paste.md). Real engine (libghostty) in a window that is never ordered in,
// synthetic key events straight to the view, every byte the view writes to the program kept. Each test has its own
// private, named pasteboard: the user's clipboard is never read or written.
//
// The host's answer (`keyForPasteWithoutText`) is a test double here: "Claude Code in front" answers Ctrl+V, "a shell in
// front" answers nil. TerminalPreviewTests drive the app's own answer with a real program in a real terminal.
import AppKit
import EngineKit
import Foundation
import GhosttyTerminalFixed
import SmartBench
import Testing
import TestWaits

@Suite("⌘V of a picture", .serialized)
@MainActor
struct ImagePasteTests {
    // MARK: - Pasteboards

    enum Content {
        /// A screenshot copied to the clipboard: PNG only.
        case png
        /// An older app's picture: TIFF only.
        case tiff
        /// Two files copied in Finder (a picture and a text file): file URLs, their names as text, the icon as TIFF.
        case finderFiles
        /// Plain text.
        case text
        /// Several lines of text.
        case lines
        /// A picture and text together (a browser's or an editor's copy): the text is pasted.
        case imageAndText
        /// A picture and the web address it came from, no plain text: what a browser's Copy Image may leave (unverified,
        /// the user's clipboard is never used). The address is pasted, as Ghostty does; Claude Code gets no Ctrl+V.
        case imageAndWebURL
    }

    static let webURL = "https://example.com/resimler/kedi.png"

    static let png: Data = {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        return rep.representation(using: .png, properties: [:])!
    }()

    static var tiff: Data { NSBitmapImageRep(data: png)!.tiffRepresentation! }

    static let files = ["/tmp/zembil paste/Ekran Resmi (1).png", "/tmp/zembil paste/notes.txt"]
    /// What a paste of `files` types: each path shell-escaped, one space between (Ghostty's and iTerm2's way).
    static let filesTyped = #"/tmp/zembil\ paste/Ekran\ Resmi\ \(1\).png /tmp/zembil\ paste/notes.txt"#

    @MainActor final class Board {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("works.halil.zembil.test.paste.\(UUID().uuidString)"))

        func put(_ content: Content) {
            pasteboard.clearContents()
            switch content {
            case .png: pasteboard.setData(ImagePasteTests.png, forType: .png)
            case .tiff: pasteboard.setData(ImagePasteTests.tiff, forType: .tiff)
            case .finderFiles:
                let items = ImagePasteTests.files.enumerated().map { index, path -> NSPasteboardItem in
                    let item = NSPasteboardItem()
                    item.setString(URL(fileURLWithPath: path).absoluteString, forType: .fileURL)
                    item.setString((path as NSString).lastPathComponent, forType: .string)
                    if index == 0 { item.setData(ImagePasteTests.tiff, forType: .tiff) }
                    return item
                }
                pasteboard.writeObjects(items)
            case .text: pasteboard.setString("merhaba dünya", forType: .string)
            case .lines: pasteboard.setString("echo bir\necho iki\n", forType: .string)
            case .imageAndText:
                pasteboard.declareTypes([.png, .string], owner: nil)
                pasteboard.setData(ImagePasteTests.png, forType: .png)
                pasteboard.setString("caption", forType: .string)
            case .imageAndWebURL:
                let item = NSPasteboardItem()
                item.setData(ImagePasteTests.tiff, forType: .tiff)
                item.setString(ImagePasteTests.webURL, forType: .URL)
                pasteboard.writeObjects([item])
            }
        }
    }

    // MARK: - Terminal modes

    enum Modes: String, CaseIterable, Sendable {
        /// Nothing asked for: a plain program.
        case plain
        /// Bracketed paste only: a shell's line editor.
        case bracketed
        /// What Claude Code asks of Zembil (SmartBench fixtures `claude-classic`, `claude-fullscreen`): bracketed paste,
        /// the kitty keyboard protocol with flags 5 and xterm's modifyOtherKeys 2.
        case claudeCode

        var bytes: String {
            switch self {
            case .plain: ""
            case .bracketed: "\u{1b}[?2004h"
            case .claudeCode: "\u{1b}[?2004h\u{1b}[>5u\u{1b}[>4;2m"
            }
        }
    }

    // MARK: - Rig

    @MainActor final class Rig {
        let host: BenchHost
        let board = Board()
        var asked = 0

        init(_ modes: Modes, answer: TerminalKeyPress?, controller: TerminalController? = nil) throws {
            host = try BenchHost(columns: 80, rows: 24, controller: controller)
            host.view.pasteboard = board.pasteboard
            host.view.keyForPasteWithoutText = { [unowned self] pasteboard in
                #expect(pasteboard === board.pasteboard)
                asked += 1
                return answer
            }
            if !modes.bytes.isEmpty { host.feed(Data(modes.bytes.utf8)) }
            host.pump(0.05)
            _ = host.toProgram.take()
        }

        func key(_ characters: String, ignoring: String, _ flags: NSEvent.ModifierFlags, code: UInt16, up: Bool = false) -> NSEvent {
            NSEvent.keyEvent(with: up ? .keyUp : .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                             windowNumber: host.window.windowNumber, context: nil, characters: characters, charactersIgnoringModifiers: ignoring,
                             isARepeat: false, keyCode: code)!
        }

        /// ⌘V as AppKit delivers it: a key equivalent first. `count`: how many bytes are expected.
        func commandV(_ count: Int) -> [UInt8] {
            let handled = host.view.performKeyEquivalent(with: key("v", ignoring: "v", .command, code: 9))
            #expect(handled)
            host.view.keyUp(with: key("v", ignoring: "v", .command, code: 9, up: true))
            return written(count)
        }

        /// Edit ▸ Paste, or Paste from a menu: the responder chain's `paste(_:)`.
        func pasteAction(_ count: Int) -> [UInt8] {
            host.view.paste(nil)
            return written(count)
        }

        /// The user's own Ctrl+V on this terminal in its modes: what ⌘V must write in Claude Code's place.
        func controlV(_ count: Int) -> [UInt8] {
            host.view.keyDown(with: key("\u{16}", ignoring: "v", .control, code: 9))
            host.view.keyUp(with: key("\u{16}", ignoring: "v", .control, code: 9, up: true))
            return written(count)
        }

        /// What the program got: waits for `count` bytes, then a moment for what must not follow them. The press waits a
        /// main turn after the paste; the engine writes on its own queue.
        func written(_ count: Int) -> [UInt8] {
            var bytes: [UInt8] = []
            runLoopUntil {
                bytes += host.toProgram.take()
                return bytes.count >= count
            }
            host.pump(0.08)
            _ = host.session.waitForPendingOutput()
            host.pump(0.04)
            return bytes + host.toProgram.take()
        }

        func close() {
            host.close()
            board.pasteboard.releaseGlobally()
        }
    }

    static let controlV = TerminalKeyPress(.v, modifiers: .ctrl)
    /// ⌘V as a key under the kitty keyboard protocol (super is 8, so the modifier field is 9).
    static let commandVAsKey = Array("\u{1b}[118;9u".utf8)

    static func readable(_ bytes: [UInt8]) -> String {
        bytes.map { (0x20 ..< 0x7f).contains($0) ? String(UnicodeScalar($0)) : String(format: "\\x%02x", $0) }.joined()
    }

    // MARK: - A picture alone

    @Test("Claude Code in front: ⌘V of a picture, and Edit ▸ Paste, write exactly the bytes of the user's Ctrl+V", arguments: Modes.allCases)
    func pictureWritesControlV(_ modes: Modes) throws {
        // The kitty protocol's Ctrl+V, else the control byte. Nothing of ⌘V itself: no paste brackets, no ⌘V as a key.
        let expected: [UInt8] = modes == .claudeCode ? Array("\u{1b}[118;5u".utf8) : [0x16]
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        #expect(rig.controlV(expected.count) == expected)
        for content in [Content.png, .tiff] {
            rig.board.put(content)
            let bytes = rig.commandV(expected.count)
            #expect(bytes == expected, "\(content): ⌘V wrote \(Self.readable(bytes))")
        }
        #expect(rig.pasteAction(expected.count) == expected)
        #expect(rig.asked == 3)
    }

    @Test("Another program in front, or no host answer: as upstream, nothing is pasted; under the kitty protocol ⌘V goes on as a key",
          arguments: Modes.allCases)
    func pictureElsewhereIsUpstreams(_ modes: Modes) throws {
        let expected: [UInt8] = modes == .claudeCode ? Self.commandVAsKey : []
        let rig = try Rig(modes, answer: nil)
        defer { rig.close() }
        rig.board.put(.png)
        #expect(rig.commandV(expected.count) == expected)
        #expect(rig.asked == 1)
        rig.host.view.keyForPasteWithoutText = nil
        #expect(rig.commandV(expected.count) == expected)
    }

    // MARK: - Text, files: exactly as before, and the host is never asked

    /// Text as it is, files as their shell-escaped paths, a picture with an address as the address (Ghostty's way), framed
    /// when the program asked for bracketed paste; never Ctrl+V.
    @Test("Text, lines, files and a picture with text paste as without our hook; the host is not asked", arguments: Modes.allCases)
    func textPastesAsBefore(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        let hook = rig.host.view.keyForPasteWithoutText
        for (content, text) in [(Content.text, "merhaba dünya"), (.lines, "echo bir\necho iki\n"), (.finderFiles, Self.filesTyped),
                                (.imageAndText, "caption"), (.imageAndWebURL, Self.webURL)] {
            let typed = Array((modes == .plain ? text : "\u{1b}[200~" + text + "\u{1b}[201~").utf8)
            rig.board.put(content)
            rig.host.view.keyForPasteWithoutText = nil
            let before = rig.commandV(typed.count)
            rig.host.view.keyForPasteWithoutText = hook
            let bytes = rig.commandV(typed.count)
            #expect(bytes == before && bytes.count == typed.count, "\(content): \(Self.readable(bytes))")
            // Several lines: Ghostty decides how a line's end is typed.
            if content != .lines { #expect(bytes == typed, "\(content): \(Self.readable(bytes))") }
            #expect(!bytes.contains(0x16))
        }
        #expect(rig.asked == 0)
    }

    // MARK: - A program reading the clipboard never presses a key

    @Test("OSC 52 read by the program with a picture on the pasteboard: the host is not asked, no key is pressed")
    func programReadIsNotAPaste() async throws {
        // The app's own configuration lets a program read the clipboard after asking; this one allows it outright, so the
        // read reaches the pasteboard callback exactly as a paste does (text/plain, standard clipboard).
        let controller = EngineAppearance.makeController(theme: .wombat)
        controller.setTerminalConfiguration(TerminalConfiguration { builder in
            builder.withCustom("shell-integration", "none")
            builder.withCustom("clipboard-read", "allow")
            builder.withCustom("clipboard-write", "deny")
        })
        let rig = try Rig(.claudeCode, answer: Self.controlV, controller: controller)
        defer { rig.close() }
        rig.board.put(.png)
        rig.host.feed(Data("\u{1b}]52;c;?\u{07}".utf8))
        // libghostty serves a program's read from its own tick, a main-queue turn: let the main actor go so it runs.
        for _ in 0 ..< 8 {
            try await Task.sleep(for: .milliseconds(25))
            rig.host.pump(0.01)
        }
        let bytes = rig.written(0)
        #expect(rig.asked == 0)
        #expect(!bytes.contains(0x16))
        #expect(!Self.readable(bytes).contains("[118;5u"))
        // And with text on the pasteboard the same read is answered, so the read did reach the pasteboard callback.
        rig.board.put(.text)
        rig.host.feed(Data("\u{1b}]52;c;?\u{07}".utf8))
        var answer = ""
        await until {
            rig.host.pump(0.01)
            answer += Self.readable(rig.host.toProgram.take())
            return answer.contains("]52;c;")
        }
        #expect(answer.contains("]52;c;"))
        #expect(rig.asked == 0)
    }
}
