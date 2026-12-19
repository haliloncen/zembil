import AppKit
import ToolKit
import ToolMarks
import QuartzCore
import SwiftUI

/// What every display's island is told.
struct IslandScene {
    var model = NotchModel()
    /// Something happened: the card opens by itself for a while.
    var peek = false
    /// Something happened and no card opens by itself: the capsule says it in words for a while.
    var telling = false
    /// The body panel is open.
    var suppressed = false
    var keyLabel = ""
    var answers = false
    var details = true
    /// A line under the hover list that is about no tab (`NotchIsland.listFoot`).
    var foot: NSView?

    /// Its height in the list card.
    var footHeight: CGFloat { foot == nil ? 0 : NotchIsland.listFootHeight }
}

/// Spring of design B for the island (response 0.30 s, damping 0.80), as CA and SwiftUI values.
enum IslandSpring {
    static let response = 0.30
    static let damping = 0.80

    static func caSpring(keyPath: String) -> CASpringAnimation {
        let a = CASpringAnimation(keyPath: keyPath)
        a.mass = 1
        a.stiffness = pow(2 * .pi / response, 2)
        a.damping = 4 * .pi * damping / response
        a.duration = a.settlingDuration
        return a
    }

    static var swiftUI: Animation { .spring(response: response, dampingFraction: damping) }
    static var settle: Double { caSpring(keyPath: "x").settlingDuration }
}

/// The island on one screen: its windows and who hovers or clicks them, and the black shape that grows out of a camera housing.
/// `CapsulePresenter` draws it on displays without one.
@MainActor
class IslandPresenter {
    let displayID: CGDirectDisplayID
    let screenIndex: Int
    let geometry: ScreenGeometry
    /// Draws the shape. Click-through at rest, so ears never take a click meant for the menu bar; takes clicks only as a card.
    let panel = IslandPanel()
    /// Takes clicks and hover at rest: exactly the camera housing (or the capsule on a plain display).
    let hitPanel = IslandPanel()
    private let hitRoot = HitView(frame: .zero)
    let root: IslandRootView
    private let shapeHost: ShapeHostView
    private let clip: FlippedView
    private let content: FlippedView
    /// The creature living on this display; it stands above the shape and its content, so paws may reach over the edge.
    private(set) var mascot: MascotView?
    /// False while it should not be seen (a full-screen app hides the menu bar): the ear closes.
    private(set) var mascotAtHome = false
    var hasMascot: Bool { mascot != nil && mascotAtHome }
    /// Where a mascot that can hang stays. Set it before `setMascot`.
    var perch: MascotPerch = .below
    /// It hangs under the notch, in its own click-through window; the island keeps its plain shape then.
    var mascotHangs: Bool { mascot?.kind.canHangBelow == true && perch == .below && geometry.kind == .notch }
    /// It lives in the island itself: an ear of its own, and a place left of the text in the cards.
    private var inEar: Bool { hasMascot && !mascotHangs }
    private var perchWindow: PerchWindow?
    /// Distance of the hanging mascot from the middle of the edge.
    private var perchSpot: CGFloat = 0

    private(set) var hover = false
    private(set) var forcedHover: Bool?
    private var gapCheck: Task<Void, Never>?
    var layout: IslandLayout
    var view: IslandView = .none
    private var contentKey = ""
    private var generation = 0
    var ordered = false
    /// Drawn for a picture only (`IslandPicture`): its windows are never ordered in.
    var offscreen = false
    /// False while nobody can see this display or what is on it: nothing may tick then.
    var isSeen = true
    /// Other windows cover ours.
    var isCovered = false

    // Live references for value-only updates.
    private var mainGlyph: GlyphView?
    private var valueLabel: NSTextField?
    /// What the ring leaves free for the percentage; it stays centred there while it grows from %9 to %100.
    private var valueArea: CGRect?
    var rowParts: [String: (GlyphView, NSTextField)] = [:]
    var buttons: [String: PillButton] = [:]

    var onHover: ((IslandPresenter, Bool) -> Void)?
    var onClick: ((IslandPresenter) -> Void)?
    /// A right click on the resting island (the camera housing, or the capsule). True: somebody answered it.
    var onRightClick: ((IslandPresenter) -> Bool)?
    var onOpenRow: ((String) -> Void)?
    var onAnswer: ((String, Bool) -> Void)?
    /// A notice's pill: its tab and the action's id.
    var onAction: ((String, String) -> Void)?
    /// The foot line of the hover list was clicked; where it is on screen (AppKit global).
    var onFoot: ((CGRect) -> Void)?

