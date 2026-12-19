import AppKit
import QuartzCore

/// Sheets that show a character where it really is: under the notch's edge or in its ear, at several sizes.
extension MascotSheet {
    /// A still of a mood, or a moment of a gesture.
    static func pose(_ kind: MascotKind, _ mood: MascotMood, _ gesture: MascotGesture? = nil, at: Double = 0) -> MascotPose {
        var rig = MascotRig(base: MascotMoves.pose(mood, kind))
        guard let gesture else { return rig.pose }
        rig.play(MascotMoves.script(gesture, kind, mood: mood))
        var t = 0.0
        while t < at - 1e-6 { rig.step(1.0 / 120); t += 1.0 / 120 }
        return rig.pose
    }

    /// 84 x 34 points below the edge with 8 points of the notch above it, or the 38 x 32 ear with what surrounds it.
    static func scene(_ kind: MascotKind, _ pose: MascotPose, _ mood: MascotMood, perch: MascotPerch, unit: CGFloat, backing: CGFloat, wall: [RGB], half: CGFloat = 26) -> CALayer {
        let below = perch == .below && kind.canHangBelow, notch: CGFloat = below ? 8 : 32
        // The cat's tail and the basket on a long rope reach 12 points below the ear.
        let size = below ? CGSize(width: 2 * half, height: notch + 27) : CGSize(width: 46, height: kind == .bat ? 40 : 46)
        let cell = CALayer()
        cell.frame = CGRect(x: 0, y: 0, width: size.width * unit, height: size.height * unit)
        cell.masksToBounds = true
        let sky = CAGradientLayer()
        sky.frame = cell.bounds
        sky.colors = (wall.count > 1 ? wall : [wall[0], wall[0]]).map { $0.cg() }
        cell.addSublayer(sky)
        let black = CAShapeLayer()
        var t = CGAffineTransform(scaleX: unit, y: unit)
        if below { black.path = CGPath(rect: CGRect(x: -10, y: -10, width: size.width + 20, height: 18), transform: &t) } else {
            t = t.translatedBy(x: 6, y: 0)
            black.path = NotchShape.path(width: 80, height: 32, radius: 11, fillet: 5).copy(using: &t)
        }
        black.fillColor = .black
        let s = below ? MascotStance.below : .beside(kind, height: 32)
        let origin = CGPoint(x: (below ? half : 6 + 19.5) * unit, y: (below ? notch : 0) * unit)
        let art = MascotArt.make(kind, unit: unit * s.scale, origin: origin, backing: backing)
        var look = MascotLook(tint: tint(mood))
        look.room = s.room; look.depth = s.depth; look.onBlack = s.onBlack
        art.draw(pose, look)
        art.root.frame = cell.bounds
        // Below, the island's black shape covers whatever is pulled up behind it.
        if below { cell.addSublayer(art.root); cell.addSublayer(black) } else { cell.addSublayer(black); cell.addSublayer(art.root) }
        return cell
    }

    public enum Wall: String, CaseIterable { case dusk, light, dark, black
        var colors: [RGB] {
            switch self {
            case .dusk: return [RGB(hex: 0x36436A), RGB(hex: 0x40507D)]
            case .light: return [RGB(hex: 0xF3F4F7), RGB(hex: 0xE4E8EF)]
            case .dark: return [RGB(hex: 0x1E1F22), RGB(hex: 0x1E1F22)]
            case .black: return [RGB(0, 0, 0)]
            }
        }
    }

    /// All moods of a character at 8x, 2x and 1x, in one place.
    public static func moods(_ kind: MascotKind, perch: MascotPerch, wall: Wall = .dusk, backing: CGFloat = 2, units: [CGFloat] = [8, 2, 1]) -> CGImage? {
        let root = CALayer()
        root.backgroundColor = RGB(hex: 0x15181E).cg()
        let pad: CGFloat = 8
        var y = pad, width: CGFloat = 0
        for unit in units {
            var x = pad, h: CGFloat = 0
            for mood in MascotMood.allCases {
                let c = scene(kind, pose(kind, mood), mood, perch: perch, unit: unit, backing: backing, wall: wall.colors, half: 23)
                c.frame.origin = CGPoint(x: x, y: y)
                root.addSublayer(c)
                x += c.frame.width + pad
                h = c.frame.height
            }
            width = max(width, x)
            y += h + pad
        }
        let size = CGSize(width: width, height: y)
        root.frame = CGRect(origin: .zero, size: size)
        return image(root, size: size, backing: backing)
    }

