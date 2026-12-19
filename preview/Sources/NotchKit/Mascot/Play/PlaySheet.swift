import AppKit

/// Film strips of the play, with the notch, a window under it and a drawn pointer.
@MainActor
public enum PlaySheet {
    /// The pointer as the system draws it, and how far its picture reaches from its tip.
    static func arrow(_ unit: CGFloat) -> CALayer {
        let c = NSCursor.arrow, l = CALayer()
        var r = CGRect(origin: .zero, size: CGSize(width: c.image.size.width * 4, height: c.image.size.height * 4))
        l.contents = c.image.cgImage(forProposedRect: &r, context: nil, hints: nil)
        l.contentsGravity = .resize
        l.bounds = CGRect(x: 0, y: 0, width: c.image.size.width * unit, height: c.image.size.height * unit)
        l.anchorPoint = CGPoint(x: c.hotSpot.x / c.image.size.width, y: c.hotSpot.y / c.image.size.height)
        // The bitmap context is y down.
        let holder = CALayer()
        l.transform = CATransform3DMakeScale(1, -1, 1)
        l.anchorPoint.y = 1 - l.anchorPoint.y
        holder.addSublayer(l)
        return holder
    }

    /// The piece of the screen a picture shows, in units: x from the creature's middle, y from the edge, down.
    static func scene(_ view: CGRect, unit: CGFloat, backing: CGFloat, light: Bool, creature: CALayer?, pointer: CGPoint?, home: MascotKind = .cat, hides: Bool = false) -> CALayer {
        let cell = CALayer()
        cell.frame = CGRect(x: 0, y: 0, width: view.width * unit, height: view.height * unit)
        cell.masksToBounds = true
        let stage = CALayer()
        stage.setAffineTransform(CGAffineTransform(translationX: -view.minX * unit, y: -view.minY * unit))
        func box(_ r: CGRect, _ c: RGB, _ radius: CGFloat = 0) {
            let l = CALayer()
            l.frame = CGRect(x: r.minX * unit, y: r.minY * unit, width: r.width * unit, height: r.height * unit)
            l.backgroundColor = c.cg()
            l.cornerRadius = radius * unit
            stage.addSublayer(l)
        }
        box(CGRect(x: -400, y: -40, width: 800, height: 400), RGB(hex: light ? 0xC9D4E6 : 0x36436A))
        // A window right under the menu bar, with some lines of text.
        box(CGRect(x: -400, y: 1, width: 800, height: 360), RGB(hex: light ? 0xFAFAFB : 0x1E1F24), 6)
        for k in 0..<12 { for (x, w) in [(CGFloat(-190), CGFloat(60 + (k * 37) % 90)), (-20, CGFloat(50 + (k * 53) % 110))] { box(CGRect(x: x, y: 36 + CGFloat(k) * 15, width: w, height: 3), RGB(hex: light ? 0xD5D8DE : 0x3A3D46), 1.5) } }
        func notch() {
            let ear = CAShapeLayer()
            // The bat hangs under the housing itself, the others have their ear beside it.
            var t = CGAffineTransform(scaleX: unit, y: unit).translatedBy(x: home == .bat ? -92.5 : -19.5, y: -32)
            ear.path = NotchShape.path(width: home == .bat ? 185 : 223, height: 32, radius: home == .bat ? 10 : 11, fillet: home == .bat ? 0 : 5).copy(using: &t)
            ear.fillColor = .black
            stage.addSublayer(ear)
        }
        notch()
        if let creature { stage.addSublayer(creature) }
        if hides {
            // What is behind the camera cannot be seen.
            let cover = CAShapeLayer()
            var t = CGAffineTransform(scaleX: unit, y: unit)
            cover.path = CGPath(rect: CGRect(x: 18.5, y: -32, width: 185, height: 32), transform: &t)
            cover.fillColor = .black
            stage.addSublayer(cover)
        }
        if let pointer {
            let a = arrow(unit)
            a.position = CGPoint(x: pointer.x * unit, y: pointer.y * unit)
            stage.addSublayer(a)
        }
        cell.addSublayer(stage)
        return cell
    }

