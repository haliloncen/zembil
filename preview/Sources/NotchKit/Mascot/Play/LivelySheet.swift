import AppKit

/// Pictures of the creature answering the pointer at home (docs/v2/play.md, "At once"): the eyes following it, a start at a
/// quick pass, a bounce at a click, the perk before its menu, and the jolt into bothered and away. Drawn without a window.
@MainActor
public enum LivelySheet {
    // l10n-scan: off (row names for the developer's pictures, not UI)
    static let rows = ["eyes follow", "quick pass: start", "click: boop", "right click: perk", "bothered: jolt", "away: jolt"]
    // l10n-scan: on

    /// One row per answer, `columns` pictures each, with the notch, a window under it and the pointer where it is.
    public static func reactions(_ kind: MascotKind, energy: MascotEnergy = .normal, columns: Int = 8, unit: CGFloat = 3, backing: CGFloat = 1, light: Bool = false,
                                 view: CGRect = CGRect(x: -60, y: -36, width: 110, height: 70)) -> CGImage? {
        let eyes = PlayCast.eyes(kind)
        let base = MascotMoves.pose(.idle, kind).with([.ledge: kind == .bat ? 0 : 1])
        var grid: [[CALayer]] = []

        // The eyes follow: the pointer goes round it, each picture where the gaze has settled.
        var rig = MascotRig(base: base)
        var cells: [CALayer] = []
        for i in 0..<columns {
            let a = Double(i) / Double(columns) * 2 * .pi + .pi
            let p = CGPoint(x: eyes.x + CGFloat(cos(a)) * 38, y: max(-8, eyes.y + CGFloat(sin(a)) * 26) + 10)
            rig.look(MascotGaze.toward(CGPoint(x: p.x - eyes.x, y: p.y - eyes.y), kind: kind, energy: energy, open: base[.open]))
            var t = 0.0
            while rig.step(1.0 / 30), t < 2 { t += 1.0 / 30 }
            cells.append(scene(kind, rig.pose, pointer: p, view: view, unit: unit, backing: backing, light: light))
        }
        grid.append(cells)

        // The answers, frame by frame.
        let pass = [CGPoint(x: -28, y: -6), CGPoint(x: -26, y: 40)]
        let click = CGPoint(x: eyes.x + 4, y: eyes.y + 6)
        for (r, path, fps) in [(MascotReaction.flinch(side: -1), pass, 20.0), (.boop, [click, click], 14), (.perk, [click, click], 12)] {
            var rig = MascotRig(base: base)
            rig.play(MascotReaction.script(r, kind, energy: energy))
            grid.append(frames(kind, &rig, fps: fps, count: columns) { u in mix(path[0], path[1], CGFloat(min(1, u * 4))) } draw: { pose, p in
                scene(kind, pose, pointer: p, view: view, unit: unit, backing: backing, light: light)
            })
        }

        // Teasing turns into bother, then it gets away: the jolt on top of the glide into the pose.
        let teaser = CGPoint(x: -30, y: 12), look = CGPoint(x: teaser.x - eyes.x, y: teaser.y - eyes.y)
        for (a, strong) in [(MascotAttitude.bothered(kind, side: -1, look: look, tucked: false), false),
                            (.away(kind, side: -1, look: look, peeping: false, housing: true, tucked: false), true)] {
            var rig = MascotRig(base: base)
            rig.setBase(base.with(a.pose))
            MascotView.jolt(&rig, kind, side: -1, strong: strong)
            grid.append(frames(kind, &rig, fps: 15, count: columns) { _ in teaser } draw: { pose, p in
                scene(kind, pose, shift: a.shift, pointer: p, view: view, unit: unit, backing: backing, light: light)
            })
        }
        return layout(grid, title: "\(kind.rawValue), \(energy.rawValue)", light: light, backing: backing)
    }

