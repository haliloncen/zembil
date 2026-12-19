import AppKit

/// Alev: a small fire that is alive. It stands on the ear's lower edge as on a hearth and burns up into the black, where fire
/// belongs: the dark gives it its glow, the 32 points above the edge are its room to grow, and how much of them it takes is its mood.
///
/// One outline is the whole creature. Its left tongue is also its left arm, its right one the other; the face sits in the bright
/// core. The shapes below are drawn by hand and blended, so every mood has its own silhouette and no flame is ever a scaled one.
///
/// What the channels mean here: `wing` how high it burns, `reach` a lick higher for a moment (points), `armL`/`armR` a side tongue
/// as an arm, `tail` sway of the fire, `curl` sway of the arms (degrees), `tint` heat, `ash` blown out, `flap` a tossed spark (points).
final class FlameArt: MascotArt {
    private var glow: CAGradientLayer!
    private var hearth: CAGradientLayer!
    private var smoke: GradientShape!
    private var outer: GradientShape!
    private var outerRim: CAShapeLayer!
    private var inner: GradientShape!
    private var veil: GradientShape!
    private var veilRim: CAShapeLayer!
    private var shade: CAShapeLayer!
    private var core: GradientShape!
    private var coreRim: CAShapeLayer!
    private var gloss: CAShapeLayer!
    private var glossLow: CAShapeLayer!
    private var cheeks: CAShapeLayer!
    private var eyes: [CAShapeLayer] = []
    private var glints: [CAShapeLayer] = []
    private var mouth: CAShapeLayer!
    private var tongue: CAShapeLayer!
    private var lick: GradientShape!
    private var lickHeart: CAShapeLayer!
    private var fleck: CAShapeLayer!
    private var embers: CAShapeLayer!
    private var hearts: CAShapeLayer!
    private var sparks: CAShapeLayer!
    private var zs: CAShapeLayer!

    private let ink = RGB(hex: 0x34100A), cream = RGB(hex: 0xF4EADF), white = RGB(1, 1, 1)
    /// Where the screen's top edge is, in its own units: 0 at home; out playing it is far above.
    var ceiling: CGFloat = 0

    override func build() {
        glow = radial([])
        hearth = radial([])
        let tall = CGRect(x: -18, y: 4, width: 36, height: 28)
        smoke = gradientShape(tall, [white, white])
        outer = gradientShape(tall, [white, white, white])
        inner = gradientShape(tall, [white, white])
        veil = gradientShape(tall, [white, white])
        veilRim = shape(nil, stroke: RGB(hex: 0xFFF3D0), 0.8, width: 0.32)
        outerRim = shape(nil, stroke: RGB(hex: 0xFFE2B8), width: 0.3)
        shade = shape(RGB(hex: 0xE4560C), 0.34)
        core = gradientShape(tall, [white, white, white])
        core.gradient.type = .radial
        coreRim = shape(nil, stroke: RGB(hex: 0xFFF6D8), 0.6, width: 0.4)
        gloss = shape(nil, stroke: white, 0.92, width: 1.05)
        glossLow = shape(nil, stroke: white, 0.5, width: 0.55)
        cheeks = shape(RGB(hex: 0xFF6A3A), 0.75)
        eyes = (0..<2).map { _ in shape(ink) }
        glints = (0..<2).map { _ in shape(white) }
        mouth = shape(nil, stroke: ink, width: 0.95)
        tongue = shape(RGB(hex: 0xFF7A4A))
        lick = gradientShape(tall, [white, white])
        lickHeart = shape(RGB(hex: 0xFFE27A))
        fleck = shape(RGB(hex: 0xFF8A2A))
        embers = shape(RGB(hex: 0xFFC24A))
        hearts = shape(RGB(hex: 0xFF8A3C))
        sparks = shape(RGB(hex: 0xFFD95A))
        zs = shape(nil, stroke: RGB(hex: 0xFFC890), width: 1.15)
        // A little stroke around the fire's masks rounds its tips.
        for g in [outer!, inner!, veil!, lick!] {
            g.mask.strokeColor = CGColor(gray: 0, alpha: 1)
            g.mask.lineJoin = .round
            g.mask.lineWidth = length(g === outer ? 0.7 : 0.4)
        }
    }

