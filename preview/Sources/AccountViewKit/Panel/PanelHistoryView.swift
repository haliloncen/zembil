import AccountKit
import AppKit

/// The accounts panel's history page (feat/acct-history): Back and the title; what happened to the accounts, newest first,
/// under day headers, each day a card of rows (time, a glyph by kind, "Personal → Work", why, the target's figures then);
/// "Show older" when more are kept than shown; the foot, "Kept for 30 days, up to 1000 entries" and Clear… with a
/// confirmation on the page itself, as a card asks before it removes an account. Reached by the clock button beside
/// "Rules ›" (or the header's when that block does not show); Back and Esc return.
@MainActor
final class PanelHistoryView: NSView {
    /// Rows shown at first, and added by each press of "Show older": a full history (up to 1000 entries) is never laid out
    /// at once.
    static let pageSize = 100
    /// The page is never shorter (unless the screen is): its empty state and its foot never look squeezed; the foot sits
    /// at the bottom of it, the empty state in the middle of what is left.
    static let minHeight: CGFloat = 260

    let backButton: PillButton
    let titleLabel = Label(AccountStrings.history, font: AccountStyle.title)
    private let emptyIcon = NSImageView()
    let emptyText = Label(AccountStrings.historyEmpty, font: AccountStyle.detail)
    private var headers: [Date: Label] = [:]
    private var cards: [Date: HistoryDayCard] = [:]
    private var rowViews: [String: HistoryRowView] = [:]
    let olderButton: PillButton
    let keptLabel = Label(AccountStrings.historyKept, font: AccountStyle.detail)
    let clearButton: PillButton
    let question = Label(AccountStrings.historyClearQuestion, font: AccountStyle.small)
    let confirmButton: PillButton
    let keepButton: PillButton

    private(set) var model = PanelHistory()
    /// The foot asks whether to clear.
    private(set) var confirming = false
    /// The time column, as wide as the widest time shown, so every row's glyph and text line up.
    private var timeWidth: CGFloat = 30
    var style: AccountStyle { didSet { restyle() } }

    var onBack: (() -> Void)?
    var onClear: (() -> Void)?
    var onShowOlder: (() -> Void)?
    /// The page's height may have changed (the foot asks); true when its parts move to their new places on the spring.
    var onHeightChange: ((Bool) -> Void)?
    weak var motion: PanelMotion?
    /// The room the page has in the window: on a page shorter than that the foot is at its end.
    var room: CGFloat = 0 { didSet { if room != oldValue { needsLayout = true } } }
    /// How the next layout brings the parts to their places.
    private var next = PanelMotion.Pace.atOnce

