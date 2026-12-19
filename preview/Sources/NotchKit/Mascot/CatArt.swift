import AppKit

/// Tekir: a grey tabby lying in the notch, chin on the edge, white socks and a ringed tail hanging over it.
/// It raises one paw when somebody has to look, both when something worked out, and plays with a ball of wool while there is work.
final class CatArt: MascotArt {
    private var tail: CAShapeLayer!
    private var rings: CAShapeLayer!
    private var tip: CAShapeLayer!
    private var back: CAShapeLayer!
    private var backRim: CAShapeLayer!
    private var backStripes: CAShapeLayer!
    private var paws: [CAShapeLayer] = []
    private var toes: CAShapeLayer!
    /// The soles of raised paws.
    private var pads: CAShapeLayer!
    /// A lifted paw comes in front of the face.
    private var liftedPaw: CAShapeLayer!
    private var liftedToes: CAShapeLayer!
    private var head: CatHead!
    private var ball: CAShapeLayer!
    private var wool: CAShapeLayer!
    private var woolLight: CAShapeLayer!
    private var thread: CAShapeLayer!
    private var zs: CAShapeLayer!
    private var sparks: CAShapeLayer!
    private var hearts: CAShapeLayer!

    private let fur = CatHead.fur, furLow = CatHead.furLow, dark = CatHead.dark, white = CatHead.white
    private let pink = CatHead.pink, light = CatHead.light

    override func build() {
        tail = shape(nil, stroke: fur, width: 4.2)
        rings = shape(nil, stroke: dark, width: 4.2)
        rings.lineCap = .butt
        tip = shape(nil, stroke: dark, width: 4.2)
        back = shape(RGB(hex: 0x7C8596))
        backRim = shape(nil, stroke: light, 0.42, width: 0.6)
        backStripes = shape(nil, stroke: dark, width: 1.5)
        // The thin grey line keeps white paws visible over a white window.
        paws = (0..<2).map { _ in shape(white, stroke: RGB(hex: 0x8D96A8), 0.85, width: 0.55) }
        toes = shape(nil, stroke: RGB(hex: 0xA9B1BF), width: 0.8)
        pads = shape(pink)
        head = CatHead(self)
        thread = shape(nil, stroke: RGB(hex: 0x3CCFC2), width: 0.95)
        ball = shape(RGB(hex: 0x4FE0D2), stroke: RGB(hex: 0xC9FFF7), 0.9, width: 0.6)
        wool = shape(nil, stroke: RGB(hex: 0x17827F), 0.75, width: 0.75)
        woolLight = shape(nil, stroke: RGB(1, 1, 1), 0.85, width: 0.8)
        liftedPaw = shape(white, stroke: RGB(hex: 0x98A1B1), 0.9, width: 0.7)
        liftedToes = shape(nil, stroke: RGB(hex: 0xA9B1BF), width: 0.8)
        zs = shape(nil, stroke: RGB(hex: 0xC9D6F2), width: 1.15)
        sparks = shape(RGB(hex: 0xFFE27A))
        hearts = shape(RGB(hex: 0xFF7A90))
    }