    private static func frames(_ kind: MascotKind, _ rig: inout MascotRig, fps: Double, count: Int, pointer: (Double) -> CGPoint,
                               draw: (MascotPose, CGPoint) -> CALayer) -> [CALayer] {
        var out: [CALayer] = [], t = 0.0, next = 0.0
        while out.count < count {
            if t >= next - 1e-9 { out.append(draw(rig.pose, pointer(t))); next += 1 / fps }
            rig.step(1.0 / 120)
            t += 1.0 / 120
        }
        return out
    }

    private static func scene(_ kind: MascotKind, _ pose: MascotPose, shift: CGPoint = .zero, pointer: CGPoint, view: CGRect, unit: CGFloat, backing: CGFloat, light: Bool) -> CALayer {
        let holder = CALayer()
        let art = MascotArt.make(kind, unit: unit, origin: .zero, backing: backing)
        var look = MascotLook()
        if kind == .bat { look.depth = MascotStance.below.depth; look.room = MascotStance.below.room; look.onBlack = MascotStance.below.onBlack }
        art.draw(pose, look)
        art.root.setAffineTransform(CGAffineTransform(translationX: shift.x * unit, y: (shift.y - PlayCast.edge(kind)) * unit))
        holder.addSublayer(art.root)
        return PlaySheet.scene(view, unit: unit, backing: backing, light: light, creature: holder, pointer: pointer, home: kind, hides: kind != .bat)
    }

    private static func layout(_ grid: [[CALayer]], title: String, light: Bool, backing: CGFloat) -> CGImage? {
        guard let first = grid.first?.first else { return nil }
        let pad: CGFloat = 4, label: CGFloat = 120, head: CGFloat = 22, w = first.frame.width, h = first.frame.height
        let columns = grid.map(\.count).max() ?? 1
        let size = CGSize(width: label + pad + CGFloat(columns) * (w + pad), height: head + pad + CGFloat(grid.count) * (h + pad))
        let root = CALayer()
        root.frame = CGRect(origin: .zero, size: size)
        root.backgroundColor = (light ? RGB(hex: 0xF4F5F7) : RGB(hex: 0x15181E)).cg()
        let t = MascotSheet.text(title, 13, light)
        t.frame = CGRect(x: pad + 2, y: 4, width: 400, height: 18)
        root.addSublayer(t)
        for (r, cells) in grid.enumerated() {
            let y = head + pad + CGFloat(r) * (h + pad)
            let name = MascotSheet.text(rows[r], 11, light)
            name.frame = CGRect(x: pad + 2, y: y + h / 2 - 8, width: label - 8, height: 16)
            root.addSublayer(name)
            for (i, c) in cells.enumerated() {
                c.frame.origin = CGPoint(x: label + pad + CGFloat(i) * (w + pad), y: y)
                root.addSublayer(c)
            }
        }
        return MascotSheet.image(root, size: size, backing: backing)
    }
}

/// What following the pointer costs, measured on a creature in a window far off every screen (x −30000) with a pretended
/// pointer: the process's CPU time and the drawn steps, first with the pointer far away and still, then going round the
/// creature within reach, looked at as often as the pointer watch looks near by (60 a second).
@MainActor
public enum LivelyCost {
    public struct Result: Sendable {
        public var idleCPU: Double, followCPU: Double, idleSteps: Int, followSteps: Int, looks: Int, seconds: Double
        /// The drawing the following causes, played on the rig and the art the way the view does at its display's pace
        /// (a view's display link does not tick off screen): pictures drawn and CPU per second of following.
        public var draws = 0, drawCPU = 0.0
        /// Milliseconds of CPU per second of each phase.
        public var line: String {
            // l10n-scan: off (measurement words, not UI)
            String(format: "idle %.2f ms/s; looking %.2f ms/s (%d looks); drawing %.1f pictures/s, %.2f ms/s (%.0f s each)",
                   idleCPU * 1000 / seconds, followCPU * 1000 / seconds, looks, Double(draws) / seconds, drawCPU * 1000 / seconds, seconds)
            // l10n-scan: on
        }
    }

