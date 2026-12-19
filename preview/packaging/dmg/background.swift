// Draws the DMG window's background: Zembil's bat, small and quiet at the top, and an arrow from the app to
// Applications. release.sh runs it: swift packaging/dmg/background.swift OUT.tiff (1x and 2x in one TIFF).
// The window is 660 x 400 pt; Finder puts Zembil.app at (165, 190) and Applications at (495, 190), icons 128 pt.
import AppKit

let size = CGSize(width: 660, height: 400)

/// The 16 px icon's bat (Resources/icon/zembil-16.svg), hanging from its perch: the perch and feet, wings, head and ears
/// in one shape, the eyes and their pupils.
func batPath(scale: CGFloat, origin: CGPoint) -> (body: CGPath, eyes: CGPath, pupils: CGPath) {
    let t = CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: scale, y: -scale)
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 6.5, y: 3), transform: t)
    body.addLine(to: CGPoint(x: 9.5, y: 3), transform: t)
    body.addCurve(to: CGPoint(x: 13, y: 7), control1: CGPoint(x: 11.3, y: 3.6), control2: CGPoint(x: 12.6, y: 5), transform: t)
    body.addLine(to: CGPoint(x: 13, y: 12.2), transform: t)
    body.addCurve(to: CGPoint(x: 11.5, y: 13.2), control1: CGPoint(x: 13, y: 13.7), control2: CGPoint(x: 12.2, y: 14.3), transform: t)
    body.addLine(to: CGPoint(x: 10, y: 11), transform: t)
    body.addLine(to: CGPoint(x: 6, y: 11), transform: t)
    body.addLine(to: CGPoint(x: 4.5, y: 13.2), transform: t)
    body.addCurve(to: CGPoint(x: 3, y: 12.2), control1: CGPoint(x: 3.8, y: 14.3), control2: CGPoint(x: 3, y: 13.7), transform: t)
    body.addLine(to: CGPoint(x: 3, y: 7), transform: t)
    body.addCurve(to: CGPoint(x: 6.5, y: 3), control1: CGPoint(x: 3.4, y: 5), control2: CGPoint(x: 4.7, y: 3.6), transform: t)
    body.closeSubpath()
    body.addRect(CGRect(x: 5, y: 1, width: 6, height: 1), transform: t)
    body.addRect(CGRect(x: 7, y: 2, width: 2, height: 1.2), transform: t)
    let eyes = CGMutablePath()
    eyes.addRoundedRect(in: CGRect(x: 4, y: 6, width: 3, height: 4), cornerWidth: 0.9, cornerHeight: 0.9, transform: t)
    eyes.addRoundedRect(in: CGRect(x: 9, y: 6, width: 3, height: 4), cornerWidth: 0.9, cornerHeight: 0.9, transform: t)
    let pupils = CGMutablePath()
    pupils.addRect(CGRect(x: 5, y: 7, width: 1, height: 2), transform: t)
    pupils.addRect(CGRect(x: 10, y: 7, width: 1, height: 2), transform: t)
    return (body, eyes, pupils)
}

func draw(scale: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    // The icon's mint, faded almost to white: Finder writes the icon names in black on it.
    let colors = [NSColor(srgbRed: 0.91, green: 0.99, blue: 0.96, alpha: 1).cgColor, NSColor(srgbRed: 0.99, green: 1, blue: 0.99, alpha: 1).cgColor]
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height), end: .zero, options: [])

    // The bat, 40 pt wide, hanging from the top centre.
    let bat = batPath(scale: 4, origin: CGPoint(x: size.width / 2 - 32, y: size.height + 2))
    ctx.addPath(bat.body)
    ctx.setFillColor(NSColor(srgbRed: 0.03, green: 0.05, blue: 0.06, alpha: 0.85).cgColor)
    ctx.fillPath()
    ctx.addPath(bat.eyes)
    ctx.setFillColor(NSColor(srgbRed: 0.56, green: 0.94, blue: 0.81, alpha: 1).cgColor)
    ctx.fillPath()
    ctx.addPath(bat.pupils)
    ctx.setFillColor(NSColor(srgbRed: 0.02, green: 0.08, blue: 0.06, alpha: 1).cgColor)
    ctx.fillPath()

    // The arrow between the icons (y 190 from the top is 210 from the bottom).
    let y: CGFloat = size.height - 190, from: CGFloat = 250, to: CGFloat = 410
    let arrow = CGMutablePath()
    arrow.move(to: CGPoint(x: from, y: y))
    arrow.addLine(to: CGPoint(x: to - 4, y: y))
    ctx.addPath(arrow)
    ctx.setStrokeColor(NSColor(srgbRed: 0.15, green: 0.6, blue: 0.48, alpha: 0.9).cgColor)
    ctx.setLineWidth(6)
    ctx.setLineCap(.round)
    ctx.strokePath()
    let head = CGMutablePath()
    head.move(to: CGPoint(x: to + 8, y: y))
    head.addLine(to: CGPoint(x: to - 14, y: y + 16))
    head.addLine(to: CGPoint(x: to - 14, y: y - 16))
    head.closeSubpath()
    ctx.addPath(head)
    ctx.setFillColor(NSColor(srgbRed: 0.15, green: 0.6, blue: 0.48, alpha: 0.9).cgColor)
    ctx.fillPath()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "background.tiff")
let data = NSBitmapImageRep.tiffRepresentationOfImageReps(in: [draw(scale: 1), draw(scale: 2)], using: .lzw, factor: 0)!
try! data.write(to: out)
print(out.path)
