import AppKit

/// "Shortcut…": a small non-activating panel that records the next key. The host decides whether the key can be
/// used (`onRecord` returns a message to show, or nil when it took the key).
@MainActor
public final class HotKeyRecorder {
    public var onRecord: ((HotKeyCombo) -> String?)?
    public var onClose: (() -> Void)?

    private let panel: RecorderPanel
    private let key = NSTextField(labelWithString: "")
    private let hint = NSTextField(wrappingLabelWithString: "")
    private let reset = NSButton(title: "", target: nil, action: nil)
    private var current = HotKeyCombo.standard

    public init() {
        panel = RecorderPanel(contentRect: CGRect(x: 0, y: 0, width: 360, height: 190),
                              styleMask: [.titled, .closable, .nonactivatingPanel, .fullSizeContentView], backing: .buffered, defer: true)
        panel.title = HotKeyKitStrings.recorderTitle
        panel.isFloatingPanel = true
        panel.level = .modalPanel // above the open terminal panel
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.titlebarAppearsTransparent = true
        for button in [NSWindow.ButtonType.miniaturizeButton, .zoomButton] { panel.standardWindowButton(button)?.isHidden = true }

        key.font = .systemFont(ofSize: 34, weight: .semibold)
        key.alignment = .center
        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .secondaryLabelColor
        hint.alignment = .center
        reset.title = HotKeyKitStrings.use(HotKeyCombo.standard.label)
        reset.target = self
        reset.action = #selector(useDefault)
        let cancel = NSButton(title: HotKeyKitStrings.cancel, target: self, action: #selector(dismiss))
        for button in [reset, cancel] { button.refusesFirstResponder = true }
        let buttons = NSStackView(views: [reset, cancel])
        let stack = NSStackView(views: [key, hint, buttons])
        stack.orientation = .vertical
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 36, left: 20, bottom: 18, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(stack)
        panel.contentView = content
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor), stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor), stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            content.widthAnchor.constraint(equalToConstant: 360),
        ])
        panel.onKey = { [weak self] in self?.handle($0) }
        panel.onModifiers = { [weak self] in self?.showModifiers($0) }
        panel.onClosed = { [weak self] in self?.onClose?() }
    }

    public var isVisible: Bool { panel.isVisible }
    public var frame: CGRect { panel.frame }

    /// `takeKeyboard` is false only in unattended tests, which must not take the user's keys.
    public func show(current: HotKeyCombo, on screen: NSScreen?, takeKeyboard: Bool = true) {
        self.current = current
        key.stringValue = current.label
        hint.stringValue = HotKeyKitStrings.recorderHint
        hint.textColor = .secondaryLabelColor
        panel.contentView?.layoutSubtreeIfNeeded()
        if let size = panel.contentView?.fittingSize { panel.setContentSize(size) }
        if let frame = screen?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: frame.midX - panel.frame.width / 2, y: frame.midY - panel.frame.height / 2))
        }
        if takeKeyboard { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
    }

    /// One key press, real or from a test.
    public func handle(_ combo: HotKeyCombo) {
        key.stringValue = combo.label
        switch combo.problem {
        case .notAKey: if combo.modifiers.isEmpty { dismiss() }
        case .needsModifier: warn(HotKeyKitStrings.needsModifierWhileTyping(combo.label))
        case nil:
            if let message = onRecord?(combo) { warn(message) } else { dismiss() }
        }
    }

    private func warn(_ text: String) {
        hint.stringValue = text
        hint.textColor = .systemOrange
    }

    private func showModifiers(_ modifiers: HotKeyCombo.Modifiers) {
        key.stringValue = modifiers.isEmpty ? current.label : HotKeyCombo.symbols(for: modifiers)
    }

    public var hintText: String { hint.stringValue }

    /// "Use F1": the default key, as if it had been pressed.
    @objc public func useDefault() { handle(.standard) }
    public var resetTitle: String { reset.title }
    @objc public func dismiss() { panel.close() }
}

private final class RecorderPanel: NSPanel {
    var onKey: ((HotKeyCombo) -> Void)?
    var onModifiers: ((HotKeyCombo.Modifiers) -> Void)?
    var onClosed: (() -> Void)?

    override var canBecomeKey: Bool { true }

    // ⌘ combinations arrive as key equivalents, everything else as ordinary key events.
    override func performKeyEquivalent(with event: NSEvent) -> Bool { record(event) || super.performKeyEquivalent(with: event) }

    override func sendEvent(_ event: NSEvent) {
        if record(event) { return }
        if event.type == .flagsChanged { onModifiers?(HotKeyCombo.Modifiers(event.modifierFlags)) }
        super.sendEvent(event)
    }

    private func record(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, !event.isARepeat, let combo = HotKeyCombo(event: event) else { return event.type == .keyDown }
        onKey?(combo)
        return true
    }

    override func close() {
        super.close()
        onClosed?()
    }
}