    override func draw(_ p: MascotPose, _ look: MascotLook) {
        let s = clamp(CGFloat(p[.sleep]))
        let edge: CGFloat = 32
        let x = CGFloat(p[.x]), hipX = Self.follow(x, 0.35)
        let lagX = clamp(CGFloat(p[.lagX]) - x, -5, 5), lagY = clamp(CGFloat(p[.lagY] - p[.y]), -5, 5)

        // Tail: from behind the hip over the edge, as a chain that bends more towards the tip.
        let below = below(p, look)
        let reach = min(below, 11.5)
        var q = [pt(12.6 + hipX, 25.5)]
        let hang = max(0, reach) // below the edge
        let segments = 9
        let total = (edge - 25.5) + max(hang - 1.8, -2) + 3.2
        var angle: CGFloat = 78 - CGFloat(p[.tail]) * 0.25
        for i in 1...segments {
            let u = CGFloat(i) / CGFloat(segments)
            angle += (CGFloat(p[.tail]) * 0.22 + CGFloat(p[.curl]) * 0.30 * u * u - lagX * 5 * u + 2.2)
            let a = angle * .pi / 180
            let d = total / CGFloat(segments)
            let last = q[q.count - 1]
            var n = pt(last.x + cos(a) * d, last.y + sin(a) * d)
            n.y = min(n.y, edge + max(0, hang) - 2.0)
            q.append(n)
        }
        let tp = Self.line(q)
        set(tail, tp)
        set(rings, tp)
        rings.lineDashPattern = [0, 5.0, 1.7, 2.4, 1.7, 60].map { NSNumber(value: Double(length($0))) }
        set(tip, Self.line([mix(q[segments - 1], q[segments], 0.2), q[segments]]))

        // Back: the rest of the cat, behind the head.
        let bt = CGAffineTransform(translationX: hipX, y: CGFloat(p[.y]) * 0.2 - lagY * 0.15)
        let b = CGMutablePath()
        let hump = 14.8 - CGFloat(p[.squash]) * 6 + s * 0.8
        b.move(to: pt(-3.4, 31.4))
        b.addCurve(to: pt(-7.6, 27.4), control1: pt(-6, 31.4), control2: pt(-7.6, 29.8)) // the chest, seen when a paw is up
        b.addCurve(to: pt(6.2, hump), control1: pt(-7.6, 20.5), control2: pt(-1, hump))
        b.addCurve(to: pt(16.4, 27), control1: pt(12.6, hump), control2: pt(16.4, 20.5))
        b.addCurve(to: pt(13.6, 31.4), control1: pt(16.4, 29.8), control2: pt(15.6, 31.4))
        b.closeSubpath()
        set(back, b, bt)
        set(backRim, b, bt)
        let bs = CGMutablePath()
        for (x0, y0, x1, y1) in [(9.2, 16.6, 8.6, 20.0), (12.6, 18.6, 11.4, 22.0), (15.0, 22.0, 13.2, 24.6)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            bs.move(to: pt(x0, y0 + (hump - 14.8))); bs.addLine(to: pt(x1, y1 + (hump - 14.8)))
        }
        set(backStripes, bs, bt)

        // Paws over the edge.
        let over = min(below, 12)
        let resting = CGMutablePath(), front = CGMutablePath(), frontToes = CGMutablePath()
        let soles = CGMutablePath()
        let play = clamp(CGFloat(p[.goods]), 0, 1.2)
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let raised = CGFloat(i == 0 ? p[.wing] : p[.kick])
            if raised > 0.12 {
                // Raised: the arm swings out from the shoulder, behind the cheek, and shows its sole.
                let u = clamp(raised, 0, 1.15)
                let shoulder = pt(side * lerp(6.6, 8.4, u) + Self.follow(CGFloat(p[.x]), 0.4), lerp(25.6, 26.4, u) + CGFloat(p[.y]) * 0.5)
                let reach = lerp(7.0, 10.2, u)
                let turn = (lerp(0, 148, u) + CGFloat(p[.flap]) * u) * side * -1
                let t = CGAffineTransform(translationX: shoulder.x, y: shoulder.y).rotated(by: turn * .pi / 180)
                set(paws[i], Self.rounded(CGRect(x: -3.05, y: -3, width: 6.1, height: reach + 6), 3.05), t)
                let show = clamp((u - 0.45) * 2.5)
                if show > 0.05 {
                    soles.addPath(Self.ellipse(pt(0, reach - 0.75), 1.5 * show, 1.2 * show), transform: t)
                    for dx in [CGFloat(-1.75), 0, 1.75] { soles.addPath(Self.ellipse(pt(dx, reach + 1.35 - abs(dx) * 0.36), 0.66 * show, 0.72 * show), transform: t) }
                }
                continue
            }
            let arm = CGFloat(p[i == 0 ? .armL : .armR]) // + reaches down or out, - lifts
            let low = edge + lerp(-0.4, 4.2, clamp(over / 8)) + CGFloat(p[.reach])
            let bottom = min(low + max(arm, 0) * 1.0, edge + max(over, 0) - 0.4) + min(arm, 0)
            // The left one lies on the ball.
            let x = side * 6.6 + Self.follow(CGFloat(p[.x]), 0.25) - (i == 0 ? play * 4.6 : 0)
            let lifted = arm < -2.5
            // Stretching out, the arm gets longer; lifted, it folds and shows the paw.
            let top = lifted ? bottom - 9 : min(bottom - 10, edge - 9)
            let rect = CGRect(x: x - 3.1, y: top, width: 6.2, height: bottom - top)
            let tilt = CGAffineTransform(translationX: x, y: top).rotated(by: side * -0.05 - min(arm, 0) * 0.045 * side).translatedBy(x: -x, y: -top)
            let toePath = CGMutablePath()
            for dx in [CGFloat(-1.05), 1.05] {
                toePath.move(to: pt(x + dx, bottom - 2.5).applying(tilt)); toePath.addLine(to: pt(x + dx, bottom - 0.9).applying(tilt))
            }
            if lifted {
                front.addPath(Self.rounded(rect, 3.1), transform: tilt); frontToes.addPath(toePath)
            } else {
                resting.addPath(toePath)
            }
            set(paws[i], lifted ? nil : Self.rounded(rect, 3.1), tilt)
        }
        set(toes, resting)
        set(liftedPaw, front.isEmpty ? nil : front)
        set(liftedToes, frontToes)
        set(pads, soles.isEmpty ? nil : soles)
        drawBall(p, play, below: below)

