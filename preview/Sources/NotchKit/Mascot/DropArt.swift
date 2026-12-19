import AppKit

/// A drop of liquid glass. It clings to the screen's top edge by a neck, stretches, sways and drips;
/// to sleep it lets go and lies on the floor of the ear as a puddle.
final class DropArt: MascotArt {
    private var body: GradientShape!
    private var glow: CAShapeLayer!
    private var caustic: CAShapeLayer!
    private var bubbles: CAShapeLayer!
    private var rim: CAShapeLayer!
    private var shine: CAShapeLayer!
    private var shineDot: CAShapeLayer!
    private var eyes: [CAShapeLayer] = []
    private var glints: [CAShapeLayer] = []
    private var mouth: CAShapeLayer!
    private var cheeks: CAShapeLayer!
    private var drip: GradientShape!
    private var inner = CALayer()
    private var innerMask = CAShapeLayer()
    private var zs: CAShapeLayer!
    private var sparks: CAShapeLayer!

    private let deep = RGB(hex: 0x1D5CFF), mid = RGB(hex: 0x2FA8FF), light = RGB(hex: 0x9DF3FF), ink = RGB(hex: 0x031633)

    override func build() {
        drip = gradientShape(CGRect(x: -18, y: 20, width: 36, height: 26), [mid, light])
        body = gradientShape(CGRect(x: -18, y: 0, width: 36, height: 34), [deep, mid, light])
        body.gradient.locations = [0, 0.5, 1]
        innerMask.contentsScale = body.mask.contentsScale
        inner.mask = innerMask
        root.addSublayer(inner)
        glow = shape(deep, 0.55, in: inner)
        caustic = shape(RGB(1, 1, 1), 0.42, in: inner)
        bubbles = shape(RGB(1, 1, 1), 0.6, in: inner)
        rim = shape(nil, stroke: RGB(1, 1, 1), 0.62, width: 1.3, in: inner)
        shine = shape(nil, stroke: RGB(1, 1, 1), 0.95, width: 1.35)
        shineDot = shape(RGB(1, 1, 1), 0.95)
        cheeks = shape(RGB(hex: 0xFF9FD0), 0.8)
        eyes = (0..<2).map { _ in shape(ink) }
        glints = (0..<2).map { _ in shape(RGB(1, 1, 1)) }
        mouth = shape(nil, stroke: ink, width: 1.0)
        zs = shape(nil, stroke: RGB(hex: 0xBFEFFF), width: 1.15)
        sparks = shape(RGB(hex: 0xD8F8FF))
    }

    override func draw(_ p: MascotPose, _ look: MascotLook) {
        let s = clamp(CGFloat(p[.sleep]))
        let tint = clamp(CGFloat(p[.tint]))
        let reach = CGFloat(p[.reach])
        let sway = CGFloat(p[.rot]) * .pi / 180
        let lagX = clamp(CGFloat(p[.lagX] - p[.x]), -3, 3), root = Self.follow(CGFloat(p[.x]), 0.4)

        // The bulb hangs on a pendulum from the top edge.
        let q = CGFloat(p[.squash])
        let len = 17.6 + reach + CGFloat(p[.y])
        let thin = pow(17.6 / max(8, 17.6 + reach * 0.9), 0.28)
        var rx = 9.4 * thin * pow(1 + q, -0.6), ry = 9.6 * thin * (1 + q)
        var c = pt(CGFloat(p[.x]) + sin(sway) * len, cos(sway) * len)
        // The puddle.
        let floor: CGFloat = 31
        let prx: CGFloat = 13.6 * pow(1 + q, -0.6), pry: CGFloat = 5.3 * (1 + q)
        let pc = pt(CGFloat(p[.x]), floor - pry * 0.92)
        rx = lerp(rx, prx, s); ry = lerp(ry, pry, s)
        c = mix(c, pc, s)

        let neck = max(0.9, (2.5 - reach * 0.16) * (1 - s)), foot = 5.6 * (1 - s)
        // Outline, clockwise from the left of the foot: foot, neck, shoulder, flank, bottom and back up.
        let tilt = CGFloat(p[.lean]) * 0.06 + lagX * 0.7
        func side(_ d: CGFloat) -> [CGPoint] {
            [pt(root + d * foot, lerp(-0.6, c.y - ry * 1.0, s)),
             pt(lerp(root, c.x, 0.42) + d * lerp(neck, rx * 0.30, s), lerp(max(1.4, (c.y - ry) * 0.48), c.y - ry * 0.98, s)),
             pt(c.x + d * rx * lerp(0.56, 0.58, s) - tilt * 0.4, c.y - ry * lerp(0.80, 0.80, s)),
             pt(c.x + d * rx * 0.97, c.y - ry * lerp(0.12, 0.10, s)),
             pt(c.x + d * rx * lerp(0.80, 0.97, s) + tilt * 0.5, c.y + ry * lerp(0.60, 0.50, s)),
             pt(c.x + d * rx * lerp(0.34, 0.62, s) + tilt, c.y + ry * lerp(0.96, 0.92, s))]
        }
        let outline = Self.blob(side(-1) + side(1).reversed())
        set(body, outline)
        let cs = [deep, mid, light].map { $0.mix(look.tint, tint * 0.82) }
        body.gradient.colors = [cs[0].mix(RGB(0, 0, 0), tint * 0.15).cg(), cs[1].cg(), cs[2].mix(RGB(1, 1, 1), 0.1).cg()]
        // Glass: light gathers at the bottom, depth in the middle, a bright rim all around.
        var full = place0
        innerMask.path = outline.copy(using: &full)
        set(glow, Self.ellipse(pt(c.x, c.y - ry * 0.18), rx * 0.72, ry * 0.62))
        glow.fillColor = cs[0].cg(0.34)
        set(caustic, Self.ellipse(pt(c.x + rx * 0.10 + lagX * 0.6, c.y + ry * 0.74), rx * 0.60, ry * 0.22))
        set(rim, outline)
        let sh = CGMutablePath()
        let r0 = 0.74
        sh.addArc(center: .zero, radius: 1, startAngle: .pi * 1.06, endAngle: .pi * 1.34, clockwise: false)
        let shineAt = CGAffineTransform(translationX: c.x, y: c.y).scaledBy(x: rx * r0, y: ry * r0)
        set(shine, sh, shineAt)
        set(shineDot, Self.ellipse(pt(c.x - rx * 0.06, c.y - ry * 0.73), 0.8, 0.62))
        shineDot.opacity = Float(1 - s)

        let b = CGFloat(p[.bubble])
        if b > 0.001, b < 0.999 {
            let bp = CGMutablePath()
            for (i, (x, r, d)) in [(-0.45, 1.15, 0.0), (0.38, 0.85, 0.18), (0.02, 0.7, 0.36)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat, CGFloat)]> {
                let u = clamp((b - d) / 0.62)
                guard u > 0, u < 1 else { continue }
                bp.addPath(Self.ellipse(pt(c.x + x * rx + sin(u * 9 + CGFloat(i)) * 0.7, c.y + ry * 0.85 - u * ry * 1.7), r, r))
            }
            set(bubbles, bp)
        } else { bubbles.path = nil }

