import AppKit

/// Film strips of the strolls, off screen: the menu bar with menu titles, the ear and the camera housing (which hides what
/// goes into it), a window under the bar and, if asked, a drawn pointer.
@MainActor
public enum StrollSheet {
    /// The housing and the ear as on a 14" or 16" MacBook Pro, in the creature's units from its home.
    nonisolated static func track(_ kind: MascotKind) -> StrollTrack {
        kind == .bat ? .below(home: 0, housing: -92.5...92.5) : .ear(home: 0, scale: 1, housing: 18.5...203.5, screen: -770...958)
    }

    /// The art a creature is drawn with while it strolls.
    static func art(_ kind: MascotKind, unit: CGFloat, origin: CGPoint, backing: CGFloat) -> MascotArt {
        kind == .cat ? CatStrollArt(unit: unit, origin: origin, backing: backing) : MascotArt.make(kind, unit: unit, origin: origin, backing: backing)
    }

    /// Draws the body; true if there was something to draw.
    @discardableResult
    static func paint(_ art: MascotArt, _ body: any StrollBody, _ look: MascotLook) -> Bool {
        if let c = body as? CatWalker, let a = art as? CatStrollArt { a.draw(c); return true }
        if let b = body as? any StrollPoser { b.paint(art, look); return true }
        return false
    }

    /// The piece of the screen a picture shows, in units from home, y down from the edge.
    static func scene(_ view: CGRect, unit: CGFloat, light: Bool, kind: MascotKind, creature: CALayer?, pointer: CGPoint?, label: String?) -> CALayer {
        let cell = CALayer()
        cell.frame = CGRect(x: 0, y: 0, width: view.width * unit, height: view.height * unit)
        cell.masksToBounds = true
        let stage = CALayer()
        stage.setAffineTransform(CGAffineTransform(translationX: -view.minX * unit, y: -view.minY * unit))
        func box(_ r: CGRect, _ c: RGB, _ radius: CGFloat = 0, _ alpha: CGFloat = 1) {
            let l = CALayer()
            l.frame = CGRect(x: r.minX * unit, y: r.minY * unit, width: r.width * unit, height: r.height * unit)
            l.backgroundColor = c.cg(alpha)
            l.cornerRadius = radius * unit
            stage.addSublayer(l)
        }
        let below = kind == .bat
        let housing: ClosedRange<CGFloat> = below ? -92.5...92.5 : 18.5...203.5
        box(CGRect(x: -900, y: -32, width: 1900, height: 33), RGB(hex: light ? 0xC9D4E6 : 0x36436A))
        box(CGRect(x: -900, y: 1, width: 1900, height: 400), RGB(hex: light ? 0xFAFAFB : 0x1E1F24), 6)
        for k in 0..<14 { for (x, w) in [(CGFloat(-190), CGFloat(60 + (k * 37) % 90)), (-20, CGFloat(50 + (k * 53) % 110)), (230, CGFloat(40 + (k * 29) % 120))] {
            box(CGRect(x: x, y: 36 + CGFloat(k) * 15, width: w, height: 3), RGB(hex: light ? 0xD5D8DE : 0x3A3D46), 1.5)
        } }
        // Menu titles end just before the ear; status items sit far to the right.
        var mx = housing.lowerBound - (below ? 8 : 46)
        for w in [CGFloat(34), 46, 28, 52, 40, 30, 44, 38, 50] {
            box(CGRect(x: mx - w, y: -20, width: w, height: 8), RGB(hex: light ? 0x2A2F3A : 0xE6E9F0), 2, 0.55)
            mx -= w + 18
        }
        var sx = housing.upperBound + 330
        for _ in 0..<8 { box(CGRect(x: sx, y: -22, width: 16, height: 12), RGB(hex: light ? 0x2A2F3A : 0xE6E9F0), 3, 0.5); sx += 30 }
        let ear = CAShapeLayer()
        var t = CGAffineTransform(scaleX: unit, y: unit).translatedBy(x: below ? housing.lowerBound : -19.5, y: -32)
        ear.path = NotchShape.path(width: below ? 185 : 223, height: 32, radius: below ? 10 : 11, fillet: below ? 0 : 5).copy(using: &t)
        ear.fillColor = .black
        stage.addSublayer(ear)
        if let creature { stage.addSublayer(creature) }
        // What is behind the camera cannot be seen: there are no pixels there.
        let cover = CAShapeLayer()
        var c = CGAffineTransform(scaleX: unit, y: unit).translatedBy(x: housing.lowerBound, y: -32)
        cover.path = NotchShape.path(width: 185, height: 32, radius: 10, fillet: 0).copy(using: &c)
        cover.fillColor = .black
        stage.addSublayer(cover)
        if let pointer {
            let a = PlaySheet.arrow(unit)
            a.position = CGPoint(x: pointer.x * unit, y: pointer.y * unit)
            stage.addSublayer(a)
        }
        cell.addSublayer(stage)
        if let label {
            let l = MascotSheet.text(label, max(8, unit * 3), light)
            l.frame = CGRect(x: 3, y: cell.frame.height - max(8, unit * 3) - 5, width: cell.frame.width, height: max(8, unit * 3) + 4)
            cell.addSublayer(l)
        }
        return cell
    }