    /// Where the pretended pointer goes: points with times, smooth in between.
    public struct Path: Sendable {
        public var keys: [(t: Double, p: CGPoint)]
        public init(_ keys: [(t: Double, p: CGPoint)]) { self.keys = keys }

        func at(_ t: Double) -> CGPoint {
            guard let i = keys.firstIndex(where: { $0.t > t }) else { return keys.last?.p ?? .zero }
            guard i > 0 else { return keys[0].p }
            let a = keys[i - 1], b = keys[i], u = CGFloat((t - a.t) / max(1e-6, b.t - a.t)), s = u * u * (3 - 2 * u)
            return mix(a.p, b.p, s)
        }

        func pointer(_ t: Double) -> PlayPointer { PlayPointer(p: at(t), v: (at(t + 0.008) - at(t - 0.008)) * (1 / 0.016)) }
        var length: Double { keys.last?.t ?? 0 }

        /// "0:-40,30 0.5:20,60 …"
        public init?(_ s: String) {
            keys = s.split(separator: " ").compactMap { part in
                let q = part.split(separator: ":"), xy = q.count == 2 ? q[1].split(separator: ",").compactMap { Double($0) } : []
                guard let t = q.first.flatMap({ Double($0) }), xy.count == 2 else { return nil }
                return (t, CGPoint(x: xy[0], y: xy[1]))
            }
            if keys.isEmpty { return nil }
        }
    }

    /// One move from its place and back, `fps` pictures a second from `from` to `to`. `handover`: that many pictures more of
    /// the creature at home taking over from the pose it came back in, the way `MascotView.goOut(false, from:)` does.
    public static func move(_ kind: MascotKind, _ move: String, _ path: Path, fps: Double = 15, from: Double = 0, to: Double = 10, seed: UInt64 = 1, view: CGRect, unit: CGFloat, backing: CGFloat = 1, columns: Int = 8, light: Bool = false, handover: Int = 0) -> CGImage? {
        guard let m = PlayCast.moves(kind).first(where: { $0.name == move }) else { return nil }
        guard var b = PlayCast.body(kind, pose: MascotMoves.pose(.idle, kind).with(kind == .bat ? [.open: 0.9] : [:]), seed: seed) else { return nil }
        var cells: [CALayer] = [], t = 0.0, next = from, after = 0.0
        b.begin(m, path.pointer(0))
        while t <= to, after < 0.2 {
            if t >= next - 1e-6 {
                cells.append(scene(view, unit: unit, backing: backing, light: light, creature: picture(b, unit: unit, backing: backing), pointer: path.at(t), home: kind))
                next += 1 / fps
            }
            b.step(1.0 / 60, path.pointer(t))
            t += 1.0 / 60
            if b.isHome { after += 1.0 / 60 }
            if b.isHome, handover > 0 { break }
        }
        if handover > 0 {
            // The last picture outside, then the creature at home.
            cells.append(scene(view, unit: unit, backing: backing, light: light, creature: picture(b, unit: unit, backing: backing), pointer: path.at(t), home: kind))
            let base = MascotMoves.pose(.idle, kind).with([.ledge: kind == .bat ? 0 : 1])
            var rig = MascotRig(base: MascotView.handedOver(b.pose, base: base))
            rig.setBase(base)
            for _ in 0..<handover {
                let holder = CALayer(), art = MascotArt.make(kind, unit: unit, origin: .zero, backing: backing)
                var look = MascotLook()
                if kind == .bat { look.depth = MascotStance.below.depth; look.room = MascotStance.below.room; look.onBlack = MascotStance.below.onBlack }
                art.draw(rig.pose, look)
                art.root.setAffineTransform(CGAffineTransform(translationX: 0, y: -PlayCast.edge(kind) * unit))
                holder.addSublayer(art.root)
                cells.append(scene(view, unit: unit, backing: backing, light: light, creature: holder, pointer: path.at(t), home: kind))
                rig.step(1.0 / fps)
                t += 1.0 / fps
            }
        }
        return MascotSheet.grid(cells, columns: columns, backing: backing)
    }

