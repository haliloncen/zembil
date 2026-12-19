import AppKit

/// The main mascot: a black bat with mint eyes, hanging upside down from the notch. `BatFigure` has the geometry, this file
/// the paint. Back to front: streak and echo, light rim, spread wings, feet, ears, body and head, folded wings, eyes.
final class BatArt: MascotArt {
    private final class Fold { let skin = CAGradientLayer(), mask = CAShapeLayer(); var hem: CAShapeLayer!; var ribs: CAShapeLayer! }

    private var streak: CAShapeLayer!
    private var casings: [CAShapeLayer] = []
    private var rings: [CAShapeLayer] = []
    private let rim = CAGradientLayer()
    private var rimLines: [CAShapeLayer] = []
    private let skin = CAGradientLayer(), skinMask = CAShapeLayer()
    private var shades: [CAShapeLayer] = []
    private var wingEdge: CAShapeLayer!
    private var bones: CAShapeLayer!
    private var feet: CAShapeLayer!
    private var ears: CAShapeLayer!
    private var innerEars: CAShapeLayer!
    private let fur = CAGradientLayer(), furMask = CAShapeLayer()
    private var nose: CAShapeLayer!
    private var mouth: CAShapeLayer!
    private var tongue: CAShapeLayer!
    private var fangs: CAShapeLayer!
    private var arcs: CAShapeLayer!
    private var crosses: CAShapeLayer!
    private var folds: [Fold] = []
    private var glows: [CAGradientLayer] = []
    private var eyes: [CAGradientLayer] = []
    private var eyeMasks: [CAShapeLayer] = []
    private var pupils: CAShapeLayer!
    private var glints: CAShapeLayer!
    private var sparkles: CAShapeLayer!
    private var zs: CAShapeLayer!
    private var heart: CAShapeLayer!

    private static let mint = RGB(hex: 0x7AF0CB), ink = RGB(hex: 0x020203), pupil = RGB(hex: 0x03130E), moon = RGB(hex: 0xE0EAFF)
    /// Everything the bat can reach: the loop, the echo, what hangs below.
    private static let area = CGRect(x: -42, y: -34, width: 84, height: 72)
    private var onBlack: Bool?

    override func build() {
        streak = shape(Self.mint)
        // A breath of shadow around the waves: mint alone is lost on a white window.
        casings = (0..<4).map { _ in shape(nil, stroke: RGB(hex: 0x0C6B52), 0.5, width: 1) }
        rings = (0..<4).map { _ in shape(nil, stroke: Self.mint, width: 1) }

        field(rim, in: root)
        let lines = CALayer()
        lines.frame = CGRect(origin: CGPoint(x: -rim.frame.minX, y: -rim.frame.minY), size: CGSize(width: 1, height: 1))
        rimLines = (0..<4).map { _ in shape(nil, stroke: RGB(1, 1, 1), width: 1, in: lines) }
        rim.mask = lines

        field(skin, in: root)
        skin.colors = [RGB(hex: 0x1F9F7D).cg(), RGB(hex: 0x86F5D2).cg()]
        cut(skin, skinMask)
        shades = (0..<2).map { _ in shape(Self.ink) }
        wingEdge = shape(nil, stroke: Self.ink, width: 1)
        bones = shape(nil, stroke: Self.ink, width: 0.75)
        feet = shape(nil, stroke: Self.ink, width: 1.5)
        ears = shape(Self.ink, stroke: Self.ink, width: 0.4)
        innerEars = shape(RGB(hex: 0x2FA182), 0.85)
        field(fur, in: root)
        fur.locations = [0, 0.45, 1]
        cut(fur, furMask)
        nose = shape(RGB(hex: 0x3AA587))
        mouth = shape(RGB(hex: 0x06231C), stroke: RGB(hex: 0x3AA587), width: 0.42)
        tongue = shape(RGB(hex: 0x2FA182))
        fangs = shape(RGB(hex: 0xF2FFFB))
        arcs = shape(nil, stroke: RGB(hex: 0xB9F8E2), width: 1.25)
        crosses = shape(nil, stroke: RGB(hex: 0xC6FBE8), width: 1.15)
        folds = (0..<2).map { _ in
            let f = Fold()
            field(f.skin, in: root)
            cut(f.skin, f.mask)
            f.hem = shape(nil, stroke: RGB(hex: 0x8D9AB0), 0.75, width: 0.34)
            f.ribs = shape(nil, stroke: RGB(hex: 0x5B667A), 0.45, width: 0.26)
            return f
        }
        glows = (0..<2).map { _ in
            let g = CAGradientLayer()
            field(g, in: root)
            g.type = .radial
            g.colors = [Self.mint.cg(0.5), Self.mint.cg(0)]
            return g
        }
        eyeMasks = (0..<2).map { _ in CAShapeLayer() }
        eyes = (0..<2).map { i in
            let g = CAGradientLayer()
            field(g, in: root)
            g.type = .radial
            g.colors = [RGB(hex: 0xFBFFFD).cg(), RGB(hex: 0xCDFBE9).cg(), RGB(hex: 0x6FE9C0).cg()]
            g.locations = [0, 0.5, 1]
            cut(g, eyeMasks[i])
            return g
        }
        pupils = shape(Self.pupil)
        glints = shape(RGB(1, 1, 1))
        sparkles = shape(RGB(hex: 0x9FF5D8))
        zs = shape(nil, stroke: RGB(hex: 0xC6FBE8), width: 1.15)
        heart = shape(Self.mint)
    }

