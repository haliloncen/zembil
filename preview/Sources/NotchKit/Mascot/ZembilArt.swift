import AppKit

/// Zembil: a woven basket let down on a rope, with two eyes looking over its rim. The app is named after it.
///
/// The rope is what carries it. It comes from above the drawing and is always as long as needed, so wherever the island puts the
/// basket (in the ear, in a card), it hangs from the top edge of the screen. The basket hangs on the rope by its handle and swings
/// a little later than the rope does; the eyes slide in the basket a little later than that.
final class ZembilArt: MascotArt {
    /// Half width of the rim, depth of the bowl, height of the handle, in points of the ear.
    nonisolated static let width: CGFloat = 11.2, depth: CGFloat = 10.3, arch: CGFloat = 9.2
    /// Where the knot hangs when nothing is let out or pulled in.
    nonisolated static let rest: CGFloat = 8.0
    private static let eye: CGFloat = 4.0
    /// The approved drawing is 18.2 pt wide; its measures times this are ours.
    nonisolated private static let k: CGFloat = width / 9.1
    /// Twists of the plait in one turn around the basket.
    private static let plaits = 15

    /// Where everything hangs for one pose. Pure, so the limits below the edge can be tested.
    struct Hang: Equatable {
        /// Knot, middle of the rim, tilt of the basket in radians.
        var knot: CGPoint, rim: CGPoint, tilt: CGFloat
        var sx: CGFloat, sy: CGFloat
        /// Half width, depth and half opening of the bowl, with the basket's mouth as open as it is.
        var w: CGFloat, h: CGFloat, ry: CGFloat
        var slip: CGFloat
        var basket: CGAffineTransform {
            CGAffineTransform(translationX: rim.x, y: rim.y).rotated(by: tilt).scaledBy(x: sx, y: sy)
        }
        /// Lowest point of the bowl, its outline included.
        var bottom: CGFloat {
            (0...12).map { i in
                let a = CGFloat(i) / 12 * .pi
                return pt(cos(a) * w * 0.96, sin(a) * h).applying(basket).y
            }.max()! + 0.5
        }
    }

    // MARK: layers

    private var halo = CAGradientLayer()
    private var lit = CAGradientLayer()
    private var under: [CAShapeLayer] = []
    private var rope: CAShapeLayer!
    private var twist: CAShapeLayer!
    private var inside: CAShapeLayer!
    private var backRim: CAShapeLayer!
    private var strapLow: CAShapeLayer!
    private var strap: CAShapeLayer!
    private var strapLight: CAShapeLayer!
    private var knotLow: CAShapeLayer!
    private var knot: CAShapeLayer!
    private var note: CAShapeLayer!
    private var noteInk: CAShapeLayer!
    private var star: CAShapeLayer!
    private var leek: CAShapeLayer!
    private var leaves: [CAShapeLayer] = []
    private var loaf: CAShapeLayer!
    private var crust: CAShapeLayer!
    private var cuts: CAShapeLayer!
    private var bowl: GradientShape!
    private var plaitLight: CAShapeLayer!
    private var plait: CAShapeLayer!
    private var rimShade: CAShapeLayer!
    private var low: CAShapeLayer!
    private var rimLow: CAShapeLayer!
    private var rim: CAShapeLayer!
    private var light: CAShapeLayer!
    private var zs: CAShapeLayer!
    private var sparks: CAShapeLayer!
    private var hearts: CAShapeLayer!
    private var eyes: [Eye] = []

    /// One eyeball. A group of its own, because on a turn one eye passes in front of the other.
    private struct Eye {
        let group = CALayer()
        var white, shade, pupil, iris, glint, lid, line: CAShapeLayer
    }

    private static let straw = [RGB(hex: 0xFFD886), RGB(hex: 0xF8AE3F), RGB(hex: 0xD5731A)]
    private let cream = RGB(hex: 0xFFF1D6), strapColor = RGB(hex: 0xFFD27C), strapEdge = RGB(hex: 0xC8771C), rimColor = RGB(hex: 0xFFE7B2), rimEdge = RGB(hex: 0xD88A2B)
    private let lidColor = RGB(hex: 0xFFC765), bark = RGB(hex: 0x4A1F04), weave = RGB(hex: 0x9C4B0B), ink = RGB(hex: 0x0B191D)
    private let teal = RGB(hex: 0x4FE6D8), tealInk = RGB(hex: 0x06343A)

