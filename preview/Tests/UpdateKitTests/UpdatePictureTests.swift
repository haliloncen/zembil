import AboutKit
import AppKit
import LocaleKit
import NotchKit
import Testing
import UniformTypeIdentifiers
@testable import UpdateKit

/// The island's notice and About's update rows, drawn without a screen, in English and Turkish, dark and light.
/// `UPDATE_PICTURES=<folder> swift test --filter UpdatePictureTests` writes them as PNG files; without it they are drawn
/// and measured only.
@Suite("Updates: pictures", .serialized)
@MainActor
struct UpdatePictureTests {
    private let folder = ProcessInfo.processInfo.environment["UPDATE_PICTURES"].map { URL(fileURLWithPath: $0, isDirectory: true) }

    private func write(_ image: CGImage, _ name: String) throws {
        guard let folder else { return }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name)
        let out = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(out, image, nil)
        #expect(CGImageDestinationFinalize(out))
    }

    /// The island over a menu bar and desktop of either look: the island itself is black in both.
    private func onDesktop(_ island: CGImage, dark: Bool) -> CGImage? {
        let w = island.width, h = island.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let colors = (dark ? [0x2B4A66, 0x1C2B3A] : [0xDCE8EE, 0x9AB7C4]).map { NSColor(hex: $0).cgColor }
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: .zero, options: [])
        // The menu bar, 37 pt at 2x.
        ctx.setFillColor(NSColor(white: dark ? 0 : 1, alpha: dark ? 0.35 : 0.55).cgColor)
        ctx.fill(CGRect(x: 0, y: h - 74, width: w, height: 74))
        ctx.draw(island, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage()
    }

    @Test func theIslandsNotice() throws {
        for code in ["en", "tr"] {
            try LanguageScope.$code.withValue(code) {
                // The release channel's notice (its page on GitHub), and the development channel's after a dev-publish while
                // this build waits for the quit.
                let release = UpdateItem(version: "0.3", build: "202612181430", notesPage: URL(string: "https://github.com/haliloncen/zembil/releases/tag/v0.3"))
                let cases: [(String, UpdateIslandWords)] = [
                    ("", UpdateIslandWords(UpdateNotice(.readyOnQuit, release))),
                    ("-newer", UpdateIslandWords(UpdateNotice(.readyOnQuit, UpdateItem(version: "0.2", build: "202612181430")), channel: .development, newerFollows: true)),
                ]
                for (suffix, words) in cases {
                    var model = NotchModel()
                    model.apply(state: .done, tab: "update", name: words.line, text: "", progress: nil, headline: words.headline,
                                actions: words.actions.map { NotchAction(id: $0.id.rawValue, title: $0.title) }, now: 0)
                    #expect(model.view(hover: false, peek: true, suppressed: false) == .ask)
                    for plain in [false, true] {
                        let island = try #require(IslandPicture.render(model, look: .card, plain: plain, size: CGSize(width: 560, height: 190)))
                        for dark in [true, false] {
                            let picture = try #require(onDesktop(island, dark: dark))
                            try write(picture, "island\(suffix)-\(plain ? "capsule" : "notch")-\(code)-\(dark ? "dark" : "light").png")
                        }
                    }
                }
            }
        }
    }

    @Test func aboutsUpdateRows() throws {
        let checked = Date(timeIntervalSince1970: 1_797_590_000)
        let cases: [(String, AboutUpdate)] = [
            ("ready", AboutUpdate(lastCheck: checked, checking: false, automatic: true, ready: "0.3")),
            ("idle", AboutUpdate(lastCheck: checked, checking: false, automatic: false, ready: nil)),
        ]
        for code in ["en", "tr"] {
            try LanguageScope.$code.withValue(code) {
                for theme in [AboutTheme.dark, .light] {
                    for (name, update) in cases {
                        let page = AboutView(content: .standard(), version: AboutVersion(short: "0.2", build: "202612181201", system: "macOS 26.2"),
                                             theme: theme)
                        page.now = { checked.addingTimeInterval(180) }
                        page.opening = .still
                        page.update = update
                        let width: CGFloat = 560
                        let size = page.preferredSize(width: width)
                        let image = try #require(Self.draw(page, size: size, dark: theme.isDark, top: 420))
                        try write(image, "about-\(name)-\(code)-\(theme.isDark ? "dark" : "light").png")
                    }
                }
            }
        }
    }

    /// The page on the theme's sheet, cut at `top` points from its top (the hero and the update rows).
    static func draw(_ page: AboutView, size: CGSize, dark: Bool, top: CGFloat) -> CGImage? {
        let margin: CGFloat = 24
        let shown = CGSize(width: size.width, height: min(size.height, top))
        let full = CGRect(x: 0, y: 0, width: size.width + 2 * margin, height: shown.height + 2 * margin)
        let window = NSWindow(contentRect: full, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let stage = NSView(frame: full)
        stage.wantsLayer = true
        stage.layer?.backgroundColor = NSColor(hex: dark ? 0x171717 : 0xFBFBFD).cgColor
        window.contentView = stage
        let clip = NSView(frame: CGRect(x: margin, y: margin, width: shown.width, height: shown.height))
        clip.wantsLayer = true
        clip.layer?.masksToBounds = true
        clip.layer?.cornerRadius = 18
        clip.layer?.backgroundColor = NSColor(hex: dark ? 0x171717 : 0xFBFBFD).blended(withFraction: dark ? 0.07 : 0.35, of: .white)?.cgColor
        stage.addSubview(clip)
        // AppKit is y up: the page's top sits at the clip's top.
        page.frame = CGRect(x: 0, y: shown.height - size.height, width: size.width, height: size.height)
        clip.addSubview(page)
        stage.layoutSubtreeIfNeeded()
        stage.display()
        CATransaction.flush()
        let scale: CGFloat = 2
        guard let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let layer = stage.layer else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        layer.render(in: ctx)
        return ctx.makeImage()
    }
}

private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
