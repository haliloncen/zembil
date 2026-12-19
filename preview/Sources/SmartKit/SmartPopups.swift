// The two small glass surfaces a ⌘ gesture can open inside a pane: the ⌘-right-click menu and the question before a
// link of another kind opens. Both live in the terminal view, close on any click outside, and draw themselves for
// pictures without a window server.
import AppKit
import SideChannel

/// Glass with a drawn stand-in for off-screen pictures.
@MainActor
class GlassCard: NSView {
    let glass = NSGlassEffectView()
    let standIn = CALayer()
    let content = NSView()
    var theme = SmartTheme.dark { didSet { restyle() } }
    /// Closing: from now on every click goes through to the terminal, while the glass still fades.
    private(set) var isClosing = false
    /// The terminal view it belongs to. Usually its superview; a larger view around it when the pane is too small.
    weak var source: NSView?
    /// Called once, when closing starts: from then on it no longer counts as open.
    var onClose: () -> Void = {}
    /// Open: on screen and not fading out. Only then does it take keys and clicks.
    var isLive: Bool { !isClosing && superview != nil }

    init(radius: CGFloat) {
        super.init(frame: .zero)
        wantsLayer = true
        glass.style = .regular
        glass.cornerRadius = radius
        glass.contentView = content
        standIn.cornerRadius = radius
        standIn.cornerCurve = .continuous
        standIn.borderWidth = 0.5
        addSubview(glass)
        if ChipView.drawsStandIn { layer?.insertSublayer(standIn, at: 0) }
        restyle()
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError() }

    func restyle() {
        appearance = theme.appearance
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        standIn.backgroundColor = (theme.dark ? NSColor(srgbRed: 0.15, green: 0.15, blue: 0.17, alpha: reduced ? 1 : 0.9) : NSColor(srgbRed: 0.98, green: 0.98, blue: 0.99, alpha: reduced ? 1 : 0.93)).cgColor
        standIn.borderColor = (theme.dark ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.12)).cgColor
        standIn.shadowColor = NSColor.black.cgColor
        standIn.shadowOpacity = theme.dark ? 0.4 : 0.16
        standIn.shadowRadius = 14
        standIn.shadowOffset = CGSize(width: 0, height: -4)
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        standIn.frame = bounds
        content.frame = bounds
    }

    /// Grows in from a little smaller; a fade only with Reduce Motion.
    func appear() {
        isHidden = false
        guard let layer, !ChipView.drawsStandIn else { alphaValue = 1; return }
        alphaValue = 0
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !still {
            let grow = CASpringAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.94
            grow.toValue = 1
            grow.mass = 1
            grow.stiffness = 420
            grow.damping = 30
            grow.duration = grow.settlingDuration
            layer.add(grow, forKey: "appear")
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = still ? 0.1 : 0.14
            animator().alphaValue = 1
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? { isClosing ? nil : super.hitTest(point) }

    func disappear() {
        guard !isClosing else { return }
        isClosing = true
        let closed = onClose
        onClose = {}
        closed()
        // Gone after the fade even where the animation never completes (a window that is not on screen).
        MainLoop.after(0.3) { [weak self] in self?.removeFromSuperview() }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { self?.removeFromSuperview() }
        }
    }
}

// MARK: - Menu

public struct SmartMenuItem: Equatable {
    /// Stable name for tests and the bench: copy, preview, editor, finder, open-finder, open-preview, copy-path, browser, copy-link, new-tab.
    public var id: String
    public var title: String
    public var symbol: String
    public var startsGroup = false
}

/// Zembil's menu for a target: a short column of rows on glass. Arrow keys, Return and Escape work while it is open; they
/// come through the terminal view, so the program never sees its terminal lose focus (no focus-out report).
@MainActor
final class SmartMenuView: GlassCard {
    let items: [SmartMenuItem]
    var run: (SmartMenuItem) -> Void = { _ in }
    private var rows: [NSView] = []
    private let highlight = CALayer()
    private(set) var chosen: Int? { didSet { moveHighlight() } }
    static let rowHeight: CGFloat = 26, inset: CGFloat = 6, width: CGFloat = 248
    /// Narrower than this, the menu moves out of the pane to a larger view around it.
    static let minimumWidth: CGFloat = 168

