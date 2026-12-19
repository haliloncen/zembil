import AppKit

/// Tekir's head, seen from the front: the same one at home, where it lies on its paws, and on the whole cat when it is out.
@MainActor
final class CatHead {
    static let fur = RGB(hex: 0xB4BBC8), furLow = RGB(hex: 0x98A1B1), dark = RGB(hex: 0x555D6D), white = RGB(hex: 0xF3F5F9)
    static let ink = RGB(hex: 0x14161C), pink = RGB(hex: 0xF29CA8), iris = RGB(hex: 0xCDE26A)
    /// The light that runs along every character's outline.
    static let light = RGB(hex: 0xE8ECF6)

    /// Everything of the head; the cat that is out moves and turns it as a whole.
    let layer = CALayer()
    private unowned let art: MascotArt
    private var skull: MascotArt.GradientShape!
    private var rim: CAShapeLayer!
    private var innerEars: CAShapeLayer!
    private var stripes: CAShapeLayer!
    private var muzzle: CAShapeLayer!
    private var irises: [CAShapeLayer] = []
    private var pupils: [CAShapeLayer] = []
    private var lids: [CAShapeLayer] = []
    private var glints: [CAShapeLayer] = []
    private var nose: CAShapeLayer!
    private var mouthLine: CAShapeLayer!
    private var mouthHole: CAShapeLayer!
    private var tongue: CAShapeLayer!

    init(_ art: MascotArt) {
        self.art = art
        art.root.addSublayer(layer)
        let fur = Self.fur, furLow = Self.furLow, dark = Self.dark, white = Self.white, ink = Self.ink, pink = Self.pink, iris = Self.iris, light = Self.light
        skull = art.gradientShape(CGRect(x: -18, y: 8, width: 36, height: 26), [fur, fur, furLow], in: layer)
        rim = art.shape(nil, stroke: light, 0.62, width: 0.65, in: layer)
        innerEars = art.shape(pink, 0.9, in: layer)
        stripes = art.shape(nil, stroke: dark, width: 1.35, in: layer)
        muzzle = art.shape(white, in: layer)
        irises = (0..<2).map { _ in art.shape(iris, in: layer) }
        pupils = (0..<2).map { _ in art.shape(ink, in: layer) }
        glints = (0..<2).map { _ in art.shape(RGB(1, 1, 1), in: layer) }
        lids = (0..<2).map { _ in art.shape(ink, in: layer) }
        mouthHole = art.shape(RGB(hex: 0x5A2430), in: layer)
        tongue = art.shape(pink, in: layer)
        nose = art.shape(pink, in: layer)
        mouthLine = art.shape(nil, stroke: RGB(hex: 0x5C6474), width: 0.85, in: layer)
    }