    /// The bat that is out: the same figure, carried to where it flies.
    func draw(_ b: BatPlayer, _ look: MascotLook) {
        var l = look
        // Nothing limits it while it plays.
        l.depth = 60; l.room = 60
        if !b.isHooked { l.loose = .init(turn: b.turn.x, tuck: clamp(b.tuck.x)) }
        draw(b.pose, l)
        let at = b.isHooked ? b.home - pt(0, b.lifted.x) : b.core.p - pt(0, BatPlayer.rest)
        root.setAffineTransform(CGAffineTransform(translationX: length(at.x), y: length(at.y)))
        let q = b.trail
        guard q.count > 3 else { return }
        var left: [CGPoint] = [], right: [CGPoint] = []
        for i in 0..<q.count {
            let along = (q[min(i + 1, q.count - 1)] - q[max(i - 1, 0)]).unit, w = 1.5 * CGFloat(i) / CGFloat(q.count - 1)
            left.append(q[i] - at + along.across * w); right.append(q[i] - at - along.across * w)
        }
        let p = CGMutablePath()
        p.addLines(between: left + right.reversed())
        p.closeSubpath()
        set(streak, p)
        streak.opacity = 0.4
    }

    // MARK: gradients that turn with the bat

    /// Gives a gradient layer the whole area; `aim` then says where it runs.
    private func field(_ g: CAGradientLayer, in parent: CALayer) {
        g.frame = Self.area.applying(place0)
        g.contentsScale = streak.contentsScale
        parent.addSublayer(g)
    }

    private func cut(_ g: CAGradientLayer, _ mask: CAShapeLayer) {
        mask.contentsScale = streak.contentsScale
        mask.frame = CGRect(x: -g.frame.minX, y: -g.frame.minY, width: 1, height: 1)
        g.mask = mask
    }

    private func aim(_ g: CAGradientLayer, from a: CGPoint, to b: CGPoint, _ t: CGAffineTransform) {
        func unit(_ p: CGPoint) -> CGPoint {
            let q = p.applying(t)
            return pt((q.x - Self.area.minX) / Self.area.width, (q.y - Self.area.minY) / Self.area.height)
        }
        g.startPoint = unit(a)
        g.endPoint = unit(b)
    }

    /// A radial gradient: an ellipse around `c` in points.
    private func aim(_ g: CAGradientLayer, at c: CGPoint, rx: CGFloat, ry: CGFloat) {
        g.startPoint = pt((c.x - Self.area.minX) / Self.area.width, (c.y - Self.area.minY) / Self.area.height)
        g.endPoint = pt((c.x + rx - Self.area.minX) / Self.area.width, (c.y + ry - Self.area.minY) / Self.area.height)
    }

    // MARK: light

    /// In the black ear and in cards the body would vanish: the rim is stronger there and the fur a little lighter.
    private func light(_ black: Bool) {
        guard black != onBlack else { return }
        onBlack = black
        rim.colors = (black ? [0.30, 0.58, 0.86] : [0, 0.16, 0.62]).map { Self.moon.cg($0) }
        rim.locations = [0, 0.35, 1]
        fur.colors = (black ? [0x10131A, 0x1A1F29, 0x242A36] : [0x000000, 0x07080B, 0x15181F]).map { RGB(hex: $0).cg() }
        for f in folds {
            f.skin.colors = (black ? [0x12161D, 0x2A313E] : [0x010102, 0x171A22]).map { RGB(hex: $0).cg() }
            f.hem.strokeColor = RGB(hex: black ? 0xB7C6DE : 0x8D9AB0).cg(black ? 0.95 : 0.75)
            f.ribs.strokeColor = RGB(hex: black ? 0x8796AE : 0x5B667A).cg(black ? 0.6 : 0.45)
        }
        ears.fillColor = RGB(hex: black ? 0x151A22 : 0x020203).cg()
    }

