import AppKit

/// Draws Zembil while it plays: the basket as at home, out on a rope as long as it needs from its anchor above the screen, the
/// cherry it throws and the small star where the cherry hits. At home it is exactly what `ZembilArt` draws, rope and all.
final class ZembilBodyArt: MascotArt {
    private var basket: ZembilArt!
    private var rope: CAShapeLayer!
    private var twist: CAShapeLayer!
    private var stalk: CAShapeLayer!
    private var cherry: CAShapeLayer!
    private var shine: CAShapeLayer!
    private var bonk: CAShapeLayer!

    /// Where the basket's own drawing has its knot while it is out; the drawing is moved to the real one.
    static let knot = CGPoint(x: 0, y: 8)

    override func build() {
        rope = shape(nil, stroke: RGB(hex: 0xFFF1D6), width: 1.75)
        rope.lineCap = .butt
        twist = shape(nil, stroke: RGB(hex: 0xC58438), width: 0.62)
        // The basket's drawing hangs from the top of the screen (y 0, its edge at 32); here home is y 0.
        basket = ZembilArt(unit: length(1), origin: CGPoint(x: place0.tx, y: place0.ty - length(32)), backing: backingScale)
        root.addSublayer(basket.root)
        stalk = shape(nil, stroke: RGB(hex: 0x3E8E3A), width: 0.6)
        cherry = shape(RGB(hex: 0xE3263A), stroke: RGB(hex: 0x6E0B17), 0.85, width: 0.35)
        shine = shape(RGB(hex: 0xFFB3BA))
        bonk = shape(RGB(hex: 0xEBFFFC), stroke: RGB(hex: 0x35D3C8), width: 0.5)
    }

    func draw(_ z: ZembilPlayer, _ look: MascotLook) {
        let p = z.pose
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if z.isFree {
            let g = ZembilArt.hang(p, knot: Self.knot, tilt: z.tilt.x)
            let off = z.knot.p - pt(Self.knot.x, Self.knot.y - 32)
            basket.root.setAffineTransform(CGAffineTransform(translationX: length(off.x), y: length(off.y)))
            basket.draw(p, look, g, roped: false)
            drawRope(from: z.knot.p, to: z.anchor)
        } else {
            basket.root.setAffineTransform(CGAffineTransform(translationX: length(z.home.x), y: length(z.home.y)))
            // At home too it may pinch its mouth shut while it plays; the creature at home itself never does.
            basket.draw(p, look, ZembilArt.hang(p, look, closes: ZembilArt.lid))
            if rope.path != nil { rope.path = nil; twist.path = nil }
        }
        drawCherry(z)
        CATransaction.commit()
    }

    /// Straight and taut from the knot to the anchor, then up out of the screen; its twist runs along it.
    private func drawRope(from k: CGPoint, to a: CGPoint) {
        let top = pt(a.x, a.y - 24), r = CGMutablePath()
        r.move(to: k)
        r.addLine(to: a)
        r.addLine(to: top)
        set(rope, r)
        let tw = CGMutablePath(), long = (a - k).size
        var d: CGFloat = 2.6
        while d < long + 20 {
            let m: CGPoint, u: CGPoint
            if d < long { u = (a - k).unit; m = k + u * d } else { u = pt(0, -1); m = a + u * (d - long) }
            // The ear's twist, turned to lie along the rope.
            let right = pt(-u.y, u.x), down = u * -1
            func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { m + right * x + down * y }
            tw.move(to: q(-0.86, 0.52))
            tw.addQuadCurve(to: q(0.86, -0.52), control: q(0.30, 0.34))
            d += 2
        }
        set(twist, tw)
    }

    private func drawCherry(_ z: ZembilPlayer) {
        if let c = z.cherry, c.size > 0.03 {
            let r = 1.75 * c.size, q = c.p
            set(cherry, Self.ellipse(q, r, r * 0.94))
            set(shine, Self.ellipse(pt(q.x - r * 0.38, q.y - r * 0.36), r * 0.3, r * 0.24))
            let s = CGMutablePath()
            s.move(to: pt(q.x + 0.2 * c.size, q.y - r * 0.8))
            s.addQuadCurve(to: pt(q.x + 1.6 * c.size, q.y - r - 2.2 * c.size), control: pt(q.x + 0.1 * c.size, q.y - r - 1.6 * c.size))
            set(stalk, s)
        } else if cherry.path != nil {
            cherry.path = nil; shine.path = nil; stalk.path = nil
        }
        if let b = z.bonk {
            let u = CGFloat(b.age / 0.3), r = 2.6 * sin(.pi * min(1, u * 1.4))
            set(bonk, Self.star(pt(b.p.x - 2.2, b.p.y - 2.6), max(0.01, r)))
            bonk.opacity = Float(min(1, (1 - u) * 3))
        } else if bonk.path != nil { bonk.path = nil }
    }
}