    override func build() {
        for (g, stops) in [(halo, [0.85, 0.5, 0.14, 0]), (lit, [0.95, 0.6, 0.2, 0])] as [(CAGradientLayer, [CGFloat])] {
            g.type = .radial
            g.startPoint = CGPoint(x: 0.5, y: 0.5)
            g.endPoint = CGPoint(x: 1, y: 1)
            g.colors = [RGB(hex: 0xC9FFF7).cg(stops[0]), teal.cg(stops[1]), RGB(hex: 0x2FC9C0).cg(stops[2]), RGB(hex: 0x2FC9C0).cg(stops[3])]
            g.locations = [0, 0.36, 0.72, 1]
            g.opacity = 0
        }
        root.addSublayer(halo)
        under = [(3.4, 0.07), (2.2, 0.10), (1.2, 0.16)].map { shape(nil, stroke: RGB(hex: 0x140803), $0.1, width: $0.0) }
        rope = shape(nil, stroke: cream, width: 1.75)
        rope.lineCap = .butt
        twist = shape(nil, stroke: RGB(hex: 0xC58438), width: 0.62)
        inside = shape(RGB(hex: 0x5E2C08))
        root.addSublayer(lit)
        backRim = shape(nil, stroke: RGB(hex: 0xDE9A40), width: 1.15)
        strapLow = shape(nil, stroke: strapEdge, width: 2.3)
        strap = shape(nil, stroke: strapColor, width: 1.75)
        strapLight = shape(nil, stroke: RGB(hex: 0xFFF6DE), 0.9, width: 0.5)
        knotLow = shape(strapEdge)
        knot = shape(RGB(hex: 0xFFE0A0))
        leek = shape(nil, stroke: RGB(hex: 0xF3F8DC), width: 2.5)
        leaves = [0x2C9A48, 0x43B954, 0x7ADB63].map { shape(RGB(hex: $0), stroke: RGB(hex: 0x14592C), 0.55, width: 0.4) }
        loaf = shape(RGB(hex: 0xB8662A), stroke: RGB(hex: 0x6B3410), width: 0.6)
        crust = shape(nil, stroke: RGB(hex: 0xEBA85A), 0.9, width: 1.0)
        cuts = shape(nil, stroke: RGB(hex: 0xFFE9C0), width: 1.45)
        note = shape(teal)
        noteInk = shape(nil, stroke: tealInk, width: 1.5)
        star = shape(RGB(hex: 0xEBFFFC), stroke: RGB(hex: 0x35D3C8), width: 0.62)
        eyes = (0..<2).map { _ in
            let g = CALayer()
            root.addSublayer(g)
            let e = Eye(white: shape(RGB(1, 1, 1), in: g), shade: shape(RGB(hex: 0xB4CCC8), 0.85, in: g), pupil: shape(ink, in: g), iris: shape(RGB(hex: 0x1FA5A6), 0.75, in: g),
                        glint: shape(RGB(1, 1, 1), in: g), lid: shape(lidColor, in: g), line: shape(nil, stroke: bark, width: 1.3, in: g))
            return e
        }
        bowl = gradientShape(CGRect(x: -18, y: 0, width: 36, height: 34), Self.straw)
        // The weave lies inside the bowl's own outline, so no straw ever sticks out of it.
        let skin = CALayer()
        skin.frame = bowl.mask.frame
        bowl.gradient.addSublayer(skin)
        plaitLight = shape(nil, stroke: RGB(hex: 0xFFEDBB), 0.62, width: 0.62, in: skin)
        plait = shape(nil, stroke: weave, 0.58, width: 0.85, in: skin)
        rimShade = shape(nil, stroke: RGB(hex: 0x7A3706), 0.36, width: 1.5, in: skin)
        low = shape(nil, stroke: RGB(hex: 0xFFF3CF), 0.6, width: 0.55, in: skin)
        rimLow = shape(nil, stroke: rimEdge, width: 2.5)
        rim = shape(nil, stroke: rimColor, width: 2.0)
        light = shape(nil, stroke: RGB(1, 1, 1), 0.95, width: 0.55)
        zs = shape(nil, stroke: RGB(hex: 0xFFE7B2), width: 1.15)
        sparks = shape(RGB(hex: 0x9FF5EC))
        hearts = shape(RGB(hex: 0xFF7A70))
    }

    // MARK: hanging

    /// How far below 0 the mouth may close: at home only a little, as it always did; out playing it pinches shut like a lid.
    nonisolated static let shut: CGFloat = -0.15, lid: CGFloat = -0.6

