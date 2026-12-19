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

@Suite("⌘V of a picture", .serialized)
@MainActor
struct ImagePasteTests {
    // MARK: - Pasteboards

    enum Content: String, CaseIterable, Sendable {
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

        /// ⌘V as AppKit delivers it: a key equivalent first.
        func commandV() -> [UInt8] {
            let handled = host.view.performKeyEquivalent(with: key("v", ignoring: "v", .command, code: 9))
            #expect(handled)
            host.view.keyUp(with: key("v", ignoring: "v", .command, code: 9, up: true))
            return written()
        }

        /// Edit ▸ Paste, or Paste from a menu: the responder chain's `paste(_:)`.
        func pasteAction() -> [UInt8] {
            host.view.paste(nil)
            return written()
        }

        /// The user's own Ctrl+V on this terminal in its modes: what ⌘V must write in Claude Code's place.
        func controlV() -> [UInt8] {
            host.view.keyDown(with: key("\u{16}", ignoring: "v", .control, code: 9))
            host.view.keyUp(with: key("\u{16}", ignoring: "v", .control, code: 9, up: true))
            return written()
        }

        func written() -> [UInt8] {
            // The press waits a main turn after the paste; the engine writes on its own queue.
            host.pump(0.08)
            _ = host.session.waitForPendingOutput()
            host.pump(0.04)
            return host.toProgram.take()
        }

