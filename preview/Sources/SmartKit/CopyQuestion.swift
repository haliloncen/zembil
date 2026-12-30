// A program in the terminal wants to put a text on the clipboard: Zembil asks first. Programs on another computer copy
// this way (vim, tmux or an agent over ssh). The user's own copy (a selection, ⌘C) never comes here.
import AppKit
import GhosttyTerminalFixed

/// What the question shows of a text: all of it, with everything that would not be seen made visible.
struct CopyPreview: Equatable {
    /// Of a longer text only the beginning is laid out, and the question says so.
    static let most = 20_000

    var text: String
    var isWhole = true
    /// Of the whole text.
    var lineCount = 0
    var characterCount: Int

    init(_ original: String) {
        characterCount = original.count
        let all = original.unicodeScalars
        var shown = String.UnicodeScalarView(), taken = 0, isOpen = false
        var previous: Unicode.Scalar?, at = all.startIndex
        while at < all.endIndex {
            let scalar = all[at]
            all.formIndex(after: &at)
            let next = at < all.endIndex ? all[at] : nil
            defer { previous = scalar }
            // CR LF is one line break; it is counted and shown at its CR.
            if scalar == "\n", previous == "\r" { continue }
            let isBreak = Self.isBreak(scalar)
            if !isOpen { lineCount += 1 }
            isOpen = !isBreak
            guard taken < Self.most else { isWhole = false; continue }
            taken += 1
            // A line break is shown too: pasted into a shell, it runs what stands before it.
            shown.append(contentsOf: isBreak ? (next == nil || (scalar == "\r" && next == "\n" && all.index(after: at) == all.endIndex) ? "⏎" : "⏎\n").unicodeScalars
                : Self.visible(scalar, after: previous, before: next))
        }
        text = String(shown)
    }

    private static func isBreak(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0A, 0x0D, 0x85, 0x2028, 0x2029: true
        default: false
        }
    }

    /// Controls as their pictures (␛, a tab ⇥); what takes no room, only changes the direction or looks like a space
    /// without being one, as its number.
    private static func visible(_ scalar: Unicode.Scalar, after previous: Unicode.Scalar?, before next: Unicode.Scalar?) -> String.UnicodeScalarView {
        switch scalar.value {
        case 0x20: return String.UnicodeScalarView([scalar])
        case 0x09: return "⇥".unicodeScalars
        case 0x00 ... 0x1F: return String.UnicodeScalarView([Unicode.Scalar(0x2400 + scalar.value)!])
        case 0x7F: return "\u{2421}".unicodeScalars
        // Inside an emoji: its style, and what joins its parts.
        case 0xFE0F where isEmoji(previous): return String.UnicodeScalarView([scalar])
        case 0x200D where (isEmoji(previous) || previous == "\u{FE0F}") && isEmoji(next): return String.UnicodeScalarView([scalar])
        default: break
        }
        let isHidden = switch scalar.properties.generalCategory {
        case .control, .format, .spaceSeparator, .lineSeparator, .paragraphSeparator, .surrogate, .privateUse, .unassigned: true
        // The empty braille pattern is drawn as nothing.
        default: scalar.properties.isDefaultIgnorableCodePoint || scalar == "\u{2800}"
        }
        return isHidden ? "⟨\(String(scalar.value, radix: 16, uppercase: true))⟩".unicodeScalars : String.UnicodeScalarView([scalar])
    }

    private static func isEmoji(_ scalar: Unicode.Scalar?) -> Bool {
        scalar.map { !$0.isASCII && $0.properties.isEmoji } ?? false
    }
}

/// The text in the question: it can be scrolled, but takes neither the keyboard nor a click.
@MainActor
final class CopyTextView: NSTextView {
    static let face = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)
    /// Half a line more than five: a longer text is seen to go on.
    static let mostHeight = ceil(NSLayoutManager().defaultLineHeight(for: face) * 5.5)

    static func make() -> (NSScrollView, CopyTextView) {
        let storage = NSTextStorage(), layout = NSLayoutManager(), container = NSTextContainer(size: NSSize(width: 100, height: CGFloat.greatestFiniteMagnitude))
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
        container.lineFragmentPadding = 0
        container.widthTracksTextView = true
        let view = CopyTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 10), textContainer: container)
        view.isEditable = false
        view.isSelectable = false
        view.drawsBackground = false
        view.textContainerInset = .zero
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.minSize = .zero
        view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.scrollerStyle = .overlay
        scroll.documentView = view
        return (scroll, view)
    }

    override var acceptsFirstResponder: Bool { false }
    override func mouseDown(with _: NSEvent) {}
    override func rightMouseDown(with _: NSEvent) {}
    override func otherMouseDown(with _: NSEvent) {}

    func show(_ text: String) {
        // Broken wherever the line is full, so that nothing is cut; left to right, as a shell reads it.
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byCharWrapping
        style.baseWritingDirection = .leftToRight
        textStorage?.setAttributedString(NSAttributedString(string: text, attributes: [.font: Self.face, .foregroundColor: NSColor.labelColor, .paragraphStyle: style]))
        scroll(.zero)
    }

    func height(at width: CGFloat) -> CGFloat {
        guard let textContainer, let layoutManager else { return 0 }
        if frame.width != width { setFrameSize(NSSize(width: width, height: frame.height)) }
        layoutManager.ensureLayout(for: textContainer)
        return ceil(layoutManager.usedRect(for: textContainer).height)
    }
}