    init(items: [SmartMenuItem]) {
        self.items = items
        super.init(radius: 12)
        highlight.cornerRadius = 7
        highlight.cornerCurve = .continuous
        content.wantsLayer = true
        content.layer?.addSublayer(highlight)
        for item in items {
            let row = NSView()
            let icon = NSImageView(image: NSImage(systemSymbolName: item.symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 12, weight: .regular)) ?? NSImage())
            icon.contentTintColor = .secondaryLabelColor
            let label = NSTextField(labelWithString: item.title)
            label.font = .systemFont(ofSize: 13)
            label.textColor = .labelColor
            // Shortened in the middle when the pane is narrow, so that "at line 12" stays.
            label.lineBreakMode = .byTruncatingMiddle
            row.addSubview(icon)
            row.addSubview(label)
            content.addSubview(row)
            rows.append(row)
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.menu)
        setAccessibilityLabel(SmartKitStrings.menuLabel)
        restyle()
    }

    override var acceptsFirstResponder: Bool { false }

    /// Every click inside is the menu's, whatever row part is under it.
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard !isClosing else { return nil }
        return frame.contains(point) ? self : nil
    }

    override func restyle() {
        super.restyle()
        highlight.backgroundColor = theme.accent.withAlphaComponent(theme.dark ? 0.32 : 0.22).cgColor
    }

    var idealSize: NSSize {
        let separators = items.dropFirst().filter(\.startsGroup).count
        let widest = rows.map { ceil(($0.subviews[1] as? NSTextField)?.intrinsicContentSize.width ?? 0) }.max() ?? 0
        let width = min(380, max(Self.width, widest + 32 + 14 + Self.inset * 2))
        return NSSize(width: width, height: Self.inset * 2 + CGFloat(items.count) * Self.rowHeight + CGFloat(separators) * 9)
    }

    /// As wide as the longest item, at most `limit` (never below `minimumWidth`); longer items are shortened.
    func size(within limit: CGFloat) -> NSSize {
        let ideal = idealSize
        return NSSize(width: min(ideal.width, max(Self.minimumWidth, limit)).rounded(.down), height: ideal.height)
    }

    override func layout() {
        super.layout()
        var y = bounds.height - Self.inset
        for (index, row) in rows.enumerated() {
            if index > 0, items[index].startsGroup { y -= 9 }
            y -= Self.rowHeight
            row.frame = NSRect(x: Self.inset, y: y, width: bounds.width - Self.inset * 2, height: Self.rowHeight)
            let icon = row.subviews[0], label = row.subviews[1]
            icon.frame = NSRect(x: 8, y: (Self.rowHeight - 16) / 2, width: 16, height: 16)
            let h = ceil(label.intrinsicContentSize.height)
            label.frame = NSRect(x: 32, y: ((Self.rowHeight - h) / 2).rounded(), width: row.bounds.width - 40, height: h)
        }
        moveHighlight()
    }

    private func moveHighlight() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let chosen, rows.indices.contains(chosen) {
            highlight.frame = rows[chosen].frame
            highlight.isHidden = false
        } else {
            highlight.isHidden = true
        }
        CATransaction.commit()
    }

    func select(_ index: Int?) { chosen = index }

    private func index(at point: NSPoint) -> Int? {
        let inside = convert(point, to: content)
        return rows.firstIndex { $0.frame.contains(inside) }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) { chosen = index(at: convert(event.locationInWindow, from: nil)) }
    override func mouseExited(with _: NSEvent) { chosen = nil }
    override func mouseDown(with event: NSEvent) { chosen = index(at: convert(event.locationInWindow, from: nil)) }
    override func rightMouseDown(with event: NSEvent) { mouseDown(with: event) }
    override func mouseUp(with event: NSEvent) {
        guard let picked = index(at: convert(event.locationInWindow, from: nil)) else { return }
        choose(picked)
    }

    override func rightMouseUp(with event: NSEvent) { mouseUp(with: event) }

    func choose(_ index: Int) {
        guard items.indices.contains(index) else { return }
        let item = items[index]
        dismiss()
        run(item)
    }

    func dismiss() { disappear() }

    /// True when the key was the menu's. Any other key closes the menu and goes on to the program as before.
    func handle(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { dismiss(); return false }
        switch event.keyCode {
        case 125: chosen = min(items.count - 1, (chosen ?? -1) + 1)
        case 126: chosen = max(0, (chosen ?? items.count) - 1)
        case 36, 76, 49: if let chosen { choose(chosen) } else { dismiss() }
        // Once per press: a repeat while the menu is still open does nothing (it is gone after the first).
        case 53: if !event.isARepeat { dismiss() }
        default:
            dismiss()
            return false
        }
        return true
    }

    override func accessibilityChildren() -> [Any]? {
        items.enumerated().map { index, item in
            let element = NSAccessibilityElement()
            element.setAccessibilityRole(.menuItem)
            element.setAccessibilityLabel(item.title)
            element.setAccessibilityParent(self)
            element.setAccessibilityFrameInParentSpace(rows[index].frame)
            return element
        }
    }
}

