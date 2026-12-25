import AppKit
import Testing
@testable import PanelKit

/// Pictures of the edge and of the way there, drawn without a window on a display. The window server draws the blur, so a flat
/// plate stands in for it and for the wallpaper.
///
///     ZEMBIL_EDGE_ART=/tmp/edge swift test --filter PanelEdgeArt
///
/// `slide-<theme>-<side>.png`: the display before, at three moments of the way and at the end, from the top down.
/// `edge-<theme>-<side>.png`: the strip larger, at rest, under the pointer and with Increase Contrast, over a plate and over
/// white. `swap-…`: the same strip, the last picture of the panel and the first one of the edge.
@MainActor @Suite(.serialized) struct PanelEdgeArt {
    nonisolated private static let out = ProcessInfo.processInfo.environment["ZEMBIL_EDGE_ART"]

    /// Lines of text in the terminal's place.
    private final class Text: NSView {
        var ink = NSColor.white
        override var isFlipped: Bool { true }
        override func draw(_ dirtyRect: NSRect) {
            for row in 0 ..< Int(bounds.height / 20) {
                let line = String(repeating: "\(row) the quick brown fox jumps over the lazy dog · ", count: 6)
                line.draw(at: CGPoint(x: 0, y: CGFloat(row) * 20), withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular), .foregroundColor: ink])
            }
        }
    }

    private static func write(_ image: CGImage, _ name: String) throws {
        let folder = URL(fileURLWithPath: try #require(out))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])).write(to: folder.appendingPathComponent(name + ".png"))
    }

    /// Stacked from the top down, or side by side.
    private static func sheet(_ images: [CGImage], across: Bool = false, scale: CGFloat = 1, gap: CGFloat = 16) throws -> CGImage {
        let w = images.map { CGFloat($0.width) * scale }, h = images.map { CGFloat($0.height) * scale }, count = CGFloat(images.count)
        let size = across ? CGSize(width: w.reduce(0, +) + gap * (count + 1), height: h.max()! + 2 * gap) : CGSize(width: w.max()! + 2 * gap, height: h.reduce(0, +) + gap * (count + 1))
        let context = try #require(CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(gray: 0.5, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        context.interpolationQuality = scale > 1 ? .none : .high
        var at = gap
        for (i, image) in images.enumerated() {
            context.draw(image, in: CGRect(x: across ? at : gap, y: across ? size.height - gap - h[i] : size.height - at - h[i], width: w[i], height: h[i]))
            at += (across ? w[i] : h[i]) + gap
        }
        return try #require(context.makeImage())
    }

    @Test(.enabled(if: out != nil), arguments: [true, false], [false, true]) func pictures(dark: Bool, right: Bool) throws {
        let text = Text(), name = "\(dark ? "dark" : "light")-\(right ? "right" : "left")"
        text.clipsToBounds = true // as the terminal, which draws nothing outside its grid
        text.ink = dark ? NSColor(white: 0.92, alpha: 1) : NSColor(white: 0.1, alpha: 1)
        let rig = PanelEdgeTests.Rig(right ? PanelEdgeTests.atTheRight : nil, content: text, theme: PanelTheme(background: dark ? 0x24_28_31 : 0xFA_FA_F5, isDark: dark))
        defer { rig.close() }
        rig.panel.sheet.requestedMode = .clear
        rig.panel.sheet.opacity = 0.8
        rig.panel.cornerRadius = 26
        let plate = CGColor(srgbRed: 0.36, green: 0.52, blue: 0.70, alpha: 1)

        /// Shadow and window over the plate, as far as they are there.
        func picture(_ part: CGRect, _ window: NSWindow, over plate: CGColor) throws -> CGImage {
            let layers = [try PanelEdgeTests.Picture(of: #require(window.childWindows?.first), part).image, try PanelEdgeTests.Picture(of: window, part).image]
            let context = try #require(CGContext(data: nil, width: layers[0].width, height: layers[0].height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let all = CGRect(x: 0, y: 0, width: layers[0].width, height: layers[0].height)
            context.setFillColor(plate)
            context.fill(all)
            layers.forEach { context.draw($0, in: all) }
            return try #require(context.makeImage())
        }

        rig.open()
        var way = [try picture(rig.frame, rig.panel.panel, over: plate)]
        let home = rig.sheet.minX, place = EdgePlace(side: right ? .right : .left, sheet: rig.sheet, screen: rig.frame)
        rig.panel.hide(byItself: true)
        for share in [0.35, 0.80, 0.93] {
            while rig.panel.isMoving, (rig.sheet.minX - home) / place.travel < share { rig.frames(1) }
            way.append(try picture(rig.frame, rig.panel.panel, over: plate))
        }
        rig.settle()
        way.append(try picture(rig.frame, rig.edge, over: plate))
        try Self.write(Self.sheet(way, scale: 0.42), "slide-\(name)")

        // The middle and the lower corner of the strip, four times as large as on a display.
        let strip = place.visible(out: 4)
        let parts = [CGRect(x: strip.minX, y: strip.midY - 50, width: 16, height: 100), CGRect(x: strip.minX, y: strip.minY - 40, width: 16, height: 100)]
            .map { $0.insetBy(dx: -26, dy: 0).intersection(rig.frame) }
        var strips: [CGImage] = []
        func add(_ window: NSWindow) throws { for color in [plate, .white] { strips += try parts.map { try picture($0, window, over: color) } } }
        try add(rig.edge)
        rig.edge.reducesMotion = { false }
        rig.edge.sendHover(true)
        try add(rig.edge)
        rig.edge.sendHover(false)
        rig.panel.sheet.increaseContrastOverride = true
        rig.panel.cornerRadius = 26
        try add(rig.edge)
        try Self.write(Self.sheet(strips, across: true, scale: 2), "edge-\(name)")

        rig.panel.sheet.increaseContrastOverride = false
        rig.panel.cornerRadius = 26
        var swap = try parts.map { try picture($0, rig.edge, over: plate) }
        rig.panel.show(makeKey: false)
        swap += try parts.map { try picture($0, rig.panel.panel, over: plate) }
        try Self.write(Self.sheet(swap, across: true, scale: 2), "swap-\(name)")
    }
}
