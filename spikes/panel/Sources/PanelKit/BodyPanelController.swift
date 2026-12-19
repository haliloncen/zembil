import AppKit
import QuartzCore

/// How show/hide moves the sheet.
public enum AnimationStyle: String, Sendable {
    /// Fixed-size window; the sheet's layer is scaled and moved out of the notch (design B).
    case transform
    /// Fallback: window origin plus alpha at constant size.
    case window
}

/// Owns the body panel: placement on the pointer's screen, presets, backdrop, and the
/// interruptible drop animation driven by the view's display link.
@MainActor
public final class BodyPanelController: NSObject {
    public let panel: BodyPanel
    public let sheet: SheetView
    private let root: PanelRootView

    public var preset: PanelPreset = .ust {
        didSet {
            sheet.chrome.preset = preset
            if panel.isVisible { relayout(on: currentScreenOrPointer()) }
        }
    }
    /// Index into `NSScreen.screens`; nil = the screen that holds the pointer.
    public var forcedScreenIndex: Int?
    public var animationStyle: AnimationStyle = .transform
    /// Slow motion factor for captures (1 = real speed).
    public var animationScale: Double = 1
    /// nil = display link default.
    public var frameRateRange: CAFrameRateRange? = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
    public var reduceMotionOverride: Bool?
    public var log: (String) -> Void = { print($0) }
    public var onSettled: ((Bool) -> Void)?

    public private(set) var geometry: ScreenGeometry?
    public private(set) var sheetRectInWindow: CGRect = .zero
    public private(set) var originRectInWindow: CGRect = .zero
    public private(set) var wantShown = false
    public private(set) var lastStats: [FrameStats] = []
    public private(set) var frozenProgress: Double?

    private var a = Spring(0)  // width (and horizontal travel)
    private var b = Spring(0)  // drop (height and vertical travel)
    private var link: CADisplayLink?
    private var lastTimestamp: CFTimeInterval?
    private var lastTarget: CFTimeInterval?
    private var stats: FrameStats?
    private var finalWindowOrigin: CGPoint = .zero