    // MARK: drawing

    override func draw(_ p: MascotPose, _ look: MascotLook) {
        func v(_ c: MascotChannel) -> CGFloat { CGFloat(p[c]) }
        light(look.onBlack)
        let f = BatFigure(p, look), t = f.body, h = f.head, w = f.stroke

        drawEcho(p, look)
        set(streak, f.trail?.path)
        streak.opacity = Float(f.trail?.alpha ?? 0)

        for (line, part) in zip(rimLines, f.rim) {
            set(line, part.path)
            line.lineWidth = length(part.width * w)
        }
        aim(rim, from: pt(0, 0), to: pt(0, 9), t)

        // Wings: skin behind the body when spread, cloak in front when folded.
        let skins = CGMutablePath(), lines = CGMutablePath()
        for (i, wing) in [f.left, f.right].enumerated() {
            let path = BatFigure.outline(wing), open = wing.isOpen
            if open { skins.addPath(path); lines.addPath(BatFigure.bones(wing)) }
            set(shades[i], open && wing.shade > 0 ? path : nil, t)
            shades[i].opacity = Float(wing.shade)
            let fold = folds[i]
            fold.skin.isHidden = open
            set(fold.hem, open ? nil : BatFigure.hem(wing), t)
            set(fold.ribs, open ? nil : BatFigure.ribs(wing), t)
            if !open { set(fold.mask, path, t); aim(fold.skin, from: pt(0, 2), to: pt(5, 12), t) }
            fold.hem.lineWidth = length(0.34 * w)
            fold.ribs.lineWidth = length(0.26 * w)
        }
        skin.isHidden = skins.isEmpty
        set(skinMask, skins, t)
        aim(skin, from: pt(3, 12), to: pt(17, 3), t)
        set(wingEdge, skins.isEmpty ? nil : skins, t); wingEdge.lineWidth = length(w)
        set(bones, lines.isEmpty ? nil : lines, t); bones.lineWidth = length(0.75 * w)

        let legs = CGMutablePath(), l = f.legs
        legs.addPath(l.left); legs.addPath(l.right)
        set(feet, legs, t); feet.lineWidth = length(1.5 * w)

        let outer = CGMutablePath(), inner = CGMutablePath()
        for e in f.ears { outer.addPath(BatFigure.earPath, transform: e); inner.addPath(BatFigure.earInnerPath, transform: e) }
        set(ears, outer, h); ears.lineWidth = length(0.4 * w)
        set(innerEars, inner, h)
        let coat = CGMutablePath()
        coat.addPath(BatFigure.bodyPath, transform: t); coat.addPath(BatFigure.headPath, transform: h)
        set(furMask, coat)
        aim(fur, from: pt(0, 2), to: pt(0, 20), t)

        // Upside down the chin is above the nose, so the yawn opens upwards.
        let m = clamp(v(.mouth))
        set(nose, BatFigure.nosePath, CGAffineTransform(translationX: 0, y: m * 1.7).concatenating(h))
        if m > 0.06 {
            let c = pt(0, 8.7), rx = 1.3 + 0.8 * m, ry = 1.75 * m
            let hole = Self.ellipse(c, rx, ry)
            set(mouth, hole, h); mouth.lineWidth = length(0.42 * w)
            set(tongue, Self.ellipse(pt(0, c.y - ry * 0.95), rx * 0.72, ry * 0.85).intersection(hole), h)
            let k = CGMutablePath()
            for side in [CGFloat(-1), 1] {
                let x = c.x + side * rx * 0.5, y = c.y + ry * 0.87
                k.move(to: pt(x - 0.42, y)); k.addLine(to: pt(x + 0.42, y)); k.addLine(to: pt(x, y - 1.05 * m)); k.closeSubpath()
            }
            set(fangs, k, h)
        } else { mouth.path = nil; tongue.path = nil; fangs.path = nil }

        drawEyes(p, f)

        drawZ(zs, v(.zz), from: pt(9.3, 16.5), drift: pt(min(9, look.room - 12), -12))
        let b = v(.bubble)
        if b > 0.001, b < 0.999 {
            set(heart, Self.heart(pt(min(12.5, look.room - 3.2) + sin(b * 6) * 0.9, 17 - 9 * b), 2.1 * sin(.pi * min(1, b * 1.6) / 2)))
            heart.opacity = Float(min(1, (1 - b) * 3))
        } else { heart.path = nil }
    }

