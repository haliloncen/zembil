// A program in the terminal wants to put a text on the clipboard: Zembil asks first. Programs on another computer copy
// this way (vim, tmux or an agent over ssh). The user's own copy (a selection, ⌘C) never comes here.
import AppKit
import GhosttyTerminalFixed

/// What the question shows of a text: its first lines, with everything that would not be seen made visible.
struct CopyPreview: Equatable {
    static let maxLines = 3
    /// Of a longer line only so much from its start and its end; the label shortens what is left to the width.
    static let maxHalf = 150

    var lines: [String] = []
    /// Of the whole text, also what the preview leaves out.
    var lineCount = 0
    var characterCount: Int

    init(_ text: String) {
        characterCount = text.count
        let all = text.unicodeScalars
        var start = all.startIndex, at = start
        while at < all.endIndex {
            let scalar = all[at], next = all.index(after: at)
            guard Self.isBreak(scalar) else { at = next; continue }
            // A line break is shown: pasted into a shell, it runs what stands before it.
            let end = at
            at = scalar == "\r" && next < all.endIndex && all[next] == "\n" ? all.index(after: next) : next
            add(all[start ..< end], ends: true)
            start = at
        }
        if start < all.endIndex { add(all[start...], ends: false) }
    }

    private mutating func add(_ line: Substring.UnicodeScalarView, ends: Bool) {
        lineCount += 1
        guard lines.count < Self.maxLines else { return }
        var shown = String.UnicodeScalarView()
        if line.index(line.startIndex, offsetBy: Self.maxHalf * 2, limitedBy: line.endIndex).map({ $0 < line.endIndex }) ?? false {
            line.prefix(Self.maxHalf).forEach { shown.append(contentsOf: Self.visible($0)) }
            shown.append("…")
            line.suffix(Self.maxHalf).forEach { shown.append(contentsOf: Self.visible($0)) }
        } else {
            line.forEach { shown.append(contentsOf: Self.visible($0)) }
        }
        if ends { shown.append("⏎") }
        lines.append(String(shown))
    }

    private static func isBreak(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0A, 0x0D, 0x85, 0x2028, 0x2029: true
        default: false
        }
    }

    /// Controls as their pictures (␛), what only changes the direction or takes no room as its number; a tab as a space.
    static func visible(_ scalar: Unicode.Scalar) -> String.UnicodeScalarView {
        switch scalar.value {
        case 0x09: return " ".unicodeScalars
        case 0x00 ... 0x1F: return String.UnicodeScalarView([Unicode.Scalar(0x2400 + scalar.value)!])
        case 0x7F: return "\u{2421}".unicodeScalars
        // Joins the parts of one emoji.
        case 0x200D: return String.UnicodeScalarView([scalar])
        default: break
        }
        switch scalar.properties.generalCategory {
        case .control, .format, .lineSeparator, .paragraphSeparator, .surrogate, .privateUse, .unassigned:
            return "⟨\(String(scalar.value, radix: 16, uppercase: true))⟩".unicodeScalars
        default:
            return String.UnicodeScalarView([scalar])
        }
    }
}

/// The question: what would be copied, and two buttons. It takes no keys: every key stays the program's, so that no key
/// typed for the terminal can say yes.
@MainActor
final class CopyQuestionView: GlassCard {
    private(set) var text = ""
    var answered: (Bool) -> Void = { _ in }
    let title = NSTextField(labelWithString: SmartKitStrings.copyQuestionTitle)
    let reason = NSTextField(labelWithString: SmartKitStrings.copyQuestionReason)
    let preview = NSTextField(labelWithString: "")
    let amount = NSTextField(labelWithString: "")
    let refuse = NSButton(title: SmartKitStrings.dontCopy, target: nil, action: nil)
    let allow = NSButton(title: SmartKitStrings.copy, target: nil, action: nil)
    private let plate = CALayer()
    private var arming: Timer?
    static let wideWidth: CGFloat = 340, minimumWidth: CGFloat = 176
    /// After the question comes up or its text changes, Copy waits: a click that was on its way must not say yes.
    static let armingDelay: TimeInterval = 0.7

