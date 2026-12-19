import AppKit
import QuartzCore

/// What the creature's menu offers (a right click on it).
public enum MascotMenuItem: String, CaseIterable, Sendable {
    /// A walk along the menu bar, now.
    case stroll
    /// A game with the pointer, now.
    case play

    var title: String {
        switch self {
        case .stroll: return NotchKitStrings.takeAStroll
        case .play: return NotchKitStrings.play
        }
    }

    var symbol: String {
        switch self {
        // Paws for every creature (a walking person would be nobody's).
        case .stroll: return "pawprint.fill"
        case .play: return "sparkles"
        }
    }
}

/// The small glass menu under the creature. Its window never becomes key and never activates the app; it closes on any click
/// elsewhere, when the island has news, and by itself when nobody comes near it.
@MainActor
final class MascotMenu {
    var onChoose: ((MascotMenuItem) -> Void)?
    /// It opened (true) or closed (false).
    var onShowing: ((Bool) -> Void)?
    private let panel = IslandPanel()
    private var view: MascotMenuView?
    private var monitors: [Any] = []
    private var idle: Timer?
    /// Without the pointer on it for this long, it goes.
    static let patience = 8.0

    var isOpen: Bool { view?.isClosing == false && panel.isVisible }
    var items: [MascotMenuItem] { view?.items ?? [] }
    // l10n-scan: off (window state for ctl, not UI)
    var info: String { isOpen ? "menu \(items.map(\.rawValue)) at \(panel.frame)" : "menu closed" }
    // l10n-scan: on

    init() {
        panel.ignoresMouseEvents = false
        panel.acceptsMouseMovedEvents = true
        panel.level = .popUpMenu
        panel.setAccessibilityElement(false)
    }

    /// Opens under `point` (AppKit global; the creature that was clicked), below the menu bar whose lower edge is `barBottom`,
    /// inside `screen`.
    func show(_ items: [MascotMenuItem], at point: CGPoint, barBottom: CGFloat, screen: CGRect, appearance: NSAppearance? = nil) {
        close(animated: false)
        guard !items.isEmpty else { return }
        let v = MascotMenuView(items: items)
        v.appearance = appearance
        v.restyle()
        v.run = { [weak self] item in
            // What was chosen starts first, while everything still waits for it (the bat stays down for its stroll); then
            // the menu goes.
            self?.onChoose?(item)
            self?.close(animated: true)
        }
        v.onHover = { [weak self] in self?.armIdle() }
        let size = v.idealSize
        var x = point.x - 18
        x = min(max(x, screen.minX + 6), screen.maxX - size.width - 6)
        let top = min(point.y - 6, barBottom - 3)
        let frame = CGRect(x: x, y: top - size.height, width: size.width, height: size.height)
        panel.setFrame(frame, display: false)
        v.frame = CGRect(origin: .zero, size: size)
        panel.contentView = v
        view = v
        panel.orderFrontRegardless()
        v.appear()
        listen()
        armIdle()
        onShowing?(true)
    }

    func close(animated: Bool = true) {
        idle?.invalidate()
        idle = nil
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        guard let v = view else { return }
        view = nil
        defer { onShowing?(false) }
        if animated, panel.isVisible {
            v.disappear { [weak self] in
                // Opened again meanwhile: the window stays.
                guard let self, self.view == nil else { return }
                self.panel.orderOut(nil)
            }
        } else {
            panel.orderOut(nil)
        }
    }