    private func drawEyes(_ p: MascotPose, _ f: BatFigure) {
        func v(_ c: MascotChannel) -> CGFloat { CGFloat(p[c]) }
        let happy = clamp(v(.joy)), dizzy = max(0, v(.dizzy)), size = 1 + 0.13 * v(.wide)
        // Behind the closing cloak nothing shines through.
        let behind = 1 - clamp((v(.sleep) - 0.3) * 4)
        let black = CGMutablePath(), big = CGMutablePath(), small = CGMutablePath(), lids = CGMutablePath(), cross = CGMutablePath()
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let lid = v(.open) + v(i == 0 ? .openL : .openR)
            let open = max(0, lid) * (1 - happy) * max(0, 1 - dizzy * 1.4), shut = open < 0.13
            let c = pt(3.1 * side, 12.3)
            func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { pt(c.x + x, c.y + y) }
            eyes[i].isHidden = shut
            glows[i].isHidden = shut
            if !shut {
                let ry = 2.55 * size * min(1.05, open), rx = 2.35 * size * (1 + 0.1 * (1 - min(1, open)))
                set(eyeMasks[i], Self.ellipse(c, rx, ry), f.head)
                let mid = at(-0.08 * rx, -0.16 * ry).applying(f.head), s = f.stroke
                aim(eyes[i], at: mid, rx: 1.24 * rx * s, ry: 1.24 * ry * s)
                eyes[i].opacity = Float(behind)
                aim(glows[i], at: c.applying(f.head), rx: 5 * s, ry: 5 * s)
                glows[i].opacity = Float(min(1, open) * 0.6 * behind)
                let r = 1.42 * size, k = at(v(.lookX) * 0.85 - 0.12 * side, v(.lookY) * 0.8)
                black.addPath(Self.ellipse(k, r, min(r * 1.12, ry * 0.86)))
                if open >= 0.45 {
                    let o = min(1, open)
                    big.addPath(Self.ellipse(pt(k.x + f.light.x, k.y + f.light.y * o), 0.66, 0.66))
                    small.addPath(Self.ellipse(pt(k.x - f.light.x * 1.1, k.y - f.light.y * 1.15 * o), 0.28, 0.28))
                }
            } else if dizzy < 0.5 {
                let q = happy > 0.5 ? [at(-2.1, 0.9), at(-1.2, -1.4), at(1.2, -1.4), at(2.1, 0.9)] : [at(-1.9, -0.3), at(-1.1, 1.1), at(1.1, 1.1), at(1.9, -0.3)]
                lids.move(to: q[0]); lids.addCurve(to: q[3], control1: q[1], control2: q[2])
            }
            if shut, dizzy > 0.3 {
                let d = 1.7 * dizzy
                cross.move(to: at(-d, -d)); cross.addLine(to: at(d, d)); cross.move(to: at(d, -d)); cross.addLine(to: at(-d, d))
            }
        }
        set(pupils, black, f.head)
        set(glints, big, f.head)
        set(sparkles, small, f.head)
        for l in [pupils!, glints!, sparkles!] { l.opacity = Float(behind) }
        set(arcs, lids.isEmpty ? nil : lids, f.head)
        arcs.lineWidth = length((happy > 0.5 ? 1.35 : 1.25) * f.stroke)
        set(crosses, cross.isEmpty ? nil : cross, f.head)
        crosses.lineWidth = length(1.15 * dizzy * f.stroke)
    }

    /// The call: two waves to each side while it works. Between the calls the last waves stand still beside the head,
    /// so a glance is enough to see that something is being done.
    private func drawEcho(_ p: MascotPose, _ look: MascotLook) {
        let rest = clamp(CGFloat(p[.echo]))
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            // Two waves, 0.26 s apart, 0.95 s each: the channel runs over 1.21 s.
            let t = CGFloat(p[side < 0 ? .echoL : .echoR]) * 1.21
            let calling = t > 0.001 && t < 1.209
            for j in 0..<2 {
                let f = calling ? (t - CGFloat(j) * 0.26) / 0.95 : [0.2, 0.55][j]
                let l = rings[i * 2 + j], shadow = casings[i * 2 + j]
                guard calling || rest > 0.02, let r = BatFigure.ring(side, f, room: look.room) else { l.path = nil; shadow.path = nil; continue }
                set(l, r.path)
                l.lineWidth = length(r.width)
                l.opacity = Float(r.alpha * (calling ? 1 : rest))
                shadow.path = look.onBlack ? nil : l.path
                shadow.lineWidth = length(r.width + 0.9)
                shadow.opacity = l.opacity
            }
        }
    }
}
