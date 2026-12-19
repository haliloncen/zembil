import AppKit

/// The presets inside a menu: two rows of pictures. The caption names the one under the pointer and its shortcut.
@MainActor
public final class PresetMenuView: NSView {
    public var onPick: ((SplitPreset) -> Void)?

    private let title = NSTextField(labelWithString: SplitKitStrings.layout)
    private let detail = NSTextField(labelWithString: "")
    private let buttons: [PresetButton]
    private let keys: [SplitPreset: String]

    private static let columns = 4
    private static let side: CGFloat = 14, gap: CGFloat = 9, size = CGSize(width: 54, height: 35)

    /// - Parameters:
    ///   - allowed: presets for which there is room; the others are dimmed.
    ///   - keys: shortcuts to name, for example "⌥⌘3".
    public init(style: SplitStyle, allowed: Set<SplitPreset>, keys: [SplitPreset: String] = [:]) {
        self.keys = keys
        buttons = SplitPreset.allCases.map { PresetButton($0, style: style, isEnabled: allowed.contains($0), key: keys[$0]) }
        let rows = (SplitPreset.allCases.count + Self.columns - 1) / Self.columns
        super.init(frame: CGRect(x: 0, y: 0, width: 2 * Self.side + CGFloat(Self.columns) * Self.size.width + CGFloat(Self.columns - 1) * Self.gap,
                                 height: 26 + CGFloat(rows) * (Self.size.height + Self.gap) + 2))
        autoresizingMask = .width
        title.font = .systemFont(ofSize: 11, weight: .semibold)
        title.textColor = .secondaryLabelColor
        detail.font = .systemFont(ofSize: 11)
        detail.textColor = .secondaryLabelColor
        detail.alignment = .right
        detail.lineBreakMode = .byTruncatingTail
        for label in [title, detail] { addSubview(label) }
        for (index, button) in buttons.enumerated() {
            button.target = self
            button.action = #selector(pick(_:))
            button.onHover = { [weak self] in self?.describe($0 ? button.preset : nil) }
            button.frame = CGRect(x: Self.side + CGFloat(index % Self.columns) * (Self.size.width + Self.gap), y: 26 + CGFloat(index / Self.columns) * (Self.size.height + Self.gap),
                                  width: Self.size.width, height: Self.size.height)
            addSubview(button)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override public var isFlipped: Bool { true }

    override public func layout() {
        super.layout()
        // The caption as wide as its words ("Yerleşim", "Layout", "Anordnung"); the preset's name takes the rest.
        let titleWidth = min(ceil(title.intrinsicContentSize.width), (bounds.width - 2 * Self.side) / 2)
        title.frame = CGRect(x: Self.side, y: 4, width: titleWidth, height: 16)
        detail.frame = CGRect(x: Self.side + titleWidth, y: 4, width: bounds.width - 2 * Self.side - titleWidth, height: 16)
    }

    private func describe(_ preset: SplitPreset?) {
        detail.stringValue = preset.map { [$0.title, keys[$0]].compactMap { $0 }.joined(separator: "  ") } ?? ""
    }

    @objc private func pick(_ sender: PresetButton) {
        let preset = sender.preset
        enclosingMenuItem?.menu?.cancelTracking()
        // The menu closes first: what follows may take the keyboard.
        DispatchQueue.main.async { [onPick] in onPick?(preset) }
    }
}

@MainActor
private final class PresetButton: NSButton {
    let preset: SplitPreset
    var onHover: ((Bool) -> Void)?
    private let thumb: PresetThumb

    init(_ preset: SplitPreset, style: SplitStyle, isEnabled enabled: Bool, key: String?) {
        self.preset = preset
        thumb = PresetThumb(preset)
        super.init(frame: .zero)
        title = ""
        isBordered = false
        wantsLayer = true
        isEnabled = enabled
        thumb.look = style
        thumb.layer.opacity = enabled ? 1 : 0.35
        layer?.addSublayer(thumb.layer)
        setAccessibilityLabel(SplitKitStrings.layout(preset.title))
        setAccessibilityHelp(key)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        thumb.frame = bounds
    }

    override func draw(_: NSRect) {}

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self))
    }

    override func mouseEntered(with _: NSEvent) { hover(true) }
    override func mouseExited(with _: NSEvent) { hover(false) }

    private func hover(_ over: Bool) {
        if isEnabled { thumb.light = over ? .all : .none }
        onHover?(over)
    }
}