        // Head.
        head.draw(p, at: pt(0, 23.2 + s * 1.5), body(p, pivot: pt(0, 31)), lag: lagY)

        drawZ(zs, CGFloat(p[.zz]), from: pt(-9, 13), drift: pt(-4, -9))
        drawSparks(sparks, CGFloat(p[.spark]), around: pt(0, 19), rx: 15.5, ry: 14.5)
        let hb = CGFloat(p[.bubble])
        if hb > 0.001, hb < 0.999 {
            let k = sin(.pi * min(1, hb * 1.6) / 2)
            set(hearts, Self.heart(pt(10.5 + sin(hb * 6) * 0.9, 11.5 - 7 * hb), 2.3 * k))
            hearts.opacity = Float(min(1, (1 - hb) * 3))
        } else {
            hearts.path = nil
        }
    }
    /// A ball of wool lies on the edge at its left, the loose end hanging over it. `turn` rolls it around once; a pat makes it hop.
    private func drawBall(_ p: MascotPose, _ n: CGFloat, below: CGFloat) {
        guard n > 0.02 else {
            if ball.path != nil { for l in [ball!, wool!, woolLight!, thread!] { l.path = nil } }
            return
        }
        let turn = clamp(CGFloat(p[.turn]))
        // Up and down once, then a small bounce.
        let hop = turn < 0.72 ? sin(.pi * turn / 0.72) : 0.22 * sin(.pi * (turn - 0.72) / 0.28)
        let r = 4.5 * min(1.08, n)
        let c = pt(-13.5 + Self.follow(CGFloat(p[.x]), 0.2), 31.5 - r - hop * 7)
        set(ball, Self.ellipse(c, r, r))
        // Strands: two bundles that cross, fixed to the ball.
        let t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: -(1 - pow(1 - turn, 2)) * 2 * .pi - 0.5).scaledBy(x: r, y: r)
        let w = CGMutablePath()
        for k in [CGFloat(-0.42), 0.02, 0.46] {
            let x = sqrt(1 - k * k) * 0.86
            w.move(to: pt(-x, k).applying(t)); w.addQuadCurve(to: pt(x, k).applying(t), control: pt(0, k - 0.42).applying(t))
        }
        w.move(to: pt(-0.34, 0.80).applying(t)); w.addQuadCurve(to: pt(0.52, 0.62).applying(t), control: pt(0.18, 0.50).applying(t))
        set(wool, w)
        let g = CGMutablePath()
        g.addArc(center: c, radius: r * 0.68, startAngle: .pi * 1.08, endAngle: .pi * 1.42, clockwise: false)
        set(woolLight, g)
        let hang = min(below, 11) * clamp((n - 0.5) * 2)
        set(thread, hang < 2 ? nil : Self.line([pt(c.x - r * 0.75, c.y + r * 0.55), pt(-16.0, 32.2), pt(-14.6, 32 + hang * 0.42), pt(-16.2, 32 + hang * 0.7), pt(-14.9, 32 + hang * 0.92)]))
    }
}