    // MARK: the fire's shapes

    /// A point of the outline with its two handles. x from the middle, h up from the edge.
    private struct Node {
        var a: CGPoint, p: CGPoint, b: CGPoint
        init(_ v: [CGFloat]) { a = pt(v[0], v[1]); p = pt(v[2], v[3]); b = pt(v[4], v[5]) }
        init(_ a: CGPoint, _ p: CGPoint, _ b: CGPoint) { self.a = a; self.p = p; self.b = b }
        func map(_ f: (CGPoint) -> CGPoint) -> Node { Node(f(a), f(p), f(b)) }
        static func mix(_ m: Node, _ n: Node, _ t: CGFloat) -> Node { Node(NotchKit.mix(m.a, n.a, t), NotchKit.mix(m.p, n.p, t), NotchKit.mix(m.b, n.b, t)) }
        func plus(_ n: Node, minus o: Node, _ t: CGFloat) -> Node {
            func f(_ x: CGPoint, _ y: CGPoint, _ z: CGPoint) -> CGPoint { pt(x.x + (y.x - z.x) * t, x.y + (y.y - z.y) * t) }
            return Node(f(a, n.a, o.a), f(p, n.p, o.p), f(b, n.b, o.b))
        }
    }

    // Foot, left flank, left tongue, valley, main tongue, valley, right tongue, right flank.
    /// Small and calm: one leaning tongue, a short one beside it.
    private static let low = [
        [4.2, 0.2, 0, 0.2, -4.2, 0.2], [-7.6, 2.6, -7.6, 5.9, -7.6, 8.4], [-6.6, 10.8, -6.2, 13.8, -4.8, 12.6], [-3.8, 11.5, -2.7, 10.7, -0.4, 11.0],
        [3.4, 14.4, 1.5, 19.6, 5.2, 17.4], [6.8, 13.9, 7.2, 11.0, 7.4, 10.0], [7.5, 9.3, 7.6, 8.6, 7.65, 7.8], [7.7, 7.2, 7.6, 5.9, 7.6, 2.6],
    ].map(Node.init)
    /// Burning well: three tongues, the main one almost up to the top edge.
    private static let high = [
        [4.4, 0.2, 0, 0.2, -4.4, 0.2], [-8.1, 2.8, -8.1, 6.8, -8.1, 10.6], [-7.4, 14.0, -7.2, 19.4, -4.9, 17.6], [-4.0, 15.6, -3.0, 14.6, -0.4, 15.6],
        [2.8, 20.2, -0.8, 27.6, 4.8, 24.8], [6.0, 19.6, 5.4, 15.4, 6.4, 16.0], [7.2, 16.8, 7.3, 20.0, 9.2, 15.6], [8.3, 11.4, 8.1, 6.8, 8.1, 2.8],
    ].map(Node.init)
    /// The side tongues as raised arms; only the nodes around them differ from `high`.
    private static let arms = [
        [4.4, 0.2, 0, 0.2, -4.4, 0.2], [-7.4, 2.6, -7.5, 5.8, -8.0, 8.0], [-13.6, 8.6, -14.8, 18.8, -11.8, 16.6], [-10.6, 12.4, -6.2, 13.6, -3.2, 14.4],
        [2.8, 20.2, -0.8, 27.6, 4.8, 24.8], [5.6, 18.2, 6.0, 13.8, 10.2, 12.6], [11.4, 16.4, 14.6, 18.8, 13.6, 9.0], [8.2, 8.2, 7.5, 5.8, 7.4, 2.6],
    ].map(Node.init)
    /// Asleep: embers, with what is left of the tongues.
    private static let ember = [
        [5.4, 0.3, 0, 0.3, -5.4, 0.3], [-8.6, 1.0, -8.8, 3.4, -8.9, 5.2], [-8.6, 6.8, -7.6, 8.8, -5.8, 8.0], [-4.8, 7.4, -3.6, 7.2, -1.8, 7.4],
        [0.0, 9.2, -0.8, 11.8, 2.2, 10.4], [3.2, 8.4, 3.6, 7.2, 5.0, 7.2], [6.4, 7.4, 7.2, 8.6, 8.8, 6.6], [8.9, 5.0, 8.8, 3.4, 8.6, 1.0],
    ].map(Node.init)
    /// Blown out: the same body without fire, its long tongue hanging down like a wet lock.
    private static let doused = [
        [4.0, 0.2, 0, 0.2, -4.0, 0.2], [-7.0, 2.4, -7.0, 6.0, -7.0, 8.2], [-7.0, 9.6, -6.2, 10.6, -5.4, 11.2], [-4.8, 11.7, -4.0, 12.2, -2.6, 13.4],
        [4.6, 19.6, 11.0, 9.4, 9.0, 11.4], [7.4, 12.2, 6.2, 11.2, 6.4, 10.2], [6.4, 9.6, 6.8, 8.6, 7.0, 7.8], [7.1, 7.0, 7.0, 6.0, 7.0, 2.4],
    ].map(Node.init)

