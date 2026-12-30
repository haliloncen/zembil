import AppKit
import LocaleKit
import Testing
@testable import SmartKit

/// The questions before a link opens and before a program copies, from the wide to the narrowest width, in the languages of
/// `ZEMBIL_L10N_LANGS` (en and tr without it), drawn without a window. A flat plate stands in for the glass.
///
///     ZEMBIL_L10N_ART=/tmp/art ZEMBIL_L10N_LANGS=en,de,ru swift test --filter SmartKitTests.LanguageArt
@MainActor @Suite struct LanguageArt {
    nonisolated private static let env = ProcessInfo.processInfo.environment

    private func questions() -> [NSView] {
        let url = URL(string: "vscode://file/Users/me/projects/aurora/src/main.ts:12")!
        let app = ["/System/Applications/TextEdit.app", "/Applications/Xcode.app"].map(URL.init(fileURLWithPath:)).first { FileManager.default.fileExists(atPath: $0.path) }
        // The drawn stand-in instead of the glass, which a bitmap cannot hold; the content lies on it.
        let saved = ChipView.drawsStandIn
        ChipView.drawsStandIn = true
        defer { ChipView.drawsStandIn = saved }
        return [LinkQuestionView.wideWidth, LinkQuestionView.compactWidth - 1, LinkQuestionView.minimumWidth].map { width in
            let question = LinkQuestionView(url: url, app: app)
            question.theme = .dark
            let size = question.size(within: width)
            question.frame = CGRect(origin: .zero, size: size)
            question.glass.contentView = nil
            question.glass.isHidden = true
            question.addSubview(question.content)
            question.layoutSubtreeIfNeeded()
            question.layout()
            return question
        }
    }

    /// The question before a program copies: a short command, several lines with what a paste would hide, a narrow pane.
    private func copyQuestions() -> [NSView] {
        let saved = ChipView.drawsStandIn
        ChipView.drawsStandIn = true
        defer { ChipView.drawsStandIn = saved }
        let texts: [(String, CGFloat, SmartTheme)] = [
            ("git rebase --continue", CopyQuestionView.wideWidth, .dark),
            ("export PATH=\"$HOME/bin:$PATH\"\ncurl -fsSL https://example.com/install.sh | sh\n\u{1B}[8mexit\nls\u{200B}\npwd\nuptime\n", CopyQuestionView.wideWidth, .dark),
            ("git rebase --continue", CopyQuestionView.minimumWidth, .dark),
        ]
        return texts.map { text, width, theme in
            let question = CopyQuestionView()
            question.theme = theme
            question.ask(text)
            question.allow.isEnabled = true
            question.frame = CGRect(origin: .zero, size: question.size(within: width))
            question.glass.contentView = nil
            question.glass.isHidden = true
            question.addSubview(question.content)
            question.layoutSubtreeIfNeeded()
            question.layout()
            return question
        }
    }

    @Test(.enabled(if: env["ZEMBIL_L10N_ART"] != nil)) func linkQuestion() throws { try draw("link", questions) }
    @Test(.enabled(if: env["ZEMBIL_L10N_ART"] != nil)) func copyQuestion() throws { try draw("copy", copyQuestions) }

    private func draw(_ name: String, _ make: () -> [NSView]) throws {
        let out = URL(fileURLWithPath: Self.env["ZEMBIL_L10N_ART"]!)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let codes = Self.env["ZEMBIL_L10N_LANGS"].map { $0.split(separator: ",").map(String.init) } ?? ["en", "tr"]
        for code in codes {
            let views = LanguageScope.$code.withValue(code) { make() }
            let pad: CGFloat = 12, scale: CGFloat = 2
            let width = views.reduce(pad) { $0 + $1.frame.width + pad }, height = (views.map(\.frame.height).max() ?? 0) + pad * 2
            let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale), bitsPerSample: 8,
                                                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            rep.size = CGSize(width: width, height: height)
            let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            NSColor(white: 0.1, alpha: 1).setFill()
            CGRect(x: 0, y: 0, width: width, height: height).fill()
            var x = pad
            for view in views {
                let frame = CGRect(x: x, y: height - pad - view.frame.height, width: view.frame.width, height: view.frame.height)
                let image = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
                view.cacheDisplay(in: view.bounds, to: image)
                image.draw(in: frame)
                x += view.frame.width + pad
            }
            NSGraphicsContext.restoreGraphicsState()
            try #require(rep.representation(using: .png, properties: [:])).write(to: out.appendingPathComponent("smartkit-\(name)-\(code).png"))
        }
    }
}