// MARK: - Asking before a link opens

/// The real address, which app would take it, and two buttons. Takes no keys: a key closes it and goes on to the program.
/// In a narrow pane the title and the app wrap to two lines and the buttons stack, the default one on top.
@MainActor
final class LinkQuestionView: GlassCard {
    let url: URL
    var answered: (Bool) -> Void = { _ in }
    let title = NSTextField(labelWithString: SmartKitStrings.openLinkTitle)
    let address = NSTextField(labelWithString: "")
    let handler = NSTextField(labelWithString: "")
    private let icon = NSImageView()
    let cancel = NSButton(title: SmartKitStrings.cancel, target: nil, action: nil)
    let open = NSButton(title: SmartKitStrings.open, target: nil, action: nil)
    /// Width when there is room; below `compactWidth` the compact arrangement; below `minimumWidth` it moves out of the pane.
    static let wideWidth: CGFloat = 340, compactWidth: CGFloat = 300, minimumWidth: CGFloat = 176

    init(url: URL, app: URL?) {
        self.url = url
        super.init(radius: 16)
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        address.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        address.textColor = .labelColor
        address.lineBreakMode = .byTruncatingMiddle
        address.stringValue = SideChannelText.sanitize(url.absoluteString)
        handler.font = .systemFont(ofSize: 11.5)
        for field in [title, handler] {
            field.lineBreakMode = .byWordWrapping
            field.maximumNumberOfLines = 2
            field.cell?.wraps = true
            field.cell?.truncatesLastVisibleLine = true
        }
        if let app {
            let name = FileManager.default.displayName(atPath: app.path).replacingOccurrences(of: ".app", with: "")
            handler.stringValue = SmartKitStrings.opensWith(name)
            icon.image = NSWorkspace.shared.icon(forFile: app.path)
        } else {
            handler.stringValue = SmartKitStrings.opensWithUnknown
            icon.image = NSImage(systemSymbolName: "questionmark.app.dashed", accessibilityDescription: nil)
            open.isEnabled = false
        }
        icon.imageScaling = .scaleProportionallyUpOrDown
        for button in [cancel, open] {
            // Clicking a button must not take the terminal's focus: the program would get a focus-out report.
            button.refusesFirstResponder = true
            button.bezelStyle = .glass
            button.controlSize = .regular
            button.target = self
        }
        cancel.action = #selector(no)
        open.action = #selector(yes)
        open.keyEquivalent = ""
        [title, address, handler, icon, cancel, open].forEach(content.addSubview)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(SmartKitStrings.openLinkTitle)
        restyle()
    }

    override func restyle() {
        super.restyle()
        handler.textColor = theme.quietText(strong: ChipView.increaseContrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast)
    }

