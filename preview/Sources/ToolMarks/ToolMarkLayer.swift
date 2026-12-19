import AppKit
import QuartzCore
import ToolKit

/// One tool mark, tinted with the ink it is given. Changes from mark to mark with a short cross-fade; nothing ticks.
@MainActor
public final class ToolMarkLayer: CALayer {
    public private(set) var mark: ToolMark?
    private let side: CGFloat
    private let lines = CAShapeLayer(), dots = CAShapeLayer()
    /// The colour it is drawn in now.
    public private(set) var ink: CGColor?

    public init(side: CGFloat) {
        self.side = side
        super.init()
        bounds = CGRect(x: 0, y: 0, width: side, height: side)
        isGeometryFlipped = true
        let unit = side / 18
        for l in [lines, dots] {
            l.bounds = CGRect(x: 0, y: 0, width: 18, height: 18)
            l.position = CGPoint(x: side / 2, y: side / 2)
            l.setAffineTransform(CGAffineTransform(scaleX: unit, y: unit))
            l.lineCap = .round
            l.lineJoin = .round
            l.actions = ["path": NSNull(), "strokeColor": NSNull(), "fillColor": NSNull(), "lineWidth": NSNull()]
            addSublayer(l)
        }
        lines.fillColor = nil
        dots.strokeColor = nil
        actions = ["contents": NSNull(), "onOrderIn": NSNull(), "sublayers": NSNull()]
        contentsScale = 2
    }

    public override init(layer: Any) {
        side = (layer as? ToolMarkLayer)?.side ?? 18
        super.init(layer: layer)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    /// Shows `mark` (nil: nothing) in `ink`. A change of mark fades over unless `animated` is false.
    public func show(_ new: ToolMark?, ink color: NSColor, animated: Bool = true) {
        let cg = color.cgColor
        guard new != mark || cg != ink else { return }
        let changes = new != mark
        if changes, animated, mark != nil || new != nil {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.18
            add(fade, forKey: "mark")
        }
        mark = new
        ink = cg
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let new {
            let art = ToolMarkPaths.art(new)
            lines.path = art.stroke
            lines.lineWidth = Self.lineWidth(art.lineWidth, side: side, scale: contentsScale)
            lines.strokeColor = cg
            dots.path = art.fill
            dots.fillColor = cg
        } else {
            lines.path = nil
            dots.path = nil
        }
        CATransaction.commit()
    }

    /// The scale of the display it is on, for sharp edges.
    public func setScale(_ scale: CGFloat) {
        contentsScale = scale
        for l in [lines, dots] { l.contentsScale = scale }
        if let mark { lines.lineWidth = Self.lineWidth(ToolMarkPaths.art(mark).lineWidth, side: side, scale: scale) }
    }

    /// Lines never thinner than one device pixel, whatever the size.
    nonisolated static func lineWidth(_ width: CGFloat, side: CGFloat, scale: CGFloat) -> CGFloat {
        let unit = side / 18
        return max(width, 1 / (max(1, scale) * unit))
    }
}

public enum ToolMarkImage {
    /// Draws `mark` into `rect` of a y-down context.
    public static func draw(_ mark: ToolMark, in context: CGContext, rect: CGRect, color: CGColor) {
        let art = ToolMarkPaths.art(mark)
        let unit = min(rect.width, rect.height) / 18
        let device = abs(context.convertToDeviceSpace(CGSize(width: 1, height: 1)).width)
        context.saveGState()
        context.translateBy(x: rect.midX - 9 * unit, y: rect.midY - 9 * unit)
        context.scaleBy(x: unit, y: unit)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setLineWidth(ToolMarkLayer.lineWidth(art.lineWidth, side: 18 * unit, scale: device))
        context.setStrokeColor(color)
        context.addPath(art.stroke)
        context.strokePath()
        if let fill = art.fill {
            context.setFillColor(color)
            context.addPath(fill)
            context.fillPath()
        }
        context.restoreGState()
    }

    /// A template image of the mark, for menus and buttons.
    public static func make(_ mark: ToolMark, size: CGFloat = 16) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            draw(mark, in: context, rect: rect, color: .black)
            return true
        }
        image.isTemplate = true
        return image
    }

    /// The mark at `points` on a bitmap of `scale` pixels per point, black on clear, y down. For tests and pictures.
    public static func bitmap(_ mark: ToolMark, points: CGFloat, scale: CGFloat, color: CGColor = CGColor(gray: 0, alpha: 1)) -> CGImage? {
        let px = Int((points * scale).rounded())
        guard let context = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: CGFloat(px))
        context.scaleBy(x: scale, y: -scale)
        draw(mark, in: context, rect: CGRect(x: 0, y: 0, width: points, height: points), color: color)
        return context.makeImage()
    }
}

/// A view around one `ToolMarkLayer`, for places built from views (the island's cards, the resource card).
public final class ToolMarkView: NSView {
    public let mark: ToolMarkLayer

    public init(side: CGFloat) {
        mark = ToolMarkLayer(side: side)
        super.init(frame: CGRect(x: 0, y: 0, width: side, height: side))
        layer = mark
        wantsLayer = true
        setAccessibilityElement(false)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    public override var isFlipped: Bool { true }
    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    public func show(_ new: ToolMark?, ink: NSColor, animated: Bool = false) { mark.show(new, ink: ink, animated: animated) }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        mark.setScale(window?.backingScaleFactor ?? 2)
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        mark.setScale(window?.backingScaleFactor ?? 2)
    }
}