    public var reduceMotion: Bool {
        reduceMotionOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    public init(content: NSView, theme: TerminalTheme = .tabbyDefault) {
        panel = BodyPanel(contentRect: CGRect(x: 0, y: 0, width: 800, height: 500))
        root = PanelRootView(frame: CGRect(x: 0, y: 0, width: 800, height: 500))
        sheet = SheetView(content: content, theme: theme)
        super.init()
        panel.contentView = root
        panel.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        root.addSubview(sheet)
        panel.initialFirstResponder = content
        sheet.onBackdropChange = { [weak self] in self?.updateShadow() }
        sheet.chrome.onPreset = { [weak self] p in self?.preset = p }
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(accessibilityChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    public var isVisible: Bool { panel.isVisible }
    public var progress: Double { min(a.value, b.value) }

    // MARK: screens

    public func targetScreen() -> NSScreen {
        if let i = forcedScreenIndex, i >= 0, i < NSScreen.screens.count { return NSScreen.screens[i] }
        return screenForPointer() ?? NSScreen.screens[0]
    }

    private func currentScreenOrPointer() -> NSScreen {
        if let g = geometry, g.index < NSScreen.screens.count, forcedScreenIndex == nil || forcedScreenIndex == g.index {
            return NSScreen.screens[g.index]
        }
        return targetScreen()
    }

    /// Fixed-size window = sheet ∪ drop origin, so the sheet can leave the notch without resizing the window.
    public func relayout(on screen: NSScreen) {
        let g = ScreenGeometry(screen: screen)
        geometry = g
        let sheetG = g.sheetFrame(preset: preset)
        let originG = g.dropOrigin
        // 12 pt of air at the sides and below for the glass's own shadow; equals the screen gap, so the
        // window never leaves the display.
        let air = PanelMetrics.gap
        let grown = CGRect(x: sheetG.minX - air, y: sheetG.minY - air, width: sheetG.width + 2 * air, height: sheetG.height + air)
        let win = grown.union(originG).integral
        sheet.layer?.transform = CATransform3DIdentity
        panel.setFrame(win, display: false)
        finalWindowOrigin = win.origin
        root.frame = CGRect(origin: .zero, size: win.size)
        sheetRectInWindow = sheetG.offsetBy(dx: -win.minX, dy: -win.minY)
        originRectInWindow = originG.offsetBy(dx: -win.minX, dy: -win.minY)
        sheet.frame = sheetRectInWindow
        sheet.layoutSubtreeIfNeeded()
        apply()
        log("layout screen=\(g.index) \(g.name) notch=\(g.hasNotch) maxFPS=\(g.maxFPS) sheet=\(fmt(GlobalCoords.topLeft(sheetG))) window=\(fmt(GlobalCoords.topLeft(win)))")
    }

    @objc private func screensChanged() {
        guard panel.isVisible else { return }
        log("screen parameters changed: rebuilding")
        relayout(on: currentScreenOrPointer())
    }

    @objc private func accessibilityChanged() {
        log("accessibility options changed: rt=\(sheet.reduceTransparency) ic=\(sheet.increaseContrast) rm=\(reduceMotion)")
        sheet.rebuildBackdrop()
    }

    // MARK: show / hide

    public func toggle() { wantShown ? hide() : show() }

    public func show(makeKey: Bool = true) {
        frozenProgress = nil
        let wasHidden = !panel.isVisible
        if wasHidden {
            relayout(on: targetScreen())
            a.jump(to: 0)
            b.jump(to: 0)
            apply()
        }
        if !wasHidden { logRetarget("show") }
        wantShown = true
        panel.hasShadow = false
        panel.level = .statusBar  // above the menu bar while it leaves the notch
        if makeKey {
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(sheet.terminal.content)
        } else {
            panel.orderFrontRegardless()
        }
        a.animate(to: 1, response: 0.26 * animationScale, damping: 0.88)
        b.animate(to: 1, response: 0.31 * animationScale, damping: 0.80)
        start(label: wasHidden ? "show" : "show(retarget)")
    }

    public func hide() {
        frozenProgress = nil
        guard panel.isVisible else { wantShown = false; return }
        if link != nil { logRetarget("hide") }
        wantShown = false
        sheet.chrome.setPositionMenu(open: false)
        panel.hasShadow = false
        panel.level = .statusBar
        a.animate(to: 0, response: 0.21 * animationScale, damping: 1)
        b.animate(to: 0, response: 0.19 * animationScale, damping: 1)
        start(label: "hide")
    }

    /// Holds the sheet at a fixed progress (for mid-animation captures).
    public func freeze(_ q: Double, makeKey: Bool = false) {
        stopLink()
        if !panel.isVisible {
            relayout(on: targetScreen())
            panel.level = .statusBar
            if makeKey { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
        }
        frozenProgress = q
        wantShown = true
        a.jump(to: q)
        b.jump(to: q)
        apply()
    }

    /// Interruption keeps position and velocity; logged so tests can prove there is no jump.
    private func logRetarget(_ to: String) {
        log(String(format: "retarget → %@ at width=%.3f (v %.2f) drop=%.3f (v %.2f)", to, a.value, a.velocity, b.value, b.velocity))
    }

    private func start(label: String) {
        if reduceMotion {
            a.jump(to: a.target)
            b.jump(to: b.target)
            apply()
            finish()
            return
        }
        let expected = 1000.0 / Double(max(1, geometry?.maxFPS ?? 60))
        if link == nil || stats == nil {
            stats = FrameStats(label: label, expectedMs: expected)
        } else {
            stats?.label += "→" + label
        }
        guard link == nil else { return }
        let l = sheet.displayLink(target: self, selector: #selector(tick(_:)))
        if let r = frameRateRange { l.preferredFrameRateRange = r }
        l.add(to: .main, forMode: .common)
        link = l
        lastTimestamp = nil
        lastTarget = nil
    }

    @objc private func tick(_ l: CADisplayLink) {
        if let t = lastTimestamp { stats?.add((l.timestamp - t) * 1000) }
        lastTimestamp = l.timestamp
        let dt = lastTarget.map { min(0.034, max(0.001, l.targetTimestamp - $0)) } ?? l.duration
        lastTarget = l.targetTimestamp
        let la = a.step(dt), lb = b.step(dt)
        if stats?.visualMs == nil, abs(a.target - a.value) < 0.01, abs(b.target - b.value) < 0.01, let s = stats {
            stats?.visualMs = (l.targetTimestamp - s.startedAt) * 1000
        }
        apply()
        if !la && !lb { finish() }
    }

    /// Shadow once the sheet rests; off while it moves (the system cuts it from the alpha shape).
    /// Glass modes never use the system shadow: glass draws its own soft shadow outside its edge, the system
    /// hairline then follows that larger shape and leaves a broken outline at the corners.
    public var wantsShadow = true { didSet { updateShadow() } }

    private func updateShadow() {
        let glass = sheet.effectiveMode == .glass || sheet.effectiveMode == .glassSibling
        let on = wantsShadow && !glass && wantShown && panel.isVisible && link == nil && frozenProgress == nil
        panel.hasShadow = on
        if on { panel.invalidateShadow() }
    }

    private func stopLink() {
        link?.invalidate()
        link = nil
    }

    private func finish() {
        stopLink()
        if var s = stats {
            s.durationMs = (CACurrentMediaTime() - s.startedAt) * 1000
            lastStats.append(s)
            if lastStats.count > 20 { lastStats.removeFirst() }
            log(s.line)
        }
        stats = nil
        if wantShown {
            panel.level = .floating
            updateShadow()
            onSettled?(true)
        } else {
            panel.orderOut(nil)
            sheet.layer?.transform = CATransform3DIdentity
            panel.alphaValue = 1
            onSettled?(false)
        }
    }

    // MARK: drawing one animation state

    /// Rect the sheet occupies at (a, b), window coordinates (design B `drawSheet`).
    public func animatedRect(a av: Double, b bv: Double) -> CGRect {
        let f = sheetRectInWindow, o = originRectInWindow
        let ca = CGFloat(av), cb = CGFloat(bv)
        let w = max(o.width, lerp(o.width, f.width, ca))
        let h = max(o.height, lerp(o.height, f.height, cb))
        let x = lerp(o.midX, f.midX, ca) - w / 2
        let top = lerp(o.maxY, f.maxY, cb)
        return CGRect(x: x, y: top - h, width: w, height: h)
    }

    /// Current animated sheet rect in global top-left coordinates (for captures).
    public var animatedRectTopLeft: CGRect {
        let r = animationStyle == .transform ? animatedRect(a: a.value, b: b.value) : sheetRectInWindow
        let wf = panel.frame
        return GlobalCoords.topLeft(r.offsetBy(dx: wf.minX, dy: wf.minY))
    }

    private func apply() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let q = CGFloat(min(a.value, b.value))
        switch animationStyle {
        case .transform:
            guard let layer = sheet.layer, sheetRectInWindow.width > 0 else { break }
            let f = sheetRectInWindow
            let r = animatedRect(a: a.value, b: b.value)
            let sx = r.width / f.width, sy = r.height / f.height
            // p' = A + M(p - A), M(v) = S v + t;  want f.center → r.center
            let anchor = layer.position
            let tx = r.midX - sx * f.midX - anchor.x + sx * anchor.x
            let ty = r.midY - sy * f.midY - anchor.y + sy * anchor.y
            layer.transform = CATransform3DConcat(CATransform3DMakeScale(sx, sy, 1), CATransform3DMakeTranslation(tx, ty, 0))
            sheet.setProgress(q)
            panel.alphaValue = 1
        case .window:
            sheet.layer?.transform = CATransform3DIdentity
            sheet.setProgress(1)
            let slide: CGFloat = 56
            panel.setFrameOrigin(CGPoint(x: finalWindowOrigin.x, y: finalWindowOrigin.y + (1 - CGFloat(b.value)) * slide))
            panel.alphaValue = clamp01(q * 1.25)
        }
        CATransaction.commit()
    }

    // MARK: state for tools

    public func stateDictionary() -> [String: Any] {
        let wf = panel.frame
        let sheetG = sheetRectInWindow.offsetBy(dx: wf.minX, dy: wf.minY)
        var d: [String: Any] = [
            "visible": panel.isVisible,
            "wantShown": wantShown,
            "isKey": panel.isKeyWindow,
            "appActive": NSApp.isActive,
            "keyWindowIsPanel": NSApp.keyWindow === panel,
            "firstResponder": panel.firstResponder.map { String(describing: type(of: $0)) } ?? "nil",
            "firstResponderIsContent": panel.firstResponder === sheet.terminal.content,
            "level": panel.level.rawValue,
            "alpha": panel.alphaValue,
            "progress": progress,
            "frozen": frozenProgress.map { $0 as Any } ?? NSNull(),
            "preset": preset.rawValue,
            "requestedMode": sheet.requestedMode.rawValue,
            "effectiveMode": sheet.effectiveMode.rawValue,
            "opacity": sheet.opacity,
            "effectiveOpacity": sheet.effectiveOpacity,
            "vevMaterial": sheet.vevMaterial.rawValue,
            "reduceTransparency": sheet.reduceTransparency,
            "increaseContrast": sheet.increaseContrast,
            "reduceMotion": reduceMotion,
            "animationStyle": animationStyle.rawValue,
            "animationScale": animationScale,
            "frameRateRange": frameRateRange.map { [$0.minimum, $0.maximum, $0.preferred ?? 0] as Any } ?? NSNull(),
            "sheetTL": rectArray(GlobalCoords.topLeft(sheetG)),
            "windowTL": rectArray(GlobalCoords.topLeft(wf)),
            "animatedTL": rectArray(animatedRectTopLeft),
            "lastPacing": lastStats.suffix(6).map { $0.summary },
        ]
        if let g = geometry {
            d["screen"] = ["index": g.index, "name": g.name, "hasNotch": g.hasNotch, "maxFPS": g.maxFPS,
                           "menuBar": g.menuBarHeight, "scale": g.scale, "frameTL": rectArray(GlobalCoords.topLeft(g.frame))]
        }
        if let p = sheet.terminal.content as? PlaceholderTerminalView {
            let s = GlobalCoords.topLeft(sheetG)
            let rows = p.measurementLines
            let top = p.rowTop(rows.lowerBound)
            let height = CGFloat(rows.count) * p.cellHeight
            let textW = p.measurementTextWidth
            let fg0 = PanelMetrics.sidePad, fg1 = PanelMetrics.sidePad + min(textW, 520)
            let bg1 = s.width - 40, bg0 = max(PanelMetrics.sidePad + textW + 40, bg1 - 280)
            d["measure"] = ["rectTL": rectArray(CGRect(x: s.minX, y: s.minY + top, width: s.width, height: height)),
                            "fgSpan": [fg0, fg1], "bgSpan": [bg0, bg1],
                            "font": p.font.fontName, "cell": [p.cellWidth, p.cellHeight]]
            d["keys"] = ["keyDown": p.keyDownCount, "flagsChanged": p.flagsChangedCount, "typed": p.typed, "last": p.lastKeyCharacters]
            d["scrolling"] = p.isScrolling
            d["scrolledFrames"] = p.scrolledFrames
        }
        return d
    }
}

func rectArray(_ r: CGRect) -> [Double] { [r.minX, r.minY, r.width, r.height].map { round2(Double($0)) } }
func fmt(_ r: CGRect) -> String { "\(Int(r.minX)),\(Int(r.minY)) \(Int(r.width))x\(Int(r.height))" }