    /// One outing from home to home. `follow`: each picture is that many units wide around the creature, else `view`.
    /// `hurry`: at that second the pointer comes and it goes home at once.
    public static func film(_ kind: MascotKind, outing name: String, seed: UInt64 = 1, fps: Double = 12, from: Double = 0, to: Double = 30,
                            unit: CGFloat = 3, backing: CGFloat = 1, columns: Int = 8, follow: CGFloat? = 90, view: CGRect? = nil,
                            light: Bool = false, hurry: Double? = nil, labels: Bool = true) -> CGImage? {
        let track = track(kind)
        var dice = MascotDice(seed: seed)
        guard let outing = StrollBook.make(name, kind, track, &dice), var body = StrollCast.body(kind, pose: MascotMoves.pose(.idle, kind), track: track, seed: seed) else { return nil }
        body.begin(outing)
        // From the top of the screen down; deeper where it goes below the bar.
        let top: CGFloat = -32, height: CGFloat = kind == .bat ? 84 : kind == .zembil ? (name == "market" ? 112 : 60) : 50
        var cells: [CALayer] = [], t = 0.0, next = from, called = false, hiddenShown = false
        let h = 1.0 / 120
        while t <= to, !body.isHome || t < 0.05 {
            if let at = hurry, t >= at, !called { called = true; body.comeHome(hurry: true) }
            if t >= next - 1e-6, body.rate > 0 || !hiddenShown {
                hiddenShown = body.rate == 0 && !body.isHome
                let v = view ?? CGRect(x: (body.position.x - (follow ?? 90) / 2).rounded(), y: top, width: follow ?? 90, height: height)
                let pointer: CGPoint? = hurry.map { t >= $0 - 0.4 ? pt(body.position.x - 20 + CGFloat(min(0.4, t - $0 + 0.4)) * 50, 60 - CGFloat(min(0.4, t - $0 + 0.4)) * 80) : pt(body.position.x - 20, 200) }
                cells.append(scene(v, unit: unit, light: light, kind: kind, creature: picture(kind, body, unit: unit, backing: backing), pointer: pointer,
                                   label: labels ? String(format: "%.2f %@", t, body.doing) : nil))
                next += 1 / fps
            } else if t >= next - 1e-6 {
                next += 1 / fps
            }
            if body.rate > 0 { hiddenShown = false }
            body.step(h)
            t += h
        }
        return MascotSheet.grid(cells, columns: columns, backing: backing)
    }

    static func picture(_ kind: MascotKind, _ body: any StrollBody, unit: CGFloat, backing: CGFloat) -> CALayer {
        let holder = CALayer()
        let art = art(kind, unit: unit, origin: CGPoint(x: 0, y: kind == .cat ? 0 : -PlayCast.edge(kind) * unit), backing: backing)
        var look = MascotLook()
        if kind == .bat { look.depth = 60; look.room = 60; look.onBlack = true }
        paint(art, body, look)
        holder.addSublayer(art.root)
        return holder
    }

    /// Several outings one under another, each at true size over the whole stretch and enlarged following the creature.
    public static func book(_ kind: MascotKind, outings: [String], seed: UInt64 = 1, fps: Double = 6, unit: CGFloat = 3, backing: CGFloat = 1, columns: Int = 10) -> [String: CGImage] {
        var out: [String: CGImage] = [:]
        for name in outings {
            if let i = film(kind, outing: name, seed: seed, fps: fps, unit: unit, backing: backing, columns: columns) { out[name] = i }
        }
        return out
    }
}

/// A creature drawn by its own art from a pose, moved as a whole: the bat, the flame, the basket.
protocol StrollPoser {
    @MainActor func paint(_ art: MascotArt, _ look: MascotLook)
}
