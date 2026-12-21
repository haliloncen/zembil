import AppKit
import SwiftHighlight

/// What the card's body can be: code, a page, a PDF, Quick Look, a film or a sound, a folder, a web address, a note.
@MainActor
protocol CardBody: NSView {
    func apply(_ style: CardStyle)
    /// ↑ ↓ and page keys; false when this body does not scroll that way.
    func scroll(rows: Int) -> Bool
    var pageRows: Int { get }
    /// The keys this body answers itself while the card has them, before the card's own (Space plays a film). True: used up.
    func take(key event: NSEvent) -> Bool
    /// What the header's keys pill says while the card has the keys; nil: "Space · Esc closes".
    var keysHint: String? { get }
    /// The keys go to something inside this body that takes typing (a page after a click into it, a password field): the
    /// card keeps only Esc and its ⌘ keys.
    var takesTyping: Bool { get }
    /// It shows its file only after reading it off the main thread, and says so itself (`SmartCardPresenter.onReady`).
    var opensLater: Bool { get }
    /// The pointer moved over the card, wherever.
    func pointerMoved()
    /// Out of sight, or about to be: nothing plays on. Whoever comes back finds it where it was.
    func stopPlaying()
    /// Pictures made without a screen: what draws in another process or on the graphics card stands in for itself.
    func showStill(_ on: Bool)
    /// Watchers, players and Quick Look let go.
    func close()
}

extension CardBody {
    func scroll(rows _: Int) -> Bool { false }
    var pageRows: Int { 10 }
    func take(key _: NSEvent) -> Bool { false }
    var keysHint: String? { nil }
    var takesTyping: Bool { false }
    var opensLater: Bool { false }
    func pointerMoved() {}
    func stopPlaying() {}
    func showStill(_: Bool) {}
    func close() {}
}

/// Hands a value that is not `Sendable` from the reading task to the main actor; nobody else holds it.
struct Handover<T>: @unchecked Sendable { let value: T }

/// A text file in the card: read, then on request edited and saved. v1 never merges: a newer file on disk is shown, and
/// a save never writes over bytes the card has not seen.
@MainActor
final class CodeBody: NSView, CardBody {
    enum Event: Equatable {
        case ready(ms: Double)
        case caret(Int)
        case dirty(Bool)
        case editing(Bool)
        case updated(line: Int)
        case changedOnDisk
        case saved
        case refused
        case reloaded
        case gone
        case failed(String)
        case unencodable
        case problem(TextFile.Problem)
    }

    let pane: CodePane
    private let footer = FooterLabel()
    var onEvent: ((Event) -> Void)?
    private(set) var url: URL?
    private(set) var file: TextFile?
    /// What is on disk as far as the card knows.
    private(set) var base = Data()
    private var baseText = ""
    private var watcher: FileWatcher?
    private(set) var isEditing = false
    /// Part of a big file: never edited.
    private(set) var big: BigText?
    /// The disk has bytes the card has not taken, while the user has edits.
    private(set) var isStale = false
    private var lastDirty = false
    private var loadTask: Task<Void, Never>?