        // Face.
        let gx = CGFloat(p[.lookX]) * 1.9 + lagX * 0.5, gy = CGFloat(p[.lookY]) * lerp(1.8, 0.4, s)
        let joy = clamp(CGFloat(p[.joy])), sad = clamp(CGFloat(p[.sad])), m = clamp(CGFloat(p[.mouth]))
        let face = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: -sway * 0.8 * (1 - s)).translatedBy(x: -c.x, y: -c.y)
        let ey = c.y - lerp(0.6, -0.3, s) + gy, ex = lerp(3.7, 5.0, s)
        for (i, d) in [CGFloat(-1), 1].enumerated() {
            let open = clamp(CGFloat(p[.open] + (i == 0 ? p[.openL] : p[.openR])), 0, 1.4)
            let e = pt(c.x + d * ex + gx, ey)
            let big = 1 + 0.16 * CGFloat(p[.wide]), narrow = 1 - 0.12 * max(0, d * CGFloat(p[.lookX]))
            set(eyes[i], Self.eye(e, w: 3.5 * big * narrow, h: 5.4 * big, open: open, joy: joy, sad: sad, side: d, lid: 0.66), face)
            let g = open > 0.55 ? clamp((open - 0.55) * 3) * (1 - sad * 0.75) : 0
            set(glints[i], Self.ellipse(pt(e.x - 0.5, e.y - 1.2 * min(1, open)), 0.85 * g, 0.95 * g), face)
        }
        let smile = CGFloat(p[.smile]), my = ey + 4.1
        let k = CGMutablePath()
        if m > 0.08 {
            mouth.fillColor = ink.cg()
            k.addPath(Self.ellipse(pt(c.x + gx, my + 0.4), 0.9 + 0.8 * m, 0.4 + 1.7 * m))
        } else {
            mouth.fillColor = nil
            k.move(to: pt(c.x + gx - 1.4, my - 0.3 * smile)); k.addQuadCurve(to: pt(c.x + gx + 1.4, my - 0.3 * smile), control: pt(c.x + gx, my + 1.5 * smile))
        }
        mouth.opacity = Float(1 - s)
        set(mouth, k, face)
        let ch = CGMutablePath()
        for d in [CGFloat(-1), 1] { ch.addPath(Self.ellipse(pt(c.x + d * 5.7 + gx * 0.7, my - 0.7), 1.35, 0.85)) }
        set(cheeks, ch, face)
        cheeks.opacity = Float(joy * (1 - s))

        // A drip: swells under the belly, lets go, falls past the edge and is gone.
        let tr = CGFloat(p[.trail])
        if tr > 0.001, tr < 0.999 {
            let bottom = c.y + ry
            let swell = clamp(tr / 0.4), fall = clamp((tr - 0.4) / 0.6)
            let limit = 31 + max(0, below(p, look) - 2.5)
            let y = bottom + 1.2 * swell + fall * fall * (limit - bottom)
            let r = 1.75 * swell * (1 - clamp((tr - 0.9) / 0.1))
            let d = CGMutablePath()
            let tall = 1 + 0.9 * (fall > 0 ? (1 - fall) : swell * 0.4)
            d.move(to: pt(c.x, y - r * 1.5 * tall))
            d.addCurve(to: pt(c.x, y + r), control1: pt(c.x + r * 1.25, y - r * 0.2), control2: pt(c.x + r * 1.25, y + r))
            d.addCurve(to: pt(c.x, y - r * 1.5 * tall), control1: pt(c.x - r * 1.25, y + r), control2: pt(c.x - r * 1.25, y - r * 0.2))
            set(drip, d)
            drip.layer.opacity = y > limit - 3 ? Float(clamp((limit + 0.5 - y) / 3)) : 1
        } else { drip.mask.path = nil }

        drawZ(zs, CGFloat(p[.zz]), from: pt(6, 19), drift: pt(5, -13))
        drawSparks(sparks, CGFloat(p[.spark]), around: pt(c.x, 17), rx: 14.5, ry: 13.5)
    }
}