    init(style: AccountStyle) {
        self.style = style
        backButton = PillButton(AccountStrings.back, symbol: "chevron.left", kind: .plain, style: style)
        olderButton = PillButton(AccountStrings.historyShowOlder, symbol: "chevron.down", kind: .plain, style: style)
        clearButton = PillButton(AccountStrings.historyClear, kind: .plain, style: style)
        confirmButton = PillButton(AccountStrings.historyClearConfirm, kind: .primary, style: style)
        keepButton = PillButton(AccountStrings.keep, kind: .plain, style: style)
        super.init(frame: .zero)
        wantsLayer = true
        titleLabel.alignment = .center
        emptyText.alignment = .center
        emptyText.maximumNumberOfLines = 4
        emptyText.lineBreakMode = .byWordWrapping
        question.maximumNumberOfLines = 3
        question.lineBreakMode = .byWordWrapping
        keptLabel.maximumNumberOfLines = 1
        // l10n-scan: off (SF Symbol names, not UI)
        emptyIcon.image = NSImage(systemSymbolName: "clock.arrow.circlepath", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 26, weight: .regular))
        // l10n-scan: on
        emptyIcon.setAccessibilityElement(false)
        for v in [backButton, titleLabel, emptyIcon, emptyText, olderButton, keptLabel, clearButton, question, confirmButton, keepButton] as [NSView] {
            addSubview(v)
        }
        backButton.onPress = { [weak self] in self?.onBack?() }
        olderButton.onPress = { [weak self] in self?.onShowOlder?() }
        clearButton.onPress = { [weak self] in self?.setConfirming(true) }
        keepButton.onPress = { [weak self] in self?.setConfirming(false) }
        confirmButton.onPress = { [weak self] in
            guard let self else { return }
            self.setConfirming(false)
            self.onClear?()
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AccountStrings.history)
        restyle()
        apply(PanelHistory(), animated: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    // MARK: content

    /// Shows `history`: a row that stays keeps its view and makes room on the spring for a new one, which comes in with it from
    /// under its card's upper edge; a new day's card and header fade in.
    func apply(_ history: PanelHistory, animated: Bool) {
        let animated = animated && !style.reducedMotion
        model = history
        let empty = history.isEmpty
        emptyIcon.isHidden = !empty
        emptyText.isHidden = !empty
        clearButton.isHidden = empty
        if empty, confirming { confirming = false }
        olderButton.isHidden = !history.hasOlder
        // Days and rows that went (cleared, aged out, a new day's header) take their views with them.
        let days = Set(history.days.map(\.start)), ids = Set(history.rows.map(\.id))
        for (start, header) in headers where !days.contains(start) { header.removeFromSuperview(); headers[start] = nil }
        for (start, card) in cards where !days.contains(start) { card.removeFromSuperview(); cards[start] = nil }
        for (id, row) in rowViews where !ids.contains(id) { row.removeFromSuperview(); rowViews[id] = nil }
        var fresh: [NSView] = []
        for day in history.days {
            let header = headers[day.start] ?? {
                let l = Label(font: AccountStyle.small)
                l.textColor = style.label2
                l.wantsLayer = true
                addSubview(l)
                headers[day.start] = l
                fresh.append(l)
                return l
            }()
            header.stringValue = day.title
            let card = cards[day.start] ?? {
                let c = HistoryDayCard(style: style)
                c.motion = motion
                addSubview(c)
                cards[day.start] = c
                fresh.append(c)
                return c
            }()
            var views: [HistoryRowView] = []
            for row in day.rows {
                if let view = rowViews[row.id] {
                    view.apply(row)
                    views.append(view)
                } else {
                    let view = HistoryRowView(row: row, style: style)
                    rowViews[row.id] = view
                    views.append(view)
                }
            }
            card.setRows(views, moves: animated)
        }
        timeWidth = ceil(rowViews.values.map(\.timeFittingWidth).max() ?? 30)
        for row in rowViews.values { row.timeWidth = timeWidth }
        next = animated ? .parts : .atOnce
        needsLayout = true
        if animated { for v in fresh { PanelMotion.fadeIn(v) } }
        setConfirming(confirming, animated: false)
    }

    /// The foot asks before it clears: the question with Keep and Clear in place of "Kept for 30 days…" and Clear….
    func setConfirming(_ on: Bool, animated: Bool = true) {
        let on = on && !model.isEmpty
        let changed = on != confirming
        // A press from the keyboard keeps the keyboard on the foot: on Keep (the safe choice) while it asks, back on Clear….
        let hadFocus = [clearButton, keepButton, confirmButton].contains { window?.firstResponder === $0 }
        confirming = on
        question.isHidden = !on
        confirmButton.isHidden = !on
        keepButton.isHidden = !on
        keptLabel.isHidden = on
        clearButton.isHidden = on || model.isEmpty
        guard changed else { return }
        let moves = animated && !style.reducedMotion
        if moves {
            // The foot's last line goes down as the question comes over it, and up again as it goes: its new buttons start
            // where the old ones stood.
            let (old, new) = on ? (clearButton, [confirmButton, keepButton] as [NSView]) : (confirmButton, [clearButton, keptLabel])
            for v in new { v.frame = CGRect(x: 0, y: old.frame.minY + (v === keptLabel ? 5 : 0), width: 0, height: 0) }
            if on {
                PanelMotion.fadeIn(question)
                for v in new { PanelMotion.fadeIn(v, instead: true) }
            }
        }
        next = moves ? .parts : .atOnce
        needsLayout = true
        onHeightChange?(moves)
        if hadFocus { window?.makeFirstResponder(on ? keepButton : clearButton) }
        NSAccessibility.post(element: self, notification: .layoutChanged)
    }

    private func restyle() {
        let s = style
        titleLabel.textColor = s.label
        emptyIcon.contentTintColor = s.label3
        emptyText.textColor = s.label2
        keptLabel.textColor = s.label3
        question.textColor = s.label
        for b in [backButton, olderButton, clearButton, confirmButton, keepButton] { b.style = s }
        for h in headers.values { h.textColor = s.label2 }
        for c in cards.values { c.style = s }
        for r in rowViews.values { r.style = s }
    }

    // MARK: layout

    private static let pad: CGFloat = AccountsPanelView.pad

    private func textHeight(_ l: Label, _ w: CGFloat) -> CGFloat { ceil(l.sizeThatFits(NSSize(width: w, height: 400)).height) }

    /// Frames for every visible part at a width and the height they take (at least `minHeight`, the foot at its bottom);
    /// layout and the preferred height share it.
    private func plan(width w: CGFloat, minHeight: CGFloat) -> (frames: [(NSView, CGRect)], height: CGFloat) {
        let pad = Self.pad, inner = w - 2 * pad
        var f: [(NSView, CGRect)] = []
        var y: CGFloat = 16
        let bw = min(backButton.intrinsicContentSize.width, inner * 0.4)
        f.append((backButton, CGRect(x: pad - 6, y: y + 1, width: bw, height: 24)))
        f.append((titleLabel, CGRect(x: pad + bw + 4, y: y + 4, width: max(20, inner - 2 * (bw + 4)), height: 18)))
        y += 40
        let footHeight = confirming ? textHeight(question, inner - 4) + 8 + 28 + 10 : 28 + 10
        if model.isEmpty {
            let th = textHeight(emptyText, inner - 40)
            let block: CGFloat = 40 + th
            // In the middle of the room between the title and the foot.
            y += max(8, floor((minHeight - y - footHeight - block) / 2))
            f.append((emptyIcon, CGRect(x: (w - 34) / 2, y: y, width: 34, height: 30)))
            y += 40
            f.append((emptyText, CGRect(x: pad + 20, y: y, width: inner - 40, height: th)))
            y += th + 18
        }
        for day in model.days {
            guard let header = headers[day.start], let card = cards[day.start] else { continue }
            f.append((header, CGRect(x: pad + 2, y: y, width: inner - 4, height: 16)))
            y += 20
            let h = card.preferredHeight(width: inner)
            f.append((card, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + 12
        }
        if !olderButton.isHidden {
            let ow = min(olderButton.intrinsicContentSize.width, inner)
            f.append((olderButton, CGRect(x: (w - ow) / 2, y: y - 4, width: ow, height: 24)))
            y += 28
        }
        y = max(y, minHeight - footHeight)
        // The foot: the note and Clear… on one line; asking, the question over Keep and Clear.
        if confirming {
            let qh = textHeight(question, inner - 4)
            f.append((question, CGRect(x: pad + 2, y: y, width: inner - 4, height: qh)))
            y += qh + 8
            let cw = confirmButton.intrinsicContentSize.width, kw = keepButton.intrinsicContentSize.width
            f.append((confirmButton, CGRect(x: pad + inner - cw, y: y, width: cw, height: 24)))
            f.append((keepButton, CGRect(x: pad + inner - cw - 8 - kw, y: y, width: kw, height: 24)))
            y += 28
        } else {
            let cw = clearButton.isHidden ? 0 : clearButton.intrinsicContentSize.width
            if !clearButton.isHidden { f.append((clearButton, CGRect(x: pad + inner - cw + 4, y: y, width: cw, height: 24))) }
            let kw = min(keptLabel.fittingWidth, inner - cw - 8)
            f.append((keptLabel, CGRect(x: pad + 2, y: y + 5, width: kw, height: 15)))
            y += 28
        }
        return (f, y + 10)
    }

    func preferredHeight(width: CGFloat) -> CGFloat {
        measures += 1
        return plan(width: width, minHeight: Self.minHeight).height
    }

    /// How often the page was measured; for tests (out of sight it is not).
    private(set) var measures = 0

    override func layout() {
        super.layout()
        let pace = next
        next = .atOnce
        for (v, r) in plan(width: bounds.width, minHeight: max(Self.minHeight, room)).frames {
            if let motion { motion.place(v, at: r, pace) } else { v.frame = r }
        }
        motion?.forgetHidden(in: self)
    }

    // MARK: for tests and the demo

    func rowView(_ id: String) -> HistoryRowView? { rowViews[id] }
    var shownRows: [HistoryRowView] { model.rows.compactMap { rowViews[$0.id] } }
    var dayHeaders: [String] { model.days.compactMap { headers[$0.start]?.stringValue } }

    func describe() -> String {
        // l10n-scan: off (page state for tests and the demo, not UI)
        var lines = ["page: history"]
        if model.isEmpty { lines.append("empty: \(emptyText.stringValue)") }
        for day in model.days {
            lines.append("day: \(day.title)")
            for row in day.rows { lines.append("  \(row.time) [\(row.kind)] \(row.title) | \(row.reason)" + (row.figures.map { " | \($0)" } ?? "")) }
        }
        if model.hasOlder { lines.append("older: \(model.total - model.shown)") }
        lines.append(confirming ? "foot: \(question.stringValue) [\(keepButton.text)] [\(confirmButton.text)]" : "foot: \(keptLabel.stringValue)" + (clearButton.isHidden ? "" : " [\(clearButton.text)]"))
        // l10n-scan: on
        return lines.joined(separator: "\n")
    }
}

/// One day's card in the history: its rows one under another, hairlines between them.
///
/// A new entry pushes the others down: the rows move as one, the new one from over the card's upper edge, where it does not show
/// yet, so that no row's words ever lie over another's (and a thousand rows are one part that moves).
@MainActor
final class HistoryDayCard: NSView {
    private let plate: CardPlate
    /// The rows, and what cuts them where the plate ends.
    private let list = FlippedView(), cut = FlippedView()
    private var rows: [HistoryRowView] = []
    weak var motion: PanelMotion?
    /// How the next layout brings the rows that stay, and the plate, to their places; nil: no row came or went.
    private var next: PanelMotion.Pace?
    var style: AccountStyle { didSet { restyle() } }

    init(style: AccountStyle) {
        self.style = style
        plate = CardPlate(in: nil)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate.plate)
        layer?.addSublayer(plate.sheen)
        list.wantsLayer = true
        cut.wantsLayer = true
        cut.clipsToBounds = true
        cut.addSubview(list)
        addSubview(cut)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func setRows(_ views: [HistoryRowView], moves: Bool) {
        // (The oldest shown may go as a new one comes: as many as before, and they move all the same.)
        if !views.elementsEqual(rows, by: ===) { next = moves && !rows.isEmpty ? .parts : .atOnce }
        for v in views where v.superview !== list {
            v.removeFromSuperview()
            list.addSubview(v)
        }
        rows = views
        for v in rows { v.endsDay = v === rows.last }
        restyle()
        needsLayout = true
    }

    func preferredHeight(width: CGFloat) -> CGFloat { rows.reduce(0) { $0 + $1.preferredHeight(width: width) } }

    private func restyle() {
        plate.style(style, active: false)
        for r in rows { r.style = style }
    }

    override func layout() {
        super.layout()
        let pace = next
        next = nil
        if let pace {
            plate.resize(with: self, on: motion, pace) { [weak self] in self?.showPlate() }
        } else {
            showPlate()
        }
        var y: CGFloat = 0
        let places = rows.map { row in
            let place = CGRect(x: 0, y: y, width: bounds.width, height: row.preferredHeight(width: bounds.width))
            y = place.maxY
            return place
        }
        // Rows that came or went: the list starts from where the first one that stays shows.
        var from = list.frame.minY
        if let (row, place) = zip(rows, places).first(where: { $0.0.frame != .zero }) { from += row.frame.minY - place.minY }
        for (row, place) in zip(rows, places) where row.frame != place { row.frame = place }
        let whole = CGRect(x: 0, y: 0, width: bounds.width, height: y)
        guard let motion else { return list.frame = whole }
        if pace != nil {
            motion.stop(list)
            list.setFrameOrigin(CGPoint(x: 0, y: from))
        }
        motion.place(list, at: whole, pace ?? .atOnce)
    }

    /// The plate as tall as it shows now, and the rows as far as it reaches.
    private func showPlate() {
        plate.layout(bounds, radius: 14)
        cut.frame = CGRect(x: 0, y: 0, width: bounds.width, height: plate.shown ?? bounds.height)
    }
}

/// One entry: the time, a glyph by kind, the main line ("Personal → Work", each name after a dot in its account's colour),
/// why, and for a switch the target's figures at that moment. One VoiceOver element that reads the whole sentence.
@MainActor
final class HistoryRowView: NSView {
    private(set) var row: PanelHistory.Row
    private let time = Label(font: HistoryRowView.timeFont)
    private let glyph = NSImageView()
    let main = Label(font: AccountStyle.name)
    let reason = Label(font: AccountStyle.detail)
    let figures = Label(font: HistoryRowView.figureFont)
    /// Under it, to the next entry; the last of a day has none.
    private let hairline = CALayer()
    var endsDay = false { didSet { if endsDay != oldValue { restyle() } } }
    var timeWidth: CGFloat = 30 { didSet { if timeWidth != oldValue { needsLayout = true } } }
    var style: AccountStyle { didSet { restyle() } }

    static let timeFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
    static let figureFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
    private static let inset: CGFloat = 12, top: CGFloat = 9, glyphSize: CGFloat = 14

    init(row: PanelHistory.Row, style: AccountStyle) {
        self.row = row
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(hairline)
        for l in [main, reason, figures] {
            l.lineBreakMode = .byWordWrapping
            l.cell?.truncatesLastVisibleLine = true
        }
        main.maximumNumberOfLines = 2
        reason.maximumNumberOfLines = 3
        // Two accounts' figures (by hand, back to priority), each perhaps with its reading's age.
        figures.maximumNumberOfLines = 4
        for v in [time, glyph, main, reason, figures] as [NSView] {
            v.setAccessibilityElement(false)
            addSubview(v)
        }
        // One element for VoiceOver: "Today, 02:13, From Work to Spare, Automatic, 5-hour limit at 95 %, Spare: 5 hours 12 %, week 30 %".
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        apply(row)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func apply(_ row: PanelHistory.Row) {
        self.row = row
        time.stringValue = row.time
        reason.stringValue = row.reason
        figures.stringValue = row.figures ?? ""
        figures.isHidden = row.figures == nil
        // l10n-scan: off (SF Symbol names, not UI)
        glyph.image = NSImage(systemSymbolName: row.kind.symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))
        // l10n-scan: on
        restyle()
        needsLayout = true
    }

    /// What VoiceOver says of the row; its parts are not elements of their own.
    override func accessibilityValue() -> Any? { row.spoken }
    override func accessibilityChildren() -> [Any]? { [] }

    var timeFittingWidth: CGFloat { time.fittingWidth }

    private func restyle() {
        let s = style
        time.textColor = s.label2
        reason.textColor = s.label2
        figures.textColor = s.label3
        glyph.contentTintColor = row.kind.warns ? s.warning : (row.kind == .automatic ? s.accent : s.label2)
        main.attributedStringValue = mainLine
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hairline.backgroundColor = s.hairline.cgColor
        hairline.isHidden = endsDay
        CATransaction.commit()
    }

    /// The names after a small dot in their account's colour (the monogram's tone), the arrow quiet between them.
    private var mainLine: NSAttributedString {
        let s = style
        let text = NSMutableAttributedString()
        let font = AccountStyle.name
        func put(_ string: String, _ color: NSColor) { text.append(NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])) }
        func name(_ n: PanelHistory.Name) {
            if let id = n.id {
                let dot = NSTextAttachment()
                dot.image = Self.dot(s.tone(for: id))
                dot.bounds = CGRect(x: 0, y: 1, width: 7, height: 7)
                text.append(NSAttributedString(attachment: dot))
                put("\u{2009}", s.label)
            }
            put(n.text, n.id == nil ? s.label2 : s.label)
        }
        switch (row.from, row.to) {
        case let (from?, to?):
            name(from)
            put(PanelHistory.arrow, s.label3)
            name(to)
        case let (nil, to?):
            name(to)
        default:
            put(row.title, s.label)
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        text.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: text.length))
        return text
    }

