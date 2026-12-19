import AppKit
import QuartzCore
import SwiftUI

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

/// Draws the island on one screen: notch shape on the built-in display, glass capsule elsewhere.
@MainActor
final class IslandPresenter {
    let displayID: CGDirectDisplayID
    let screenIndex: Int
    private(set) var geometry: ScreenGeometry
    /// Draws the shape. Click-through at rest, so ears never take a click meant for the menu bar; takes clicks only as a card.
    let panel = IslandPanel()
    /// Takes clicks and hover at rest: exactly the camera housing (or the capsule on a plain display).
    let hitPanel = IslandPanel()
    private let hitRoot = HitView(frame: .zero)
    private let root: IslandRootView
    private let shapeHost: ShapeHostView
    private let clip: FlippedView
    private var glass: NSView?
    private let content: FlippedView

    private(set) var hover = false
    private var forcedHover: Bool?
    private var gapCheck: Task<Void, Never>?
    private(set) var layout: IslandLayout
    private(set) var view: IslandView = .none
    private var contentKey = ""
    private var generation = 0
    private var ordered = false

    // Live references for value-only updates.
    private var mainGlyph: GlyphView?
    private var valueLabel: NSTextField?
    private var rowParts: [String: (GlyphView, NSTextField)] = [:]
    private(set) var buttons: [String: PillButton] = [:]

    var onHover: ((IslandPresenter, Bool) -> Void)?
    var onClick: ((IslandPresenter) -> Void)?
    var onOpenRow: ((String) -> Void)?
    var onAnswer: ((String, Bool) -> Void)?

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
        panel.setAccessibilityLabel("Terminal durumu")

