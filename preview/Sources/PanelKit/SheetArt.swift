import AppKit
import SwiftUI

/// The sheet's drawn parts that are not a plain colour: rim, shadow and blur mask. Each is one small image stretched
/// from its middle, so moving or resizing the sheet costs nothing but a new frame.
@MainActor
enum SheetArt {
    struct Slice {
        let image: CGImage
        let scale: CGFloat
        /// The stretching middle, in unit coordinates.
        let center: CGRect
        /// How far the image reaches past the sheet on every side.
        var outset: CGFloat = 0
    }

    /// The same continuous curve the layers use (`cornerCurve = .continuous`).
    nonisolated static func outline(_ rect: CGRect, radius: CGFloat) -> CGPath {
        RoundedRectangle(cornerRadius: min(radius, min(rect.width, rect.height) / 2), style: .continuous).path(in: rect).cgPath
    }

    /// A continuous corner starts to bend 1.53 radii before the corner.
    static func cap(_ radius: CGFloat) -> CGFloat { (radius * 1.6).rounded(.up) + 1 }

    private struct Key: Hashable {
        var kind: String
        var radius: Int
        var dark: Bool
        var contrast: Bool
    }

    private static var cache: [Key: Slice] = [:]

    private static func cached(_ kind: String, _ radius: CGFloat, dark: Bool = true, contrast: Bool = false, make: () -> Slice?) -> Slice? {
        let key = Key(kind: kind, radius: Int((radius * 4).rounded()), dark: dark, contrast: contrast)
        if let hit = cache[key] { return hit }
        if cache.count > 24 { cache.removeAll() } // a radius slider passes through many values
        let new = make()
        cache[key] = new
        return new
    }

    private static func draw(_ size: CGSize, scale: CGFloat, _ body: (CGContext) -> Void) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        context.scaleBy(x: scale, y: scale)
        body(context)
        return context.makeImage()
    }

    nonisolated private static func gray(_ white: CGFloat, _ alpha: CGFloat) -> CGColor { CGColor(srgbRed: white, green: white, blue: white, alpha: alpha) }

    // MARK: rim

    /// A one point light edge, brightest at the top, like the light on a real pane (design B `.edge.rim`).
    /// Increase Contrast gets an even, strong line instead.
    static func rim(radius: CGFloat, dark: Bool, contrast: Bool) -> Slice? {
        cached("rim", radius, dark: dark, contrast: contrast) {
            let side = cap(radius), top = max(side, 96), middle: CGFloat = 64, bottom = side
            let size = CGSize(width: 2 * side + 2, height: top + middle + bottom)
            let outer = CGRect(origin: .zero, size: size)
            let image = draw(size, scale: 2) { context in
                context.addPath(outline(outer, radius: radius))
                context.addPath(outline(outer.insetBy(dx: 1, dy: 1), radius: radius - 1))
                context.clip(using: .evenOdd)
                // From the top down; the middle part stretches with the sheet.
                let stops: [(CGFloat, CGColor)]
                if contrast {
                    let line = dark ? gray(1, 0.46) : gray(0, 0.46)
                    stops = [(0, line), (1, line)]
                } else if dark {
                    stops = [(0, gray(1, 0.56)), (top * 0.45 / size.height, gray(1, 0.26)), (top / size.height, gray(1, 0.16)),
                             ((top + middle * 0.7) / size.height, gray(1, 0.07)), (1, gray(1, 0.17))]
                } else {
                    stops = [(0, gray(1, 1)), (top / size.height, gray(1, 0.75)), ((top + middle * 0.7) / size.height, gray(1, 0.4)), (1, gray(1, 0.75))]
                }
                let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops.map(\.1) as CFArray, locations: stops.map(\.0))!
                context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height), end: .zero, options: [])
            }
            guard let image else { return nil }
            // Unit coordinates count from the top.
            return Slice(image: image, scale: 2, center: CGRect(x: side / size.width, y: top / size.height, width: 2 / size.width, height: middle / size.height))
        }
    }

    // MARK: shadow

    /// How far the close shadow alone reaches.
    static let closeReach: CGFloat = 40

    /// A deep soft shadow, a close one and a hairline around the sheet (design B `#sheet` box-shadow). The inside is cut out,
    /// so nothing darkens the blur or the glass above it.
    ///
    /// Not `deep`: only the close one and the hairline, for what is left of the sheet at the side of the display. Without the
    /// hairline a light edge on a white page would have no outline.
    static func shadow(radius: CGFloat, dark: Bool, contrast: Bool, deep: Bool = true) -> Slice? {
        cached(deep ? "shadow" : "close", radius, dark: dark, contrast: contrast) {
            let outset = deep ? 124 : closeReach, inner = max(cap(radius), deep ? 92 : 40), side = outset + inner
            let size = CGSize(width: 2 * side + 2, height: 2 * side + 2)
            let box = CGRect(origin: .zero, size: size).insetBy(dx: outset, dy: outset)
            let shape = outline(box, radius: radius)
            let image = draw(size, scale: 2) { context in
                func cast(blur: CGFloat, drop: CGFloat, alpha: CGFloat) {
                    context.saveGState()
                    // Core Graphics blurs by half of the CSS radius' sigma; offsets and blur ignore the context scale.
                    context.setShadow(offset: CGSize(width: 0, height: -drop * 2), blur: blur * 2, color: gray(0, alpha))
                    context.setFillColor(gray(0, 1))
                    context.addPath(shape)
                    context.fillPath()
                    context.restoreGState()
                }
                if deep { cast(blur: 90, drop: 34, alpha: dark ? 0.46 : 0.28) }
                cast(blur: 26, drop: 8, alpha: dark ? 0.26 : 0.14)
                context.setStrokeColor(gray(0, contrast ? 0.9 : (dark ? 0.55 : 0.20)))
                context.setLineWidth(1)
                context.addPath(shape)
                context.strokePath()
                context.setBlendMode(.clear)
                context.addPath(shape)
                context.fillPath()
            }
            guard let image else { return nil }
            return Slice(image: image, scale: 2, center: CGRect(x: side / size.width, y: side / size.height, width: 2 / size.width, height: 2 / size.height), outset: outset)
        }
    }

    // MARK: blur mask

    static func mask(radius: CGFloat) -> NSImage {
        let side = cap(radius)
        let size = NSSize(width: 2 * side + 1, height: 2 * side + 1)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(cgPath: outline(rect, radius: radius)).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: side, left: side, bottom: side, right: side)
        image.resizingMode = .stretch
        return image
    }
}

