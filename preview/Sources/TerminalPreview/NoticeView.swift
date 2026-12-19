import AppKit
import PanelKit

/// A short sentence on glass at the top of the terminal. It takes no clicks and no keys.
@MainActor
final class NoticeView: NSGlassEffectView {
    private let label = NSTextField(labelWithString: "")
    private var timer: Timer?

    init() {
        super.init(frame: .zero)
        style = .regular
        cornerRadius = 17
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .labelColor
        label.alignment = .center
        label.lineBreakMode = .byTruncatingMiddle
        let box = NSView()
        box.addSubview(label)
        contentView = box
        alphaValue = 0
        isHidden = true
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    func show(_ text: String, seconds: TimeInterval, in panel: BodyPanelController, dark: Bool) {
        guard let root = panel.panel.contentView else { return }
        if superview !== root { root.addSubview(self) }
        label.stringValue = text
        let sheet = panel.sheetRectInWindow, size = label.intrinsicContentSize
        let width = min(sheet.width - 40, ceil(size.width) + 36), height: CGFloat = 34
        frame = CGRect(x: (sheet.midX - width / 2).rounded(), y: sheet.maxY - PanelMetrics.gridTop - 8 - height, width: width, height: height)
        label.frame = CGRect(x: 14, y: ((height - size.height) / 2).rounded(), width: width - 28, height: size.height)
        isHidden = false
        fade(to: 1)
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: text])
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.hide() } }
    }

    func hide() {
        timer?.invalidate()
        timer = nil
        guard !isHidden else { return }
        fade(to: 0)
    }

    private func fade(to alpha: CGFloat) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            animator().alphaValue = alpha
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { if let self, self.alphaValue < 0.01 { self.isHidden = true } }
        }
    }
}
