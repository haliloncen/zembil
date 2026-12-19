import AppKit
import QuartzCore

/// Renders characters to images without a window: the contact sheet and the enlarged captures the art is judged by.
@MainActor
public enum MascotSheet {
    struct Shot { var title: String; var mood: MascotMood; var gesture: MascotGesture?; var at: Double }

    static func shots(_ kind: MascotKind) -> [Shot] {
        var out: [Shot] = MascotMood.allCases.map { Shot(title: $0.rawValue, mood: $0, gesture: nil, at: 0) }
        let moves: [(String, MascotMood, MascotGesture, Double)] = [
            // l10n-scan: off (pose names for the developer's pictures, not UI)
            ("blink", .idle, .blink, 0.08), ("look left", .idle, .glance(x: -1, y: 0), 0.5), ("look up right", .idle, .glance(x: 0.9, y: -0.8), 0.5),
            // l10n-scan: on
            ("stretch", .idle, .stretch, 0.66), ("yawn", .idle, .yawn, 0.6), ("dream", .asleep, .dream, 1.0), ("wake", .idle, .wake, 0.5),
            ("pet", .idle, .pet, 0.5), ("trick 0", .idle, .trick(0), 0.9), ("trick 1", .idle, .trick(1), 0.42), ("trick 2", .idle, .trick(2), 0.66),
            ("trick 3", .idle, .trick(3), 0.5), ("work", .busy, .work, 0.5), ("alert", .waiting, .alert, 0.42), ("joy", .done, .joy, 0.34), ("dismay", .failed, .dismay, 0.75),
        ]
        out += moves.map { Shot(title: $0.0, mood: $0.1, gesture: $0.2, at: $0.3) }
        return out
    }

    static func tint(_ mood: MascotMood) -> RGB {
        switch mood {
        case .waiting: return RGB(hex: 0xFF9F0A)
        case .done: return RGB(hex: 0x30D158)
        case .failed: return RGB(hex: 0xFF453A)
        default: return RGB(1, 1, 1)
        }
    }

    /// One character in its ear: black shape above `edge`, a wallpaper colour below.
    static func cell(_ kind: MascotKind, _ shot: Shot, unit: CGFloat, backing: CGFloat, wallpaper: RGB, overhang: CGFloat = 12, pose: MascotPose? = nil) -> CALayer {
        let box = MascotArt.box.insetBy(dx: -2, dy: 0)
        let cell = CALayer()
        cell.frame = CGRect(x: 0, y: 0, width: box.width * unit, height: box.height * unit)
        cell.backgroundColor = wallpaper.cg()
        cell.masksToBounds = true
        let ear = CAShapeLayer()
        var place = CGAffineTransform(scaleX: unit, y: unit).translatedBy(x: 2, y: 0)
        ear.path = NotchShape.path(width: 80, height: 32, radius: 11, fillet: 2).copy(using: &place)
        ear.fillColor = CGColor(gray: 0, alpha: 1)
        cell.addSublayer(ear)
        let art = MascotArt.make(kind, unit: unit, origin: CGPoint(x: -box.minX * unit, y: 0), backing: backing)
        var rig = MascotRig(base: MascotMoves.pose(shot.mood, kind))
        if let g = shot.gesture {
            rig.play(MascotMoves.script(g, kind, mood: shot.mood))
            var t = 0.0
            while t < shot.at { rig.step(1.0 / 60); t += 1.0 / 60 }
        }
        art.draw(pose ?? rig.pose, MascotLook(tint: tint(shot.mood), overhang: overhang))
        art.root.frame = cell.bounds
        cell.addSublayer(art.root)
        return cell
    }