    static func picture(_ b: any PlayBody, unit: CGFloat, backing: CGFloat) -> CALayer {
        let holder = CALayer()
        let kind: MascotKind = b is CatPlayer ? .cat : b is BatPlayer ? .bat : b is FlamePlayer ? .flame : .zembil
        let art = PlayCast.art(kind, unit: unit, origin: .zero, backing: backing)
        PlayCast.draw(b, art, MascotLook())
        holder.addSublayer(art.root)
        return holder
    }

    /// "Enough" as the creature at home plays it: `content`, `worn` or `sulk`, the pointer on `side`.
    public static func ending(_ kind: MascotKind, _ name: String, side: Double = -1, fps: Double = 15, unit: CGFloat = 2, backing: CGFloat = 2, columns: Int = 12) -> CGImage? {
        guard let e = PlayEnding(rawValue: name) else { return nil }
        let base = MascotMoves.pose(.idle, kind)
        var rig = MascotRig(base: base)
        rig.play(PlayEndings.script(kind, e, side: side, rope: base[.reach]) ?? MascotMoves.script(e == .content ? .joy : e == .worn ? .yawn : .dismay, kind))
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
            let c = MascotSheet.cell(kind, MascotSheet.Shot(title: "", mood: .idle, gesture: nil, at: 0), unit: unit, backing: backing, wallpaper: RGB(hex: 0x2B3A52), pose: pose)
            c.frame.origin = CGPoint(x: pad + CGFloat(i % columns) * (cw + pad), y: pad + CGFloat(i / columns) * (ch + pad))
            root.addSublayer(c)
        }
        return MascotSheet.image(root, size: size, backing: backing)
    }

    /// The creature at home, as it holds itself while teased: one picture per entry, with the pointer where it is.
    public static func stages(_ kind: MascotKind, pointer: [CGPoint], view: CGRect, unit: CGFloat, backing: CGFloat = 1, columns: Int = 6, light: Bool = false) -> CGImage? {
        let eyes = PlayCast.eyes(kind)
        var cells: [CALayer] = []
        for (i, p) in pointer.enumerated() {
            let side: CGFloat = p.x < 0 ? -1 : 1, look = CGPoint(x: p.x - eyes.x, y: p.y - eyes.y)
            // calm, bothered, away hidden, away peeping, then the same tucked for the bat
            let a: MascotAttitude?, tucked = kind == .bat && i >= 4
            switch i % 4 {
            case 0: a = nil
            case 1: a = .bothered(kind, side: side, look: look, tucked: tucked)
            case 2: a = .away(kind, side: side, look: look, peeping: false, housing: true, tucked: tucked)
            default: a = .away(kind, side: side, look: look, peeping: true, housing: true, tucked: tucked)
            }
            cells.append(scene(view, unit: unit, backing: backing, light: light, creature: resident(kind, a, tucked: tucked, unit: unit, backing: backing), pointer: p, home: kind, hides: kind != .bat))
        }
        return MascotSheet.grid(cells, columns: columns, backing: backing)
    }

    static func resident(_ kind: MascotKind, _ a: MascotAttitude?, tucked: Bool, unit: CGFloat, backing: CGFloat) -> CALayer {
        let holder = CALayer()
        let shift = a?.shift ?? .zero, lift = tucked ? 29 - (a?.peep ?? 0) : 0
        let art = MascotArt.make(kind, unit: unit, origin: .zero, backing: backing)
        var look = MascotLook()
        if kind == .bat { look.depth = MascotStance.below.depth; look.room = MascotStance.below.room; look.onBlack = MascotStance.below.onBlack }
        art.draw(MascotMoves.pose(.idle, kind).with([.ledge: kind == .bat ? 0 : 1]).with(a?.pose ?? [:]), look)
        art.root.setAffineTransform(CGAffineTransform(translationX: shift.x * unit, y: (shift.y - PlayCast.edge(kind) - lift) * unit))
        holder.addSublayer(art.root)
        // Behind the edge it cannot be seen.
        if tucked {
            let mask = CALayer()
            mask.frame = CGRect(x: -400 * unit, y: 0, width: 800 * unit, height: 400 * unit)
            mask.backgroundColor = CGColor(gray: 0, alpha: 1)
            holder.mask = mask
        }
        return holder
    }
}