    /// The closed curve through the nodes, carried by `t`. High up the fire finds the screen's edge and spreads under it.
    private static func outline(_ n: [Node], _ t: CGAffineTransform, _ top: CGFloat) -> CGPath {
        let p = CGMutablePath()
        func y(_ q: CGPoint) -> CGPoint { under(pt(q.x, 32 - q.y).applying(t), top) }
        p.move(to: y(n[0].p))
        for i in 0..<n.count {
            let m = n[i], k = n[(i + 1) % n.count]
            p.addCurve(to: y(k.p), control1: y(m.b), control2: y(k.a))
        }
        p.closeSubpath()
        return p
    }

    private static func under(_ q: CGPoint, _ top: CGFloat) -> CGPoint {
        let free: CGFloat = 9 + top, left: CGFloat = 7.8
        guard q.y < free else { return q }
        let y = free - left * (1 - exp(-(free - q.y) / left))
        return pt(q.x - max(0, y - q.y - 1.5) * 0.45, y)
    }

    /// A lone tongue, for the flame on a blown-out head and the flecks that tear off: round below, the tip leaning.
    private static func tongue(_ foot: CGPoint, _ w: CGFloat, _ h: CGFloat, lean: CGFloat) -> CGPath {
        let p = CGMutablePath(), b = foot.y
        let tip = pt(foot.x + lean, b - h)
        p.move(to: pt(foot.x, b))
        p.addCurve(to: tip, control1: pt(foot.x - w * 1.35, b), control2: pt(foot.x - w * 0.5 + lean * 0.2, b - h * 0.55))
        p.addCurve(to: pt(foot.x, b), control1: pt(foot.x + w * 0.9 + lean * 0.5, b - h * 0.70), control2: pt(foot.x + w * 1.45, b))
        p.closeSubpath()
        return p
    }

    // MARK: light

    private static let area = CGRect(x: -24, y: -8, width: 48, height: box.height + 8)

    private func radial(_ colors: [CGColor]) -> CAGradientLayer {
        let l = CAGradientLayer()
        l.type = .radial
        l.frame = Self.area.applying(place0)
        l.colors = colors
        root.addSublayer(l)
        return l
    }

    private func unit(_ p: CGPoint) -> CGPoint { pt((p.x - Self.area.minX) / Self.area.width, (p.y - Self.area.minY) / Self.area.height) }

    private func aim(_ l: CAGradientLayer, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat) {
        l.startPoint = unit(c)
        l.endPoint = unit(pt(c.x + rx, c.y + ry))
    }

    private func pour(_ g: GradientShape, from top: CGFloat, to bottom: CGFloat, _ colors: [CGColor]) {
        g.gradient.startPoint = unit(pt(Self.area.midX, top))
        g.gradient.endPoint = unit(pt(Self.area.midX, bottom))
        g.gradient.colors = colors
    }

