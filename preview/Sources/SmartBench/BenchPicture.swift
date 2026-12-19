// Pictures of the bench's terminal without a screen: the engine hands finished frames to a layer as IOSurfaces, and the
// smart overlays are drawn on top, their shapes from their layers and their text by AppKit's own drawing.
import AppKit
import CoreImage
import EngineKit
import GhosttyTerminalFixed
import IOSurface

extension EngineTheme {
    /// Zembil's light theme "Gün" (SettingsKit's ThemeCatalog has the same colours).
    public static let gun = EngineTheme(
        name: "Gün", background: "FBFBFD", foreground: "1D1D1F", cursor: "1D1D1F",
        palette: [
            "#1D1D1F", "#C4001A", "#16702F", "#7D5200", "#0054BD", "#9229A6", "#006A78", "#6E6E73",
            "#86868B", "#C4001A", "#16702F", "#7D5200", "#0054BD", "#9229A6", "#006A78", "#1D1D1F",
        ]
    )
}

@MainActor
extension BenchHost {
    public static let lightController: TerminalController = {
        let controller = EngineAppearance.makeController(theme: .gun)
        controller.setTerminalConfiguration(EngineAppearance.isolatedOverrides())
        return controller
    }()

    /// The terminal and its overlays as one image, in pixels of the engine's frame. `crop` is in view points.
    public func picture(background: CGColor, crop: CGRect? = nil) -> CGImage? {
        func surface(_ layer: CALayer) -> IOSurface? {
            if let s = layer.contents as? IOSurface { return s }
            for sub in layer.sublayers ?? [] { if let hit = surface(sub) { return hit } }
            return nil
        }
        guard let root = view.layer, let frame = surface(root) else { return nil }
        let image = CIImage(ioSurface: frame)
        guard let engine = CIContext().createCGImage(image, from: image.extent) else { return nil }
        let w = engine.width, h = engine.height
        guard let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(background)
        context.fill(CGRect(x: 0, y: 0, width: w, height: h))
        context.draw(engine, in: CGRect(x: 0, y: 0, width: w, height: h))
        let scale = CGFloat(w) / view.bounds.width
        context.scaleBy(x: scale, y: scale)
        for overlay in view.subviews where !overlay.isHidden && overlay.alphaValue > 0.01 {
            context.saveGState()
            context.translateBy(x: overlay.frame.minX, y: overlay.frame.minY)
            overlay.layoutSubtreeIfNeeded()
            overlay.layer?.render(in: context)
            // Text and symbols: AppKit draws them into a bitmap of the overlay.
            if !overlay.subviews.isEmpty, let rep = overlay.bitmapImageRepForCachingDisplay(in: overlay.bounds) {
                overlay.cacheDisplay(in: overlay.bounds, to: rep)
                if let text = rep.cgImage { context.draw(text, in: CGRect(origin: .zero, size: overlay.bounds.size)) }
            }
            context.restoreGState()
        }
        guard let whole = context.makeImage() else { return nil }
        guard let crop else { return whole }
        let pixels = CGRect(x: crop.minX * scale, y: CGFloat(h) - crop.maxY * scale, width: crop.width * scale, height: crop.height * scale).integral
        return whole.cropping(to: pixels)
    }

    public static func write(_ image: CGImage, to url: URL) throws {
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw BenchError.noSurface }
        try png.write(to: url)
    }
}
