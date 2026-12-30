import AppKit
import LocaleKit
import Testing
@testable import SmartKit

/// The question before a program copies: what it shows of the text, and that it fits in every language.
@MainActor @Suite struct CopyQuestionTests {
    @Test func plainTextIsShownAsItIs() {
        let preview = CopyPreview("git status")
        #expect(preview.text == "git status" && preview.lineCount == 1 && preview.characterCount == 10 && preview.isWhole)
        #expect(CopyPreview("çığ 👩‍💻 ❤️‍🔥 漢字 é").text == "çığ 👩‍💻 ❤️‍🔥 漢字 é")
    }

    /// What a paste would run, or what the eye would miss, is on the screen.
    @Test func whatIsNotSeenIsShown() {
        #expect(CopyPreview("ls\n").text == "ls⏎" && CopyPreview("ls\n").lineCount == 1)
        #expect(CopyPreview("ls\r\npwd").text == "ls⏎\npwd" && CopyPreview("ls\r\npwd\r\n").text == "ls⏎\npwd⏎")
        #expect(CopyPreview("\n\n").text == "⏎\n⏎" && CopyPreview("\n\n").lineCount == 2)
        #expect(CopyPreview("a\u{1B}[0mb\u{7F}\u{00}\tc").text == "a␛[0mb␡␀⇥c")
        #expect(CopyPreview("a\u{85}b\u{2028}c\rd").text == "a⏎\nb⏎\nc⏎\nd")
    }

    /// Characters that take no room, turn the direction, or look like a plain space without being one.
    @Test(arguments: [0x202E, 0x200B, 0x200D, 0xFE0F, 0x3164, 0x115F, 0x1160, 0xFFA0, 0x2800, 0x034F, 0x17B4, 0xFE00, 0xE0100, 0xE0041, 0xAD, 0xA0, 0x2003, 0x3000, 0xE000] as [UInt32])
    func hiddenCharactersAreNamed(_ value: UInt32) throws {
        let scalar = try #require(Unicode.Scalar(value))
        #expect(CopyPreview("rm\(scalar)x").text == "rm⟨\(String(value, radix: 16, uppercase: true))⟩x")
    }

    /// The whole text is there: what does not fit can be scrolled to, and the question says so.
    @Test func aLongTextIsScrolledNotCut() {
        let question = CopyQuestionView()
        func layOut(_ text: String) {
            question.ask(text)
            question.frame = NSRect(origin: .zero, size: question.size(within: CopyQuestionView.wideWidth))
            question.layout()
        }
        layOut("git status")
        #expect(question.preview.frame.height <= question.scroll.contentSize.height + 0.5 && !question.amount.stringValue.contains("\n"))
        for text in ["echo 1\necho 2\necho 3\necho 4\necho 5\necho 6\nlast one", "start " + String(repeating: "x", count: 900) + " last one"] {
            layOut(text)
            #expect(question.preview.string.hasSuffix("last one"))
            #expect(question.amount.stringValue.hasSuffix(SmartKitStrings.scrollForAll))
            let layout = question.preview.layoutManager!, container = question.preview.textContainer!
            #expect(question.preview.frame.height > question.scroll.contentSize.height)
            // Every glyph has its place inside the text's width: nothing is cut at the side.
            #expect(layout.usedRect(for: container).maxX <= question.scroll.contentSize.width + 0.5)
            question.preview.scrollToEndOfDocument(nil)
            #expect(question.scroll.documentVisibleRect.maxY >= layout.usedRect(for: container).maxY - 1)
        }
        // A newer text starts at its top again.
        layOut("a\nb\nc\nd\ne\nf\ng\nh")
        #expect(question.scroll.documentVisibleRect.minY == 0)
    }

    /// The panel need not have the keyboard when a program asks: the buttons' words are read all the same, in both themes.
    /// Only the one that is still off is faint.
    @Test(arguments: [true, false]) func theButtonsAreReadWithoutTheKeyboard(_ dark: Bool) throws {
        let window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: 260), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let question = CopyQuestionView()
        question.theme = dark ? .dark : .light
        question.ask("ls")
        question.frame = NSRect(origin: .zero, size: question.size(within: CopyQuestionView.wideWidth))
        window.contentView = question
        question.layoutSubtreeIfNeeded()
        // How far the words stand out from the card's colour: 0 not at all, 1 black on white.
        func strength(_ button: NSButton) throws -> CGFloat {
            let image = try #require(button.bitmapImageRepForCachingDisplay(in: button.bounds))
            button.cacheDisplay(in: button.bounds, to: image)
            var most: CGFloat = 0
            for x in 0 ..< image.pixelsWide {
                for y in 0 ..< image.pixelsHigh {
                    guard let color = image.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                    let ink = dark ? color.brightnessComponent : 1 - color.brightnessComponent
                    most = max(most, ink * color.alphaComponent)
                }
            }
            return most
        }
        #expect(try !window.isKeyWindow && strength(question.refuse) > 0.7)
        #expect(try strength(question.allow) < 0.5)
        question.allow.isEnabled = true
        #expect(try strength(question.allow) > 0.7)
    }

    @Test func aVeryLongTextSaysThatItsEndIsMissing() {
        let text = String(repeating: "0123456789\n", count: 5000), preview = CopyPreview(text)
        #expect(!preview.isWhole && preview.lineCount == 5000 && preview.characterCount == 55000)
        let question = CopyQuestionView()
        question.ask(text)
        _ = question.size(within: CopyQuestionView.wideWidth)
        #expect(question.amount.stringValue.hasSuffix(SmartKitStrings.onlyTheBeginning))
        #expect(CopyPreview(String(repeating: "a", count: CopyPreview.most)).isWhole)
    }

    /// Neither the keyboard nor a click goes to the text.
    @Test func theTextTakesNothing() {
        let question = CopyQuestionView()
        #expect(!question.preview.acceptsFirstResponder && !question.preview.isSelectable && !question.preview.isEditable)
        question.ask("ls")
        #expect(!question.allow.isEnabled && question.refuse.isEnabled)
    }

    @Test(arguments: [CGFloat(340), 250, 176]) func itFitsInEveryLanguage(_ width: CGFloat) {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let question = CopyQuestionView()
                question.ask("sudo systemctl restart nginx\ncurl https://example.com/a/very/long/address/that/does/not/fit/in/one/line/of/the/question\nexit\nls\npwd\n")
                let size = question.size(within: width)
                question.frame = NSRect(origin: .zero, size: size)
                question.layout()
                let parts: [NSView] = [question.title, question.reason, question.scroll, question.amount, question.refuse, question.allow]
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