    init() {
        super.init(radius: 16)
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        reason.font = .systemFont(ofSize: 11.5)
        amount.font = .systemFont(ofSize: 11)
        preview.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        preview.textColor = .labelColor
        preview.lineBreakMode = .byTruncatingMiddle
        preview.maximumNumberOfLines = CopyPreview.maxLines
        for field in [title, reason, amount] {
            field.lineBreakMode = .byWordWrapping
            field.maximumNumberOfLines = 4
            field.cell?.wraps = true
        }
        plate.cornerRadius = 7
        plate.cornerCurve = .continuous
        content.wantsLayer = true
        content.layer?.addSublayer(plate)
        for button in [refuse, allow] {
            // Clicking a button must not take the terminal's focus: the program would get a focus-out report.
            button.refusesFirstResponder = true
            button.bezelStyle = .glass
            button.controlSize = .regular
            button.keyEquivalent = ""
            button.target = self
        }
        refuse.action = #selector(no)
        allow.action = #selector(yes)
        [title, reason, preview, amount, refuse, allow].forEach(content.addSubview)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(SmartKitStrings.copyQuestionTitle)
        restyle()
    }

    /// Asks about `text`; Copy takes clicks a moment later.
    func ask(_ text: String) {
        self.text = text
        let shown = CopyPreview(text)
        // One paragraph per line, each shortened by itself.
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingMiddle
        style.baseWritingDirection = .leftToRight
        preview.attributedStringValue = NSAttributedString(string: shown.lines.joined(separator: "\n"),
                                                           attributes: [.font: preview.font!, .foregroundColor: NSColor.labelColor, .paragraphStyle: style])
        amount.stringValue = SmartKitStrings.copyAmount(lines: shown.lineCount, characters: shown.characterCount)
        arming?.invalidate()
        allow.isEnabled = false
        arming = MainLoop.after(Self.armingDelay) { [weak self] in self?.allow.isEnabled = true }
        needsLayout = true
    }

    override func restyle() {
        super.restyle()
        let quiet = theme.quietText(strong: ChipView.increaseContrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast)
        reason.textColor = quiet
        amount.textColor = quiet
        plate.backgroundColor = (theme.dark ? NSColor.black.withAlphaComponent(0.28) : NSColor.black.withAlphaComponent(0.06)).cgColor
    }

    /// The size at a width the pane can give (at most `wideWidth`).
    func size(within limit: CGFloat) -> NSSize {
        let width = min(Self.wideWidth, max(Self.minimumWidth, limit)).rounded(.down)
        return NSSize(width: width, height: arrange(width: width, apply: false))
    }

    private func height(of field: NSTextField, width: CGFloat) -> CGFloat {
        ceil(field.cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 1000)).height ?? 16)
    }

    /// From the top, then turned into AppKit's bottom-up frames; returns the height.
    @discardableResult
    private func arrange(width w: CGFloat, apply: Bool) -> CGFloat {
        let side: CGFloat = 14, inner = w - side * 2
        var frames: [(NSView, CGFloat, NSRect)] = [] // view, top, frame with y = 0
        var top = side
        func add(_ field: NSTextField, inset: CGFloat = 0, gap: CGFloat) {
            let h = height(of: field, width: inner - inset * 2)
            frames.append((field, top + inset, NSRect(x: side + inset, y: 0, width: inner - inset * 2, height: h)))
            top += h + inset * 2 + gap
        }
        add(title, gap: 3)
        add(reason, gap: 9)
        let plateTop = top
        add(preview, inset: 7, gap: 5)
        let plateHeight = top - 5 - plateTop
        add(amount, gap: 11)
        let widths = [refuse, allow].map { ceil($0.intrinsicContentSize.width) + 10 }
        let each = max(96, widths.max() ?? 96)
        if each * 2 + 8 <= inner {
            frames.append((allow, top, NSRect(x: w - side - each, y: 0, width: each, height: 28)))
            frames.append((refuse, top, NSRect(x: w - side - each * 2 - 8, y: 0, width: each, height: 28)))
            top += 28
        } else {
            for button in [allow, refuse] {
                frames.append((button, top, NSRect(x: side, y: 0, width: inner, height: 28)))
                top += 28 + 6
            }
            top -= 6
        }
        let total = (top + side).rounded(.up)
        if apply {
            for (view, top, frame) in frames {
                view.frame = NSRect(x: frame.minX.rounded(), y: (total - top - frame.height).rounded(), width: frame.width.rounded(.down), height: frame.height)
            }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            plate.frame = NSRect(x: side, y: total - plateTop - plateHeight, width: inner, height: plateHeight)
            CATransaction.commit()
        }
        return total
    }

    override func layout() {
        super.layout()
        arrange(width: bounds.width, apply: true)
    }

    // A click beside the buttons is the question's, not the terminal's below it.
    override func mouseDown(with _: NSEvent) {}
    override func mouseDragged(with _: NSEvent) {}
    override func mouseUp(with _: NSEvent) {}
    override func rightMouseDown(with _: NSEvent) {}
    override func rightMouseUp(with _: NSEvent) {}
    override func otherMouseDown(with _: NSEvent) {}
    override func otherMouseUp(with _: NSEvent) {}

    @objc private func yes() { if allow.isEnabled { finish(true) } }
    @objc private func no() { finish(false) }

    func finish(_ copy: Bool) {
        arming?.invalidate()
        let answer = answered
        answered = { _ in }
        disappear()
        answer(copy)
    }
}