        if geometry.kind == .plain {
            let g = NSGlassEffectView(frame: .zero)
            g.style = .regular
            g.tintColor = NSColor(srgbRed: 24 / 255, green: 24 / 255, blue: 26 / 255, alpha: 0.58)
            g.autoresizingMask = [.width, .height]
            // The system tint stays light over bright wallpapers; a dark veil gives the mock's smoky capsule.
            let veil = NSView(frame: .zero)
            veil.wantsLayer = true
            veil.layer?.backgroundColor = NSColor(srgbRed: 24 / 255, green: 24 / 255, blue: 26 / 255, alpha: 0.5).cgColor
            g.contentView = veil
            clip.addSubview(g, positioned: .below, relativeTo: content)
            glass = g
            shapeHost.isHidden = true
        }
        hitPanel.contentView = hitRoot
        hitPanel.level = level
        for r in [root, hitRoot] as [any IslandHitTarget] {
            r.onHover = { [weak self] _ in self?.evaluateHover() }
            r.onClick = { [weak self] in
                guard let self else { return }
                self.onClick?(self)
            }
        }
    }

    // MARK: - Hit area

    private var isCard: Bool { view == .toast || view == .ask || view == .list }

    /// The resting hit rect: the camera housing, or the capsule while it has something to show.
    private func restRect(focus: NotchItem?) -> CGRect? {
        if let n = geometry.notchRect { return n }
        guard let focus else { return nil }
        let v: IslandView = (focus.state == .done || focus.state == .failed) ? .dot : .mini
        return IslandLayout.make(v, geometry: geometry, focus: focus, listCount: 0).hitRect(in: geometry)
    }

    private(set) var currentRestRect: CGRect?

    /// Every area that takes clicks right now (AppKit global).
    var clickRects: [CGRect] {
        var out: [CGRect] = []
        if let r = currentRestRect { out.append(r) }
        if isCard { out.append(layout.hitRect(in: geometry)) }
        return out
    }

    private func placeHitPanel(focus: NotchItem?) {
        let rect = restRect(focus: focus)
        currentRestRect = rect
        guard let rect else { hitPanel.orderOut(nil); return }
        // Window frames are whole points; the drawn (hit-testable) fill keeps the exact half-point rect.
        let frame = CGRect(x: floor(rect.minX), y: floor(rect.minY), width: ceil(rect.maxX) - floor(rect.minX), height: ceil(rect.maxY) - floor(rect.minY))
        if hitPanel.frame != frame { hitPanel.setFrame(frame, display: false) }
        hitRoot.fill(CGRect(x: rect.minX - frame.minX, y: rect.minY - frame.minY, width: rect.width, height: rect.height), alpha: idleAlpha, radius: geometry.kind == .notch ? 10 : rect.height / 2, bottomOnly: geometry.kind == .notch)
        if !hitPanel.isVisible { hitPanel.orderFrontRegardless() }
    }

    /// Where the pointer is: on the island, in the gap between capsule and card, or elsewhere.
    private enum Pointer { case inside, gap, outside }
    private func pointer(card: CGRect?) -> Pointer {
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
            // Crossing from the capsule to its card: look again shortly, there is no exit event in the gap.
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
        set { panel.level = newValue; hitPanel.level = newValue }
    }

    func tearDown() {
        generation += 1
        gapCheck?.cancel()
        for w in [panel, hitPanel] { w.orderOut(nil); w.close() }
    }

    // MARK: - Rendering

    private var stageCenterX: CGFloat { IslandRootView.stageSize.width / 2 }

    private func shapeRect(_ l: IslandLayout) -> CGRect {
        CGRect(x: stageCenterX - l.width / 2, y: l.top, width: l.width, height: l.height)
    }

    private func shapePath(_ l: IslandLayout) -> CGPath {
        var t = CGAffineTransform(translationX: stageCenterX - l.width / 2, y: l.top)
        return NotchShape.path(width: l.width, height: l.height, radius: l.radius, fillet: l.fillet).copy(using: &t)!
    }

    /// Sets the window (= hit area) to `rect` and keeps the stage pinned.
    private func setWindowFrame(_ rect: CGRect) {
        // Window frames are whole points: round outward so the hit area never falls short of the shape.
        let r = CGRect(x: floor(rect.minX), y: floor(rect.minY), width: ceil(rect.maxX) - floor(rect.minX), height: ceil(rect.maxY) - floor(rect.minY))
        root.anchor = CGPoint(x: geometry.centerX, y: geometry.screenTop)
        panel.setFrame(r, display: false)
        root.placeStage()
    }

    func update(model: NotchModel, peek: Bool, suppressed: Bool, keyLabel: String, animated: Bool) {
        let focus = model.focus
        let active = Array(model.active.prefix(4))
        placeHitPanel(focus: suppressed && geometry.kind == .plain ? nil : focus)
        var v = model.view(hover: hover, peek: peek, suppressed: suppressed)
        if hover, forcedHover == nil {
            // A card can close or shrink under the pointer (answered, opened) without an exit event.
            let card: CGRect? = [.toast, .ask, .list].contains(v) ? IslandLayout.make(v, geometry: geometry, focus: focus, listCount: active.count).hitRect(in: geometry) : nil
            if pointer(card: card) == .outside {
                hover = false
                v = model.view(hover: false, peek: peek, suppressed: suppressed)
            }
        }
        if geometry.kind == .plain, v == .nudge { v = .none }
        let newLayout = IslandLayout.make(v, geometry: geometry, focus: focus, listCount: active.count)
        let oldLayout = layout
        let changed = newLayout != oldLayout || !ordered
        view = v
        layout = newLayout
        panel.ignoresMouseEvents = !isCard
        if changed { generation += 1 }
        let gen = generation
        let animate = animated && ordered && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        if changed {
            let oldRect = oldLayout.hitRect(in: geometry)
            let newRect = newLayout.hitRect(in: geometry)
            if geometry.kind == .plain && !newLayout.visible {
                // Nothing to show on a plain display: fade out, then leave the screen entirely.
                if animate {
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 0.18
                        root.animator().alphaValue = 0
                    }
                }
                Task { @MainActor [weak self] in
                    if animate { try? await Task.sleep(for: .milliseconds(200)) }
                    guard let self, self.generation == gen else { return }
                    self.panel.orderOut(nil)
                    self.ordered = false
                    self.root.alphaValue = 1
                }
            } else {
                setWindowFrame(animate ? oldRect.union(newRect) : newRect)
                if !ordered {
                    panel.orderFrontRegardless()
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
        }

        let key = contentKeyFor(v, focus: focus, active: active, keyLabel: keyLabel)
        if key != contentKey {
            contentKey = key
            buildContent(v, focus: focus, active: active, keyLabel: keyLabel, animate: animate)
        } else {
            refreshValues(focus: focus, active: active)
        }
    }

    private func animateShape(from old: IslandLayout, to new: IslandLayout, animate: Bool) {
        let rect = shapeRect(new)
        if geometry.kind == .notch {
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
        }
        clip.layer?.cornerRadius = new.radius
        (glass as? NSGlassEffectView)?.cornerRadius = new.radius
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
        guard geometry.kind == .notch, !layout.visible else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shapeHost.shape.fillColor = NSColor.clear.cgColor
        CATransaction.commit()
    }

    func applyIdleAlpha() { hitRoot.setAlpha(idleAlpha) }

    // MARK: - Content

    private func contentKeyFor(_ v: IslandView, focus: NotchItem?, active: [NotchItem], keyLabel: String) -> String {
        var k = "\(v.rawValue)|\(keyLabel)|"
        if let f = focus {
            let indeterminate = f.state == .busy && f.progress == nil
            k += "\(f.tab)|\(f.state.rawValue)|\(f.name)|\(f.text)|\(indeterminate)"
        }
        if v == .list {
            k += "|" + active.map { "\($0.tab):\($0.state.rawValue):\($0.name):\($0.progress == nil)" }.joined(separator: ",")
        }
        return k
    }

    private func buildContent(_ v: IslandView, focus: NotchItem?, active: [NotchItem], keyLabel: String, animate: Bool) {
        content.subviews.forEach { $0.removeFromSuperview() }
        mainGlyph = nil
        valueLabel = nil
        rowParts = [:]
        buttons = [:]
        guard let t = focus else { return }
        let plain = geometry.kind == .plain
        let n: CGFloat = plain ? 0 : geometry.notchHeight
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
        case .none, .nudge:
            return
        case .mini:
            if plain {
                mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: 14, y: 10), scale: 0.78)
                let l = makeLabel(attr(t.shortValue, .monospacedDigitSystemFont(ofSize: 12, weight: .semibold), .white, align: .right))
                let h = l.intrinsicContentSize.height
                l.frame = CGRect(x: 24, y: (20 - h) / 2, width: w - 24 - 10, height: h)
                content.addSubview(l)
                valueLabel = l
            } else {
                let ear = IslandLayout.earWidth
                mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: ear / 2, y: n / 2), scale: 0.95)
                let l = makeLabel(attr(t.shortValue, IslandFont.value(), .white, align: .center))
                let h = l.intrinsicContentSize.height
                l.frame = CGRect(x: w - ear, y: (n - h) / 2, width: ear, height: h)
                content.addSubview(l)
                valueLabel = l
            }
        case .dot:
            let c = plain ? CGPoint(x: layout.width / 2, y: 10) : CGPoint(x: IslandLayout.dotEarWidth / 2, y: n / 2)
            mainGlyph = glyph(GlyphKind(t), center: c, scale: 0.78)
        case .toast, .ask:
            let ask = v == .ask
            mainGlyph = glyph(GlyphKind(t), center: CGPoint(x: 34, y: n + (ask ? 32 : 33)), scale: 1.5)
            let cap = KeyCapView(label: keyLabel)
            let rowH: CGFloat = ask ? 64 : 64
            cap.setFrameOrigin(CGPoint(x: w - 18 - cap.frame.width, y: n + (rowH - 24) / 2))
            content.addSubview(cap)
            let textW = cap.frame.minX - 12 - 60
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
            let y1 = n + (rowH - (h1 + 2 + h2)) / 2
            l1.frame = CGRect(x: 60, y: y1, width: textW, height: h1)
            l2.frame = CGRect(x: 60, y: y1 + h1 + 2, width: textW, height: h2)
            content.addSubview(l1)
            content.addSubview(l2)
            if ask {
                let yes = PillButton(title: "Evet", primary: true)
                let no = PillButton(title: "Hayır", primary: false)
                let avail = w - 18 - 60
                let bw = (avail - 8) / 2
                yes.frame = CGRect(x: 60, y: n + rowH + 6, width: bw, height: 32)
                no.frame = CGRect(x: 60 + bw + 8, y: n + rowH + 6, width: bw, height: 32)
                let tab = t.tab
                yes.action = { [weak self] in self?.onAnswer?(tab, true) }
                no.action = { [weak self] in self?.onAnswer?(tab, false) }
                content.addSubview(yes)
                content.addSubview(no)
                buttons = ["yes": yes, "no": no]
            }
        case .list:
            for (i, it) in active.enumerated() {
                let row = ListRowView(frame: CGRect(x: 8, y: n + 2 + 46 * CGFloat(i), width: w - 16, height: 46))
                let g = GlyphView(size: 18)
                g.frame = CGRect(x: 14, y: 14, width: 18, height: 18)
                g.set(GlyphKind(it))
                row.addSubview(g)
                let value = makeLabel(attr(it.state == .busy ? it.shortValue : "", .monospacedDigitSystemFont(ofSize: 13, weight: .semibold), NSColor.white.withAlphaComponent(0.86), align: .right))
                let vw: CGFloat = 70
                let hv = value.intrinsicContentSize.height
                value.frame = CGRect(x: row.frame.width - 12 - vw, y: (46 - hv) / 2, width: vw, height: hv)
                let titleText = NSMutableAttributedString(attributedString: attr(it.name, .systemFont(ofSize: 13, weight: .semibold), .white))
                if !it.text.isEmpty {
                    titleText.append(attr("  " + it.text, .systemFont(ofSize: 12.5), NSColor.white.withAlphaComponent(0.66)))
                }
                let title = makeLabel(titleText)
                let ht = title.intrinsicContentSize.height
                title.frame = CGRect(x: 46, y: (46 - ht) / 2, width: value.frame.minX - 8 - 46, height: ht)
                row.addSubview(title)
                row.addSubview(value)
                let tab = it.tab
                row.action = { [weak self] in self?.onOpenRow?(tab) }
                content.addSubview(row)
                rowParts[it.tab] = (g, value)
            }
        }

        if animate, let layer = content.layer {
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
            layer.add(g, forKey: "rise")
        }
    }

    private func refreshValues(focus: NotchItem?, active: [NotchItem]) {
        guard let t = focus else { return }
        if let p = t.progress { mainGlyph?.setProgress(p) }
        if let l = valueLabel {
            let a = l.attributedStringValue
            let font = a.length > 0 ? (a.attribute(.font, at: 0, effectiveRange: nil) as? NSFont ?? IslandFont.value()) : IslandFont.value()
            let align = a.length > 0 ? ((a.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.alignment ?? .center) : (geometry.kind == .plain ? .right : .center)
            l.attributedStringValue = attr(t.shortValue, font, .white, align: align)
        }
        for it in active {
            guard let (g, v) = rowParts[it.tab] else { continue }
            if let p = it.progress { g.setProgress(p) }
            v.attributedStringValue = attr(it.state == .busy ? it.shortValue : "", .monospacedDigitSystemFont(ofSize: 13, weight: .semibold), NSColor.white.withAlphaComponent(0.86), align: .right)
        }
    }

    // MARK: - Diagnostics

    /// The current shape (fillets excluded) in AppKit global coordinates.
    var shapeFrameGlobal: CGRect {
        CGRect(x: geometry.centerX - layout.width / 2, y: geometry.screenTop - layout.top - layout.height, width: layout.width, height: layout.height)
    }

    var isOnScreen: Bool { ordered && panel.isVisible }

    /// `true` pins hover on; `false` returns to the real pointer position.
    func setHoverForTesting(_ h: Bool) {
        forcedHover = h ? true : nil
        hover = h || pointer(card: isCard ? layout.hitRect(in: geometry) : nil) != .outside
        onHover?(self, hover)
    }
}