    /// - Parameters:
    ///   - c: the middle of the head
    ///   - t: what the body does to it
    ///   - lag: how far the body is ahead; the ears come after
    func draw(_ p: MascotPose, at c: CGPoint, _ t: CGAffineTransform, lag: CGFloat) {
        let sleep = clamp(CGFloat(p[.sleep]))
        let flat = clamp(CGFloat(p[.sad])) * 22
        func ear(_ side: CGFloat) -> (CGPoint, CGPoint, CGPoint) {
            let turn = (CGFloat(side < 0 ? p[.earL] : p[.earR]) + flat + sleep * 10) * side * .pi / 180
            let base = pt(c.x + side * 6.3, c.y - 5.2)
            let tip = pt(side * 2.2, -8.0)
            let r = pt(base.x + tip.x * cos(turn) - tip.y * sin(turn), base.y + tip.x * sin(turn) + tip.y * cos(turn) + lag * 0.3)
            return (pt(c.x + side * 9.7, c.y - 3.2), r, pt(c.x + side * 2.6, c.y - 7.0))
        }
        let (ro, rt, ri) = ear(1), (lo, lt, li) = ear(-1)
        let puff = 1 + CGFloat(p[.joy]) * 0.04
        let h = CGMutablePath()
        h.move(to: pt(c.x, c.y + 7.6))
        h.addCurve(to: pt(c.x + 10.9 * puff, c.y + 1.6), control1: pt(c.x + 6, c.y + 7.6), control2: pt(c.x + 10.9 * puff, c.y + 6.0))
        h.addCurve(to: ro, control1: pt(c.x + 10.9 * puff, c.y - 0.6), control2: pt(c.x + 10.4, c.y - 2.0))
        h.addArc(tangent1End: rt, tangent2End: ri, radius: 1.25)
        h.addLine(to: ri)
        h.addCurve(to: li, control1: pt(c.x + 1, c.y - 7.5), control2: pt(c.x - 1, c.y - 7.5))
        h.addArc(tangent1End: lt, tangent2End: lo, radius: 1.25)
        h.addLine(to: lo)
        h.addCurve(to: pt(c.x - 10.9 * puff, c.y + 1.6), control1: pt(c.x - 10.4, c.y - 2.0), control2: pt(c.x - 10.9 * puff, c.y - 0.6))
        h.addCurve(to: pt(c.x, c.y + 7.6), control1: pt(c.x - 10.9 * puff, c.y + 6.0), control2: pt(c.x - 6, c.y + 7.6))
        h.closeSubpath()
        art.set(skull, h, t)
        art.set(rim, h, t)
        let ie = CGMutablePath()
        for (o, tip, inn) in [(ro, rt, ri), (lo, lt, li)] {
            let mid = pt((o.x + inn.x) / 2, (o.y + inn.y) / 2)
            ie.move(to: mix(o, mid, 0.42))
            ie.addLine(to: mix(mid, tip, 0.70))
            ie.addLine(to: mix(inn, mid, 0.30))
            ie.closeSubpath()
        }
        art.set(innerEars, ie, t)

        // The face slides over the head as it turns.
        let gx = CGFloat(p[.lookX]), gy = CGFloat(p[.lookY])
        let fx = gx * 1.5, fy = gy * 0.9
        let st = CGMutablePath()
        for (x, y0, y1) in [(-2.9, -6.2, -3.6), (0, -6.8, -3.3), (2.9, -6.2, -3.6)] as [(CGFloat, CGFloat, CGFloat)] {
            st.move(to: pt(c.x + x * 1.05 + fx * 0.5, c.y + y0)); st.addLine(to: pt(c.x + x * 0.8 + fx * 0.8, c.y + y1 + fy * 0.5))
        }
        for side in [CGFloat(-1), 1] {
            st.move(to: pt(c.x + side * 10.0, c.y + 1.0)); st.addLine(to: pt(c.x + side * 7.9 + fx * 0.4, c.y + 1.3 + fy * 0.4))
            st.move(to: pt(c.x + side * 9.3, c.y + 4.0)); st.addLine(to: pt(c.x + side * 7.5 + fx * 0.4, c.y + 3.8 + fy * 0.4))
        }
        art.set(stripes, st, t)

        let joy = clamp(CGFloat(p[.joy])), sad = clamp(CGFloat(p[.sad])), m = clamp(CGFloat(p[.mouth]))
        let mz = CGMutablePath()
        mz.addPath(MascotArt.ellipse(pt(c.x - 2.3 + fx, c.y + 4.1 + fy + m * 0.4), 3.2, 2.7))
        mz.addPath(MascotArt.ellipse(pt(c.x + 2.3 + fx, c.y + 4.1 + fy + m * 0.4), 3.2, 2.7))
        mz.addPath(MascotArt.ellipse(pt(c.x + fx, c.y + 5.0 + fy + m * 0.9), 2.4, 2.4 + m * 0.8))
        art.set(muzzle, mz, t)

        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let open = clamp(CGFloat(p[.open] + (i == 0 ? p[.openL] : p[.openR])), 0, 1.3)
            let e = pt(c.x + side * 4.7 + fx * 0.8, c.y - 0.6 + fy * 0.8)
            let big = 1 + 0.10 * CGFloat(p[.wide])
            let shut = open < 0.22
            let opening = MascotArt.eye(e, w: 5.4 * big, h: 5.8 * big, open: open, joy: joy, sad: sad * 0.8, side: side, lid: 0.6)
            art.set(irises[i], shut ? nil : opening, t)
            art.set(lids[i], shut ? MascotArt.eye(e, w: 4.6, h: 5, open: 0, joy: joy, sad: 0, side: side, lid: 0.62) : nil, t)
            if shut {
                pupils[i].path = nil
                glints[i].path = nil
            } else {
                let k = pt(e.x + gx * 1.05, e.y + gy * 0.9 + 0.1)
                let ph = min(2.45, 2.9 * open * big - 0.25)
                let pupil = MascotArt.ellipse(k, lerp(1.6, 2.05, clamp(CGFloat(p[.wide]))), max(0.5, ph))
                art.set(pupils[i], open < 0.95 || sad > 0.05 ? pupil.intersection(opening) : pupil, t)
                let g = clamp((open - 0.45) * 3) * (1 - sad * 0.6)
                // Two lights, a big one and a small one across from it: everybody in the cast has them.
                let lights = CGMutablePath()
                lights.addPath(MascotArt.ellipse(pt(k.x - 0.6, k.y - min(1.1, ph * 0.5) + sad * 0.9), 0.78 * g, 0.78 * g))
                lights.addPath(MascotArt.ellipse(pt(k.x + 0.66, k.y + min(1.25, ph * 0.5)), 0.36 * g, 0.36 * g))
                art.set(glints[i], lights, t)
            }
        }

        let nc = pt(c.x + fx * 1.15, c.y + 2.35 + fy)
        let np = CGMutablePath()
        np.move(to: pt(nc.x - 1.35, nc.y - 0.65))
        np.addQuadCurve(to: pt(nc.x + 1.35, nc.y - 0.65), control: pt(nc.x, nc.y - 1.15))
        np.addQuadCurve(to: pt(nc.x, nc.y + 0.95), control: pt(nc.x + 1.1, nc.y + 0.75))
        np.addQuadCurve(to: pt(nc.x - 1.35, nc.y - 0.65), control: pt(nc.x - 1.1, nc.y + 0.75))
        art.set(nose, np, t)
        let ml = CGMutablePath()
        let my = nc.y + 1.0
        if p[.smile] < -0.2 {
            ml.move(to: pt(nc.x - 1.9, my + 1.7))
            ml.addQuadCurve(to: pt(nc.x + 1.9, my + 1.7), control: pt(nc.x, my - 0.5))
        } else {
            ml.move(to: pt(nc.x - 1.9, my + 0.75))
            ml.addQuadCurve(to: pt(nc.x, my + 0.1), control: pt(nc.x - 0.5, my + 1.7))
            ml.addQuadCurve(to: pt(nc.x + 1.9, my + 0.75), control: pt(nc.x + 0.5, my + 1.7))
        }
        art.set(mouthLine, m > 0.1 ? nil : ml, t)
        art.set(mouthHole, m > 0.1 ? MascotArt.ellipse(pt(nc.x, my + 0.9 + m * 1.2), 1.1 + m * 1.0, 0.5 + m * 1.9) : nil, t)
        art.set(tongue, m > 0.35 ? MascotArt.ellipse(pt(nc.x, my + 1.5 + m * 1.9), 0.9 + m * 0.5, 0.4 + m * 0.7) : nil, t)
    }
}