        /// Like `written()`, giving the main actor up between pumps so that main-queue turns (libghostty's tick) run.
        func writtenAfterTicks() async -> [UInt8] {
            for _ in 0 ..< 8 {
                try? await Task.sleep(for: .milliseconds(25))
                host.pump(0.01)
            }
            return written()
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

    // MARK: - A picture and Claude Code in front

    @Test("A picture alone: ⌘V writes exactly the bytes of the user's Ctrl+V", arguments: [Content.png, .tiff], Modes.allCases)
    func pictureWritesControlV(_ content: Content, _ modes: Modes) throws {
        let expected = try {
            let rig = try Rig(modes, answer: nil)
            defer { rig.close() }
            return rig.controlV()
        }()
        #expect(!expected.isEmpty)

        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(content)
        let bytes = rig.commandV()
        #expect(bytes == expected, "⌘V wrote \(Self.readable(bytes)), Ctrl+V writes \(Self.readable(expected))")
        #expect(rig.asked == 1)
        // Nothing of ⌘V itself reaches the program: no paste brackets, no ⌘V as a key.
        #expect(!Self.readable(bytes).contains("[200~"))
        #expect(!Self.readable(bytes).contains("[118;9u"))
    }

    @Test("Claude Code's own modes: Ctrl+V goes as the kitty protocol says, ESC [118;5u")
    func claudeModesEncodeControlV() throws {
        let rig = try Rig(.claudeCode, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(.png)
        #expect(rig.commandV() == Array("\u{1b}[118;5u".utf8))
    }

    @Test("Without the kitty protocol Ctrl+V is the control byte 0x16", arguments: [Modes.plain, .bracketed])
    func legacyModesEncodeControlV(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(.png)
        #expect(rig.commandV() == [0x16])
    }

    @Test("Paste from the responder chain (Edit ▸ Paste) takes the same way", arguments: Modes.allCases)
    func pasteActionWritesControlV(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(.png)
        let viaAction = rig.pasteAction()
        rig.board.put(.png)
        #expect(viaAction == rig.commandV())
        #expect(rig.asked == 2)
    }

    // MARK: - A picture and another program in front: Ghostty's way, as before

    @Test("A picture and a shell in front: nothing is pasted, as before", arguments: [Content.png, .tiff], [Modes.plain, .bracketed])
    func pictureWithoutAnswerWritesNothing(_ content: Content, _ modes: Modes) throws {
        let rig = try Rig(modes, answer: nil)
        defer { rig.close() }
        rig.board.put(content)
        #expect(rig.commandV() == [])
        #expect(rig.asked == 1)
    }

    @Test("A picture and a kitty-protocol program that is not Claude Code: ⌘V still goes on as the key ⌘V, as before")
    func pictureWithoutAnswerUnderKittyGoesOnAsKey() throws {
        let rig = try Rig(.claudeCode, answer: nil)
        defer { rig.close() }
        rig.board.put(.png)
        #expect(rig.commandV() == Self.commandVAsKey)
    }

    @Test("No host answer installed at all: the view behaves as upstream's", arguments: Modes.allCases)
    func noHookIsUpstream(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: nil)
        defer { rig.close() }
        rig.host.view.keyForPasteWithoutText = nil
        rig.board.put(.png)
        #expect(rig.commandV() == (modes == .claudeCode ? Self.commandVAsKey : []))
    }

    // MARK: - Text, files: exactly as before, and the host is never asked

    @Test("Text, lines, files and a picture with text paste as before; the host is not asked",
          arguments: [Content.text, .lines, .finderFiles, .imageAndText, .imageAndWebURL], Modes.allCases)
    func textPastesAsBefore(_ content: Content, _ modes: Modes) throws {
        let before = try {
            let rig = try Rig(modes, answer: nil)
            defer { rig.close() }
            rig.host.view.keyForPasteWithoutText = nil
            rig.board.put(content)
            return rig.commandV()
        }()
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(content)
        let bytes = rig.commandV()
        #expect(bytes == before)
        #expect(rig.asked == 0)
        #expect(!bytes.isEmpty)
        #expect(!bytes.contains(0x16))
    }

    @Test("Files copied in Finder paste their shell-escaped paths, framed when the program asked for bracketed paste",
          arguments: Modes.allCases)
    func finderFilesPastePaths(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(.finderFiles)
        let typed = modes == .plain ? Self.filesTyped : "\u{1b}[200~" + Self.filesTyped + "\u{1b}[201~"
        #expect(rig.commandV() == Array(typed.utf8))
    }

    @Test("A picture with its web address and no text: the address is pasted (Ghostty's way), bracketed when asked; no Ctrl+V",
          arguments: Modes.allCases)
    func pictureWithWebURLPastesTheAddress(_ modes: Modes) throws {
        let rig = try Rig(modes, answer: Self.controlV)
        defer { rig.close() }
        rig.board.put(.imageAndWebURL)
        #expect(rig.board.pasteboard.string(forType: .string) == nil, "no plain text on this pasteboard")
        #expect(!TerminalPasteboardContent.holdsImageWithoutText(rig.board.pasteboard))
        let typed = modes == .plain ? Self.webURL : "\u{1b}[200~" + Self.webURL + "\u{1b}[201~"
        #expect(rig.commandV() == Array(typed.utf8))
        #expect(rig.asked == 0)
    }

    @Test("Text pastes exactly: plain, or framed for bracketed paste")
    func textBytes() throws {
        for modes in Modes.allCases {
            let rig = try Rig(modes, answer: Self.controlV)
            defer { rig.close() }
            rig.board.put(.text)
            let typed = modes == .plain ? "merhaba dünya" : "\u{1b}[200~merhaba dünya\u{1b}[201~"
            #expect(rig.commandV() == Array(typed.utf8))
        }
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
        let bytes = await rig.writtenAfterTicks()
        #expect(rig.asked == 0)
        #expect(!bytes.contains(0x16))
        #expect(!Self.readable(bytes).contains("[118;5u"))
        // And with text on the pasteboard the same read is answered, so the read did reach the pasteboard callback.
        rig.board.put(.text)
        rig.host.feed(Data("\u{1b}]52;c;?\u{07}".utf8))
        let answer = Self.readable(await rig.writtenAfterTicks())
        #expect(answer.contains("]52;c;"))
        #expect(rig.asked == 0)
    }
}