    /// The size at a width the pane can give (at most `wideWidth`).
    func size(within limit: CGFloat) -> NSSize {
        let width = min(Self.wideWidth, max(Self.minimumWidth, limit)).rounded(.down)
        return NSSize(width: width, height: arrange(width: width, apply: false))
    }

    private func textHeight(_ field: NSTextField, width: CGFloat) -> CGFloat {
        let one = ceil(field.cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: 10000, height: 1000)).height ?? 16)
        let wrapped = ceil(field.cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 1000)).height ?? one)
        return min(wrapped, one * 2)
    }

    /// Lays the parts out for a width (from the top, then turned into AppKit's bottom-up frames); returns the height.
    @discardableResult
    private func arrange(width w: CGFloat, apply: Bool) -> CGFloat {
        var frames: [(NSView, CGFloat, NSRect)] = [] // view, top, frame with y = 0
        let height: CGFloat
        let buttonWidths = [cancel, open].map { ceil($0.intrinsicContentSize.width) + 10 }
        if w >= Self.compactWidth {
            let text = w - 74
            frames = [(icon, 16, NSRect(x: 16, y: 0, width: 32, height: 32)),
                      (title, 16, NSRect(x: 58, y: 0, width: text, height: 18)),
                      (address, 38, NSRect(x: 58, y: 0, width: text, height: 16)),
                      (handler, 56, NSRect(x: 58, y: 0, width: text, height: 16))]
            let bw = max(96, buttonWidths.max() ?? 96)
            height = 132
            frames.append((open, height - 14 - 28, NSRect(x: w - 16 - bw, y: 0, width: bw, height: 28)))
            frames.append((cancel, height - 14 - 28, NSRect(x: w - 16 - bw * 2 - 8, y: 0, width: bw, height: 28)))
        } else {
            let side: CGFloat = 12, inner = w - side * 2
            let titleWidth = inner - 18 - 7
            let titleHeight = max(18, textHeight(title, width: titleWidth))
            var top = side
            frames.append((icon, top, NSRect(x: side, y: 0, width: 18, height: 18)))
            frames.append((title, top, NSRect(x: side + 25, y: 0, width: titleWidth, height: titleHeight)))
            top += titleHeight + 4
            frames.append((address, top, NSRect(x: side, y: 0, width: inner, height: 16)))
            top += 18
            let handlerHeight = textHeight(handler, width: inner)
            frames.append((handler, top, NSRect(x: side, y: 0, width: inner, height: handlerHeight)))
            top += handlerHeight + 10
            let (cancelWidth, openWidth) = (buttonWidths[0], buttonWidths[1])
            if max(cancelWidth, openWidth) * 2 + 8 <= inner {
                let bw = ((inner - 8) / 2).rounded(.down)
                frames.append((cancel, top, NSRect(x: side, y: 0, width: bw, height: 28)))
                frames.append((open, top, NSRect(x: w - side - bw, y: 0, width: bw, height: 28)))
                top += 28
            } else if cancelWidth + openWidth + 8 <= inner {
                frames.append((cancel, top, NSRect(x: side, y: 0, width: cancelWidth, height: 28)))
                frames.append((open, top, NSRect(x: w - side - openWidth, y: 0, width: openWidth, height: 28)))
                top += 28
            } else {
                frames.append((open, top, NSRect(x: side, y: 0, width: inner, height: 28)))
                top += 28 + 6
                frames.append((cancel, top, NSRect(x: side, y: 0, width: inner, height: 28)))
                top += 28
            }
            height = (top + side).rounded(.up)
        }
        if apply {
            for (view, top, frame) in frames {
                view.frame = NSRect(x: frame.minX.rounded(), y: (height - top - frame.height).rounded(), width: frame.width.rounded(.down), height: frame.height)
            }
        }
        return height
    }

    override func layout() {
        super.layout()
        arrange(width: bounds.width, apply: true)
    }

    @objc func yes() { finish(true) }
    @objc func no() { finish(false) }

    func finish(_ open: Bool) {
        let answer = answered
        answered = { _ in }
        disappear()
        answer(open)
    }
}