    /// Alpha of the idle hit rect over the camera housing (0 = nothing drawn at all).
    var idleAlpha: CGFloat = 0.01

    init(displayID: CGDirectDisplayID, screenIndex: Int, geometry: ScreenGeometry, level: NSWindow.Level) {
        self.displayID = displayID
        self.screenIndex = screenIndex
        self.geometry = geometry
        layout = IslandLayout.make(.none, geometry: geometry, focus: nil, listCount: 0)
        root = IslandRootView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let s = IslandRootView.stageSize
        shapeHost = ShapeHostView(frame: CGRect(origin: .zero, size: s))
        clip = FlippedView(frame: .zero)
        content = FlippedView(frame: .zero)
        clip.layer?.masksToBounds = true
        clip.layer?.cornerCurve = .continuous
        content.autoresizingMask = [.width, .height]
        clip.addSubview(content)
        root.stage.addSubview(shapeHost)
        root.stage.addSubview(clip)
        panel.contentView = root
        panel.level = level
        panel.setAccessibilityLabel(NotchKitStrings.terminalStatus)
        hitPanel.contentView = hitRoot
        hitPanel.level = level
        hitRoot.onRightClick = { [weak self] in
            guard let self else { return false }
            return self.onRightClick?(self) ?? false
        }
        for r in [root, hitRoot] as [any IslandHitTarget] {
            r.onHover = { [weak self] _ in self?.evaluateHover() }
            r.onClick = { [weak self] in
                guard let self else { return }
                self.onClick?(self)
            }
        }
    }

    // MARK: - Hit area

    var isCard: Bool { view.isCard }

    private(set) var currentRestRect: CGRect?

    /// Every area that takes clicks right now (AppKit global).
    var clickRects: [CGRect] { restAndCard }

    final var restAndCard: [CGRect] {
        var out: [CGRect] = []
        if let r = currentRestRect { out.append(r) }
        if isCard { out.append(layout.hitRect(in: geometry)) }
        return out
    }

    /// - Parameter rect: the camera housing, or the capsule while it has something to show
    func placeHitPanel(_ rect: CGRect?) {
        currentRestRect = rect
        guard let rect, !offscreen else { hitPanel.orderOut(nil); return }
        // Window frames are whole points; the drawn (hit-testable) fill keeps the exact half-point rect.
        let frame = CGRect(x: floor(rect.minX), y: floor(rect.minY), width: ceil(rect.maxX) - floor(rect.minX), height: ceil(rect.maxY) - floor(rect.minY))
        if hitPanel.frame != frame { hitPanel.setFrame(frame, display: false) }
        hitRoot.fill(CGRect(x: rect.minX - frame.minX, y: rect.minY - frame.minY, width: rect.width, height: rect.height), alpha: idleAlpha, radius: geometry.kind == .notch ? 10 : rect.height / 2, bottomOnly: geometry.kind == .notch)
        if !hitPanel.isVisible { hitPanel.orderFrontRegardless() }
    }

    /// Where the pointer is: on the island, in the gap between capsule and card, or elsewhere.
    enum Pointer { case inside, gap, outside }
    func pointer(card: CGRect?) -> Pointer {
        let m = NSEvent.mouseLocation
        if let r = currentRestRect, r.insetBy(dx: -1, dy: -1).contains(m) { return .inside }
        guard let card else { return .outside }
        if card.insetBy(dx: -1, dy: -1).contains(m) { return .inside }
        if let r = currentRestRect, card.union(r).contains(m) { return .gap }
        return .outside
    }