    private static func dot(_ color: NSColor) -> NSImage {
        NSImage(size: NSSize(width: 7, height: 7), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
    }

    // MARK: layout

    /// Where the text starts: the hairline under the row begins there.
    var textX: CGFloat { Self.inset + timeWidth + 8 + Self.glyphSize + 8 }

    private func height(_ l: Label, _ w: CGFloat) -> CGFloat { l.isHidden || l.stringValue.isEmpty ? 0 : ceil(l.sizeThatFits(NSSize(width: w, height: 200)).height) }

    func preferredHeight(width: CGFloat) -> CGFloat {
        let tw = max(40, width - textX - Self.inset)
        var h = Self.top + max(17, height(main, tw)) + 1 + height(reason, tw)
        if !figures.isHidden { h += 1 + height(figures, tw) }
        return ceil(h + Self.top)
    }

    override func layout() {
        super.layout()
        let w = bounds.width, x = textX, tw = max(40, w - x - Self.inset)
        var y = Self.top
        let mh = max(17, height(main, tw))
        time.frame = CGRect(x: Self.inset, y: y + 2, width: timeWidth + 2, height: 15)
        glyph.frame = CGRect(x: Self.inset + timeWidth + 8, y: y + 1.5, width: Self.glyphSize, height: Self.glyphSize)
        main.frame = CGRect(x: x, y: y, width: tw, height: mh)
        y += mh + 1
        let rh = height(reason, tw)
        reason.frame = CGRect(x: x, y: y, width: tw, height: rh)
        y += rh
        if !figures.isHidden {
            y += 1
            figures.frame = CGRect(x: x, y: y, width: tw, height: height(figures, tw))
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hairline.frame = CGRect(x: x, y: bounds.height - 0.5, width: w - x, height: 1 / max(1, window?.backingScaleFactor ?? 2))
        CATransaction.commit()
    }
}
