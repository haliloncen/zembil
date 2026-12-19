import AppKit
import LocaleKit
import ResourceKit
import Testing
@testable import PanelKit

/// The resource card and the list of all tabs in English, Turkish and a pseudo language 40 % longer than English, drawn
/// without a window. `ZEMBIL_L10N_PSEUDO` is the folder `scripts/l10n-pseudo.py` wrote; without it the pseudo row is left out.
///
///     python3 scripts/l10n-pseudo.py --out /tmp/pseudo
///     ZEMBIL_L10N_ART=/tmp/art ZEMBIL_L10N_PSEUDO=/tmp/pseudo swift test --filter LanguageArt
///     ZEMBIL_L10N_ART=/tmp/art ZEMBIL_L10N_LANGS=de,ru,ja swift test --filter LanguageArt
@MainActor @Suite struct LanguageArt {
    nonisolated private static let env = ProcessInfo.processInfo.environment

    /// (name, code, pseudo folder)
    /// `ZEMBIL_L10N_LANGS=en,tr,de,ru` picks the languages; en and tr without it.
    private static var languages: [(String, String, URL?)] {
        let codes = env["ZEMBIL_L10N_LANGS"].map { $0.split(separator: ",").map(String.init) } ?? ["en", "tr"]
        return codes.map { ($0, $0, nil) } + (env["ZEMBIL_L10N_PSEUDO"].map { [("pseudo", "en", URL(fileURLWithPath: $0))] } ?? [])
    }

    private func card() -> ResourceCardView {
        let top = [ProcessUse(pid: 11, name: "cargo", cpu: 9.8, memory: 2_400 << 20), ProcessUse(pid: 12, name: "rustc", cpu: 2.1, memory: 900 << 20)]
        let use = TabUse(total: ResourceUse(cpu: 12.4, gpu: 0.03, memory: 6_310 << 20, processes: 14, unreadable: 2, top: top), isHeavy: true)
        return ResourceCardView(TabResources(title: "cargo build --release", openSeconds: 3_900, command: .init("cargo build --release", seconds: 96), use: use),
                                style: ChromeStyle(dark: true, increaseContrast: false), room: 900)
    }

    private func list() -> TabListView {
        let view = TabListView(style: ChromeStyle(dark: true, increaseContrast: false))
        let tabs = [TabItem("vitest", accessory: .waiting("bekliyor")), TabItem("cargo build", accessory: .progress(0.66)), TabItem("swift test", accessory: .done),
                    TabItem("~/web"), TabItem("~/api")]
        view.frame = CGRect(x: 0, y: 0, width: TabListView.width, height: TabListView.height(tabs))
        view.show(tabs, selected: 1)
        view.layoutSubtreeIfNeeded()
        return view
    }

    private func picture(_ views: [[NSView]]) throws -> Data {
        let pad: CGFloat = 12, scale: CGFloat = 2
        let width = views.map { $0.reduce(pad) { $0 + $1.frame.width + pad } }.max() ?? 0
        let height = views.reduce(pad) { $0 + ($1.map(\.frame.height).max() ?? 0) + pad }
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale), bitsPerSample: 8,
                                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = CGSize(width: width, height: height)
        let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        NSColor(white: 0.13, alpha: 1).setFill()
        CGRect(x: 0, y: 0, width: width, height: height).fill()
        var top = height - pad
        for row in views {
            var x = pad
            let h = row.map(\.frame.height).max() ?? 0
            for view in row {
                NSColor(white: 0.2, alpha: 1).setFill()
                NSBezierPath(roundedRect: CGRect(x: x, y: top - view.frame.height, width: view.frame.width, height: view.frame.height), xRadius: 14, yRadius: 14).fill()
                // The glass is drawn by the window server; a flat dark plate stands in for it.
                view.wantsLayer = true
                view.layer?.backgroundColor = NSColor(white: 0.2, alpha: 1).cgColor
                let image = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
                view.cacheDisplay(in: view.bounds, to: image)
                image.draw(in: CGRect(x: x, y: top - view.frame.height, width: view.frame.width, height: view.frame.height))
                x += view.frame.width + pad
            }
            top -= h + pad
        }
        NSGraphicsContext.restoreGraphicsState()
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    @Test(.enabled(if: env["ZEMBIL_L10N_ART"] != nil)) func cardAndList() throws {
        let out = URL(fileURLWithPath: Self.env["ZEMBIL_L10N_ART"]!)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        for (name, code, folder) in Self.languages {
            let views = LanguageScope.$folder.withValue(folder) { LanguageScope.$code.withValue(code) { [card(), list()] as [NSView] } }
            for view in views { view.appearance = NSAppearance(named: .darkAqua) }
            try picture([views]).write(to: out.appendingPathComponent("panelkit-\(name).png"))
        }
    }

    /// Whatever the language, the card's short words are measured, never cut: the captions under the figures and the CPU
    /// caption shrink to their place, the note keeps to its two lines.
    @Test(.enabled(if: env["ZEMBIL_L10N_PSEUDO"] != nil)) func longWordsFitTheCard() throws {
        let folder = URL(fileURLWithPath: Self.env["ZEMBIL_L10N_PSEUDO"]!)
        let view = LanguageScope.$folder.withValue(folder) { LanguageScope.$code.withValue("en") { card() } }
        let fields = view.subviews.compactMap { $0 as? NSTextField }
        // The big CPU figure ("1,240%") keeps its sign in its place.
        let big = try #require(fields.first { $0.attributedStringValue.string.hasSuffix("%") && $0.frame.minY < 90 })
        #expect(ceil(big.attributedStringValue.size().width) <= big.frame.width - 4, "\(big.stringValue)")
        let captions = fields.filter { $0.frame.minY >= 136 && $0.frame.minY <= 138 || $0.frame.minY == 93 }
        #expect(captions.count >= 3)
        for field in captions where !field.stringValue.isEmpty {
            #expect(ceil(field.attributedStringValue.size().width) <= field.frame.width - 4, "\(field.stringValue)")
        }
        let note = try #require(fields.first { $0.stringValue.contains("2") && $0.stringValue.count > 40 })
        let height = (note.stringValue as NSString).boundingRect(with: CGSize(width: note.frame.width - 4, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin],
                                                                  attributes: [.font: note.font!]).height
        #expect(height <= 30, "\(note.stringValue)")
    }
}
