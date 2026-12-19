import AppKit

/// Draws Alev while it plays: the same fire as at home, carried wherever it is, the sparks it throws, and the small flame it
/// lights on the pointer's tip with its light and, when it goes out, its curl of smoke. At home it is exactly what `FlameArt` draws.
final class FlameBodyArt: MascotArt {
    private var flame: FlameArt!
    private var halo: CAGradientLayer!
    private var wickOuter: CAShapeLayer!
    private var wickInner: CAShapeLayer!
    private var smoke: CAShapeLayer!
    private var sparks: CAShapeLayer!
    private var embers: CAShapeLayer!

    override func build() {
        // The fire's own drawing stands on y 32; here the edge it stands on is y 0.
        flame = FlameArt(unit: length(1), origin: CGPoint(x: place0.tx, y: place0.ty - length(32)), backing: backingScale)
        root.addSublayer(flame.root)
        halo = CAGradientLayer()
        halo.type = .radial
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1, y: 1)
        halo.colors = [RGB(hex: 0xFF9A3C).cg(0.7), RGB(hex: 0xF2683A).cg(0.3), RGB(hex: 0xF2683A).cg(0)]
        halo.locations = [0, 0.45, 1]
        halo.opacity = 0
        root.addSublayer(halo)
        embers = shape(RGB(hex: 0xFFB347))
        embers.opacity = 0.85
        root.insertSublayer(embers, below: flame.root)
        smoke = shape(nil, stroke: RGB(hex: 0xA39DAE), width: 0.9)
        wickOuter = shape(RGB(hex: 0xFF6A1E))
        wickInner = shape(RGB(hex: 0xFFE27A))
        sparks = shape(RGB(hex: 0xFFD95A))
    }

    func draw(_ f: FlamePlayer, _ look: MascotLook) {
        let at = f.foot.p
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        flame.root.setAffineTransform(CGAffineTransform(translationX: length(at.x), y: length(at.y)))
        // The screen's top edge, as the fire sees it from where it is now.
        flame.ceiling = -at.y
        flame.draw(f.pose, look)
        drawWick(f)
        // A comet's tail of embers where it has just been, smaller the older.
        let e = CGMutablePath(), n = f.trail.count
        for (i, q) in f.trail.enumerated() where i < n - 1 {
            let u = CGFloat(i + 1) / CGFloat(n), r = 1.5 * u * u
            guard r > 0.15 else { continue }
            e.addPath(Self.ellipse(q + pt(sin(CGFloat(i) * 2.3) * 0.8, 0), r, r))
        }
        set(embers, n > 2 ? e : nil)
        let k = CGMutablePath()
        for s in f.flecks {
            let u = CGFloat(s.age / s.life), r = s.size * (u < 0.75 ? 1 : (1 - u) / 0.25)
            guard r > 0.05 else { continue }
            if s.size > 1.3 { k.addPath(Self.star(s.p, r * 1.5)) } else { k.addPath(Self.ellipse(s.p, r * 0.6, r * 0.6)) }
        }
        set(sparks, k.isEmpty ? nil : k)
        CATransaction.commit()
    }

    private func drawWick(_ f: FlamePlayer) {
        guard let w = f.wick else {
            if wickOuter.path != nil || smoke.path != nil { for l in [wickOuter!, wickInner!, smoke!] { l.path = nil }; halo.opacity = 0 }
            return
        }
        let tip = f.tip, size = w.size, lean = w.lean.x
        // A living flame: it never burns at quite the same height.
        let flicker = 1 + 0.09 * sin(CGFloat(w.age) * 31) + 0.05 * sin(CGFloat(w.age) * 53 + 1)
        if size > 0.02 {
            let h = 7.2 * size * flicker, wd = 2.1 * (0.5 + 0.5 * size)
            set(wickOuter, Self.tongue(pt(tip.x, tip.y + 0.4), wd, h, lean: lean * 3.2 - 0.3))
            set(wickInner, Self.tongue(pt(tip.x + 0.1, tip.y + 0.1), wd * 0.5, h * 0.52, lean: lean * 1.6 - 0.15))
        } else {
            wickOuter.path = nil
            wickInner.path = nil
        }
        let r = length(9 * size)
        halo.bounds = CGRect(x: 0, y: 0, width: 2 * r, height: 2 * r)
        halo.position = pt(tip.x, tip.y - 2.2 * size).applying(place0)
        halo.opacity = Float(min(1, size * 1.4))
        // Out: a thin curl of smoke rises from where it was.
        if let o = w.out {
            let u = CGFloat(min(1, o / w.smoke)), p = CGMutablePath(), base = pt(tip.x, tip.y - 1)
            var q: [CGPoint] = []
            for i in 0...8 {
                let v = CGFloat(i) / 8, y = base.y - (3 + 9 * u) * v - 2 * u
                q.append(pt(base.x + sin(v * 5.5 - u * 4) * 1.4 * v - lean * 4 * v, y))
            }
            p.addPath(Self.line(q))
            set(smoke, p)
            smoke.opacity = Float(0.85 * (1 - u))
        } else if smoke.path != nil { smoke.path = nil }
    }

    /// Round below, the tip leaning.
    static func tongue(_ foot: CGPoint, _ w: CGFloat, _ h: CGFloat, lean: CGFloat) -> CGPath {
        let p = CGMutablePath(), b = foot.y, tip = pt(foot.x + lean, b - h)
        p.move(to: pt(foot.x, b))
        p.addCurve(to: tip, control1: pt(foot.x - w * 1.35, b), control2: pt(foot.x - w * 0.5 + lean * 0.2, b - h * 0.55))
        p.addCurve(to: pt(foot.x, b), control1: pt(foot.x + w * 0.9 + lean * 0.5, b - h * 0.70), control2: pt(foot.x + w * 1.45, b))
        p.closeSubpath()
        return p
    }
}