    // MARK: drawing

    override func draw(_ p: MascotPose, _ look: MascotLook) {
        // The shape follows `ash` evenly; its colour is fire again almost at once, and it flares up as it catches.
        let s = clamp(CGFloat(p[.sleep])), out = clamp(CGFloat(p[.ash])), ash = clamp(out * 1.7 - 0.7), heat = clamp(CGFloat(p[.tint]))
        let high = CGFloat(p[.wing]), armL = CGFloat(p[.armL]), armR = CGFloat(p[.armR])
        let joy = clamp(CGFloat(p[.joy])), sad = clamp(CGFloat(p[.sad])), wide = clamp(CGFloat(p[.wide])), m = clamp(CGFloat(p[.mouth]))
        let alive = 1 - ash
        let lagX = clamp(CGFloat(p[.lagX] - p[.x]), -6, 6), lagY = clamp(CGFloat(p[.lagY] - p[.y]), -4, 4)
        let t = body(p, pivot: pt(0, 32))
        let ground: CGFloat = 32

        // The outline: blended, then bent by its own sway and by the air when it moves.
        let sway = CGFloat(p[.tail]) * .pi / 180, curl = CGFloat(p[.curl]) * .pi / 180, reach = CGFloat(p[.reach]) + 47 * out * (1 - out) * (1 - out)
        var n = (0..<8).map { i -> Node in
            var k = Node.mix(Self.low[i], Self.high[i], high)
            let a = i < 4 ? armL : armR
            if i != 0, i != 4 { k = k.plus(Self.arms[i], minus: Self.high[i], a) }
            return Node.mix(Node.mix(k, Self.doused[i], out), Self.ember[i], s)
        }
        let lift = 1 - s * 0.8
        for i in 0..<8 {
            n[i] = n[i].map { q in
                let up = max(0, q.y - 7)
                let bend = up * up / (up + 7)
                var r = pt(q.x + (sway * bend * 1.25 + lagX * up * 0.055) * lift, q.y + (reach * min(1.3, up / 12) + lagY * up * 0.03) * lift)
                if i == 2 || i == 6 || i == 1 || i == 7 {
                    // An arm swings around its shoulder.
                    let side: CGFloat = i < 4 ? -1 : 1, amount = i < 4 ? armL : armR
                    let pivot = pt(side * 7, 9)
                    let a = curl * clamp(amount, 0.25, 1.2) * (i == 2 || i == 6 ? 1 : 0.25)
                    let d = pt(r.x - pivot.x, r.y - pivot.y)
                    r = pt(pivot.x + d.x * cos(a) + d.y * sin(a), pivot.y - d.x * sin(a) + d.y * cos(a))
                }
                return r
            }
        }
        let tip = n[4].p
        let fire = clamp(alive * 1.6)
        let outline = Self.outline(n, t, ceiling), crown = Self.under(pt(tip.x, ground - tip.y).applying(t), ceiling)
        set(outer, outline)
        set(outerRim, outline)
        outerRim.strokeColor = RGB(hex: 0xFFE2B8).mix(RGB(hex: 0xB9B0C2), ash).cg()
        outerRim.opacity = Float(lerp(lerp(0.5, 0.10, s), 0.75, ash))
        let inside = n.map { $0.map { q in pt(q.x * 0.80 + 0.2, 1.3 + q.y * lerp(0.76, 0.84, s)) } }
        set(inner, Self.outline(inside, t, ceiling))
        inner.layer.opacity = Float(fire)
        let top = crown.y
        func c(_ cold: UInt32, _ hot: UInt32, _ coal: UInt32) -> RGB { RGB(hex: cold).mix(RGB(hex: hot), heat).mix(RGB(hex: coal), s) }
        func b(_ cold: UInt32, _ hot: UInt32, _ coal: UInt32, _ dead: UInt32) -> CGColor { c(cold, hot, coal).mix(RGB(hex: dead), ash).cg() }
        pour(outer, from: lerp(top, ground - 17, ash), to: ground, [b(0xF23E1C, 0xFF4A1C, 0x5C2411, 0x6C6476), b(0xFF661B, 0xFF7A1E, 0x8C3A10, 0x4A4452), b(0xFF942A, 0xFFAA33, 0xD06A1C, 0x3A3441)])
        pour(inner, from: top + 4, to: ground - 2, [c(0xFF8E22, 0xFFA82A, 0xA2480F).cg(), c(0xFFC24C, 0xFFE27C, 0xEE8E28).cg()])

        // A nearer tongue behind the forehead, like coloured glass.
        let vh = lerp(lerp(15.6, 19.6, high) + reach * 0.5, 8.5, s), vx = -2.2 + sway * 8 + lagX * 0.5
        let v = CGMutablePath()
        func a(_ x: CGFloat, _ h: CGFloat) -> CGPoint { Self.under(pt(x, ground - h).applying(t), ceiling) }
        v.move(to: a(-5.4, 7.5))
        v.addCurve(to: a(vx, vh), control1: a(-5.6, 11.6), control2: a(vx + 0.9, vh - 3.6))
        v.addCurve(to: a(5.6, 7.5), control1: a(vx + 4.2, vh - 1.4), control2: a(5.4, 11.6))
        v.closeSubpath()
        set(veil, v)
        set(veilRim, v)
        veil.layer.opacity = Float(fire * (1 - s))
        veilRim.opacity = Float(fire * 0.55 * (1 - s))
        pour(veil, from: ground - vh, to: ground - 8, [c(0xFF7A22, 0xFF8A26, 0xB4530F).cg(0.7), c(0xFFBE48, 0xFFD462, 0xE98A24).cg(0.95)])

        // The core: where it is hottest, and where somebody lives.
        let grow = 1 + 0.05 * wide + 0.03 * high
        let cc = pt(0, ground - lerp(7.0, 4.1, s)), rx = lerp(5.9, 6.7, s) * grow, ry = lerp(6.0, 3.3, s) * grow
        let k = CGMutablePath(), peak = lerp(1.22, 1.06, s) - 0.16 * ash, off = (-0.10 + sway * 0.5) * rx
        k.move(to: pt(cc.x, cc.y + ry))
        k.addCurve(to: pt(cc.x - rx, cc.y + ry * 0.04), control1: pt(cc.x - rx * 0.60, cc.y + ry), control2: pt(cc.x - rx, cc.y + ry * 0.60))
        k.addCurve(to: pt(cc.x + off, cc.y - ry * peak), control1: pt(cc.x - rx, cc.y - ry * 0.62), control2: pt(cc.x + off - rx * 0.30, cc.y - ry * lerp(0.92, 1.0, s)))
        k.addCurve(to: pt(cc.x + rx, cc.y + ry * 0.04), control1: pt(cc.x + off + rx * 0.42, cc.y - ry * lerp(1.02, 1.04, s)), control2: pt(cc.x + rx, cc.y - ry * 0.62))
        k.addCurve(to: pt(cc.x, cc.y + ry), control1: pt(cc.x + rx, cc.y + ry * 0.60), control2: pt(cc.x + rx * 0.60, cc.y + ry))
        k.closeSubpath()
        set(core, k, t)
        set(shade, k, CGAffineTransform(translationX: cc.x, y: cc.y + 0.35).scaledBy(x: 1.10, y: 1.075).translatedBy(x: -cc.x, y: -cc.y).concatenating(t))
        shade.opacity = Float(alive * (1 - s))
        set(coreRim, k, t)
        // Alight it shines from the middle; blown out, the first new glow comes from below.
        let caught = clamp(high * 2) * clamp((ash - 0.15) * 2)
        let lit = pt(cc.x - rx * 0.16 * alive, cc.y - ry * lerp(0.08, -1.25, ash)).applying(t)
        aim(core.gradient, lit, rx * lerp(1.28, 1.7, ash), ry * lerp(1.34, 1.9, ash))
        let belly = RGB(hex: 0x5A5362).mix(RGB(hex: 0xE87A2C), caught)
        core.gradient.colors = [c(0xFFF6C4, 0xFFFDEB, 0xFFCB72).mix(belly, ash).cg(), b(0xFFD65C, 0xFFE476, 0xF5932C, 0x5B5463), b(0xFF9226, 0xFFA52E, 0x9A420F, 0x6E6678)]
        core.gradient.locations = [0, 0.5, 1]
        coreRim.strokeColor = RGB(hex: 0xFFF3C8).mix(RGB(hex: 0xC9C1CF), ash).cg(lerp(0.35, 0.22, ash) * (1 - s * 0.8))
        gloss.opacity = Float(lerp(1, 0.45 * (1 - caught), ash) * (1 - s * 0.65))
        glossLow.opacity = Float(0.5 * alive * (1 - s))
        let arc = CGMutablePath(), lowArc = CGMutablePath()
        arc.addArc(center: .zero, radius: 1, startAngle: .pi * 1.09, endAngle: .pi * 1.37, clockwise: false)
        lowArc.addArc(center: .zero, radius: 1, startAngle: .pi * 0.14, endAngle: .pi * 0.38, clockwise: false)
        let ring = CGAffineTransform(translationX: cc.x, y: cc.y).scaledBy(x: rx * 0.83, y: ry * 0.84).concatenating(t)
        set(gloss, arc, ring)
        set(glossLow, lowArc, ring)

        // Face.
        let gx = CGFloat(p[.lookX]) * 1.5 + lagX * 0.12, gy = CGFloat(p[.lookY]) * lerp(1.2, 0.3, s)
        let ey = cc.y - lerp(0.3, -0.1, s) + gy, ex = lerp(2.75, 3.5, s)
        let face = ink.mix(cream, ash)
        for (i, d) in [CGFloat(-1), 1].enumerated() {
            let open = clamp(CGFloat(p[.open] + (i == 0 ? p[.openL] : p[.openR])), 0, 1.4)
            let e = pt(cc.x + d * ex + gx, ey), big = 1 + 0.14 * wide, narrow = 1 - 0.12 * max(0, d * CGFloat(p[.lookX]))
            set(eyes[i], Self.eye(e, w: 2.9 * big * narrow, h: 4.9 * big, open: open, joy: joy, sad: sad, side: d, lid: 0.62), t)
            eyes[i].fillColor = face.cg()
            let g = open > 0.55 ? clamp((open - 0.55) * 3) * alive : 0
            set(glints[i], g > 0.02 ? Self.lights(e, g, min(1, open)) : nil, t)
        }
        let smile = CGFloat(p[.smile]), my = cc.y + lerp(3.15, 1.8, s) + gy * 0.8, mx = cc.x + gx * 1.1
        let mo = CGMutablePath()
        let laugh = joy * clamp((smile - 0.85) * 8)
        mouth.strokeColor = face.cg()
        if m > 0.08 || laugh > 0.5 {
            mouth.fillColor = face.cg()
            if laugh > 0.5, m < 0.5 {
                let w: CGFloat = 1.55
                mo.move(to: pt(mx - w, my - 0.35)); mo.addLine(to: pt(mx + w, my - 0.35))
                mo.addCurve(to: pt(mx - w, my - 0.35), control1: pt(mx + w, my + 2.2), control2: pt(mx - w, my + 2.2))
                mo.closeSubpath()
            } else {
                mo.addPath(Self.ellipse(pt(mx, my + 0.2), 0.55 + 0.75 * m, 0.35 + 1.25 * m))
            }
        } else {
            mouth.fillColor = nil
            let w = 1.15 + 0.15 * abs(smile)
            mo.move(to: pt(mx - w, my - 0.3 * smile)); mo.addQuadCurve(to: pt(mx + w, my - 0.3 * smile), control: pt(mx, my + 1.0 * smile))
        }
        mouth.lineWidth = length(mouth.fillColor == nil ? 0.95 : 0.5)
        mouth.opacity = Float(1 - s)
        set(mouth, mo, t)
        set(tongue, laugh > 0.5 && m < 0.5 ? Self.ellipse(pt(mx, my + 1.05), 0.85, 0.42) : nil, t)
        let ch = CGMutablePath()
        for d in [CGFloat(-1), 1] { ch.addPath(Self.ellipse(pt(cc.x + d * 4.2 + gx * 0.8, my - 0.9), 1.05, 0.7)) }
        set(cheeks, joy > 0.02 ? ch : nil, t)
        cheeks.opacity = Float(joy * alive * (1 - s))

        // Blown out: the first small flame that catches again, on the short tongue.
        let head = pt(n[2].p.x + 1.1, ground - n[2].p.y + 1.5)
        if caught > 0.03 {
            let h = (7.0 + reach) * caught, w = 2.1 * caught, lean = -0.9 + sway * 5 + lagX * 0.3
            set(lick, Self.tongue(head, w, h, lean: lean), t)
            set(lickHeart, Self.tongue(pt(head.x + 0.1, head.y - 0.5 * caught), w * 0.5, h * 0.5, lean: lean * 0.5), t)
            pour(lick, from: head.y - h, to: head.y, [RGB(hex: 0xFF4E1E).cg(), RGB(hex: 0xFFA02C).cg()])
        } else { lick.mask.path = nil; lickHeart.path = nil }

        drawSmoke(p, from: pt(lerp(-2.6, 3.2, ash), ground - lerp(13.5, 14.6, ash)).applying(t), strength: ash)

        // A fleck tears off the main tongue when it burns high.
        let torn = clamp((high - 0.72) * 4) * fire * (1 - s)
        let fp = pt(crown.x - 3.1 - sway * 3, max(4.4 + ceiling, crown.y + 2.4))
        set(fleck, torn > 0.05 ? Self.tongue(fp, 0.95 * torn, 3.0 * torn, lean: -0.5 + sway * 2) : nil)

        // Light on the surroundings.
        let warmth = (0.26 + 0.22 * clamp(high, 0, 1.3) + 0.34 * heat + 0.14 * s) * alive + 0.14 * caught
        let gc = pt(0, ground - lerp(9 + 4 * high, 4, s)).applying(t)
        aim(glow, gc, lerp(19, 15, s) + 2 * heat, lerp(17 + 5 * high, 10, s) + reach * 0.5)
        glow.colors = [RGB(hex: 0xFF9A3C).cg(0.75), RGB(hex: 0xF2683A).cg(0.42), RGB(hex: 0xB8407A).cg(0.13), RGB(hex: 0x5A3AA0).cg(0)]
        glow.locations = [0, 0.4, 0.72, 1]
        glow.opacity = Float(clamp(warmth))
        let near = 1 - clamp(-CGFloat(p[.y]) / 7) * 0.6
        aim(hearth, pt(CGFloat(p[.x]), ground - 0.3), lerp(10.5, 10, s) + 2 * heat, 1.5)
        hearth.colors = [RGB(hex: 0xFFD48A).cg(0.95), RGB(hex: 0xFF8A3A).cg(0.5), RGB(hex: 0xFF6A2A).cg(0)]
        hearth.opacity = Float(clamp((0.30 + 0.6 * warmth) * near * clamp(CGFloat(p[.ledge])) * (alive + 0.3 * caught)))

        drawEffects(p, tip: crown)
    }

