import AppKit

/// The bat of the app icon and of the notch as a menu bar mark: hanging by its feet, wings out, two eyes cut out.
/// One colour; the system tints it for light and dark menu bars and for a highlighted item.
public enum BrandGlyph {
    /// Points in the menu bar.
    public static let size = CGSize(width: 18, height: 16)
    /// The skin of the wings is lighter than the fingers that hold it, as on the mascot.
    static let skinAlpha: CGFloat = 0.42

    /// A template image for `NSStatusItem.button`. Drawn from paths at whatever scale the display has.
    public static func statusItemImage() -> NSImage {
        let image = NSImage(size: size, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.scaleBy(x: rect.width / size.width, y: rect.height / size.height)
            draw(in: context)
            return true
        }
        image.isTemplate = true
        // l10n-scan: off (the app's name)
        image.accessibilityDescription = "Zembil"
        // l10n-scan: on
        return image
    }

    static func draw(in context: CGContext) {
        // With one pixel to a point the fingers are only noise: there it is the plain silhouette.
        let fine = abs(context.convertToDeviceSpace(CGSize(width: 1, height: 1)).width) > 1.4
        let mark = paths(fine: fine)
        context.setFillColor(CGColor(gray: 0, alpha: skinAlpha))
        context.addPath(mark.skin)
        context.fillPath()
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.addPath(mark.solid)
        context.fillPath()
    }

    /// The mark in an 18 x 16 box, y down: the mascot's own geometry with both wings out, the way it looks when something worked out,
    /// but with its eyes open. Feet and eyes are set on whole points instead, so they stay sharp at 1x.
    static func paths(fine: Bool) -> (solid: CGPath, skin: CGPath) {
        let bat = BatFigure(MascotPose([.wing: 0.80, .flap: -32, .curl: -32, .earL: -2, .earR: -2]), MascotLook())
        func placed(_ p: CGPath, _ t: CGAffineTransform) -> CGPath { var t = t; return p.copy(using: &t) ?? p }
        func joined(_ p: [CGPath]) -> CGPath { p.dropFirst().reduce(p[0]) { $0.union($1) } }
        let wings = [bat.left, bat.right]
        let spread = joined(wings.map { placed(BatFigure.outline($0), bat.body) })
        let trunk = joined([placed(BatFigure.bodyPath, bat.body), placed(BatFigure.headPath, bat.head)] + bat.ears.map { placed(BatFigure.earPath, $0.concatenating(bat.head)) })

        // Its toes touch the top, its ears the bottom, its wings the sides.
        let box = spread.boundingBoxOfPath.union(trunk.boundingBoxOfPath), top: CGFloat = 1.6, line: CGFloat = fine ? 0.9 : 0
        let fit = CGAffineTransform(a: (size.width - line) / box.width, b: 0, c: 0, d: (size.height - top) / box.height, tx: size.width / 2, ty: top)
            .translatedBy(x: -box.midX, y: -box.minY)
        let body = placed(trunk, fit), skin = placed(spread, fit)
        let edge = skin.copy(strokingWithWidth: line, lineCap: .round, lineJoin: .round, miterLimit: 1)
        let fingers = joined(wings.map { placed(placed(BatFigure.bones($0), bat.body), fit).copy(strokingWithWidth: line * 0.8, lineCap: .round, lineJoin: .round, miterLimit: 1) })

        let feet = CGMutablePath(), eyes = CGMutablePath()
        for side in [CGFloat(-1), 1] {
            feet.addRoundedRect(in: CGRect(x: 8.5 + side * 1.5, y: 0, width: 1, height: 5), cornerWidth: 0.3, cornerHeight: 0.3)
            eyes.addEllipse(in: CGRect(x: 9 + side * 2.05 - 1.45, y: 7.9, width: 2.9, height: 3.2))
        }
        let solid = joined(fine ? [body, edge, fingers, feet] : [body, skin, feet]).subtracting(eyes)
        return (solid, skin.subtracting(solid).subtracting(body))
    }
}