    init(style: CardStyle) {
        pane = CodePane(style: style)
        super.init(frame: .zero)
        addSubview(pane)
        addSubview(footer)
        footer.isHidden = true
        pane.code.onSave = { [weak self] in self?.save() }
        pane.code.onHistory = { [weak self] in self?.edited() }
        NotificationCenter.default.addObserver(self, selector: #selector(edited), name: NSText.didChangeNotification, object: pane.code)
        NotificationCenter.default.addObserver(self, selector: #selector(caretMoved), name: NSTextView.didChangeSelectionNotification, object: pane.code)
        apply(style)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func apply(_ style: CardStyle) {
        pane.apply(style)
        footer.style = style
    }

    override func layout() {
        super.layout()
        pane.frame = bounds
        footer.frame = CGRect(x: 0, y: bounds.height - 34, width: bounds.width, height: 34)
    }

    var opensLater: Bool { true }
    var code: CodeTextView { pane.code }
    var hasUnsavedText: Bool { isEditing && code.string != baseText }

    // MARK: opening

    /// Reads off the main thread; the view takes the text when it is ready. `line` and `column` are the mention's.
    func open(_ url: URL, line: Int?, column: Int?, big isBig: Bool) {
        self.url = url
        let started = CACurrentMediaTime()
        pane.targetLine = line
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            let result = await Task.detached(priority: .userInitiated) { () -> Handover<Result<(TextFile?, Data, BigText?, Language, HighlightSession?), TextFile.Problem>> in
                do throws(TextFile.Problem) {
                    if isBig {
                        let part = try BigText.read(url, around: line)
                        let language = LanguageRegistry.shared.detect(path: url.path, content: String(part.text.prefix(300)))
                        return Handover(value: .success((nil, Data(), part, language, Self.session(language, part.text))))
                    }
                    let (file, data) = try TextFile.read(url)
                    let language = LanguageRegistry.shared.detect(path: url.path, content: String(file.text.prefix(300)))
                    return Handover(value: .success((file, data, nil, language, Self.session(language, file.text))))
                } catch {
                    return Handover(value: .failure(error))
                }
            }.value
            guard let self, !Task.isCancelled else { return }
            switch result.value {
            case let .success((file, data, part, language, session)):
                let handed = CACurrentMediaTime()
                self.take(file: file, data: data, part: part, language: language, session: session, line: line, column: column)
                self.loadMs = (CACurrentMediaTime() - handed) * 1000
                self.onEvent?(.ready(ms: (CACurrentMediaTime() - started) * 1000))
            case let .failure(problem):
                self.onEvent?(.problem(problem))
            }
        }
    }

    private nonisolated static func session(_ language: Language, _ text: String) -> HighlightSession? {
        language.id == Language.plainText.id ? nil : HighlightSession(language: language, text: text)
    }

    /// Time the main thread spent putting the text into the view (the part the terminal could feel).
    private(set) var loadMs = 0.0

    private func take(file: TextFile?, data: Data, part: BigText?, language: Language, session: HighlightSession?, line: Int?, column: Int?) {
        self.file = file
        base = data
        big = part
        let text = part?.text ?? file?.text ?? ""
        baseText = text
        code.newline = file?.newline.rawValue ?? "\n"
        code.lineOffset = (part?.firstLine ?? 1) - 1
        code.load(text, language: language, session: session)
        // The gutter's width follows the last line number, which is known only now.
        pane.needsLayout = true
        needsLayout = true
        layoutSubtreeIfNeeded()
        if let line { code.go(toLine: line, column: column) } else if part?.part == .tail { code.go(toLine: code.lineOffset + code.lineCount) } else { code.centre(0, at: 0) }
        if let part {
            footer.text = part.part == .tail ? Strings.lastLines(BigText.lines, size: part.fileSize) : Strings.linesAround(line ?? 1, size: part.fileSize)
            footer.isHidden = false
        } else {
            footer.isHidden = true
            if let url { watcher = FileWatcher(url: url) { [weak self] in self?.diskChanged() } }
        }
    }

    // MARK: editing

    var canEdit: Bool { big == nil && file != nil }

    /// Caret on the line (after its indentation), keys to the text.
    func beginEditing(atLine line: Int?) {
        guard canEdit else { return }
        if !isEditing {
            isEditing = true
            code.isEditable = true
            onEvent?(.editing(true))
        }
        if let line { code.go(toLine: line) }
        window?.makeFirstResponder(code)
    }

    /// Back to reading. False while there are unsaved edits.
    @discardableResult
    func endEditing() -> Bool {
        guard isEditing else { return true }
        guard !hasUnsavedText else { return false }
        isEditing = false
        code.isEditable = false
        isStale = false
        onEvent?(.editing(false))
        return true
    }

    @objc private func caretMoved() {
        if isEditing { onEvent?(.caret(code.caretLine)) }
    }

    @objc private func edited() {
        let dirty = hasUnsavedText
        if dirty != lastDirty { lastDirty = dirty; onEvent?(.dirty(dirty)) }
    }

    /// ⌘S. Writes only when the disk still has what the card read.
    func save() {
        guard isEditing, let url, let file else { return }
        guard hasUnsavedText else { return }
        guard !isStale else { onEvent?(.refused); return }
        guard let data = file.encoded(code.string) else { onEvent?(.unencodable); return }
        switch SafeSave.write(data, to: url, expecting: base) {
        case .saved:
            base = data
            baseText = code.string
            code.breakUndoCoalescing()
            edited()
            onEvent?(.saved)
        case .changedOnDisk:
            isStale = true
            onEvent?(.refused)
        case .gone:
            onEvent?(.gone)
        case let .failed(e):
            onEvent?(.failed(String(cString: strerror(e))))
        }
    }

    /// The file as it is on disk; own edits go, one ⌘Z brings them back.
    ///
    /// The disk version the text comes from is part of that step: ⌘Z also puts back the older base (and the stale
    /// mark), so the next ⌘S refuses instead of writing the old text over the newer file.
    func reload() {
        guard let url, let now = try? TextFile.read(url) else { onEvent?(.gone); return }
        let before = origin
        code.newline = now.file.newline.rawValue
        code.replaceAll(with: now.file.text, undoable: true)
        // Registered after the text, so an undo puts the base back first and the text then compares with it.
        registerOrigin(before)
        set(Origin(file: now.file, data: now.data, text: now.file.text, stale: false))
        edited()
        onEvent?(.reloaded)
    }

    /// Which disk version the text derives from.
    private struct Origin {
        var file: TextFile?
        var data: Data
        var text: String
        var stale: Bool
    }

    private var origin: Origin { Origin(file: file, data: base, text: baseText, stale: isStale) }

    private func set(_ o: Origin) {
        file = o.file
        base = o.data
        baseText = o.text
        isStale = o.stale
        if let f = o.file { code.newline = f.newline.rawValue }
    }

    /// Undo (and then redo) of a reload: the base swaps back with the text.
    private func registerOrigin(_ old: Origin) {
        code.undoManager?.registerUndo(withTarget: self) { body in
            let now = body.origin
            body.registerOrigin(now)
            body.set(old)
            body.edited()
            if old.stale { body.onEvent?(.changedOnDisk) } else { body.onEvent?(.reloaded) }
        }
    }

    /// Own edits go; the text is what the card last read or saved.
    func discard() {
        code.replaceAll(with: baseText, undoable: true)
        isStale = false
        edited()
    }

    /// The watcher: somebody wrote the file.
    private func diskChanged() {
        guard let url else { return }
        guard let now = try? TextFile.read(url) else {
            if access(url.path, F_OK) != 0 { onEvent?(.gone) }
            return
        }
        guard now.data != base else { return }
        if hasUnsavedText {
            isStale = true
            onEvent?(.changedOnDisk)
            return
        }
        file = now.file
        base = now.data
        baseText = now.file.text
        code.newline = now.file.newline.rawValue
        let first = code.replaceAll(with: now.file.text, undoable: isEditing)
        if let first {
            pane.flash(line: first + 1 + code.lineOffset)
            onEvent?(.updated(line: first + 1 + code.lineOffset))
        }
    }

    // MARK: CardBody

    func scroll(rows: Int) -> Bool { pane.scroll(rows: rows) }
    var pageRows: Int { pane.pageRows }

    func close() {
        loadTask?.cancel()
        watcher = nil
    }
}

/// The note at the foot of a big file (`.foot`): the theme's background fading in under it.
@MainActor
final class FooterLabel: NSView {
    var text = "" { didSet { needsDisplay = true } }
    var style: CardStyle? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    override func draw(_: NSRect) {
        guard let style else { return }
        let bg = style.background
        NSGradient(colors: [bg.withAlphaComponent(0), bg.withAlphaComponent(0.96), bg.withAlphaComponent(0.96)], atLocations: [0, 0.4, 1], colorSpace: .sRGB)?
            .draw(in: bounds, angle: 90)
        let t = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: style.label2])
        t.draw(at: CGPoint(x: (bounds.width - t.size().width) / 2, y: (bounds.height - t.size().height) / 2 + 2))
    }
}