    /// A ribbon that climbs from the head and thins out. Its wave runs once while `trail` goes from 0 to 1 and looks the same at both ends.
    private func drawSmoke(_ p: MascotPose, from q: CGPoint, strength: CGFloat) {
        let run = CGFloat(p[.trail]), puff = run > 0.001 && run < 0.999
        let seen = max(strength, puff ? min(1, run * 6) * min(1, (1 - run) * 3) * 0.8 : 0)
        guard seen > 0.03 else { smoke.mask.path = nil; return }
        let phase = run * 2 * .pi, height = min(17, q.y - 1 - ceiling) * lerp(0.65, 1, strength)
        var left: [CGPoint] = [], right: [CGPoint] = []
        let count = 12
        for i in 0...count {
            let u = CGFloat(i) / CGFloat(count)
            let x = q.x + sin(u * 5.6 - phase + 0.3) * 2.5 * u + 2.6 * u * u
            let w = (0.35 + 1.25 * sin(.pi * min(1, u * 0.80 + 0.06))) * (1 - 0.35 * u)
            left.append(pt(x - w, q.y - height * u)); right.append(pt(x + w, q.y - height * u))
        }
        let path = CGMutablePath()
        path.addPath(Self.blob(left + right.reversed(), tension: 0.9))
        set(smoke, path)
        let grey = RGB(hex: 0xA39DAE)
        pour(smoke, from: q.y - height, to: q.y, [grey.cg(0), grey.cg(0.62), grey.cg(0.85)])
        smoke.layer.opacity = Float(seen)
    }