/// Drawn here, not by the system: that greys a glass button's title while the panel does not have the keyboard, and a
/// program may ask just then. Only a button that is off may look so.
@MainActor
final class CopyButton: NSButton {
    override var intrinsicContentSize: NSSize { NSSize(width: ceil(words.size().width) + 22, height: 28) }
    private var words: NSAttributedString {
        NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: isEnabled ? NSColor.labelColor : .tertiaryLabelColor])
    }

    override func draw(_: NSRect) {
        let ink = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor.white : .black
        let plate = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
        ink.withAlphaComponent(!isEnabled ? 0.05 : isHighlighted ? 0.24 : 0.12).setFill()
        plate.fill()
        ink.withAlphaComponent(NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? 0.5 : 0.14).setStroke()
        plate.stroke()
        let size = words.size()
        words.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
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
    let scroll: NSScrollView
    let preview: CopyTextView
    let amount = NSTextField(labelWithString: "")
    let refuse = CopyButton(title: SmartKitStrings.dontCopy, target: nil, action: nil)
    let allow = CopyButton(title: SmartKitStrings.copy, target: nil, action: nil)
    /// How long the text is, and what is added when not all of it is in sight.
    private var words = (amount: "", hidden: "", isWhole: true)
    private let plate = CALayer()
    private var arming: Timer?
    static let wideWidth: CGFloat = 340, minimumWidth: CGFloat = 176
    /// After the question comes up or its text changes, Copy waits: a click that was on its way must not say yes.
    static let armingDelay: TimeInterval = 0.7

    init() {
        (scroll, preview) = CopyTextView.make()
        super.init(radius: 16)
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        reason.font = .systemFont(ofSize: 11.5)
        amount.font = .systemFont(ofSize: 11)
        for field in [title, reason, amount] {
            field.lineBreakMode = .byWordWrapping
            field.maximumNumberOfLines = 6
            field.cell?.wraps = true
        }
        plate.cornerRadius = 7
        plate.cornerCurve = .continuous
        content.wantsLayer = true
        content.layer?.addSublayer(plate)
        for button in [refuse, allow] {
            // Clicking a button must not take the terminal's focus: the program would get a focus-out report.
            button.refusesFirstResponder = true
            button.isBordered = false
            button.keyEquivalent = ""
            button.target = self
        }
        refuse.action = #selector(no)
        allow.action = #selector(yes)
        [title, reason, scroll, amount, refuse, allow].forEach(content.addSubview)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(SmartKitStrings.copyQuestionTitle)
        restyle()
    }

    /// Asks about `text`; Copy takes clicks a moment later.
    func ask(_ text: String) {
        self.text = text
        let shown = CopyPreview(text)
        preview.show(shown.text)
        words = (SmartKitStrings.copyAmount(lines: shown.lineCount, characters: shown.characterCount),
                 shown.isWhole ? SmartKitStrings.scrollForAll : SmartKitStrings.onlyTheBeginning, shown.isWhole)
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
        // A text with a line that wraps moves when it gets its width: the line at the top stays the line at the top.
        let read = scroll.contentView.bounds.origin
        defer { preview.scroll(read) }
        var frames: [(NSView, CGFloat, NSRect)] = [] // view, top, frame with y = 0
        var top = side
        func add(_ field: NSTextField, gap: CGFloat) {
            let h = height(of: field, width: inner)
            frames.append((field, top, NSRect(x: side, y: 0, width: inner, height: h)))
            top += h + gap
        }
        add(title, gap: 3)
        add(reason, gap: 9)
        let plateTop = top
        let whole = preview.height(at: inner - 14), previewHeight = min(whole, CopyTextView.mostHeight)
        frames.append((scroll, top + 6, NSRect(x: side + 7, y: 0, width: inner - 14, height: previewHeight)))
        let plateHeight = previewHeight + 12
        top += plateHeight + 5
        // What is not in sight is said in words.
        amount.stringValue = words.isWhole && whole <= previewHeight ? words.amount : words.amount + "\n" + words.hidden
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
    override func scrollWheel(with _: NSEvent) {}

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