/// Shows one `SheetArt.Slice`.
final class SliceView: NSView {
    var slice: SheetArt.Slice? { didSet { needsDisplay = true } }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        guard let layer else { return }
        layer.contents = slice?.image
        layer.contentsScale = slice?.scale ?? 2
        layer.contentsCenter = slice?.center ?? CGRect(x: 0, y: 0, width: 1, height: 1)
    }

    override func hitTest(_: NSPoint) -> NSView? { nil }
}

/// The black the sheet is made of while it leaves the notch. Dark themes: the whole sheet, fading fast. Light themes: only
/// the 30 pt head that hangs on the notch, so the body never turns grey (design B `.ink`).
final class InkView: NSView {
    private let head = CAGradientLayer()
    private let foot = CALayer()
    var dark = true { didSet { needsLayout = true } }
    var topRadius: CGFloat = 0
    var bottomRadius: CGFloat = 10

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        for l in [head, foot] {
            l.cornerCurve = .continuous
            l.actions = ["bounds": NSNull(), "position": NSNull(), "cornerRadius": NSNull(), "colors": NSNull(), "locations": NSNull(), "hidden": NSNull()]
            layer?.addSublayer(l)
        }
        head.startPoint = CGPoint(x: 0.5, y: 1)
        head.endPoint = CGPoint(x: 0.5, y: 0)
        head.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        foot.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        foot.backgroundColor = .black
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    func place() {
        let w = bounds.width, h = bounds.height
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if dark {
            let half = (h / 2).rounded()
            head.frame = CGRect(x: 0, y: half, width: w, height: h - half)
            head.colors = [CGColor.black, CGColor.black]
            head.locations = [0, 1]
            foot.frame = CGRect(x: 0, y: 0, width: w, height: half)
        } else {
            let height = min(h, 120)
            head.frame = CGRect(x: 0, y: h - height, width: w, height: height)
            head.colors = [CGColor.black, CGColor.black, CGColor.clear]
            head.locations = [0, NSNumber(value: Double(30 / max(30, height))), 1]
        }
        foot.isHidden = !dark
        head.cornerRadius = min(topRadius, head.bounds.height)
        foot.cornerRadius = min(bottomRadius, foot.bounds.height)
        CATransaction.commit()
    }
}
