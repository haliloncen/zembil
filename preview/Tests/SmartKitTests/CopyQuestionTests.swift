import AppKit
import LocaleKit
import Testing
@testable import SmartKit

/// The question before a program copies: what it shows of the text, and that it fits in every language.
@MainActor @Suite struct CopyQuestionTests {
    @Test func plainTextIsShownAsItIs() {
        let preview = CopyPreview("git status")
        #expect(preview.lines == ["git status"] && preview.lineCount == 1 && preview.characterCount == 10)
    }

    /// What a paste would run or hide is on the screen.
    @Test func whatIsNotSeenIsShown() {
        #expect(CopyPreview("ls\n").lines == ["ls⏎"])
        #expect(CopyPreview("ls\r\npwd").lines == ["ls⏎", "pwd"])
        #expect(CopyPreview("a\u{1B}[0mb\u{7F}\u{00}").lines == ["a␛[0mb␡␀"])
        #expect(CopyPreview("a\u{202E}b\u{200B}c\u{85}d").lines == ["a⟨202E⟩b⟨200B⟩c⏎", "d"])
        #expect(CopyPreview("a\tb").lines == ["a b"])
        #expect(CopyPreview("çığ 👩‍💻 漢字").lines == ["çığ 👩‍💻 漢字"])
    }

    @Test func aLongTextSaysHowLongItIs() {
        let many = CopyPreview((1 ... 9).map { "line \($0)" }.joined(separator: "\n"))
        #expect(many.lines == ["line 1⏎", "line 2⏎", "line 3⏎"] && many.lineCount == 9)
        // The end of a long line is where something would hide.
        let long = CopyPreview("start " + String(repeating: "x", count: 5000) + " end")
        #expect(long.lines.count == 1 && long.lines[0].hasPrefix("start ") && long.lines[0].hasSuffix(" end") && long.lines[0].count < 400)
        #expect(long.characterCount == 5010)
        #expect(CopyPreview("\n\n").lines == ["⏎", "⏎"])
    }

    @Test(arguments: [CGFloat(340), 250, 176]) func itFitsInEveryLanguage(_ width: CGFloat) {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let question = CopyQuestionView()
                question.ask("sudo systemctl restart nginx\ncurl https://example.com/a/very/long/address/that/does/not/fit/in/one/line/of/the/question\nexit\n")
                let size = question.size(within: width)
                question.frame = NSRect(origin: .zero, size: size)
                question.layout()
                let parts: [NSView] = [question.title, question.reason, question.preview, question.amount, question.refuse, question.allow]
                for part in parts { #expect(question.bounds.insetBy(dx: 8, dy: 8).contains(part.frame), "\(code) \(width) \(part.frame) in \(size)") }
                for (upper, lower) in zip(parts, parts.dropFirst()) where !(upper is NSButton) {
                    #expect(upper.frame.minY >= lower.frame.maxY, "\(code) \(width)")
                }
                #expect(!question.refuse.frame.intersects(question.allow.frame))
                for field in [question.title, question.reason, question.amount] {
                    let needed = field.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: field.frame.width, height: 1000)).height
                    #expect(needed <= field.frame.height + 0.5, "\(code) \(width) \(field.stringValue)")
                }
                for button in [question.refuse, question.allow] { #expect(button.frame.width >= button.intrinsicContentSize.width, "\(code) \(width) \(button.title)") }
            }
        }
    }
}
