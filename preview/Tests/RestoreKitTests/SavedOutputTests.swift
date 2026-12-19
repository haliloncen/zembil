import Foundation
@testable import RestoreKit
import Testing

/// What a pane showed, as it is kept: text with colours and styles, nothing that could act in a terminal.
struct SavedOutputTests {
    static func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }
    static let e = "\u{1B}"

    @Test func colorsAndStylesStayEverythingElseGoes() {
        let e = Self.e
        let raw = "\(e)]10;rgb:ca/ca/ca\(e)\\\(e)]11;rgb:17/17/17\(e)\\\(e)[0m\(e)[38;2;255;97;90mred\(e)[0m \(e)[1;4mbold\(e)[0m\r\n"
            + "\(e)]0;title\u{07}\(e)]8;;https://x.example\(e)\\link\(e)]8;;\(e)\\ \(e)[2J\(e)[?1049h\(e)[5;5H\(e)P+q544e\(e)\\\(e)(0\u{07}\u{08}\u{9B}31m bell\n"
            + "\(e)[>4;2m\(e)[38:2::1:2:3mcolon\(e)[0m\r\n"
        let out = Self.text(SavedOutput.clean(Data(raw.utf8)))
        #expect(out == "\(e)[0m\(e)[38;2;255;97;90mred\(e)[0m \(e)[1;4mbold\(e)[0m\r\nlink 31m bell\r\n\(e)[38:2::1:2:3mcolon\(e)[0m\r\n")
        // Nothing but SGR is left: no OSC, DCS, CSI of another kind, BEL, backspace or C1 (what followed a C1 CSI is
        // plain text then).
        for bad in ["\(e)]", "\(e)P", "\(e)[2J", "\(e)[?", "\(e)[>", "\u{07}", "\u{08}", "\u{9B}", "\(e)("] { #expect(!out.contains(bad)) }
    }

    @Test func theEnginesMovesOverBlankCellsBecomeSpaces() {
        let e = Self.e
        // A right-hand prompt: the engine writes the gap it never filled as a move (CHA and CUP come out the same way).
        let prompt = Self.text(SavedOutput.clean(Data("> $ cd x\(e)[40C\(e)[1m⬡\(e)[0m 24.13.0\r\n".utf8)))
        #expect(prompt == "> $ cd x\(e)[1m\(e)[0m" + String(repeating: " ", count: 40) + "\(e)[1m⬡\(e)[0m 24.13.0\r\n")
        #expect(Self.text(SavedOutput.clean(Data("> $ cd x\(e)[40C⬡ 24.13.0".utf8))) == "> $ cd x" + String(repeating: " ", count: 40) + "⬡ 24.13.0")
        // Skipped cells have no style: it goes off for them and comes back.
        let styled = Self.text(SavedOutput.clean(Data("\(e)[31mred\(e)[5Cmore\(e)[0m".utf8)))
        #expect(styled == "\(e)[31mred\(e)[0m     \(e)[31mmore\(e)[0m")
        // Blank cells with a background: an erase and the move over it, as the engine writes them; they keep the colour.
        let bar = Self.text(SavedOutput.clean(Data("\(e)[0m\(e)[48;2;1;2;3m\(e)[6X\(e)[6C\(e)[0m\r\n".utf8)))
        #expect(bar == "\(e)[0m\(e)[48;2;1;2;3m      \(e)[0m\r\n")
        // A move with nothing after it in the row, and spaces at its end with no style on, are dropped.
        #expect(Self.text(SavedOutput.clean(Data("abc   \(e)[10C\r\nnext  ".utf8))) == "abc\r\nnext")
        #expect(Self.text(SavedOutput.clean(Data("\(e)[44m  \r\n".utf8))) == "\(e)[44m  \r\n")
        // A row grows by moves to `widestRow` cells at most, whatever the file says.
        let wide = Self.text(SavedOutput.clean(Data("a\(e)[99999Cb\(e)[2000Cc\(e)[0Cd".utf8)))
        #expect(wide == "a" + String(repeating: " ", count: SavedOutput.widestRow - 1) + "b" + "cd")
        // Only plain moves: a private one stays out.
        #expect(Self.text(SavedOutput.clean(Data("a\(e)[?5Cb".utf8))) == "ab")
    }

    @Test func aSequenceCutShortLosesNothingAfterIt() {
        let e = Self.e
        // A CSI cut by a line feed keeps the line break; a string cut by another sequence does not eat it as text.
        #expect(Self.text(SavedOutput.clean(Data("a\(e)[12\nb".utf8))) == "a\r\nb")
        #expect(Self.text(SavedOutput.clean(Data("\(e)]0;t\(e)[2Jx\(e)]0;t\(e)[1my".utf8))) == "x\(e)[1my")
        #expect(Self.text(SavedOutput.clean(Data("\(e)P+q\(e)[31mz\(e)[0m".utf8))) == "\(e)[31mz\(e)[0m")
    }

    @Test func invalidBytesAndBareCarriageReturnsCannotSlipThrough() {
        var raw = Data("ok\r".utf8)
        raw += [0xFF, 0xC0, 0x1B] // invalid UTF-8, a lone ESC at the end
        let out = Self.text(SavedOutput.clean(raw))
        #expect(out == "ok\u{FFFD}\u{FFFD}")
    }

    @Test func prepareKeepsTheNewestLinesAndCarriesTheStyleAcrossTheCut() {
        let e = Self.e
        var raw = "\(e)[0m\(e)[32m"
        for n in 0 ..< 50 { raw += "line \(n)\r\n" }
        raw += "\(e)[0m\r\n\r\n   \r\n"
        let out = Self.text(SavedOutput.prepare(Data(raw.utf8), lines: 10))
        let rows = out.components(separatedBy: "\r\n")
        #expect(rows.count == 10)
        // Still green from where the cut fell, a reset at both ends, no empty rows at the end.
        #expect(rows[0] == "\(e)[0m\(e)[32mline 40")
        #expect(rows[9] == "line 49\(e)[0m")
    }

    @Test func prepareStaysWithinItsBytes() {
        let raw = Data((0 ..< 5000).map { "row \($0) " + String(repeating: "x", count: 90) + "\n" }.joined().utf8)
        let out = SavedOutput.prepare(raw, bytes: 64 * 1024)
        #expect(out.count <= 64 * 1024)
        #expect(Self.text(out).hasSuffix("row 4999 " + String(repeating: "x", count: 90) + "\u{1B}[0m"))
        let lines = SavedOutput.prepare(raw)
        #expect(Self.text(lines).components(separatedBy: "\r\n").count == 5000)
        let many = Data(String(repeating: "y\n", count: 30_000).utf8)
        #expect(Self.text(SavedOutput.prepare(many)).components(separatedBy: "\r\n").count == SavedOutput.maxLines)
    }

    @Test func nothingVisibleIsNothing() {
        #expect(SavedOutput.prepare(Data()).isEmpty)
        #expect(SavedOutput.prepare(Data("\u{1B}[0m\r\n   \r\n\u{1B}]0;x\u{07}".utf8)).isEmpty)
    }

    @Test func theCarryOfAHugeDumpLooksBackOnlyToTheLastReset() {
        let e = Self.e
        // Far back a bold that was reset; the colour in force at the cut comes after the last reset.
        var raw = "\(e)[1mold\(e)[0m" + String(repeating: "z\r\n", count: 100) + "\(e)[0m\(e)[34m"
        raw += String(repeating: "blue\r\n", count: 30)
        let out = Self.text(SavedOutput.prepare(Data(raw.utf8), lines: 5))
        #expect(out.hasPrefix("\(e)[0m\(e)[34mblue"))
        #expect(!out.contains("\(e)[1m"))
    }

    @Test func theBannerIsOneDimLineOfPlainText() {
        let out = Self.text(SavedOutput.banner("Restored from 14:02\u{1B}]0;x\u{07}"))
        #expect(out == "\u{1B}[0m\r\n\u{1B}[2m— Restored from 14:02]0;x —\u{1B}[0m\r\n")
        #expect(!out.contains("\u{07}") && out.components(separatedBy: "\u{1B}").count == 4)
    }
}