    /// Any click elsewhere closes it, in another app or in one of our windows.
    private func listen() {
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }) { monitors.append(m) }
        if let m = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] e in
            MainActor.assumeIsolated { if e.window !== self?.panel { self?.close() } }
            return e
        }) { monitors.append(m) }
    }

    private func armIdle() {
        idle?.invalidate()
        let t = Timer(timeInterval: Self.patience, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.view?.isHovered != true else { self?.armIdle(); return }
                self.close()
            }
        }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        idle = t
    }

    /// The same as a click on a row (demo, tests).
    @discardableResult
    func chooseForTesting(_ item: MascotMenuItem) -> Bool {
        guard let v = view, let i = v.items.firstIndex(of: item) else { return false }
        v.choose(i)
        return true
    }

    /// The menu drawn without the window server, glass replaced by a plate of its tint.
    static func picture(_ items: [MascotMenuItem], dark: Bool, hover: MascotMenuItem? = nil, scale: CGFloat = 2) -> CGImage? {
        let v = MascotMenuView(items: items, standIn: true)
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        v.appearance = appearance
        let size = v.idealSize
        let margin: CGFloat = 14
        let bounds = CGRect(x: 0, y: 0, width: size.width + 2 * margin, height: size.height + 2 * margin)
        // A window far off every screen, never shown: the text needs one to be laid out and drawn as on screen.
        let window = NSWindow(contentRect: bounds.offsetBy(dx: -30000, dy: -30000), styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = appearance
        let host = NSView(frame: bounds)
        host.wantsLayer = true
        // Wallpaper behind it, as the menu bar's neighbourhood would have.
        host.layer?.backgroundColor = (dark ? RGB(hex: 0x2B3A52) : RGB(hex: 0xC9D4E6)).cg()
        window.contentView = host
        v.frame = CGRect(origin: CGPoint(x: margin, y: margin), size: size)
        host.addSubview(v)
        var picture: CGImage?
        appearance?.performAsCurrentDrawingAppearance {
            v.restyle()
            v.select(hover.flatMap { items.firstIndex(of: $0) })
            host.layoutSubtreeIfNeeded()
            host.display()
            CATransaction.flush()
            let px = (Int(bounds.width * scale), Int(bounds.height * scale))
            guard let c = CGContext(data: nil, width: px.0, height: px.1, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let rep = host.bitmapImageRepForCachingDisplay(in: bounds) else { return }
            rep.size = bounds.size
            host.cacheDisplay(in: bounds, to: rep)
            // The plate and the highlight are layers of their own: drawn first, the views' drawing over them.
            c.scaleBy(x: scale, y: scale)
            host.layer?.render(in: c)
            if let drawn = rep.cgImage { c.draw(drawn, in: bounds) }
            picture = c.makeImage()
        }
        window.close()
        return picture
    }

    // MARK: testing

    var viewForTesting: MascotMenuView? { view }
}

/// The rows on glass.
@MainActor
final class MascotMenuView: NSView {
    let items: [MascotMenuItem]
    var run: (MascotMenuItem) -> Void = { _ in }
    var onHover: () -> Void = {}
    private let glass = NSGlassEffectView()
    private let plate = CALayer()
    private let content = NSView()
    private let highlight = CALayer()
    private var rows: [(icon: NSImageView, label: NSTextField)] = []
    private let standIn: Bool
    private(set) var isClosing = false
    private(set) var chosen: Int? { didSet { moveHighlight() } }
    var isHovered: Bool { chosen != nil }

    static let rowHeight: CGFloat = 28, inset: CGFloat = 5, radius: CGFloat = 12, minimumWidth: CGFloat = 150

    init(items: [MascotMenuItem], standIn: Bool = false) {
        self.items = items
        self.standIn = standIn
        super.init(frame: .zero)
        wantsLayer = true
        if standIn {
            plate.cornerRadius = Self.radius
            plate.cornerCurve = .continuous
            plate.borderWidth = 0.5
            layer?.addSublayer(plate)
            addSubview(content)
        } else {
            glass.style = .regular
            glass.cornerRadius = Self.radius
            glass.contentView = content
            addSubview(glass)
        }
        content.wantsLayer = true
        highlight.cornerRadius = 7
        highlight.cornerCurve = .continuous
        content.layer?.addSublayer(highlight)
        for item in items {
            let icon = NSImageView(image: NSImage(systemSymbolName: item.symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 12, weight: .medium)) ?? NSImage())
            let label = NSTextField(labelWithString: item.title)
            label.font = .systemFont(ofSize: 13)
            label.lineBreakMode = .byTruncatingTail
            content.addSubview(icon)
            content.addSubview(label)
            rows.append((icon, label))
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.menu)
        setAccessibilityLabel(NotchKitStrings.mascotMenu)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func restyle() {
        let dark = (appearance ?? NSApp?.effectiveAppearance ?? NSAppearance(named: .darkAqua)!).bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        plate.backgroundColor = (dark ? NSColor(srgbRed: 0.16, green: 0.16, blue: 0.18, alpha: reduced ? 1 : 0.92) : NSColor(srgbRed: 0.97, green: 0.97, blue: 0.98, alpha: reduced ? 1 : 0.94)).cgColor
        plate.borderColor = (dark ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.12)).cgColor
        plate.shadowColor = NSColor.black.cgColor
        plate.shadowOpacity = dark ? 0.4 : 0.16
        plate.shadowRadius = 12
        plate.shadowOffset = CGSize(width: 0, height: -4)
        let accent = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? .systemBlue
        highlight.backgroundColor = accent.withAlphaComponent(dark ? 0.85 : 0.9).cgColor
        moveHighlight()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { isClosing ? nil : (frame.contains(point) ? self : nil) }

    var idealSize: NSSize {
        let widest = rows.map { ceil($0.label.intrinsicContentSize.width) }.max() ?? 0
        let width = max(Self.minimumWidth, min(320, widest + 34 + 16 + Self.inset * 2))
        return NSSize(width: ceil(width), height: Self.inset * 2 + CGFloat(rows.count) * Self.rowHeight)
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        plate.frame = bounds
        content.frame = bounds
        for (i, row) in rows.enumerated() {
            // The content view of the glass is not flipped: rows from the top.
            let y = bounds.height - Self.inset - CGFloat(i + 1) * Self.rowHeight
            let frame = CGRect(x: Self.inset, y: y, width: bounds.width - 2 * Self.inset, height: Self.rowHeight)
            row.icon.frame = CGRect(x: frame.minX + 9, y: frame.minY + (Self.rowHeight - 16) / 2, width: 16, height: 16)
            let h = ceil(row.label.intrinsicContentSize.height)
            row.label.frame = CGRect(x: frame.minX + 34, y: (frame.minY + (Self.rowHeight - h) / 2).rounded(), width: frame.width - 42, height: h)
        }
        moveHighlight()
    }

    private func rowFrame(_ i: Int) -> CGRect {
        CGRect(x: Self.inset, y: bounds.height - Self.inset - CGFloat(i + 1) * Self.rowHeight, width: bounds.width - 2 * Self.inset, height: Self.rowHeight)
    }

    private func moveHighlight() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let chosen, rows.indices.contains(chosen) {
            highlight.frame = rowFrame(chosen)
            highlight.isHidden = false
        } else {
            highlight.isHidden = true
        }
        for (i, row) in rows.enumerated() {
            let on = i == chosen
            row.label.textColor = on ? .white : .labelColor
            row.icon.contentTintColor = on ? .white : .secondaryLabelColor
        }
        CATransaction.commit()
    }

    func select(_ index: Int?) { chosen = index }

    private func index(at event: NSEvent) -> Int? {
        let p = content.convert(event.locationInWindow, from: nil)
        return rows.indices.first { rowFrame($0).contains(p) }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) { chosen = index(at: event); onHover() }
    override func mouseEntered(with event: NSEvent) { chosen = index(at: event); onHover() }
    override func mouseExited(with _: NSEvent) { chosen = nil }
    override func mouseDown(with event: NSEvent) { chosen = index(at: event) }
    override func rightMouseDown(with event: NSEvent) { mouseDown(with: event) }
    override func mouseUp(with event: NSEvent) {
        guard let picked = index(at: event) else { return }
        choose(picked)
    }
    override func rightMouseUp(with event: NSEvent) { mouseUp(with: event) }

    func choose(_ i: Int) {
        guard items.indices.contains(i), !isClosing else { return }
        run(items[i])
    }

    /// Grows in from a little smaller; a fade only with Reduce Motion.
    func appear() {
        alphaValue = 0
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !still, let layer {
            let grow = CASpringAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.94
            grow.toValue = 1
            grow.stiffness = 420
            grow.damping = 30
            grow.duration = grow.settlingDuration
            layer.add(grow, forKey: "appear")
        }
        NSAnimationContext.runAnimationGroup { c in
            c.duration = still ? 0.1 : 0.14
            animator().alphaValue = 1
        }
    }

    func disappear(_ done: @escaping @MainActor () -> Void) {
        guard !isClosing else { return }
        isClosing = true
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.12
            animator().alphaValue = 0
        } completionHandler: {
            MainActor.assumeIsolated { done() }
        }
    }

    override func accessibilityChildren() -> [Any]? {
        items.enumerated().map { i, item in
            let e = MascotMenuRow()
            e.setAccessibilityRole(.menuItem)
            e.setAccessibilityLabel(item.title)
            e.setAccessibilityParent(self)
            e.setAccessibilityFrameInParentSpace(rowFrame(i))
            e.press = { [weak self] in
                guard let self, !self.isClosing else { return false }
                self.choose(i)
                return true
            }
            return e
        }
    }
}

/// A row as VoiceOver sees it: pressing it chooses it, as a click does. The menu takes no keyboard focus (its window never
/// becomes key), so VoiceOver is the way to it without a pointer.
private final class MascotMenuRow: NSAccessibilityElement {
    var press: () -> Bool = { false }
    override func accessibilityPerformPress() -> Bool { press() }
}