    nonisolated static func hang(_ p: MascotPose, _ look: MascotLook, closes: CGFloat = shut) -> Hang {
        let open = clamp(CGFloat(p[.mouth]), closes, 1.25), slip = CGFloat(p[.slip])
        let w = width + 1.3 * open, h = depth - 0.8 * open, ry = 1.75 + 1.75 * open
        // Rope that runs stretches the basket, rope that stops squashes it.
        let pull = clamp(CGFloat(p[.reach] - p[.heave]) * 0.045, -0.12, 0.12)
        let q = clamp(CGFloat(p[.squash]) + pull, -0.30, 0.30)
        let sy = 1 + q, sx = 1 - q * 0.72

        // The lowest point stays inside the room there is; the rope gives way softly.
        let limit = 32 + look.overhang * clamp(CGFloat(p[.ledge])) + 7 * clamp(CGFloat(p[.room]))
        let deepest = limit - 0.6 - (arch + h) * max(1, sy)
        var length = rest + CGFloat(p[.reach] + p[.y])
        if length > deepest - 1.4 { length = deepest - 1.4 * exp(-(length - deepest + 1.4) / 1.4) }

        // A pendulum that turns above the edge; in a card the rope is longer.
        let above = lerp(18, 7, clamp(CGFloat(p[.ledge])))
        let swing = CGFloat(p[.swing]) * .pi / 180
        let knot = pt(CGFloat(p[.x]) - sin(swing) * (length + above), cos(swing) * (length + above) - above)
        var tilt = (CGFloat(p[.tip]) + CGFloat(p[.rot])) * .pi / 180
        var rim = pt(knot.x - sin(tilt) * arch * sy, knot.y + cos(tilt) * arch * sy)
        if abs(slip) > 0.001 {
            // One end of the handle holds: the basket turns around it.
            let hanging = (31 + CGFloat(p[.tip])) * .pi / 180
            let held = pt(knot.x - 5.6 * k, knot.y + 4.3 * k)
            rim = mix(rim, pt(held.x + cos(hanging) * w * sx, held.y + sin(hanging) * w * sx), slip)
            tilt = lerp(tilt, hanging, slip)
        }
        var g = Hang(knot: knot, rim: rim, tilt: tilt, sx: sx, sy: sy, w: w, h: h, ry: ry, slip: slip)
        // Tilted or at the end of a swing it may be a little deeper than the rope allows for.
        let over = max(0, g.bottom - limit)
        g.knot.y -= over
        g.rim.y -= over
        return g
    }

    /// Out of its ear: the basket hangs from `knot` at `tilt` (radians), the pose gives its mouth (shut like a lid, if it
    /// wants) and its squash.
    nonisolated static func hang(_ p: MascotPose, knot: CGPoint, tilt: CGFloat) -> Hang {
        var g = hang(p.with([.reach: 0, .y: 0, .x: 0, .swing: 0, .rot: 0, .slip: 0]), MascotLook(), closes: lid)
        g.knot = knot
        g.tilt = tilt
        g.rim = pt(knot.x - sin(tilt) * arch * g.sy, knot.y + cos(tilt) * arch * g.sy)
        g.slip = 0
        return g
    }

    // MARK: drawing

    private var lastHang: Hang?
    private var lastLook: (yaw: CGFloat, red: CGFloat, ledge: CGFloat, roped: Bool) = (9, 9, 9, true)

    override func draw(_ p: MascotPose, _ look: MascotLook) { draw(p, look, Self.hang(p, look)) }

    /// `roped` false: somebody else draws the rope (the basket is out on a long one).
    func draw(_ p: MascotPose, _ look: MascotLook, _ g: Hang, roped: Bool = true) {
        // Once around with a small run-up and a small overshoot; `nod` holds it turned; a glance turns it a little as well.
        let turn = Self.eased(clamp(CGFloat(p[.turn]))) * 2 * .pi + CGFloat(p[.nod]) * .pi / 180
        let yaw = turn + CGFloat(p[.lookX]) * 0.16 * cos(turn)
        let red = clamp(CGFloat(p[.sad])) * clamp(CGFloat(p[.tint]))
        let state = (yaw: yaw, red: red, ledge: CGFloat(p[.ledge]), roped: roped)
        // A blink moves only the lids: rope, handle and weave stay as they are and cost nothing.
        if g != lastHang || state != lastLook {
            drawBasket(g, yaw: yaw, red: red, loose: CGFloat(p[.flap]), ledge: state.ledge, roped: roped)
            lastHang = g
            lastLook = state
        }
        drawGoods(p, g)
        drawHeld(p, g)
        drawEyes(p, g, turn: turn, yaw: yaw)

        let head = pt(g.rim.x, g.rim.y - 3)
        drawZ(zs, CGFloat(p[.zz]), from: pt(head.x + 9.6, head.y + 2.5), drift: pt(4.5, -9))
        drawSparks(sparks, CGFloat(p[.spark]), around: head, rx: 14.5, ry: 12)
        let b = CGFloat(p[.bubble])
        if b > 0.001, b < 0.999 {
            let s = sin(.pi * min(1, b * 1.6) / 2)
            set(hearts, Self.heart(pt(head.x + 10.5 + sin(b * 6) * 0.9, head.y + 1 - 10 * b), 2.2 * s))
            hearts.opacity = Float(min(1, (1 - b) * 3))
        } else if hearts.path != nil { hearts.path = nil }
    }