    /// Everybody the picker offers, in every mood: enlarged, and below that at the size they have in the notch.
    /// The bat is there twice, because it has two places.
    public static func cast(wall: Wall = .dusk, unit: CGFloat = 5, backing: CGFloat = 2) -> CGImage? {
        let rows: [(kind: MascotKind, perch: MascotPerch)] = [(.bat, .below)] + MascotKind.offered.map { ($0, .beside) }
        // l10n-scan: off (captions of a developer's picture sheet, not shown in the app)
        let names: [MascotMood: String] = [.idle: "Boşta", .drowsy: "Uykulu", .asleep: "Uyuyor", .busy: "Çalışıyor", .waiting: "Bekliyor", .done: "Bitti", .failed: "Hata"]
        // l10n-scan: on
        let root = CALayer(), left: CGFloat = 92, pad: CGFloat = 8
        root.backgroundColor = RGB(hex: 0x15181E).cg()
        var y: CGFloat = 26, width: CGFloat = 0
        func title(_ s: String, _ x: CGFloat, _ y: CGFloat) {
            let t = text(s, 12, false)
            t.frame = CGRect(x: x, y: y, width: 90, height: 16)
            root.addSublayer(t)
        }
        for size in [unit, 1] {
            for row in rows {
                var x = left, h: CGFloat = 0
                for mood in MascotMood.allCases {
                    let c = scene(row.kind, pose(row.kind, mood), mood, perch: row.perch, unit: size, backing: backing, wall: wall.colors, half: 23)
                    if size > 1, row == rows[0] { title(names[mood] ?? "", x, 6) }
                    c.frame.origin = CGPoint(x: x, y: y)
                    root.addSublayer(c)
                    x += c.frame.width + pad
                    h = c.frame.height
                }
                title(row.kind.title, 10, y + h / 2 - 14)
                if row.kind.canHangBelow { title(row.perch.title.lowercased(with: Locale(identifier: "tr")), 10, y + h / 2 + 2) }
                width = max(width, x)
                y += h + pad
            }
            y += pad
        }
        let size = CGSize(width: width, height: y - pad)
        root.frame = CGRect(origin: .zero, size: size)
        return image(root, size: size, backing: backing)
    }

    /// Chosen moments, side by side: `"idle"`, `"busy:work@0.6"`.
    public static func moments(_ kind: MascotKind, _ list: [String], perch: MascotPerch, wall: Wall = .dusk, unit: CGFloat, backing: CGFloat = 1, columns: Int = 5, half: CGFloat = 22) -> CGImage? {
        let cells: [CALayer] = list.compactMap { item in
            let parts = item.split(separator: ":").map(String.init)
            guard let mood = MascotMood(rawValue: parts[0]) else { return nil }
            var p = pose(kind, mood)
            if parts.count > 1 {
                let g = parts[1].split(separator: "@").map(String.init)
                guard let gesture = MascotGesture.named(g[0]) else { return nil }
                p = pose(kind, mood, gesture, at: g.count > 1 ? Double(g[1]) ?? 0 : 0)
            }
            return scene(kind, p, mood, perch: perch, unit: unit, backing: backing, wall: wall.colors, half: half)
        }
        return grid(cells, columns: columns, backing: backing)
    }

    /// Consecutive frames of a gesture in its real place.
    public static func film(_ kind: MascotKind, gesture: String, mood: String, perch: MascotPerch, wall: Wall = .dusk, fps: Double, unit: CGFloat, backing: CGFloat = 1, columns: Int = 8, half: CGFloat = 40) -> CGImage? {
        guard let g = MascotGesture.named(gesture), let m = MascotMood(rawValue: mood) else { return nil }
        let base = MascotMoves.pose(m, kind)
        var rig = MascotRig(base: base)
        if g == .arrive { rig.snap(to: base.with(kind == .bat ? BatMoves.entrance(below: perch == .below) : [.x: 32])); rig.setBase(base) }
        rig.play(MascotMoves.script(g, kind, mood: m))
        var cells = [scene(kind, rig.pose, m, perch: perch, unit: unit, backing: backing, wall: wall.colors, half: half)]
        var t = 0.0, next = 1 / fps
        while cells.count < 96, rig.step(1.0 / 120) {
            t += 1.0 / 120
            if t >= next { cells.append(scene(kind, rig.pose, m, perch: perch, unit: unit, backing: backing, wall: wall.colors, half: half)); next += 1 / fps }
        }
        return grid(cells, columns: columns, backing: backing)
    }

    /// Milliseconds to draw one step of a character (building its paths, without the window server), averaged over a gesture.
    public static func cost(_ kind: MascotKind, gesture: String, rounds: Int = 60) -> Double? {
        guard let g = MascotGesture.named(gesture) else { return nil }
        let art = MascotArt.make(kind, unit: 1, origin: CGPoint(x: 50, y: 32), backing: 4)
        var poses: [MascotPose] = [], rig = MascotRig(base: MascotMoves.pose(.idle, kind))
        rig.play(MascotMoves.script(g, kind))
        while rig.step(1.0 / 60) { poses.append(rig.pose) }
        let look = MascotLook(), start = CACurrentMediaTime()
        for _ in 0..<rounds { for p in poses { autoreleasepool { art.draw(p, look) } } }
        return (CACurrentMediaTime() - start) * 1000 / Double(rounds * poses.count)
    }

    static func grid(_ cells: [CALayer], columns: Int, backing: CGFloat) -> CGImage? {
        guard let first = cells.first else { return nil }
        let pad: CGFloat = 4, w = first.frame.width, h = first.frame.height
        let rows = (cells.count + columns - 1) / columns
        let size = CGSize(width: pad + CGFloat(min(columns, cells.count)) * (w + pad), height: pad + CGFloat(rows) * (h + pad))
        let root = CALayer()
        root.frame = CGRect(origin: .zero, size: size)
        root.backgroundColor = RGB(hex: 0x15181E).cg()
        for (i, c) in cells.enumerated() {
            c.frame.origin = CGPoint(x: pad + CGFloat(i % columns) * (w + pad), y: pad + CGFloat(i / columns) * (h + pad))
            root.addSublayer(c)
        }
        return image(root, size: size, backing: backing)
    }
}
