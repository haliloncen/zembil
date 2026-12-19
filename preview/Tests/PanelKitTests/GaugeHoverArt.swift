import AppKit
@testable import PanelKit
import Testing

/// Pictures of the pointer on a resource dial, drawn without a window on screen. Glass is drawn by the window server, so a
/// flat plate stands in for every glass; the pointer is drawn where the test put it.
///
///     ZEMBIL_HOVER_ART=/tmp/hover swift test --filter GaugeHoverArt
///
/// `hover-film.png`: the frames after the card opened under a resting pointer, with the card's tracking area (mint, dashed)
/// and the dial's hover target (amber, dotted). `hover-<case>.png`: the card a second after it opened, in each case, with the
/// tracking areas cut to their views' bounds (`TrackingPointer.Clip.toBounds`): taken as reported, the areas of + and of the
/// tab counter fill the window, and their tips would stand in the pictures of narrow tabs.
@MainActor @Suite(.language("tr")) struct GaugeHoverArt {
    nonisolated private static let out = ProcessInfo.processInfo.environment["ZEMBIL_HOVER_ART"]

    private static let scale: CGFloat = 2

    /// The whole chrome as it would look, in window coordinates.
    private static func picture(_ r: GaugeHoverTests.Rig, dark: Bool, pointer: CGPoint?, marks: (CGContext) -> Void = { _ in }) throws -> CGImage {
        let size = r.chrome.bounds.size
        let ctx = try #require(CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor((dark ? NSColor(hex: 0x171717) : NSColor(hex: 0xF4F4F2)).cgColor)
        ctx.fill(CGRect(origin: .zero, size: size))
        // A plate for every glass that shows.
        func plates(_ view: NSView) {
            guard !view.isHidden else { return }
            if let glass = view as? NSGlassEffectView, glass.alphaValue > 0.05 {
                let f = glass.convert(glass.bounds, to: r.chrome)
                ctx.setFillColor((dark ? NSColor(white: 1, alpha: 0.09) : NSColor(white: 0, alpha: 0.06)).cgColor)
                ctx.setStrokeColor((dark ? NSColor(white: 1, alpha: 0.16) : NSColor(white: 0, alpha: 0.12)).cgColor)
                ctx.setLineWidth(1)
                let radius = min(glass.cornerRadius, min(f.width, f.height) / 2)
                ctx.addPath(CGPath(roundedRect: f.insetBy(dx: 0.5, dy: 0.5), cornerWidth: radius, cornerHeight: radius, transform: nil))
                ctx.drawPath(using: .fillStroke)
            }
            view.subviews.forEach(plates)
        }
        plates(r.chrome)
        // The glass's own layers stay out: drawn this way, the system's backdrop wipes out whatever lies under it once it has
        // set itself up (about a second after the window got its views). What sits on the glass is drawn on its own.
        var glassLayers: [CALayer] = [], onGlass: [NSView] = []
        func collect(_ view: NSView) {
            if view is NSGlassEffectView || view is NSGlassEffectContainerView, let layer = view.layer, !layer.isHidden {
                glassLayers.append(layer)
                if let glass = view as? NSGlassEffectView, let content = glass.contentView, !content.isHidden, !content.subviews.isEmpty || content is ChromeButton { onGlass.append(content) }
            }
            view.subviews.forEach(collect)
        }
        collect(r.chrome)
        glassLayers.forEach { $0.isHidden = true }
        r.chrome.layer?.render(in: ctx)
        glassLayers.forEach { $0.isHidden = false }
        for view in onGlass where !view.isHiddenOrHasHiddenAncestor {
            let f = view.convert(view.bounds, to: r.chrome)
            ctx.saveGState()
            ctx.translateBy(x: f.minX, y: f.minY)
            if view.isFlipped {
                ctx.translateBy(x: 0, y: f.height)
                ctx.scaleBy(x: 1, y: -1)
            }
            view.layer?.render(in: ctx)
            ctx.restoreGState()
        }
        marks(ctx)
        if let p = pointer { arrow(ctx, at: p) }
        return try #require(ctx.makeImage())
    }

    /// The system's arrow, roughly: black with a white edge, its tip on the point.
    private static func arrow(_ ctx: CGContext, at p: CGPoint) {
        let shape: [CGPoint] = [(0, 0), (0, -16), (3.8, -12.4), (6.6, -18.6), (9, -17.6), (6.3, -11.6), (11.2, -11.4)].map { CGPoint(x: p.x + $0.0, y: p.y + $0.1) }
        let path = CGMutablePath()
        path.addLines(between: shape)
        path.closeSubpath()
        ctx.addPath(path)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.setStrokeColor(NSColor.white.cgColor)
        ctx.setLineWidth(1.2)
        ctx.drawPath(using: .fillStroke)
    }

    private static func dashed(_ ctx: CGContext, _ rect: CGRect, _ color: NSColor, dash: [CGFloat]) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(1.5)
        ctx.setLineDash(phase: 0, lengths: dash)
        ctx.stroke(rect.insetBy(dx: 0.75, dy: 0.75))
        ctx.restoreGState()
    }

    /// `rect` in window coordinates, cut out of a picture of the whole chrome.
    private static func crop(_ image: CGImage, _ rect: CGRect, height: CGFloat) -> CGImage? {
        image.cropping(to: CGRect(x: rect.minX * scale, y: (height - rect.maxY) * scale, width: rect.width * scale, height: rect.height * scale))
    }

    /// Cells side by side in rows, each with a caption under it.
    private static func sheet(_ cells: [(CGImage, String)], columns: Int, dark: Bool) throws -> Data {
        let w = CGFloat(cells[0].0.width) / scale, h = CGFloat(cells[0].0.height) / scale, caption: CGFloat = 40, pad: CGFloat = 10
        let rows = (cells.count + columns - 1) / columns
        let size = CGSize(width: pad + CGFloat(columns) * (w + pad), height: pad + CGFloat(rows) * (h + caption + pad))
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
                                                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = size
        let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        NSColor(white: dark ? 0.08 : 0.86, alpha: 1).setFill()
        CGRect(origin: .zero, size: size).fill()
        let words: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11.5), .foregroundColor: dark ? NSColor(white: 0.86, alpha: 1) : NSColor(white: 0.12, alpha: 1)]
        for (i, cell) in cells.enumerated() {
            let x = pad + CGFloat(i % columns) * (w + pad), top = size.height - pad - CGFloat(i / columns) * (h + caption + pad)
            context.cgContext.draw(cell.0, in: CGRect(x: x, y: top - h, width: w, height: h))
            (cell.1 as NSString).draw(in: CGRect(x: x + 2, y: top - h - caption, width: w - 4, height: caption - 4), withAttributes: words)
        }
        NSGraphicsContext.restoreGraphicsState()
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    @Test(.enabled(if: out != nil)) func film() async throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let r = GaugeHoverTests.Rig()
        let dial = try r.dial(1)
        let start = ContinuousClock.now
        await r.rest(at: dial, until: { r.isOpen })
        let opened = ContinuousClock.now - start
        let height = r.chrome.bounds.height
        let region = CGRect(x: dial.x - 175, y: height - 300, width: 350, height: 300)
        let target = CGRect(x: dial.x - 9, y: dial.y - GaugePlace.targetHalfHeight, width: 18, height: 2 * GaugePlace.targetHalfHeight)
        var cells: [(CGImage, String)] = []
        let wanted: Set = [0, 1, 2, 3, 4, 6, 9, 14, 24, 40]
        var exits = 0
        for frame in 0 ... 40 {
            let p = CGPoint(x: dial.x + [0, 1, 0, -1][frame % 4], y: dial.y + [0, 0, 1, 0][frame % 4])
            if frame > 0 {
                r.pointer.move(to: p)
                r.frame()
            }
            let area = r.pointer.rects(of: ResourceCardView.self).first
            let inside = area?.contains(p) ?? false
            let newExits = r.cardExits
            let exitNow = newExits > exits
            exits = newExits
            guard wanted.contains(frame) else { continue }
            let image = try Self.picture(r, dark: true, pointer: p) { ctx in
                if let area { Self.dashed(ctx, area, NSColor(hex: 0x5EE6B8), dash: [5, 3]) }
                Self.dashed(ctx, target, NSColor(hex: 0xF5A524), dash: [2, 2])
            }
            let words = "kare \(frame) (\(frame * 1000 / 60) ms)" + (frame == 0 ? ", kart \(Int(opened / .milliseconds(1))) ms dinlenince açıldı" : "")
                + "\nimleç kartın alanında: \(inside ? "evet" : "hayır")" + (exitNow ? " · kart \"çıktı\" duydu" : "")
            cells.append((try #require(Self.crop(image, region, height: height)), words))
        }
        await r.rest(at: dial, frames: 30, seconds: CardIntent.closeDelay + 0.6)
        let still = try Self.picture(r, dark: true, pointer: dial) { ctx in
            Self.dashed(ctx, target, NSColor(hex: 0xF5A524), dash: [2, 2])
        }
        cells.append((try #require(Self.crop(still, region, height: height)),
                      "\(Int((ContinuousClock.now - start) / .milliseconds(1))) ms: kart \(r.isOpen ? "açık" : "kapalı") (açılış/kapanış: \(r.cards.joined(separator: ", ")))"))
        try Self.sheet(cells, columns: 4, dark: true).write(to: folder.appendingPathComponent("hover-film.png"))
    }

    @Test(.enabled(if: out != nil), arguments: GaugeHoverTests.setups) func each(_ s: GaugeHoverTests.Setup) async throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let r = GaugeHoverTests.Rig(s, clip: .toBounds)
        let dial = try r.dial(s.tab)
        let start = ContinuousClock.now
        await r.rest(at: dial, until: { r.isOpen })
        await r.rest(at: dial, frames: 40, seconds: 1)
        let height = r.chrome.bounds.height, width = r.chrome.bounds.width
        let left = min(max(0, dial.x - 560), max(0, width - 1180))
        let region = CGRect(x: left, y: height - 330, width: min(width, 1180), height: 330)
        let image = try Self.picture(r, dark: s.dark, pointer: dial)
        let state = r.roomy ? (r.isOpen ? "kart açık" : "kart KAPALI") : (r.isOpen ? "kart AÇIK (dar sekmede olmamalı)" : "dar sekme: imleç altında kart yok, menüden açılır")
        let words = "\(s.name): \(state), \(Int((ContinuousClock.now - start) / .milliseconds(1))) ms dinlendi; sekme \(Int(r.strip.layoutInfo.tabWidth)) pt"
        let name = s.name.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: " ", with: "-")
        try Self.sheet([(try #require(Self.crop(image, region, height: height)), words)], columns: 1, dark: s.dark)
            .write(to: folder.appendingPathComponent("hover-\(name).png"))
    }
}