    private static func eased(_ t: CGFloat) -> CGFloat {
        guard t > 0, t < 1 else { return 0 }
        let c: CGFloat = 1.1 * 1.4
        let u = 2 * t
        return u < 1 ? u * u * ((c + 1) * u - c) / 2 : ((u - 2) * (u - 2) * ((c + 1) * (u - 2) + c) + 2) / 2
    }

    /// The front half of the rim's ellipse from the right end to the left one, or the back half the other way round.
    private static func arc(_ w: CGFloat, _ ry: CGFloat, front: Bool, dy: CGFloat = 0, from: CGFloat = 0, to: CGFloat = 1) -> CGPath {
        let p = CGMutablePath()
        let a = front ? from * .pi : .pi + from * .pi, b = front ? to * .pi : .pi + to * .pi
        p.addArc(center: .zero, radius: 1, startAngle: a, endAngle: b, clockwise: false, transform: CGAffineTransform(translationX: 0, y: dy).scaledBy(x: w, y: ry))
        return p
    }

    private func drawBasket(_ g: Hang, yaw: CGFloat, red: CGFloat, loose: CGFloat, ledge: CGFloat, roped: Bool) {
        let t = g.basket, w = g.w, h = g.h, ry = g.ry, K = g.knot, s = Self.k
        let c = cos(g.tilt), n = sin(g.tilt)

        // Rope: straight from the pivot to the knot, plumb above it. The twist is fixed to the rope, so one sees it run.
        let pivot = pt(K.x * 0.12, -lerp(18, 7, clamp(ledge)))
        let top: CGFloat = -30
        let r = CGMutablePath()
        r.move(to: K)
        r.addQuadCurve(to: pivot, control: mix(pt(K.x * 0.5, lerp(K.y, pivot.y, 0.5)), K, 0.1))
        r.addLine(to: pt(pivot.x, top))
        set(rope, roped ? r : nil)
        let tw = CGMutablePath()
        let run = max(0.1, hypot(K.x - pivot.x, K.y - pivot.y))
        var d: CGFloat = 2.6
        while K.y - d > -2 - 24 * (1 - clamp(ledge)) {
            let m = d < run ? mix(K, pivot, d / run) : pt(pivot.x, pivot.y - (d - run))
            tw.move(to: pt(m.x - 0.86, m.y + 0.52))
            tw.addQuadCurve(to: pt(m.x + 0.86, m.y - 0.52), control: pt(m.x + 0.30, m.y + 0.34))
            d += 2.0
        }
        set(twist, roped ? tw : nil)

        // Inside of the basket.
        let hole = CGMutablePath()
        hole.addEllipse(in: CGRect(x: -w, y: -ry, width: 2 * w, height: 2 * ry))
        set(inside, hole, t)
        set(backRim, Self.arc(w, ry, front: false), t)

        // Handle. Both ends sit on the rim's ellipse, so it gets narrow on a turn.
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { pt(x, y).applying(t) }
        let cy = cos(yaw), front = sin(yaw) * ry
        let pull = clamp(g.slip)
        let l0 = at(-(w - 0.5) * cy, front), r0n = at((w - 0.5) * cy, -front)
        var l1 = at(-(w + 0.2) * cy, front - Self.arch * 0.72)
        let r1n = at((w + 0.2) * cy, -front - Self.arch * 0.72)
        let half = 5.0 * s * cy
        let lk = pt(K.x - half * c * (1 - pull * 0.55), K.y - half * n * (1 - pull) + pull * 1.2 * s)
        if pull > 0 { l1 = mix(l1, pt(lerp(K.x, l0.x, 0.8), lerp(K.y, l0.y, 0.45)), pull) }
        // The freed end keeps its bow and springs up beside the basket.
        let a = loose * .pi / 180 * pull
        func free(_ radius: CGFloat, _ angle: CGFloat) -> CGPoint { pt(K.x + radius * s * cos(angle), K.y + radius * s * sin(angle)) }
        let r0 = mix(r0n, free(9.6, 0.62 + a), pull), r1 = mix(r1n, free(9.4, 0.16 + a), pull), rk = mix(pt(K.x + half * c, K.y + half * n), free(4.6, -0.02 + a * 0.4), pull)
        let st = CGMutablePath()
        st.move(to: l0); st.addCurve(to: K, control1: l1, control2: lk)
        st.move(to: r0); st.addCurve(to: K, control1: r1, control2: rk)
        set(strapLow, st)
        set(strap, st)
        let sl = CGMutablePath()
        func on(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint, _ u: CGFloat) -> CGPoint { mix(mix(mix(a, b, u), mix(b, c, u), u), mix(mix(b, c, u), mix(c, d, u), u), u) }
        sl.addPath(Self.line(stride(from: CGFloat(0.22), through: 0.74, by: 0.13).map { u in
            let q = on(l0, l1, lk, K, u)
            return pt(q.x - 0.34 * cy, q.y - 0.30)
        }))
        set(strapLight, sl)
        let kt = CGAffineTransform(translationX: K.x, y: K.y).rotated(by: g.tilt * 0.5 * (1 - pull))
        set(knotLow, Self.rounded(CGRect(x: -2.35, y: -1.45, width: 4.7, height: 3.3), 1.5), kt)
        set(knot, Self.rounded(CGRect(x: -2.15, y: -1.55, width: 4.3, height: 2.95), 1.4), kt)

        // Bowl.
        let b = CGMutablePath()
        b.move(to: pt(-w, 0))
        b.addCurve(to: pt(0, h), control1: pt(-w * 0.985, h * 0.66), control2: pt(-w * 0.6, h))
        b.addCurve(to: pt(w, 0), control1: pt(w * 0.6, h), control2: pt(w * 0.985, h * 0.66))
        b.addPath(Self.arc(w, ry, front: true))
        b.closeSubpath()
        set(bowl, b, t)
        aim(bowl, from: at(-w * 0.42, 0), to: at(w * 0.52, h))
        let shadow = CGMutablePath()
        shadow.addPath(b)
        shadow.addPath(Self.arc(w, ry, front: true))
        // It falls straight down, however the basket hangs.
        for u in under { set(u, shadow, t.concatenating(CGAffineTransform(translationX: 0, y: 0.45))) }

        // Plait: two bands of straw laid around the bowl, seen in perspective, turning with it.
        func skin(_ angle: CGFloat, _ v: CGFloat) -> CGPoint {
            pt(w * 0.95 * sin(angle) * sqrt(max(0, 1 - pow(v / 1.05, 2.6))), v * h + ry * cos(angle) * (1 - 0.8 * v))
        }
        let dark = CGMutablePath(), bright = CGMutablePath()
        let step = 2 * CGFloat.pi / CGFloat(Self.plaits)
        for i in 0..<Self.plaits {
            let a0 = remainder(CGFloat(i) * step + yaw, 2 * .pi)
            for (band, (v0, v1, v2)) in [(CGFloat(0.20), CGFloat(0.40), CGFloat(0.60)), (0.66, 0.78, 0.90)].enumerated() {
                let a = a0 + (band == 1 ? step * 0.5 : 0)
                guard abs(a) < 1.32 else { continue }
                dark.move(to: skin(a - 0.12, v0)); dark.addLine(to: skin(a + 0.15, v1)); dark.addLine(to: skin(a - 0.12, v2))
                if band == 0 {
                    bright.move(to: skin(a + 0.08, v0 + 0.03)); bright.addLine(to: skin(a + 0.33, v1))
                }
            }
        }
        set(plait, dark, t)
        set(plaitLight, bright, t)
        set(rimShade, Self.arc(w - 0.7, ry, front: true, dy: 1.35), t)
        let lo = CGMutablePath()
        lo.move(to: pt(-w * 0.76, h * 0.62)); lo.addQuadCurve(to: pt(-w * 0.06, h * 0.955), control: pt(-w * 0.56, h * 0.93))
        set(low, lo, t)

        // Rim, red when something went wrong.
        let edge = Self.arc(w - 0.2, ry, front: true)
        set(rimLow, Self.arc(w - 0.2, ry, front: true, dy: 0.28), t)
        set(rim, edge, t)
        rim.strokeColor = rimColor.mix(RGB(hex: 0xFF5C4A), red).cg()
        rimLow.strokeColor = rimEdge.mix(RGB(hex: 0xB32A1C), red).cg()
        let hi = CGMutablePath()
        hi.addPath(Self.arc(w - 0.5, ry, front: true, dy: -0.42, from: 0.56, to: 0.93), transform: t)
        hi.move(to: pt(-0.95, -0.72).applying(kt)); hi.addLine(to: pt(0.55, -0.72).applying(kt))
        set(light, hi)
    }