/// One pane's copy questions: at most one at a time, only while the pane is on screen, and quiet for a while after a no.
@MainActor
final class CopyAsker {
    /// An unanswered question goes away as a no.
    var patience: TimeInterval = 30
    /// After "Don't Copy" the pane's programs are refused without a question for so long: a program that keeps asking
    /// cannot wear the user down, or keep the question on screen.
    var quietAfterNo: TimeInterval = 10
    /// Under a split pane's handle and its zoom map, which lie over the terminal.
    static let topMargin: CGFloat = 34, margin: CGFloat = 10

    private(set) weak var question: CopyQuestionView?
    private var request: TerminalClipboardConfirmationRequest?
    private var leaving: Timer?
    private var quietUntil = Date.distantPast
    /// What happened, never the text.
    var note: (String) -> Void = { _ in }

    /// A program in `view`'s pane asked to copy. `isOnScreen`: the user can see the pane.
    func take(_ new: TerminalClipboardConfirmationRequest, in view: SmartTerminalView, isOnScreen: Bool) {
        // An empty text would only wipe what the user copied.
        guard isOnScreen, new.kind == .osc52Write, !new.contents.isEmpty, Date() >= quietUntil else {
            note("copy-refused")
            return new.respond(allow: false)
        }
        if let question, question.isLive {
            // The same text again: the question on screen already asks for it.
            guard question.text != new.contents else { return new.respond(allow: false) }
            request?.respond(allow: false)
            request = new
            question.ask(new.contents)
            place(question, in: view)
        } else {
            request = new
            let question = CopyQuestionView()
            question.theme = view.theme
            question.source = view
            question.ask(new.contents)
            question.answered = { [weak self] yes in self?.answer(yes) }
            place(question, in: view)
            question.appear()
            self.question = question
        }
        note("copy-asked")
        leaving?.invalidate()
        leaving = MainLoop.after(patience) { [weak self] in self?.question?.finish(false) }
    }

    private func answer(_ yes: Bool) {
        leaving?.invalidate()
        leaving = nil
        if !yes { quietUntil = Date(timeIntervalSinceNow: quietAfterNo) }
        note(yes ? "copy-allowed" : "copy-refused")
        request?.respond(allow: yes)
        request = nil
    }

    /// The top right corner of the pane, or of the view around it when the pane is too small.
    private func place(_ question: CopyQuestionView, in view: SmartTerminalView) {
        let host = SmartRouter.host(in: view, minimumWidth: CopyQuestionView.minimumWidth) { question.size(within: $0.bounds.width - Self.margin * 2) }
        let size = question.size(within: host.bounds.width - Self.margin * 2)
        let top = min(Self.topMargin, max(0, host.bounds.height - size.height))
        let y = host.isFlipped ? top : host.bounds.height - top - size.height
        question.frame = NSRect(x: max(0, host.bounds.width - size.width - Self.margin).rounded(), y: y.rounded(), width: size.width, height: size.height)
        question.autoresizingMask = host.isFlipped ? [.minXMargin, .maxYMargin] : [.minXMargin, .minYMargin]
        if question.superview !== host { host.addSubview(question) }
        question.needsLayout = true
    }

    /// The pane goes away: its question too.
    func cancel() { question?.finish(false) }
}