    /// The pointer of the measurement: round the creature at 70 pt once in 2 s, resting one second in five.
    static func pointer(_ t: Double) -> CGPoint? {
        guard Int(t) % 5 != 4 else { return nil }
        let a = t * .pi
        return CGPoint(x: CGFloat(cos(a)) * 70, y: 40 + CGFloat(sin(a)) * 30)
    }

    static func cpu() -> Double {
        var u = rusage()
        getrusage(RUSAGE_SELF, &u)
        return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6
    }

    /// The drawing part: the same looks, the same quantisation and pace as `MascotView.watch`, on a rig and an art of its own.
    static func drawing(kind: MascotKind, energy: MascotEnergy, seconds: Double, lowPower: Bool) -> (draws: Int, cpu: Double) {
        let art = MascotArt.make(kind, unit: 1, origin: CGPoint(x: 50, y: 32), backing: 2)
        let base = MascotMoves.pose(.idle, kind)
        var rig = MascotRig(base: base), drawn = rig.pose, draws = 0
        let eyes = PlayCast.eyes(kind), look = MascotLook()
        let step = lowPower ? 0.22 : 0.09, pace = lowPower ? 15.0 : 30.0
        let start = cpu()
        var t = 0.0, nextTick = 0.0
        while t < seconds {
            if let p = pointer(t) {
                let g = MascotGaze.toward(CGPoint(x: p.x - eyes.x, y: p.y - eyes.y), kind: kind, energy: energy, lowPower: lowPower, open: base[.open])
                if g.differs(from: rig.gaze, by: step) { rig.look(g); rig.pace(pace) }
            } else if rig.gaze != nil {
                rig.look(nil)
            }
            // The display ticks at the rig's pace while it moves.
            while rig.isMoving, nextTick <= t {
                rig.step(1 / rig.rate)
                if MascotRig.differs(drawn, rig.pose) { autoreleasepool { art.draw(rig.pose, look) }; drawn = rig.pose; draws += 1 }
                nextTick += 1 / rig.rate
            }
            if !rig.isMoving { nextTick = t }
            t += 1.0 / 60
        }
        return (draws, cpu() - start)
    }

    public static func measure(kind: MascotKind, energy: MascotEnergy = .normal, seconds: Double = 10, lowPower: Bool = false, reduceMotion: Bool = false) -> Result {
        let view = MascotView(kind: kind, energy: energy, backing: 2, seed: 7)
        view.setConditions(lowPower: lowPower, reduceMotion: reduceMotion)
        let window = NSPanel(contentRect: CGRect(x: -30000, y: -30000, width: 120, height: 80), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        view.frame = window.contentView!.bounds
        window.contentView!.addSubview(view)
        view.move(to: MascotPlace(x: 60, y: 0), animated: false)
        window.orderFrontRegardless()
        // Let it arrive and settle.
        RunLoop.main.run(until: Date().addingTimeInterval(2))

        var r = Result(idleCPU: 0, followCPU: 0, idleSteps: 0, followSteps: 0, looks: 0, seconds: seconds)
        var c = cpu(), s = view.stats.steps
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
        r.idleCPU = cpu() - c
        r.idleSteps = view.stats.steps - s

        c = cpu(); s = view.stats.steps
        let start = CACurrentMediaTime()
        let eyes = PlayCast.eyes(kind)
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard let p = pointer(CACurrentMediaTime() - start) else { return }
                view.watch(CGPoint(x: p.x - eyes.x, y: p.y - eyes.y))
                r.looks += 1
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
        timer.invalidate()
        r.followCPU = cpu() - c
        r.followSteps = view.stats.steps - s
        view.watch(nil)
        window.orderOut(nil)
        window.close()
        (r.draws, r.drawCPU) = drawing(kind: kind, energy: energy, seconds: seconds, lowPower: lowPower)
        return r
    }
}