    private func evaluateHover() {
        guard forcedHover == nil else { return }
        let where_ = pointer(card: isCard ? layout.hitRect(in: geometry) : nil)
        gapCheck?.cancel()
        gapCheck = nil
        if where_ == .gap {
            // Crossing from a resting place to its card: look again shortly, there is no exit event in the gap.
            gapCheck = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                self?.evaluateHover()
            }
        }
        let h = where_ != .outside
        guard h != hover else { return }
        hover = h
        onHover?(self, h)
    }

    var level: NSWindow.Level {
        get { panel.level }
        set { panel.level = newValue; hitPanel.level = newValue; perchWindow?.panel.level = newValue }
    }

    /// A card can close or shrink under the pointer (answered, opened) without an exit event. True: it is not over us any more.
    func dropHover(card: CGRect?) -> Bool {
        guard hover, forcedHover == nil, pointer(card: card) == .outside else { return false }
        hover = false
        return true
    }

    func tearDown() {
        generation += 1
        gapCheck?.cancel()
        for w in [panel, hitPanel] { w.orderOut(nil); w.close() }
        perchWindow?.close()
        perchWindow = nil
    }

    // MARK: - Rendering

    var stageCenterX: CGFloat { IslandRootView.stageSize.width / 2 }

    private func shapeRect(_ l: IslandLayout) -> CGRect {
        CGRect(x: stageCenterX + l.shift - l.width / 2, y: l.top, width: l.width, height: l.height)
    }

    private func shapePath(_ l: IslandLayout) -> CGPath {
        var t = CGAffineTransform(translationX: stageCenterX + l.shift - l.width / 2, y: l.top)
        return NotchShape.path(width: l.width, height: l.height, radius: l.radius, fillet: l.fillet, rightFillet: l.rightFillet).copy(using: &t)!
    }

    /// What the window must cover: the shape, and at rest (when it ignores the mouse) the paws, tail and drips below it.
    private func windowRect(_ l: IslandLayout, card: Bool) -> CGRect {
        let r = l.hitRect(in: geometry)
        guard inEar, !card else { return r }
        let below: CGFloat = 13
        return CGRect(x: r.minX - 3, y: r.minY - below, width: r.width + 6, height: r.height + below)
    }

    // MARK: - Mascot

    /// Gives this display the mascot, or takes it away.
    func setMascot(_ new: MascotView?) {
        guard new !== mascot else { return }
        mascot?.removeFromSuperview()
        perchWindow?.close()
        perchWindow = nil
        mascot = new
        mascotAtHome = false
        mascotIsOut = true
        guard let new else { return }
        new.tuck(false, animated: false)
        new.frame = CGRect(origin: .zero, size: IslandRootView.stageSize)
        new.isHidden = true
        if mascotHangs {
            perchWindow = PerchWindow(new, level: level)
        } else {
            host(new)
        }
    }

    /// Puts a mascot that does not hang below the edge where it lives.
    func host(_ mascot: MascotView) {
        // Below the content: the mark is its badge, the text is never covered.
        root.stage.addSubview(mascot, positioned: .below, relativeTo: clip)
    }

    /// Brings the mascot home or sends it away; the next `update` opens or closes its ear.
    func setMascotAtHome(_ home: Bool) { mascotAtHome = home }

    /// The window the mascot is drawn in.
    var mascotWindow: NSWindow { perchWindow?.panel ?? panel }

    /// The middle of the island's lower edge, AppKit global, while a mascot hangs there.
    var perchEdge: CGPoint? {
        hasMascot && mascotHangs ? CGPoint(x: geometry.centerX, y: geometry.screenTop - layout.top - layout.height) : nil
    }

    /// The hanging mascot pulls itself up behind the edge, or comes down again at `spot`.
    func tuckMascot(_ up: Bool, spot: CGFloat, animated: Bool = true) {
        guard mascotHangs, let mascot else { return }
        if !up, spot != perchSpot {
            perchSpot = spot
            hang(mascot, layout, animate: false)
        }
        mascot.tuck(up, animated: animated)
    }

    private func hang(_ mascot: MascotView, _ l: IslandLayout, animate: Bool) {
        guard let perchWindow else { return }
        let edge = l.top + l.height
        let x = perchWindow.place(centerX: geometry.centerX + perchSpot, screenTop: geometry.screenTop, edge: edge, over: panel)
        mascot.move(to: MascotPlace(x: x, y: edge, stance: .below, ledge: false, below: true), animated: animate)
    }

    /// The mascot's centre in AppKit global coordinates, for glances at the pointer.
    var mascotCenter: CGPoint? {
        guard let mascot else { return nil }
        let p = mascot.currentPlace
        if let w = perchWindow?.panel { return CGPoint(x: w.frame.minX + p.x, y: geometry.screenTop - p.y - 12) }
        let o = mascotOrigin
        return CGPoint(x: geometry.centerX - stageCenterX + o.x + p.x, y: geometry.screenTop - o.y - p.y - 18 * p.scale)
    }

    /// Where the mascot's coordinates begin, on the stage.
    var mascotOrigin: CGPoint { .zero }

    /// Where it stands in each view. In every resting view it is the same spot beside the notch; the island grows around it.
    /// In a card it comes down to the left of the text and gets bigger.
    func mascotPlace(_ v: IslandView, _ l: IslandLayout, _ kind: MascotKind) -> MascotPlace {
        let left = stageCenterX + l.shift - l.width / 2
        let n = geometry.notchHeight
        switch v {
        case .toast, .ask:
            return kind.hangs ? MascotPlace(x: left + 37, y: 0, stance: .card(kind, scale: 2), ledge: false, room: true) : MascotPlace(x: left + 35, y: n + 3, scale: 1.5, ledge: false)
        default:
            let x = stageCenterX - geometry.notchWidth / 2 - IslandLayout.perchInset
            return MascotPlace(x: x, y: kind.hangs ? 0 : l.height - n + (v == .list ? n - l.height : 0), stance: .beside(kind, height: n), ledge: v != .list)
        }
    }

    /// Sets the window (= hit area) to `rect` and keeps the stage pinned.
    func setWindowFrame(_ rect: CGRect) {
        // Window frames are whole points: round outward so the hit area never falls short of the shape.
        let r = CGRect(x: floor(rect.minX), y: floor(rect.minY), width: ceil(rect.maxX) - floor(rect.minX), height: ceil(rect.maxY) - floor(rect.minY))
        root.anchor = CGPoint(x: geometry.centerX, y: geometry.screenTop)
        panel.setFrame(r, display: false)
        root.placeStage()
    }

    private(set) var scene = IslandScene()

    /// Shows what the island is about now.
    final func update(_ new: IslandScene, animated: Bool) {
        scene = new
        render(animated: animated)
    }

    func render(animated: Bool) {
        let model = scene.model, peek = scene.peek, suppressed = scene.suppressed, keyLabel = scene.keyLabel, details = scene.details
        let creature = hasMascot, ear = inEar
        let focus = model.focus
        let active = Array(model.active.prefix(4))
        placeHitPanel(geometry.notchRect)
        var v = model.view(hover: hover, peek: peek, suppressed: suppressed, details: details, mascot: creature)
        if dropHover(card: v.isCard ? IslandLayout.make(v, geometry: geometry, focus: focus, listCount: active.count, foot: scene.footHeight).hitRect(in: geometry) : nil) {
            v = model.view(hover: false, peek: peek, suppressed: suppressed, details: details, mascot: creature)
        }
        var newLayout = IslandLayout.make(v, geometry: geometry, focus: focus, listCount: active.count, mascot: ear, foot: scene.footHeight)
        // The edge it hangs from is the housing's own; drawn black, it hides what is pulled up behind it on every picture too.
        if creature, !ear, v == .perch { newLayout.visible = true }
        let oldLayout = layout
        let wasCard = isCard
        let changed = newLayout != oldLayout || !ordered || creature != mascotWasHome
        view = v
        layout = newLayout
        panel.ignoresMouseEvents = !isCard
        if changed { generation += 1 }
        let gen = generation
        let animate = animated && ordered && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        if changed {
            let oldRect = windowRect(oldLayout, card: wasCard).union(mascotWasHome ? windowRect(oldLayout, card: false) : .null)
            let newRect = windowRect(newLayout, card: isCard)
            setWindowFrame(animate ? oldRect.union(newRect) : newRect)
            if !ordered {
                if !offscreen { panel.orderFrontRegardless() }
                ordered = true
                if hitPanel.isVisible { hitPanel.orderFrontRegardless() }
            }
            animateShape(from: oldLayout, to: newLayout, animate: animate)
            if animate {
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .seconds(IslandSpring.settle))
                    guard let self, self.generation == gen else { return }
                    self.setWindowFrame(newRect)
                    self.finishShape()
                }
            } else {
                finishShape()
            }
        }

        let key = contentKeyFor(v, focus: focus, active: active, keyLabel: keyLabel)
        if key != contentKey {
            contentKey = key
            buildContent(v, focus: focus, active: active, keyLabel: keyLabel, from: oldLayout, animate: animate)
        } else {
            refreshValues(focus: focus, active: active)
        }
        placeMascot(v, newLayout, animate: animate)
    }

    private var mascotWasHome = false
    /// It has not shown itself here yet: the next placement brings it in.
    var mascotIsOut = true

    func placeMascot(_ v: IslandView, _ l: IslandLayout, animate: Bool) {
        defer { mascotWasHome = hasMascot }
        guard let mascot else { return }
        if mascotAtHome {
            if mascotHangs { hang(mascot, l, animate: animate && !mascotIsOut) } else { mascot.move(to: mascotPlace(v, l, mascot.kind), animated: animate && !mascotIsOut) }
            if mascotIsOut {
                mascotIsOut = false
                mascot.isHidden = false
                mascot.alphaValue = 1
                mascot.handle(.appeared)
            }
        } else if !mascotIsOut {
            // The ear closes over it.
            mascotIsOut = true
            let leave = { @MainActor [weak self, weak mascot] in
                guard let self, let mascot, !self.mascotAtHome else { return }
                mascot.isHidden = true
                mascot.alphaValue = 1
                self.perchWindow?.panel.orderOut(nil)
            }
            guard animate else { leave(); return }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.14
                mascot.animator().alphaValue = 0
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(170))
                leave()
            }
        }
    }

    private func animateShape(from old: IslandLayout, to new: IslandLayout, animate: Bool) {
        let rect = shapeRect(new)
        let shape = shapeHost.shape
        let toPath = shapePath(new)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Opaque black whenever something is drawn; the idle rect stays (nearly) transparent.
        if new.visible || old.visible {
            shape.fillColor = NSColor.black.cgColor
        }
        if animate {
            let from = shape.presentation()?.path ?? shape.path ?? shapePath(old)
            let a = IslandSpring.caSpring(keyPath: "path")
            a.fromValue = from
            a.toValue = toPath
            shape.add(a, forKey: "path")
        }
        shape.path = toPath
        CATransaction.commit()
        clip.layer?.cornerRadius = new.radius
        if animate {
            NSAnimationContext.animate(IslandSpring.swiftUI) {
                clip.animator().frame = rect
            }
        } else {
            clip.frame = rect
        }
    }

    /// After the spring settles: an idle notch draws nothing.
    private func finishShape() {
        guard !layout.visible else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shapeHost.shape.fillColor = NSColor.clear.cgColor
        CATransaction.commit()
    }

    func applyIdleAlpha() { hitRoot.setAlpha(idleAlpha) }

    // MARK: - Content

    private func contentKeyFor(_ v: IslandView, focus: NotchItem?, active: [NotchItem], keyLabel: String) -> String {
        var k = "\(v.rawValue)|\(keyLabel)|\(scene.answers)|\(inEar)|"
        if let f = focus {
            let indeterminate = f.state == .busy && f.progress == nil
            k += "\(f.tab)|\(f.state.rawValue)|\(f.title)|\(f.name)|\(f.text)|\(indeterminate)|\(f.mark?.rawValue ?? "")|\(f.actions.map(\.title))"
        }
        if v == .list {
            k += "|" + active.map { "\($0.tab):\($0.state.rawValue):\($0.name):\($0.progress == nil):\($0.mark?.rawValue ?? "")" }.joined(separator: ",")
            k += "|foot \(scene.foot.map { ObjectIdentifier($0).hashValue } ?? 0)"
        }
        return k
    }

    private func buildContent(_ v: IslandView, focus: NotchItem?, active: [NotchItem], keyLabel: String, from oldLayout: IslandLayout, animate: Bool) {
        // Where the mark was, so it can glide to its new place instead of blinking out and in.
        let oldMark = mainGlyph.map { $0.frame.offsetBy(dx: shapeRect(oldLayout).minX, dy: shapeRect(oldLayout).minY) }
        defer { if animate { glideMark(from: oldMark, oldLayout) } }
        content.subviews.forEach { $0.removeFromSuperview() }
        mainGlyph = nil
        valueLabel = nil
        valueArea = nil
        rowParts = [:]
        buttons = [:]
        guard let t = focus else { return }
        let n = geometry.notchHeight
        let w = layout.width

        func glyph(_ kind: GlyphKind, center: CGPoint, scale: CGFloat) -> GlyphView {
            let size = 18 * scale
            let g = GlyphView(size: size)
            g.frame = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
            g.set(kind)
            content.addSubview(g)
            return g
        }

        switch v {
        case .none, .perch, .nudge:
            return
        case .mini where inEar:
            // The mascot is on the left, the state on the right: a mark, and the percentage when there is one.
            let x0 = IslandLayout.perchWidth + geometry.notchWidth
            let mid = n / 2
            if t.progress != nil {
                mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: x0 + 11.5, y: mid), scale: 0.72)
                let l = makeLabel(attr(t.shortValue, .monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold), .white, align: .center))
                let h = l.intrinsicContentSize.height
                let start = x0 + 18
                valueArea = CGRect(x: start, y: mid - h / 2, width: w - start - 1, height: h)
                centreValue(l)
                content.addSubview(l)
                valueLabel = l
            } else {
                mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: x0 + IslandLayout.markEarWidth / 2 - 1, y: mid), scale: 0.95)
            }
        case .dot where inEar:
            mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: w - (IslandLayout.markEarWidth - 4) / 2 - 1, y: n / 2), scale: 0.86)
        case .mini:
            let ear = IslandLayout.earWidth
            mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: ear / 2, y: n / 2), scale: 0.95)
            // Work without a number: the right ear says who works.
            if t.shortValue.isEmpty, let mark = t.mark {
                addMark(mark, side: 15, at: CGPoint(x: w - ear / 2 - 7.5, y: (n - 15) / 2), to: content)
                break
            }
            let l = makeLabel(attr(t.shortValue, IslandFont.value(), .white, align: .center))
            let h = l.intrinsicContentSize.height
            l.frame = CGRect(x: w - ear, y: (n - h) / 2, width: ear, height: h)
            content.addSubview(l)
            valueLabel = l
        case .dot:
            mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: IslandLayout.dotEarWidth / 2, y: n / 2), scale: 0.78)
        case .toast, .ask:
            let ask = v == .ask
            // With a mascot the text moves over for it, and the mark becomes its badge.
            let textX: CGFloat = inEar ? 74 : 60
            if inEar {
                // The basket that asks hangs lower: its card stays free.
                let low = mascot?.kind == .zembil && ask
                let badge = glyph(GlyphKind(t), center: mascot?.kind.hangs == true ? CGPoint(x: 59, y: n + (low ? 41 : 25)) : CGPoint(x: 57, y: n + 48), scale: 0.84)
                badge.halo = true // cut out of the mascot
                mainGlyph = badge
            } else {
                mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: 34, y: n + (ask ? 32 : 33)), scale: 1.5)
            }
            let cap = KeyCapView(label: keyLabel)
            let rowH: CGFloat = ask ? 64 : 64
            cap.setFrameOrigin(CGPoint(x: w - 18 - cap.frame.width, y: n + (rowH - 24) / 2))
            if !keyLabel.isEmpty { content.addSubview(cap) }
            let textW = (keyLabel.isEmpty ? w - 18 : cap.frame.minX - 12) - textX
            addText(t, to: content, x: textX, y: n, width: textW, height: rowH)
            if ask { addButtons(t, to: content, x: textX, y: n + rowH + 6, width: w - 18 - textX) }
        case .list:
            addRows(active, to: content, y: n + 2, width: w)
            addFoot(to: content, y: n + 2 + 46 * CGFloat(max(1, active.count)), width: w)
        }

        if animate {
            // Design B: content rises 8 pt and fades in over 0.24 s after a 0.05 s delay.
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            let rise = CABasicAnimation(keyPath: "transform.translation.y")
            rise.fromValue = -8
            rise.toValue = 0
            let g = CAAnimationGroup()
            g.animations = [fade, rise]
            g.duration = 0.24
            g.beginTime = CACurrentMediaTime() + 0.05
            g.fillMode = .backwards
            g.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
            // The mark glides on its own (below); everything else rises.
            for v in content.subviews where v !== mainGlyph || oldMark == nil { v.layer?.add(g, forKey: "rise") }
        }
    }

    /// A tool's mark in the island's white.
    @discardableResult
    func addMark(_ mark: ToolMark, side: CGFloat, at origin: CGPoint, to view: NSView) -> ToolMarkView {
        let v = ToolMarkView(side: side)
        v.frame = CGRect(origin: origin, size: CGSize(width: side, height: side))
        v.show(mark, ink: NSColor.white.withAlphaComponent(0.86))
        view.addSubview(v)
        return v
    }

    /// The two lines of a card: what happened and where, and what exactly.
    func addText(_ t: NotchItem, to content: NSView, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        let title = NSMutableAttributedString(attributedString: attr(t.title, IslandFont.title(), .white))
        let sub: NSAttributedString
        let mono = t.state == .failed || t.state == .waiting
        if t.text.isEmpty {
            sub = attr(t.name, IslandFont.sub(), NSColor.white.withAlphaComponent(0.66))
        } else {
            title.append(attr("  ·  " + t.name, IslandFont.sub(), NSColor.white.withAlphaComponent(0.66)))
            sub = mono ? attr(t.text, IslandFont.mono(), NSColor.white.withAlphaComponent(0.82)) : attr(t.text, IslandFont.sub(), NSColor.white.withAlphaComponent(0.66))
        }
        let l1 = makeLabel(title)
        let l2 = makeLabel(sub)
        let h1 = l1.intrinsicContentSize.height, h2 = l2.intrinsicContentSize.height
        let y1 = y + (height - (h1 + 2 + h2)) / 2
        // The tool's mark leads its sentence.
        let indent: CGFloat = t.mark == nil ? 0 : 20
        if let mark = t.mark { addMark(mark, side: 15, at: CGPoint(x: x, y: (y1 + (h1 - 15) / 2).rounded()), to: content) }
        l1.frame = CGRect(x: x + indent, y: y1, width: width - indent, height: h1)
        l2.frame = CGRect(x: x, y: y1 + h1 + 2, width: width, height: h2)
        content.addSubview(l1)
        content.addSubview(l2)
    }

    /// What one can do about a question: open its tab, or answer it here.
    func addButtons(_ t: NotchItem, to content: NSView, x: CGFloat, y: CGFloat, width: CGFloat) {
        let tab = t.tab
        // A notice's own pills (an update that is ready): the first is the primary one.
        if !t.actions.isEmpty {
            let bw = (width - 8 * CGFloat(t.actions.count - 1)) / CGFloat(t.actions.count)
            buttons = [:]
            for (i, action) in t.actions.enumerated() {
                let pill = PillButton(title: action.title, primary: i == 0)
                pill.frame = CGRect(x: x + (bw + 8) * CGFloat(i), y: y, width: bw, height: 32)
                let id = action.id
                pill.action = { [weak self] in self?.onAction?(tab, id) }
                content.addSubview(pill)
                buttons[id] = pill
            }
            return
        }
        guard scene.answers else {
            let open = PillButton(title: NotchKitStrings.openTab, primary: true)
            open.frame = CGRect(x: x, y: y, width: width, height: 32)
            open.action = { [weak self] in self?.onOpenRow?(tab) }
            content.addSubview(open)
            buttons = ["open": open]
            return
        }
        let yes = PillButton(title: NotchKitStrings.yes, primary: true)
        let no = PillButton(title: NotchKitStrings.no, primary: false)
        let bw = (width - 8) / 2
        yes.frame = CGRect(x: x, y: y, width: bw, height: 32)
        no.frame = CGRect(x: x + bw + 8, y: y, width: bw, height: 32)
        yes.action = { [weak self] in self?.onAnswer?(tab, true) }
        no.action = { [weak self] in self?.onAnswer?(tab, false) }
        content.addSubview(yes)
        content.addSubview(no)
        buttons = ["yes": yes, "no": no]
    }

    /// The hover list, one tab per row.
    func addRows(_ active: [NotchItem], to content: NSView, y: CGFloat, width w: CGFloat) {
        let now = RunClock.now
        for (i, it) in active.enumerated() {
            let row = ListRowView(frame: CGRect(x: 8, y: y + 46 * CGFloat(i), width: w - 16, height: 46))
            let g = GlyphView(size: 18)
            g.frame = CGRect(x: 14, y: 14, width: 18, height: 18)
            g.set(GlyphKind(it))
            row.addSubview(g)
            let value = makeLabel(rowValue(it, now: now))
            let vw = Self.rowValueWidth(it, now: now)
            let hv = value.intrinsicContentSize.height
            value.frame = CGRect(x: row.frame.width - 12 - vw, y: (46 - hv) / 2, width: vw, height: hv)
            let titleText = NSMutableAttributedString(attributedString: attr(it.name, .systemFont(ofSize: 13, weight: .semibold), .white))
            if !it.text.isEmpty {
                titleText.append(attr("  " + it.text, .systemFont(ofSize: 12.5), NSColor.white.withAlphaComponent(0.66)))
            }
            let title = makeLabel(titleText)
            let ht = title.intrinsicContentSize.height
            let left: CGFloat = it.mark == nil ? 46 : 66
            if let mark = it.mark { addMark(mark, side: 14, at: CGPoint(x: 46, y: 16), to: row) }
            title.frame = CGRect(x: left, y: (46 - ht) / 2, width: value.frame.minX - 8 - left, height: ht)
            row.addSubview(title)
            row.addSubview(value)
            let tab = it.tab
            row.action = { [weak self] in self?.onOpenRow?(tab) }
            content.addSubview(row)
            rowParts[it.tab] = (g, value)
        }
    }

    /// The line under the list that is about no tab: the app's view in a row that can be clicked, as the tabs' rows can.
    func addFoot(to content: NSView, y: CGFloat, width w: CGFloat) {
        guard let foot = scene.foot else { return }
        let h = NotchIsland.listFootHeight
        let row = ListRowView(frame: CGRect(x: 8, y: y, width: w - 16, height: h))
        foot.removeFromSuperview()
        foot.frame = CGRect(x: 14, y: (h - 18) / 2, width: row.frame.width - 28, height: 18)
        row.addSubview(foot)
        row.setAccessibilityElement(true)
        row.setAccessibilityRole(.button)
        row.setAccessibilityLabel(foot.accessibilityLabel())
        row.action = { [weak self, weak row] in
            guard let self, let row, let window = row.window else { return }
            onFoot?(window.convertToScreen(row.convert(row.bounds, to: nil)))
        }
        content.addSubview(row)
    }

    /// The place of a row's value: 70 pt, more for a running time from ten hours on ("10 sa 59 dk"), with its next text.
    static func rowValueWidth(_ it: NotchItem, now: Double) -> CGFloat {
        guard it.state == .busy, it.progress == nil, let started = it.started else { return 70 }
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .medium)
        return max(70, ceil((RunClock.room(now - started) as NSString).size(withAttributes: [.font: font]).width) + 4)
    }

    /// The percentage, or how long it has been running: quieter, it is not a result.
    private func rowValue(_ it: NotchItem, now: Double) -> NSAttributedString {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        if it.state == .busy, it.progress == nil, let started = it.started {
            return attr(RunClock.text(now - started), .monospacedDigitSystemFont(ofSize: 12.5, weight: .medium), NSColor.white.withAlphaComponent(0.66), align: .right)
        }
        return attr(it.state == .busy ? it.shortValue : "", font, NSColor.white.withAlphaComponent(0.86), align: .right)
    }

    func refreshRows(_ active: [NotchItem], now: Double) {
        for it in active {
            guard let (g, v) = rowParts[it.tab] else { continue }
            if let p = it.progress { g.setProgress(p) }
            v.attributedStringValue = rowValue(it, now: now)
        }
    }

    // MARK: - Running time

    /// The work whose time is on show here.
    var timed: [NotchItem] {
        view == .list ? scene.model.active.prefix(4).filter { $0.state == .busy && $0.progress == nil } : []
    }

    /// Seconds until a time on show changes; nil: there is none, or nobody sees it.
    func nextTimeChange(now: Double) -> Double? {
        guard isSeen, ordered else { return nil }
        return timed.compactMap { $0.started.map { RunClock.nextChange(after: now - $0) } }.min()
    }

    func refreshTime(now: Double) {
        if view == .list { refreshRows(timed, now: now) }
    }

    /// The mark travels from where it was in the last view to its new place, with the island's spring.
    private func glideMark(from old: CGRect?, _ oldLayout: IslandLayout) {
        guard let old, let g = mainGlyph, let layer = g.layer, g.frame.width > 0 else { return }
        // The clip view itself springs from the old shape to the new one; only the difference is left for the mark.
        let start = shapeRect(oldLayout).origin
        let s = old.width / g.frame.width
        let dx = old.minX - start.x - g.frame.minX, dy = old.minY - start.y - g.frame.minY
        let a = IslandSpring.caSpring(keyPath: "transform")
        a.fromValue = CATransform3DMakeAffineTransform(CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: dx, ty: dy))
        a.toValue = CATransform3DIdentity
        layer.add(a, forKey: "glide")
    }

    private func refreshValues(focus: NotchItem?, active: [NotchItem]) {
        guard let t = focus else { return }
        if let p = t.progress { mainGlyph?.setProgress(p) }
        if let l = valueLabel {
            let a = l.attributedStringValue
            let font = a.length > 0 ? (a.attribute(.font, at: 0, effectiveRange: nil) as? NSFont ?? IslandFont.value()) : IslandFont.value()
            let align = a.length > 0 ? ((a.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.alignment ?? .center) : .center
            l.attributedStringValue = attr(t.shortValue, font, .white, align: align)
            centreValue(l)
        }
        refreshRows(active, now: RunClock.now)
    }

    private func centreValue(_ l: NSTextField) {
        guard let area = valueArea else { return }
        // The cell needs 4 pt on each side; the label's intrinsic width leaves that out once the text has changed.
        let w = ceil(l.attributedStringValue.size().width) + 10
        l.frame = CGRect(x: area.midX - w / 2, y: area.minY, width: w, height: area.height)
    }

    // MARK: - Diagnostics

    /// The current shape (fillets excluded) in AppKit global coordinates.
    var shapeFrameGlobal: CGRect {
        layout.shapeFrame(in: geometry)
    }

    var isOnScreen: Bool { ordered && panel.isVisible }

    /// `true` pins hover on; `false` returns to the real pointer position.
    func setHoverForTesting(_ h: Bool) {
        forcedHover = h ? true : nil
        hover = h || pointer(card: isCard ? layout.hitRect(in: geometry) : nil) != .outside
        onHover?(self, hover)
    }
}
