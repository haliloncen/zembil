import AppKit

/// The cursor block: white like a real one, with two dark eyes. Sleeping it is an underscore, stretched it is a beam.
final class CursorArt: MascotArt {
    private var block: GradientShape!
    private var eyes: [CAShapeLayer] = []
    private var glints: [CAShapeLayer] = []
    private var mouth: CAShapeLayer!
    private var cheeks: CAShapeLayer!
    private var typed: [CAShapeLayer] = []
    private var zs: CAShapeLayer!
    private var sparks: CAShapeLayer!

    private let top = RGB(hex: 0xFFFFFF), bottom = RGB(hex: 0xB9C6E4), ink = RGB(hex: 0x0B0E16)

    override func build() {
        typed = (0..<3).map { _ in shape(RGB(hex: 0x8FA3CC)) }
        block = gradientShape(CGRect(x: -18, y: -4, width: 36, height: 34), [top, top, bottom])
        block.gradient.locations = [0, 0.48, 0.92]
        cheeks = shape(RGB(hex: 0xFF8FA3), 0.85)
        eyes = (0..<2).map { _ in shape(ink) }
        glints = (0..<2).map { _ in shape(RGB(1, 1, 1)) }
        mouth = shape(nil, stroke: ink, width: 1.05)
        zs = shape(nil, stroke: RGB(hex: 0xC9D6F2), width: 1.15)
        sparks = shape(RGB(hex: 0xFFE27A))
    }

    override func draw(_ p: MascotPose, _ look: MascotLook) {
        let s = clamp(CGFloat(p[.sleep])), floor: CGFloat = 27
        let w = lerp(13, 19, s), h = lerp(19.5, 7, s)
        let t = body(p, pivot: pt(0, floor))
        let tint = clamp(CGFloat(p[.tint]))
        block.gradient.colors = [top.mix(look.tint, tint * 0.75), top.mix(look.tint, tint * 0.9), bottom.mix(look.tint.mix(RGB(0, 0, 0), 0.12), tint)].map { $0.cg() }
        set(block, Self.rounded(CGRect(x: -w / 2, y: floor - h, width: w, height: h), lerp(3.9, 3.4, s)), t)

        let gx = CGFloat(p[.lookX]) * lerp(1.7, 0.6, s), gy = CGFloat(p[.lookY]) * lerp(1.9, 0.3, s)
        let ey = floor - h + lerp(7.6, 3.7, s) + gy
        let ex = lerp(3.0, 4.3, s)
        let joy = clamp(CGFloat(p[.joy])), sad = clamp(CGFloat(p[.sad]))
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let open = clamp(CGFloat(p[.open] + (i == 0 ? p[.openL] : p[.openR])), 0, 1.4)
            let c = pt(side * ex + gx, ey)
            // The far eye narrows when the character looks aside: the block reads as a solid, not a sticker.
            let narrow = 1 - 0.14 * max(0, side * CGFloat(p[.lookX]))
            let wide = 1 + 0.18 * CGFloat(p[.wide])
            set(eyes[i], Self.eye(c, w: 3.1 * narrow * wide, h: 5.6 * wide, open: open, joy: joy, sad: sad, side: side), t)
            let g = open > 0.55 ? clamp((open - 0.55) * 3) * (1 - sad * 0.75) : 0
            set(glints[i], Self.ellipse(pt(c.x - 0.45, c.y - 1.35 * min(1, open)), 0.72 * g, 0.85 * g), t)
        }

        let m = clamp(CGFloat(p[.mouth])), smile = CGFloat(p[.smile])
        let my = ey + lerp(5.1, 2.2, s)
        let show = 1 - s
        if m > 0.08 {
            mouth.fillColor = ink.cg()
            set(mouth, Self.ellipse(pt(gx * 1.1, my + 0.5), 1.0 + 0.7 * m, 0.5 + 1.8 * m), t)
            mouth.opacity = 1
        } else {
            mouth.fillColor = nil
            let k = CGMutablePath()
            let mw: CGFloat = 1.5
            k.move(to: pt(gx * 1.1 - mw, my - 0.35 * smile))
            k.addQuadCurve(to: pt(gx * 1.1 + mw, my - 0.35 * smile), control: pt(gx * 1.1, my + 1.5 * smile))
            set(mouth, k, t)
            mouth.opacity = Float(show)
        }
        let blush = joy * show
        cheeks.opacity = Float(blush)
        let cp = CGMutablePath()
        for side in [CGFloat(-1), 1] { cp.addPath(Self.ellipse(pt(side * 4.6 + gx * 0.8, my - 0.6), 1.25, 0.8)) }
        set(cheeks, cp, t)

        // Typed marks left behind on the line.
        let tr = CGFloat(p[.trail])
        for (i, l) in typed.enumerated() {
            let born = 0.10 + 0.22 * CGFloat(i)
            let grow = clamp((tr - born) / 0.06), gone = clamp((tr - 0.82) / 0.15)
            guard tr > 0.001, tr < 0.999, grow > 0, gone < 1 else { l.path = nil; continue }
            let x = -14.2 + 4.1 * CGFloat(i)
            let hh: CGFloat = i == 1 ? 6.2 : 4.4
            l.opacity = Float(1 - gone)
            set(l, Self.rounded(CGRect(x: x - 1.3, y: floor - hh * grow, width: 2.6, height: hh * grow), 0.9))
        }
        drawZ(zs, CGFloat(p[.zz]), from: pt(6, floor - 10), drift: pt(5, -12))
        drawSparks(sparks, CGFloat(p[.spark]), around: pt(CGFloat(p[.x]), 16), rx: 13.5, ry: 12.5)
    }
}