    /// Lets a gradient run between two points of the drawing; the layer itself stays where it is.
    private func aim(_ s: GradientShape, from a: CGPoint, to b: CGPoint) {
        let f = s.gradient.frame
        func unit(_ q: CGPoint) -> CGPoint { let r = q.applying(place0); return CGPoint(x: (r.x - f.minX) / f.width, y: (r.y - f.minY) / f.height) }
        s.gradient.startPoint = unit(a)
        s.gradient.endPoint = unit(b)
    }

    /// What it was sent for, the old way: a loaf and the green of a leek look out over the rim while it is at work.
    private func drawGoods(_ p: MascotPose, _ g: Hang) {
        let n = clamp(CGFloat(p[.goods]), 0, 1.25)
        guard n > 0.02 else {
            if loaf.path != nil { for l in [leek!, loaf!, crust!, cuts!] + leaves { l.path = nil } }
            return
        }
        // Lighter than the basket: it flies up when the rope stops and leans after every swing.
        let jump = clamp(CGFloat(p[.reach] - p[.heave]) * 0.34, -1.6, 2.6), lean = clamp(CGFloat(p[.tip] - p[.slosh]) * 0.7, -7, 7)
        let size = lerp(0.45, 1, n)
        func at(_ x: CGFloat, _ turn: CGFloat, _ lift: CGFloat) -> CGAffineTransform {
            CGAffineTransform(translationX: lerp(3.5, x, n), y: lerp(6.5, 2.5, n) - jump * lift).rotated(by: (turn + lean * lift) * .pi / 180).scaledBy(x: size, y: size).concatenating(g.basket)
        }
        let green = at(8.3, 17, 1.2)
        set(leek, Self.line([pt(0, 2), pt(0, -7)]), green)
        // Three blades: back, outer, front.
        let blades: [(CGPoint, CGPoint, CGPoint)] = [(pt(-0.6, -15.8), pt(-2.3, -10.5), pt(0.9, -10.0)), (pt(5.8, -12.4), pt(1.4, -12.0), pt(3.3, -8.2)), (pt(2.3, -16.2), pt(-0.6, -11.6), pt(2.9, -11.0))]
        for (l, b) in zip(leaves, blades) {
            let q = CGMutablePath()
            q.move(to: pt(-1.25, -5.2))
            q.addQuadCurve(to: b.0, control: b.1)
            q.addQuadCurve(to: pt(1.25, -5.2), control: b.2)
            q.closeSubpath()
            set(l, q, green)
        }
        let bread = at(6.1, 13, 1)
        let q = CGMutablePath()
        q.move(to: pt(-2.7, 3))
        q.addCurve(to: pt(0, -13.2), control1: pt(-3.3, -4.5), control2: pt(-2.7, -13.2))
        q.addCurve(to: pt(2.7, 3), control1: pt(2.7, -13.2), control2: pt(3.3, -4.5))
        q.closeSubpath()
        set(loaf, q, bread)
        set(crust, Self.line([pt(-1.75, -8.6), pt(-2.05, -5), pt(-2.0, -1)]), bread)
        let c = CGMutablePath()
        for y in [CGFloat(-9.6), -6.5, -3.4] { c.move(to: pt(-0.9, y + 0.75)); c.addLine(to: pt(1.25, y - 0.75)) }
        set(cuts, c, bread)
    }

