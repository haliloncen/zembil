import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

/// The folder card (2026-12-18). In Finder mode it is ⌥⌘-click's; either way it keeps the way to Finder: its bright
/// "Show in Finder" button, which asks the app to reveal the folder (nothing is opened here).
@MainActor
@Suite("Smart card: a folder", .serialized)
struct FolderCardTests {
    func show(_ r: Rig, _ url: URL) async {
        var ready = false
        r.presenter.onReady = { _, _ in ready = true }
        r.presenter.show(target: SmartTarget(url: url, sourcePaneID: "p1"), from: CGRect(x: 100, y: 300, width: 120, height: 20), in: r.host, keysToCard: false)
        await r.until { ready }
    }

    @Test func itsButtonRevealsTheFolderInFinder() async throws {
        let r = Rig()
        r.scratch.put("src/README.md", "# src\n")
        let folder = r.scratch.url.appendingPathComponent("src", isDirectory: true)
        var acted: [String] = []
        r.presenter.onAction = { acted.append("\($0.rawValue) \($1.url.standardizedFileURL.path)") }
        await show(r, folder)
        #expect(r.presenter.describe.contains("card=src kind=folder"), "\(r.presenter.describe)")
        let button = try #require(r.presenter.card?.header.actions.compactMap { $0 as? PillButton }.first { $0.name == "finder" })
        #expect(button.isPrimary && button.isEnabled)
        #expect(button.title == Strings.showInFinder)
        #expect(r.presenter.press("finder"))
        #expect(acted == ["revealInFinder \(folder.standardizedFileURL.path)"])
        #expect(r.presenter.isCardOpen, "revealing leaves the card where it was")

        // The picture, when asked for (ZEMBIL_CARD_PICTURES=DIR): the card's header with the button, dark and light.
        guard let dir = ProcessInfo.processInfo.environment["ZEMBIL_CARD_PICTURES"] else { return }
        for dark in [true, false] {
            r.presenter.theme = dark ? .wombat : .gun
            r.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            await r.settle(120)
            try write(r, to: URL(fileURLWithPath: dir).appendingPathComponent("card-folder-reveal-\(dark ? "dark" : "light").png"), dark: dark)
        }
    }

    /// The card and a margin around it, drawn from its layer (no screen).
    func write(_ r: Rig, to url: URL, dark: Bool) throws {
        let card = try #require(r.presenter.cardView)
        r.host.layoutSubtreeIfNeeded()
        card.display()
        let frame = card.frame.insetBy(dx: -16, dy: -16), scale: CGFloat = 2
        let ctx = try #require(CGContext(data: nil, width: Int(frame.width * scale), height: Int(frame.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(dark ? CGColor(srgbRed: 0x17 / 255, green: 0x17 / 255, blue: 0x17 / 255, alpha: 1) : CGColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 0xFD / 255, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: 16, y: 16)
        if card.layer?.contentsAreFlipped() == true || card.isFlipped {
            ctx.translateBy(x: 0, y: card.bounds.height)
            ctx.scaleBy(x: 1, y: -1)
        }
        CATransaction.flush()
        try #require(card.layer).render(in: ctx)
        let image = try #require(ctx.makeImage())
        let out = try #require(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(out, image, nil)
        #expect(CGImageDestinationFinalize(out))
    }
}