    static func image(_ layer: CALayer, size: CGSize, backing: CGFloat) -> CGImage? {
        let w = Int(size.width * backing), h = Int(size.height * backing)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: backing, y: -backing)
        layer.render(in: ctx)
        return ctx.makeImage()
    }

    /// Every mood and gesture of `kinds`, `unit` points per design point.
    public static func render(_ kinds: [MascotKind] = MascotKind.allCases, unit: CGFloat, backing: CGFloat, columns: Int = 8, labels: Bool = true, light: Bool = false, only: ClosedRange<Int>? = nil) -> CGImage? {
        let pad: CGFloat = labels ? 8 : 4, textH: CGFloat = labels ? 16 : 0
        let cw = 40 * unit, ch = 46 * unit
        let root = CALayer()
        let wall = light ? RGB(hex: 0xD8DEE8) : RGB(hex: 0x2B3A52)
        root.backgroundColor = (light ? RGB(hex: 0xF4F5F7) : RGB(hex: 0x15181E)).cg()
        var y = pad
        for kind in kinds {
            let all = Array(shots(kind).enumerated()).filter { only?.contains($0.offset) ?? true }.map(\.element)
            if labels {
                let t = text(kind.title, 13, light)
                t.frame = CGRect(x: pad, y: y, width: 300, height: 18)
                root.addSublayer(t)
                y += 20
            }
            for (i, shot) in all.enumerated() {
                let c = cell(kind, shot, unit: unit, backing: backing, wallpaper: wall)
                let col = i % columns
                if i > 0, col == 0 { y += ch + textH + pad }
                c.frame.origin = CGPoint(x: pad + CGFloat(col) * (cw + pad), y: y)
                root.addSublayer(c)
                if labels {
                    let t = text(shot.title, 10, light)
                    t.frame = CGRect(x: c.frame.minX, y: c.frame.maxY + 1, width: cw, height: 14)
                    root.addSublayer(t)
                }
            }
            y += ch + textH + pad
        }
        let size = CGSize(width: pad + CGFloat(columns) * (cw + pad), height: y)
        root.frame = CGRect(origin: .zero, size: size)
        return image(root, size: size, backing: backing)
    }

    /// Consecutive frames of one gesture, to judge the movement itself. `from`: the mood it comes out of.
    public static func strip(_ kind: MascotKind, gesture: String, mood: String = "idle", from: String? = nil, fps: Double = 15, unit: CGFloat = 2, backing: CGFloat = 2, columns: Int = 12) -> CGImage? {
        guard let g = MascotGesture.named(gesture), let m = MascotMood(rawValue: mood) else { return nil }
        var rig = MascotRig(base: MascotMoves.pose(from.flatMap(MascotMood.init(rawValue:)) ?? m, kind))
        rig.setBase(MascotMoves.pose(m, kind))
        if g == .arrive { rig.snap(to: MascotMoves.entrance(m, kind)); rig.setBase(MascotMoves.pose(m, kind)) }
        rig.play(MascotMoves.script(g, kind, mood: m))
        var shots: [MascotPose] = [rig.pose]
        var t = 0.0, next = 1 / fps
        while shots.count < 96, rig.step(1.0 / 120) {
            t += 1.0 / 120
            if t >= next { shots.append(rig.pose); next += 1 / fps }
        }
        shots.append(rig.pose)
        let pad: CGFloat = 3, cw = 40 * unit, ch = 46 * unit
        let rows = (shots.count + columns - 1) / columns
        let size = CGSize(width: pad + CGFloat(columns) * (cw + pad), height: pad + CGFloat(rows) * (ch + pad))
        let root = CALayer()
        root.frame = CGRect(origin: .zero, size: size)
        root.backgroundColor = RGB(hex: 0x15181E).cg()
        for (i, pose) in shots.enumerated() {
            let c = cell(kind, Shot(title: "", mood: m, gesture: nil, at: 0), unit: unit, backing: backing, wallpaper: RGB(hex: 0x2B3A52), pose: pose)
            c.frame.origin = CGPoint(x: pad + CGFloat(i % columns) * (cw + pad), y: pad + CGFloat(i / columns) * (ch + pad))
            root.addSublayer(c)
        }
        return image(root, size: size, backing: backing)
    }

    static func text(_ s: String, _ size: CGFloat, _ light: Bool) -> CALayer {
        let l = CATextLayer()
        l.string = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: .medium), .foregroundColor: light ? NSColor.black : NSColor(white: 1, alpha: 0.7)])
        l.contentsScale = 2
        l.transform = CATransform3DMakeScale(1, -1, 1) // the bitmap context is y down
        return l
    }
}