    /// The note that asks, the shining thing it brought and the light that comes with it.
    private func drawHeld(_ p: MascotPose, _ g: Hang) {
        let t = g.basket, s = Self.k
        let n = clamp(CGFloat(p[.note]), 0, 1.25)
        if n > 0.02 {
            let at = CGAffineTransform(translationX: lerp(2.0, 7.4, n), y: lerp(8, -2.3, n)).rotated(by: (8 + CGFloat(p[.flap])) * min(1, n) * .pi / 180)
                .scaledBy(x: lerp(0.5, 1, n) * s, y: lerp(0.5, 1, n) * s).concatenating(t)
            set(note, Self.rounded(CGRect(x: -2.8, y: -8, width: 5.8, height: 9.6), 1.1), at)
            let k = CGMutablePath()
            k.move(to: pt(-0.75, -6.2)); k.addLine(to: pt(1.05, -4.6)); k.addLine(to: pt(-0.75, -3.0))
            set(noteInk, k, at)
        } else if note.path != nil { note.path = nil; noteInk.path = nil }

        let o = clamp(CGFloat(p[.gift]), 0, 1.3)
        if o > 0.02 {
            let c = pt(7.9, lerp(5, -3.3, o))
            let size = 5.5 * min(o, 1.2)
            let turned = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: (1 - o) * .pi / 2).scaledBy(x: size, y: size)
            let q = CGMutablePath()
            q.move(to: pt(0, -1))
            for i in 1...4 {
                let a0 = CGFloat(i - 1) * .pi / 2 - .pi / 2, a1 = CGFloat(i) * .pi / 2 - .pi / 2, m = (a0 + a1) / 2
                q.addCurve(to: pt(cos(a1), sin(a1)), control1: pt(cos(m - 0.42) * 0.36, sin(m - 0.42) * 0.36), control2: pt(cos(m + 0.42) * 0.36, sin(m + 0.42) * 0.36))
            }
            q.closeSubpath()
            set(star, q, turned.concatenating(t))
            let glow = pt(7.9, -3).applying(t).applying(place0)
            place(halo, glow, length(15), length(15))
            let inner = pt(0, 0.2).applying(t).applying(place0)
            place(lit, inner, length(g.w * 0.94), length(g.ry * 1.05), rotated: g.tilt)
            halo.opacity = Float(min(1, o) * 0.85)
            lit.opacity = Float(min(1, o))
        } else if star.path != nil {
            star.path = nil
            halo.opacity = 0
            lit.opacity = 0
        }
    }

    private func place(_ l: CALayer, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, rotated a: CGFloat = 0) {
        l.bounds = CGRect(x: 0, y: 0, width: 2 * rx, height: 2 * rx)
        l.position = c
        l.setAffineTransform(CGAffineTransform(rotationAngle: a).scaledBy(x: 1, y: ry / rx))
    }

    private func drawEyes(_ p: MascotPose, _ g: Hang, turn: CGFloat, yaw: CGFloat) {
        let t = g.basket, r = Self.eye, s = CGFloat(p[.sleep])
        let joy = clamp(CGFloat(p[.joy])), sad = clamp(CGFloat(p[.sad])), wide = CGFloat(p[.wide])
        // They slide after the basket and fly up when it drops.
        let late = clamp(CGFloat(p[.tip] - p[.slosh]) * 0.10, -1.5, 1.5)
        let lift = clamp(CGFloat(p[.reach] - p[.heave]) * 0.30, -1.8, 2.2)
        let side = CGFloat(p[.side]) + late + clamp(g.slip) * 1.3
        let height = 2.35 + CGFloat(p[.rise]) + lift - s * 2.5 - clamp(g.slip) * 0.6
        let apart: CGFloat = 0.60, radius = 4.25 / sin(apart)
        let pupil = 2.25 * (1 + 0.07 * min(1, wide) - 0.32 * clamp(wide - 1))

        for (i, d) in [CGFloat(-1), 1].enumerated() {
            let e = eyes[i]
            let around = yaw + d * apart, near = cos(around)
            let c = pt(radius * sin(around) + side, -height + (near - cos(apart)) * 1.5)
            e.group.zPosition = 0
            let open = clamp(CGFloat(p[.open] + (i == 0 ? p[.openL] : p[.openR])), 0, 1.3)
            let up = open > 1 ? 0.13 - (open - 1) * 0.9 - min(1, wide) * 0.12 : lerp(1.02, 0.13 - min(1, wide) * 0.12, open)
            let shut = clamp((up - 0.80) / 0.2)
            // Heavy lids hang down at the outer corners, or it would look cross instead of sleepy.
            let tired = clamp((1 - open) * 2.4) * (1 - joy)
            let slant = (d * (sad * 0.95 - 0.14 * (1 - min(1, wide)) * (1 - tired) + 0.42 * tired) * 26 - clamp(g.slip) * 14) * .pi / 180 * (1 - shut)
            // How much of the ball's back one sees: its back is straw, like the lids.
            let away = abs(turn) > 0.02 && abs(turn - 2 * .pi) > 0.02 ? cos(around) : 1

            let closed = shut > 0.99
            set(e.white, closed ? nil : Self.ellipse(c, r, r), t)
            let lid = CGMutablePath()
            Self.addLid(lid, c, r + 0.1, up, slant)
            if away < 0.985 { Self.addBack(lid, c, r + 0.1, away, sin(around) >= 0 ? 1 : -1) }
            set(e.lid, lid.isEmpty ? nil : lid, t)
            let shade = CGMutablePath()
            if !closed, away > 0.4 { Self.addLid(shade, c, r, up + 0.085, slant) }
            set(e.shade, shade.isEmpty ? nil : shade, t)

            // Pupil: on the ball, so it gets narrow towards its edge.
            let facing = max(0, away)
            if closed || facing < 0.12 {
                e.pupil.path = nil; e.iris.path = nil; e.glint.path = nil
            } else {
                var look = pt(CGFloat(p[.lookX]) * 1.55, CGFloat(p[.lookY]) * 1.45)
                let far = hypot(look.x, look.y), most = r - pupil - 0.12
                if far > most { look = pt(look.x / far * most, look.y / far * most) }
                let px = pupil * facing
                if away < 0.985 { look.x = lerp(look.x, (r - px - 0.12) * (sin(around) >= 0 ? 1 : -1), 1 - facing) }
                let q = pt(c.x + look.x, c.y + look.y)
                set(e.pupil, Self.ellipse(q, px, pupil), t)
                set(e.iris, Self.ellipse(pt(q.x, q.y + pupil * 0.62), px * 0.56, pupil * 0.27), t)
                let gl = CGMutablePath()
                // The light in the eye stays whole under a heavy lid.
                let bright = max(q.y - pupil * 0.38, c.y + Self.lidEdge(0, r, min(up, 0.62)) + 1.35)
                // Nearly shut, it would only be a white spot over the pupil.
                if up < 0.58 { gl.addPath(Self.ellipse(pt(q.x - px * 0.36, bright), 0.84 * facing, 0.84)) }
                gl.addPath(Self.ellipse(pt(q.x + px * 0.42, q.y + pupil * 0.34), 0.34 * facing, 0.34))
                set(e.glint, gl, t)
            }
            if shut > 0.01, away > 0.3 {
                // Asleep the line lies high on the lid, so that it stays over the rim.
                let y = c.y - s * 1.2, w = 2.7 * away, a = lerp(0.35, 1.15, joy), b = lerp(2.0, -2.9, joy)
                let l = CGMutablePath()
                l.move(to: pt(c.x - w, y + a)); l.addQuadCurve(to: pt(c.x + w, y + a), control: pt(c.x, y + b))
                set(e.line, l, t)
                e.line.opacity = Float(shut)
                e.line.lineWidth = length(1.3)
            } else if up > 0.34, away > 0.95 {
                // Half shut, the lid needs an edge to be read at the size of a menu bar.
                let w = max(0.5, Self.lidWidth(r, up) - 0.45), l = CGMutablePath()
                l.move(to: pt(-w, Self.lidEdge(-w, r, up)))
                l.addQuadCurve(to: pt(w, Self.lidEdge(w, r, up)), control: pt(0, 2 * Self.lidEdge(0, r, up) - Self.lidEdge(w, r, up)))
                set(e.line, l, CGAffineTransform(rotationAngle: slant).concatenating(CGAffineTransform(translationX: c.x, y: c.y)).concatenating(t))
                e.line.opacity = Float(clamp((up - 0.32) / 0.06))
                e.line.lineWidth = length(0.85)
            } else { e.line.path = nil }
        }
        let swap = sin(yaw) < -0.01 && cos(yaw) < 0.8 || sin(yaw) > 0.01 && cos(yaw) < 0.8
        if swap {
            // The nearer eye goes in front.
            let l = cos(yaw - apart), r = cos(yaw + apart)
            eyes[0].group.zPosition = l > r ? 0.1 : 0
            eyes[1].group.zPosition = r > l ? 0.1 : 0
        }
    }

    /// Height of the lid's edge over the ball at `x`: it follows the ball, less and less as it comes down.
    private static func lidEdge(_ x: CGFloat, _ r: CGFloat, _ up: CGFloat) -> CGFloat {
        let bow = lerp(1.55, 0.85, clamp((up - 0.12) / 0.45)), u = x / r
        return lerp(-r - 0.2, r * 1.2, up) + bow * u * u - bow * 0.3
    }

    /// Half the length of that edge inside the ball.
    private static func lidWidth(_ r: CGFloat, _ up: CGFloat) -> CGFloat {
        var w = r
        while w > 0.4, hypot(w, lidEdge(w, r, up)) > r - 0.1 { w -= 0.1 }
        return w
    }

    /// The upper lid: the part of the ball above its edge. `up` 0 is wide open, 1 is shut.
    private static func addLid(_ p: CGMutablePath, _ c: CGPoint, _ r: CGFloat, _ up: CGFloat, _ slant: CGFloat) {
        let n = 22
        var top: [CGPoint] = [], low: [CGPoint] = []
        for i in 0...n {
            let x = -r * cos(CGFloat(i) / CGFloat(n) * .pi), y = sqrt(max(0, r * r - x * x))
            let e = min(lidEdge(x, r, up), y)
            guard e > -y else { continue }
            top.append(pt(x, -y)); low.append(pt(x, e))
        }
        guard top.count > 2 else { return }
        let m = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: slant)
        p.addLines(between: top + low.reversed(), transform: m)
        p.closeSubpath()
    }

    /// The back of a ball that turns away: from the far edge to the line where the front begins.
    private static func addBack(_ p: CGMutablePath, _ c: CGPoint, _ r: CGFloat, _ facing: CGFloat, _ side: CGFloat) {
        let n = 24
        var q: [CGPoint] = []
        for i in 0...n { let a = -.pi / 2 + CGFloat(i) / CGFloat(n) * .pi; q.append(pt(c.x - side * cos(a) * r, c.y + sin(a) * r)) }
        for i in 0...n { let a = .pi / 2 - CGFloat(i) / CGFloat(n) * .pi; q.append(pt(c.x - side * cos(a) * r * facing, c.y + sin(a) * r)) }
        // The same way round as the lid, so that the two add up where they overlap.
        p.addLines(between: side > 0 ? q.reversed() : q)
        p.closeSubpath()
    }
}