    private func drawEffects(_ p: MascotPose, tip: CGPoint) {
        // Embers rise; when it is stroked they are hearts.
        let up = CGFloat(p[.bubble]), loving = p[.joy] > 0.4
        if up > 0.001, up < 0.999 {
            let dots = CGMutablePath(), love = CGMutablePath()
            for (x, delay, size) in [(-5.5, 0.0, 1.0), (6.2, 0.22, 0.8), (1.5, 0.42, 0.65)] as [(CGFloat, CGFloat, CGFloat)] {
                let u = clamp((up - delay) / 0.56)
                guard u > 0, u < 1 else { continue }
                let c = pt(x * (1 + 0.5 * u) + sin(u * 7 + x) * 0.9, 17 - 14 * u), r = size * sin(.pi * min(1, u * 1.02))
                if loving { love.addPath(Self.heart(c, 2.1 * max(0.01, r))) } else { dots.addPath(Self.ellipse(c, 0.95 * r, 1.15 * r)) }
            }
            set(embers, dots)
            set(hearts, love)
        } else { embers.path = nil; hearts.path = nil }

        // The burst of joy: sparks fly off in arcs.
        let sp = CGFloat(p[.spark]), toss = CGFloat(p[.flap])
        let k = CGMutablePath()
        if sp > 0.001, sp < 0.999 {
            for (i, (a, v, r)) in [(-2.75, 15.5, 1.5), (-2.30, 16.5, 2.4), (-1.86, 14.5, 1.3), (-1.22, 15.0, 1.4), (-0.80, 16.5, 2.4), (-0.36, 15.5, 1.5)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat, CGFloat)]> {
                let u = clamp(sp * 1.25 - CGFloat(i % 3) * 0.08)
                guard u > 0, u < 1 else { continue }
                let out = 1 - pow(1 - u, 2.4)
                let c = pt(clamp(cos(a) * v * (0.45 + 0.62 * out), -17, 17), max(3.6 + ceiling, 20 + sin(a) * v * (0.4 + 0.75 * out) + 7 * u * u))
                let size = r * sin(.pi * min(1, u * 0.96 + 0.04))
                if i % 3 == 1 { k.addPath(Self.star(c, max(0.01, size))) } else { k.addPath(Self.ellipse(c, size * 0.6, size * 0.6)) }
            }
        }
        // The spark it plays with.
        if toss > 0.6 {
            let c = pt(tip.x + sin(toss * 0.35) * 1.4, max(3.8 + ceiling, tip.y - toss)), r = min(1.5, toss * 0.5)
            k.addPath(Self.star(c, r * 1.7), transform: .identity)
        }
        set(sparks, k.isEmpty ? nil : k)
        drawZ(zs, CGFloat(p[.zz]), from: pt(6, 20), drift: pt(5, -13))
    }

    /// A big light and a small one across from it, as in every eye of the cast.
    private static func lights(_ e: CGPoint, _ g: CGFloat, _ open: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.addPath(ellipse(pt(e.x - 0.4, e.y - 1.15 * open), 0.66 * g, 0.74 * g))
        p.addPath(ellipse(pt(e.x + 0.46, e.y + 1.2 * open), 0.36 * g, 0.36 * g))
        return p
    }
}
