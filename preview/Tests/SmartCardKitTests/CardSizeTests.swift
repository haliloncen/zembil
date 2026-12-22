import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

/// The card's size (2026-12-19, the owner: "the preview sometimes does not open wide enough; long lines always wrap; I
/// want to resize it by its edges and move it"): width from the file's lines, the wrap toggle and ⌥Z, the edges and
/// corners, the header that moves it.
extension Rig {
    /// The text of a file whose line `at` is `width` characters long; the others are short.
    static func longLine(_ width: Int, at line: Int = 12, lines: Int = 80) -> String {
        (1 ... lines).map { $0 == line ? "let uzun = \"" + String(repeating: "ab ", count: (width - 13) / 3) + "\"" : "const satir\($0) = \($0)" }
            .joined(separator: "\n") + "\n"
    }

    var card: SmartCardView { presenter.card! }
    var code: CodeTextView { presenter.codeBody!.code }
    var codePane: CodePane { presenter.codeBody!.pane }

    /// A point of the card in host coordinates, from its top-left corner (the card is drawn top-down).
    func onCard(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let f = card.frame
        return CGPoint(x: f.minX + (x < 0 ? f.width + x : x), y: f.maxY - (y < 0 ? f.height + y : y))
    }

    /// The view AppKit would give a press at `p` (host coordinates): the window's hit test.
    func hit(_ p: CGPoint) -> NSView? {
        let content = window.contentView!
        return content.hitTest(content.superview.map { content.convert(host.convert(p, to: nil), to: $0) } ?? host.convert(p, to: nil))
    }

    /// A press at `p`, drags to `q` and a release there, as AppKit delivers them: the presenter's monitor first, then the
    /// view the hit test found at the press, which keeps the drags and the release. Returns that view.
    @discardableResult
    func drag(from p: CGPoint, to q: CGPoint, steps: Int = 4, release: Bool = true) -> NSView? {
        guard let view = hit(p) else { return nil }
        if !presenter.handle(mouse: mouse(.leftMouseDown, at: p)) { view.mouseDown(with: mouse(.leftMouseDown, at: p)) }
        for i in 1 ... max(1, steps) {
            let t = CGFloat(i) / CGFloat(max(1, steps))
            let m = CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t)
            if !presenter.handle(mouse: mouse(.leftMouseDragged, at: m)) { view.mouseDragged(with: mouse(.leftMouseDragged, at: m)) }
        }
        if release, !presenter.handle(mouse: mouse(.leftMouseUp, at: q)) { view.mouseUp(with: mouse(.leftMouseUp, at: q)) }
        return view
    }

    /// The text laid out where it is on screen now.
    func layOut() {
        host.layoutSubtreeIfNeeded()
        code.textLayoutManager?.textViewportLayoutController.layoutViewport()
    }

    /// How tall line `line` (1-based) is laid out: one row, or several when it wraps.
    func rows(ofLine line: Int) -> Int {
        layOut()
        code.centre(code.map.starts[line - 1], at: 0.3)
        guard let f = code.frame(ofLine: line - 1) else { return -1 }
        return Int((f.height / code.colors.rowHeight).rounded())
    }

    var optionZ: NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .option, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: "Ω", charactersIgnoringModifiers: "z", isARepeat: false, keyCode: 6)!
    }

    func wrapButton() -> IconButton? { card.header.actions.compactMap { $0 as? IconButton }.first { $0.name == "wrap" } }
}

@MainActor
@Suite("Smart card: width from the file", .serialized)
struct CardWidthTests {
    @Test func aShortFileKeepsTodaysWidth() async {
        let r = Rig()
        await r.open()
        #expect(r.card.frame.width == 520, "\(r.card.frame)")
    }

    @Test func longLinesWidenTheCardUpToThreeQuartersOfTheHost() async {
        let r = Rig(text: Rig.longLine(400))
        await r.open()
        // 1200 pt host: at most 900 (75 %); the mention is at the left, so it stands at the right, clear of it.
        #expect(r.card.frame.width == 900, "\(r.card.frame)")
        let mention = CGRect(x: 100, y: 300, width: 120, height: 20)
        #expect(!r.card.frame.intersects(mention))
        #expect(r.card.frame.maxX <= r.host.bounds.maxX - 14)
    }

    @Test func aLineThatFitsIsShownOnOneRow() async throws {
        let r = Rig(text: Rig.longLine(90))
        await r.open()
        let w = r.card.frame.width
        let data = try Data(contentsOf: r.file)
        let measure = try #require(CodeWidth.measure(data, size: data.count, font: r.presenter.theme.font))
        #expect(w == CodeWidth.cardWidth(text: measure.width, lastLine: measure.lastLine, font: r.presenter.theme.font), "\(w) \(measure)")
        #expect(w > 520 && w < 900)
        // Wide enough for its widest line: it does not wrap.
        #expect(r.rows(ofLine: 12) == 1)
    }

    @Test func theRuleStillGivesWayBesideTheMention() async {
        // A mention in the middle of a 1200 pt host: 900 does not fit on either side, the wider side's room does.
        let r = Rig(text: Rig.longLine(400))
        var ready = false
        r.presenter.onReady = { _, _ in ready = true }
        let mention = CGRect(x: 560, y: 300, width: 80, height: 20)
        r.presenter.show(target: r.target, from: mention, in: r.host, keysToCard: false)
        await r.until { ready }
        let f = r.card.frame
        #expect(!f.intersects(mention), "\(f)")
        #expect(f.width >= 520, "never narrower than before: \(f)")
    }

    @Test func measuringCountsTabsAndWideLetters() throws {
        let font = CardTheme.wombat.font
        let tabs = try #require(CodeWidth.measure(Data("\tx\n\t\tyy\n".utf8), size: 8, font: font))
        let spaces = try #require(CodeWidth.measure(Data("        yy\n".utf8), size: 11, font: font))
        #expect(tabs.width == spaces.width)
        #expect(tabs.lines == 2 && tabs.lastLine == 2)
        let wide = try #require(CodeWidth.measure(Data("日本語の行です\n".utf8), size: 22, font: font))
        let narrow = try #require(CodeWidth.measure(Data("abcdefg\n".utf8), size: 8, font: font))
        #expect(wide.width > narrow.width)
        // Only the beginning is read; the last line number is estimated from the size.
        let big = Data((1 ... 3000).map { "satir \($0)" }.joined(separator: "\n").utf8)
        let part = try #require(CodeWidth.measure(big, size: big.count, font: font))
        #expect(part.lines == CodeWidth.maxLines)
        #expect(part.lastLine >= 2900 && part.lastLine <= 3100, "\(part)")
        #expect(CodeWidth.measure(Data([0xFF, 0xFE, 0x41, 0]), size: 4, font: font) == nil)
    }
}

extension CardTheme {
    @MainActor var font: NSFont { CardStyle(self).codeFont }
}

@MainActor
@Suite("Smart card: wrapping long lines", .serialized)
struct CardWrapTests {
    @Test func theToggleTurnsWrappingOffAndOn() async throws {
        let r = Rig(text: Rig.longLine(400))
        await r.open(keys: true)
        let button = try #require(r.wrapButton())
        #expect(button.isOn == true)
        #expect(button.accessibilityLabel() == Strings.dontWrapLines)
        #expect(button.toolTip?.hasPrefix(Strings.dontWrapLines) == true)
        #expect(r.rows(ofLine: 12) > 1, "wrapped by default")

        // A real press on the button (the hit test finds it).
        let centre = r.host.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), from: button)
        #expect(r.hit(centre) === button)
        r.drag(from: centre, to: centre, steps: 1)
        #expect(!r.presenter.preferences.wrapsLines)
        #expect(!r.code.wraps)
        #expect(r.wrapButton()?.isOn == false)
        #expect(r.wrapButton()?.accessibilityLabel() == Strings.wrapLines)
        #expect(r.rows(ofLine: 12) == 1, "one row per line")
        // The document is wider than the view, and it scrolls sideways.
        let clip = r.codePane.scroll.contentView
        #expect(r.code.frame.width > clip.bounds.width + 1000, "\(r.code.frame) \(clip.bounds)")
        #expect(r.codePane.scroll.hasHorizontalScroller)
        #expect(r.codePane.scroll.horizontalScroller?.isHidden == false)

        // ⌥Z (the card has the keys) wraps them again.
        #expect(r.presenter.handle(key: r.optionZ))
        #expect(r.presenter.preferences.wrapsLines)
        #expect(r.rows(ofLine: 12) > 1)
        #expect(r.code.frame.width <= clip.bounds.width + 0.5)
        #expect(!r.codePane.scroll.hasHorizontalScroller)
        #expect(r.presenter.isCardOpen)
    }

    @Test func optionZIsTheProgramsWhileTheTerminalHasTheKeys() async {
        let r = Rig()
        await r.open()
        #expect(!r.presenter.handle(key: r.optionZ))
        #expect(r.presenter.preferences.wrapsLines)
    }

    @Test func theNextCardKeepsTheChoice() async {
        let r = Rig(text: Rig.longLine(400))
        await r.open(keys: true)
        #expect(r.presenter.handle(key: r.optionZ))
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isCardOpen)
        await r.open()
        #expect(!r.code.wraps)
        #expect(r.wrapButton()?.isOn == false)
        #expect(r.rows(ofLine: 12) == 1)
        #expect(r.presenter.describe.contains("wrap=false"))
    }

    @Test func theChoiceIsKeptBetweenLaunches() throws {
        let suite = "works.halil.terminal.tests.cardwrap-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = CardPreferences.stored(in: defaults)
        #expect(first.wrapsLines, "wraps by default")
        first.wrapsLines = false
        #expect(CardPreferences.stored(in: defaults).wrapsLines == false)
        defaults.set("junk", forKey: CardPreferences.wrapKey)
        #expect(CardPreferences.stored(in: defaults).wrapsLines, "a damaged value is the default")
    }

    @Test func theGutterStaysWhileTheTextScrollsSideways() async {
        let r = Rig(text: Rig.longLine(400))
        r.presenter.preferences.wrapsLines = false
        await r.open(keys: true)
        r.layOut()
        let gutter = r.codePane.gutter.frame, scroll = r.codePane.scroll.frame
        let numbers = r.code.visibleRows().map(\.line)
        let clip = r.codePane.scroll.contentView
        clip.scroll(to: CGPoint(x: 600, y: clip.bounds.minY))
        r.codePane.scroll.reflectScrolledClipView(clip)
        r.layOut()
        #expect(clip.bounds.minX == 600)
        #expect(r.codePane.gutter.frame == gutter && r.codePane.scroll.frame == scroll)
        #expect(r.code.visibleRows().map(\.line) == numbers)
        // ↓ scrolls down and keeps the place sideways.
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        #expect(clip.bounds.minX == 600)
    }

    @Test func editingFindingAndTheLineMapWorkWithoutWrapping() async throws {
        let r = Rig(text: Rig.longLine(400, at: 40))
        r.presenter.preferences.wrapsLines = false
        await r.open(keys: true)
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        // The caret goes to line 40, after its indentation; typing at the end of the long line follows it sideways.
        #expect(r.presenter.describe.contains("caret=40:"))
        let end = NSMaxRange(r.code.map.range(of: 39)) - 1
        r.code.setSelectedRange(NSRange(location: end, length: 0))
        r.code.insertText(" son", replacementRange: r.code.selectedRange())
        // The text view scrolls to the caret by itself, as far as the longer line now reaches.
        r.layOut()
        let clip = r.codePane.scroll.contentView
        #expect(clip.bounds.minX > 0)
        let caret = r.drawnX(r.code.selectedRange().location) ?? -1
        #expect(caret >= clip.bounds.minX && caret <= clip.bounds.maxX, "\(caret) \(clip.bounds) \(r.code.frame)")
        #expect(r.code.lineCount == 81)
        #expect(r.code.caretLine == 40)
        #expect(r.presenter.isShowingUnsaved)
        // ⌥Z while editing: the text stays, the caret too.
        #expect(r.presenter.handle(key: r.optionZ))
        #expect(r.code.wraps && r.presenter.isEditing && r.code.caretLine == 40)
        #expect(r.presenter.handle(key: r.optionZ))
        // Find: the bar opens and the next match is selected, sideways too.
        r.code.find(.showFindInterface)
        #expect(r.codePane.scroll.isFindBarVisible)
        let found = (r.code.string as NSString).range(of: "son")
        r.code.setSelectedRange(found)
        r.code.scrollRangeToVisible(found)
        #expect(r.code.selectedRange() == found)
        // Saves as ever.
        #expect(r.presenter.handle(key: r.key("s", code: 1, .command)))
        #expect(try String(contentsOf: r.file, encoding: .utf8).contains("\" son\n"))
    }

    /// The first line used to stay uncoloured: the content storage asked for its colours while the text was being set,
    /// before the line map knew the new text (found in this lane's pictures, 2026-12-19).
    @Test func theFirstLineIsColouredEitherWay() async {
        for wraps in [true, false] {
            let r = Rig(text: (1 ... 60).map { "    const satir\($0) = hesapla(\($0)) // satır \($0)" }.joined(separator: "\n") + "\n")
            r.presenter.preferences.wrapsLines = wraps
            await r.open()
            r.layOut()
            let first = r.code.drawnColour(at: 4), second = r.code.drawnColour(at: r.code.map.starts[1] + 4)
            #expect(first != nil && first == second, "wraps=\(wraps): \(String(describing: first)) \(String(describing: second))")
            #expect(first != r.code.colors.foreground)
        }
    }

    /// "Wrap Lines" and "Don't Wrap Lines" in all 20 languages.
    @Test func theWordsAreInEveryLanguage() throws {
        let languages = Bundle.module.localizations.filter { $0 != "Base" }
        #expect(languages.count == 20, "\(languages)")
        for language in languages {
            let path = try #require(Bundle.module.path(forResource: language, ofType: "lproj"), "\(language)")
            let bundle = try #require(Bundle(path: path))
            for key in ["Wrap Lines", "Don't Wrap Lines"] {
                let value = bundle.localizedString(forKey: key, value: "?", table: nil)
                #expect(value != "?" && !value.isEmpty, "\(language): \(key)")
                if language != "en" { #expect(value != key, "\(language): \(key) is not translated") }
            }
        }
        let tr = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(tr.localizedString(forKey: "Wrap Lines", value: nil, table: nil) == "Satırları kaydır")
        #expect(tr.localizedString(forKey: "Don't Wrap Lines", value: nil, table: nil) == "Satırları kaydırma")
    }

    @Test func aMentionFarToTheRightIsScrolledTo() async {
        let r = Rig(text: Rig.longLine(400, at: 40))
        r.presenter.preferences.wrapsLines = false
        var ready = false
        r.presenter.onReady = { _, _ in ready = true }
        r.presenter.show(target: SmartTarget(url: r.file, line: 40, column: 380, sourcePaneID: "p1"), from: CGRect(x: 100, y: 300, width: 120, height: 20),
                         in: r.host, keysToCard: false)
        await r.until { ready }
        r.layOut()
        #expect(r.codePane.scroll.contentView.bounds.minX > 0, "\(r.codePane.scroll.contentView.bounds)")
    }
}

@MainActor
@Suite("Smart card: resizing and moving", .serialized)
struct CardResizeTests {
    let room = CGRect(x: 14, y: 12, width: 1200 - 28, height: 700 - 24)

    @Test func theRimHasItsZonesAndCursors() async throws {
        let r = Rig()
        await r.open()
        let grips = r.card.grips
        let w = grips.bounds.width, h = grips.bounds.height
        #expect(grips.grip(at: CGPoint(x: w - 2, y: h / 2)) == .right)
        #expect(grips.grip(at: CGPoint(x: 2, y: h / 2)) == .left)
        #expect(grips.grip(at: CGPoint(x: w / 2, y: 2)) == .top)
        #expect(grips.grip(at: CGPoint(x: w / 2, y: h - 2)) == .bottom)
        #expect(grips.grip(at: CGPoint(x: 3, y: 3)) == .topLeft)
        #expect(grips.grip(at: CGPoint(x: w - 3, y: 15)) == .topRight)
        #expect(grips.grip(at: CGPoint(x: 15, y: h - 3)) == .bottomLeft)
        #expect(grips.grip(at: CGPoint(x: w - 8, y: h - 8)) == .bottomRight)
        #expect(grips.grip(at: CGPoint(x: w / 2, y: h / 2)) == nil)
        #expect(grips.grip(at: CGPoint(x: w / 2, y: 25)) == nil, "the header is not a grip")
        // Every zone has the system's resize cursor of its edge.
        let cursors = Dictionary(grips.regions.map { ($0.grip, $0.grip.cursor) }, uniquingKeysWith: { a, _ in a })
        #expect(Set(cursors.keys) == Set(CardGrip.allCases.filter { $0 != .move }))
        #expect(cursors[.left] === NSCursor.frameResize(position: .left, directions: .all))
        #expect(cursors[.bottomRight] === NSCursor.frameResize(position: .bottomRight, directions: .all))
        #expect(cursors[.top] === NSCursor.frameResize(position: .top, directions: .all))
        // The hit test: the rim is the grips', the body and the buttons are not.
        #expect(r.hit(r.onCard(-2, 200)) === grips)
        #expect(r.hit(r.onCard(4, 4)) === grips)
        #expect(r.hit(r.onCard(260, 200)) !== grips)
        let close = try #require(r.card.header.actions.compactMap { $0 as? IconButton }.first { $0.name == "close" })
        #expect(r.hit(r.host.convert(CGPoint(x: close.bounds.midX, y: close.bounds.midY), from: close)) === close)
    }

    @Test func anEdgeResizesWithinTheRoomAndNotBelowTheSmallest() async {
        let r = Rig(text: Rig.longLine(160))
        await r.open()
        // 900 pt (the lines are long), at the right of the room: the mention is at the left.
        let before = r.card.frame
        #expect(before.maxX == room.maxX)
        let rowsBefore = r.rows(ofLine: 12)
        // The left edge, 300 pt to the right: narrower, the right edge stays.
        let edge = r.onCard(2, 200)
        let view = r.drag(from: edge, to: CGPoint(x: edge.x + 300, y: edge.y))
        #expect(view === r.card.grips)
        #expect(r.card.frame.width == before.width - 300, "\(before) → \(r.card.frame)")
        #expect(r.card.frame.maxX == before.maxX)
        // The text was laid out again for the new width: the long line takes more rows.
        #expect(r.rows(ofLine: 12) > rowsBefore)
        // The right edge far to the left: no narrower than 360, the left edge stays.
        let left = r.card.frame.minX
        let right = r.onCard(-2, 200)
        r.drag(from: right, to: CGPoint(x: right.x - 2000, y: right.y))
        #expect(r.card.frame.width == SmartCardPresenter.smallest.width)
        #expect(r.card.frame.minX == left)
        // The left edge far to the left: no further than the room.
        let edge2 = r.onCard(2, 200)
        r.drag(from: edge2, to: CGPoint(x: -500, y: edge2.y))
        #expect(r.card.frame.minX == room.minX)
        // The top edge far up: as far as the room (below the insets).
        let top = r.onCard(200, 2)
        r.drag(from: top, to: CGPoint(x: top.x, y: 5000))
        #expect(r.card.frame.maxY == r.host.bounds.height - room.minY)
        #expect(r.presenter.describe.contains("placed=resized"))
    }

    @Test func aCornerResizesBothWaysAndTheNextCardTakesTheSize() async {
        let r = Rig()
        await r.open()
        // 520 × 560 at the right of the room, down to its foot.
        let before = r.card.frame
        // The top-left corner, up and to the left (host coordinates: y goes up).
        let corner = r.onCard(3, 3)
        let view = r.drag(from: corner, to: CGPoint(x: corner.x - 80, y: corner.y + 60))
        #expect(view === r.card.grips)
        #expect(r.card.frame.width == before.width + 80, "\(before) → \(r.card.frame)")
        #expect(r.card.frame.height == before.height + 60)
        #expect(r.card.frame.maxX == before.maxX && r.card.frame.minY == before.minY, "the opposite corner stays")
        // Down and to the right, far: the smallest size.
        let corner2 = r.onCard(3, 3)
        r.drag(from: corner2, to: CGPoint(x: corner2.x + 3000, y: corner2.y - 3000))
        #expect(r.card.frame.size == SmartCardPresenter.smallest)
        // The bottom-left corner down and to the left, far: as far as the room goes.
        let bottomLeft = r.onCard(3, -3)
        r.drag(from: bottomLeft, to: CGPoint(x: -3000, y: -3000))
        #expect(r.card.frame.minX == room.minX)
        #expect(r.card.frame.minY == r.host.bounds.height - room.maxY)
        let chosen = r.card.frame.size
        #expect(r.presenter.chosenWidth == chosen.width && r.presenter.chosenHeight == chosen.height)

        // The next card has the chosen size (fitted to the room), placed by the rule.
        #expect(r.presenter.handle(key: r.escape))
        await r.until { !r.presenter.isCardOpen }
        await r.open()
        #expect(r.card.frame.size == chosen, "\(r.card.frame)")
        #expect(r.presenter.describe.contains("placed=rule"))
        // Too wide beside the mention: it stays whole, above it, and clear of it.
        #expect(!r.card.frame.intersects(CGRect(x: 100, y: 300, width: 120, height: 20)))
    }

    @Test func aHostThatShrinksKeepsTheChosenSizeInside() async {
        let r = Rig()
        await r.open()
        let corner = r.onCard(-3, -3)
        r.drag(from: corner, to: CGPoint(x: corner.x + 400, y: corner.y - 200))
        r.host.setFrameSize(CGSize(width: 800, height: 500))
        r.presenter.insets = r.presenter.insets
        let inside = CGRect(x: 14, y: 12, width: 800 - 28, height: 500 - 24)
        #expect(inside.contains(r.card.frame), "\(r.card.frame)")
    }

    @Test func theHeaderMovesTheCardAndItStaysThere() async throws {
        let r = Rig()
        await r.open()
        let before = r.card.frame
        // The name's place in the header.
        let name = r.onCard(80, 25)
        #expect(r.hit(name) === r.card.header)
        r.drag(from: name, to: CGPoint(x: name.x - 120, y: name.y + 40))
        #expect(r.card.frame == before.offsetBy(dx: -120, dy: 40), "\(before) → \(r.card.frame)")
        #expect(r.card.frame.size == before.size)
        #expect(r.presenter.chosenWidth == nil && r.presenter.chosenHeight == nil, "a move is not a size")
        #expect(r.presenter.describe.contains("placed=moved"))
        // Far away: it stays inside the room.
        let name2 = r.onCard(80, 25)
        r.drag(from: name2, to: CGPoint(x: name2.x + 5000, y: name2.y + 5000))
        #expect(r.card.frame.maxX == room.maxX)
        #expect(r.card.frame.maxY == r.host.bounds.height - room.minY)
        let moved = r.card.frame
        // Switching to another file and a new layout of the host keep it where it was put.
        r.presenter.switchTo(target: SmartTarget(url: r.scratch.put("b.ts", "let b = 1\n"), sourcePaneID: "p1"))
        await r.settle(150)
        r.presenter.insets = r.presenter.insets
        #expect(r.card.frame == moved)
        // A click on the header without a move does not pin a card; it gives it the keys.
        #expect(r.presenter.hasKeys)
    }

    @Test func theHeadersButtonsStillClick() async throws {
        let r = Rig()
        var acted: [SmartCardAction] = []
        r.presenter.onAction = { a, _ in acted.append(a) }
        await r.open()
        let before = r.card.frame
        let editor = try #require(r.card.header.actions.compactMap { $0 as? PillButton }.first { $0.name == "editor" })
        let p = r.host.convert(CGPoint(x: editor.bounds.midX, y: editor.bounds.midY), from: editor)
        #expect(r.hit(p) === editor)
        // A press that wanders a little: still the button's, and the card does not move.
        r.drag(from: p, to: CGPoint(x: p.x + 3, y: p.y), steps: 2)
        #expect(acted == [.openInEditor])
        #expect(r.card.frame == before)
        let close = try #require(r.card.header.actions.compactMap { $0 as? IconButton }.first { $0.name == "close" })
        let c = r.host.convert(CGPoint(x: close.bounds.midX, y: close.bounds.midY), from: close)
        r.drag(from: c, to: c, steps: 1)
        #expect(!r.presenter.isCardOpen)
    }

    @Test func theRuleSizesNeverLeaveTheRoom() {
        let room = CGRect(x: 10, y: 10, width: 300, height: 150)
        // A host smaller than the smallest card: the room is the limit.
        let f = SmartCardPresenter.dragged(CGRect(x: 10, y: 10, width: 300, height: 150), .bottomRight, by: CGVector(dx: -500, dy: -500), in: room)
        #expect(f == room)
        #expect(SmartCardPresenter.fit(CGRect(x: 900, y: 900, width: 2000, height: 50), in: room) == room)
    }
}

extension Rig {
    /// A key event with the letter it types and the one without modifiers apart, as a layout gives them.
    func optionKey(_ chars: String, base: String, code: UInt16 = 6, repeating: Bool = false) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .option, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: chars, charactersIgnoringModifiers: base, isARepeat: repeating, keyCode: code)!
    }

    /// Shows another file in a new card (the open one closes first), the mention at the left as `open` has it.
    func open(_ url: URL, line: Int? = nil, wait seconds: Double = 15) async {
        if presenter.isCardOpen { presenter.close() }
        var ready = false
        presenter.onReady = { _, _ in ready = true }
        presenter.show(target: SmartTarget(url: url, line: line, sourcePaneID: "p1"), from: CGRect(x: 100, y: 300, width: 120, height: 20), in: host, keysToCard: false)
        await until(seconds) { ready }
    }

    /// The find bar's search field, once it is shown.
    func findField() -> NSTextField? {
        func first(_ v: NSView) -> NSTextField? {
            if let f = v as? NSTextField, f.isEditable { return f }
            for s in v.subviews { if let f = first(s) { return f } }
            return nil
        }
        return codePane.scroll.findBarView.flatMap(first)
    }

    /// A picture `w` × `h` pixels.
    func picture(_ name: String, _ w: Int, _ h: Int) throws -> URL {
        let ctx = try #require(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(CGColor(srgbRed: 0.2, green: 0.6, blue: 0.5, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        let url = scratch.url.appendingPathComponent(name)
        let out = try #require(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(out, try #require(ctx.makeImage()), nil)
        #expect(CGImageDestinationFinalize(out))
        return url
    }

    /// Where character `location` is drawn in the code view, sideways (its row laid out).
    func drawnX(_ location: Int) -> CGFloat? {
        guard let layout = code.textLayoutManager, let storage = code.textContentStorage,
              let place = storage.location(storage.documentRange.location, offsetBy: location) else { return nil }
        var x: CGFloat?
        layout.enumerateTextSegments(in: NSTextRange(location: place), type: .selection, options: []) { _, f, _, _ in
            x = f.minX
            return false
        }
        return x.map { $0 + code.textContainerOrigin.x }
    }

    /// The header's name and its first button: the name never goes under it.
    func nameClearsTheButtons() -> Bool {
        let header = card.header
        header.layoutSubtreeIfNeeded()
        guard let first = header.actions.map(\.frame.minX).min() else { return true }
        return header.name.frame.maxX <= first
    }
}

/// The review of the first round (2026-12-19): the cursor after a release, ⌥Z on other layouts, what a resize and a move
/// keep, the rim just beyond the edge, the header at the least width, sideways reveal without wrapping.
@MainActor
@Suite("Smart card: resizing and wrapping, the finer points", .serialized)
struct CardSizeFinerTests {
    @Test func releasingAnEdgeOffTheRimBringsTheArrowBack() async {
        let r = Rig(text: Rig.longLine(160))
        await r.open()
        // The right edge pulled far past the smallest size and let go over the terminal, off the card.
        let right = r.onCard(-2, 200)
        r.drag(from: right, to: CGPoint(x: right.x - 2000, y: right.y))
        #expect(r.card.frame.width == SmartCardPresenter.smallest.width)
        #expect(r.card.grips.dragging == nil)
        #expect(r.card.grips.hovered == nil)
        #expect(NSCursor.current === NSCursor.arrow, "\(NSCursor.current)")
        // Let go on the rim: its cursor stays.
        let left = r.onCard(2, 200)
        r.drag(from: left, to: CGPoint(x: left.x - 40, y: left.y))
        #expect(r.card.grips.hovered == .left)
        #expect(NSCursor.current === CardGrip.left.cursor)
    }

    @Test func optionZLeavesALetterToTheTextWhereTheLayoutTypesOne() async {
        let r = Rig(text: Rig.longLine(400, at: 40))
        await r.open(keys: true)
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        // Polish Pro: ⌥Z is ż. While editing it is the text's.
        let polish = r.optionKey("ż", base: "z")
        #expect(!r.presenter.handle(key: polish))
        #expect(r.presenter.preferences.wrapsLines && r.code.wraps)
        // US and Turkish Q: ⌥Z is Ω, a symbol there: the toggle, editing or not.
        #expect(r.presenter.handle(key: r.optionZ))
        #expect(!r.presenter.preferences.wrapsLines)
        // Held: once.
        #expect(r.presenter.handle(key: r.optionKey("Ω", base: "z", repeating: true)))
        #expect(!r.presenter.preferences.wrapsLines)
        // Reading, with the keys on the card, the letter types nowhere: ⌥Z is the toggle there.
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isEditing)
        #expect(r.presenter.hasKeys)
        #expect(r.presenter.handle(key: polish))
        #expect(r.presenter.preferences.wrapsLines)
        #expect(r.presenter.isCardOpen)
        // The find field takes the letter, reading too.
        #expect(r.presenter.handle(key: r.key("f", code: 3, .command)))
        if !(r.window.firstResponder is NSText && r.window.firstResponder !== r.code), let field = r.findField() { r.window.makeFirstResponder(field) }
        #expect(r.window.firstResponder is NSText && r.window.firstResponder !== r.code, "\(String(describing: r.window.firstResponder))")
        #expect(!r.presenter.handle(key: polish))
        #expect(r.presenter.preferences.wrapsLines)
        #expect(r.presenter.isCardOpen)
        // And so does a plain letter: it no longer closes the card.
        #expect(!r.presenter.handle(key: r.key("a", code: 0)))
        #expect(r.presenter.isCardOpen)
        #expect(r.pane.keys.isEmpty)
    }

    @Test func optionZByItsKeyOnCyrillicLayouts() async {
        let r = Rig(text: Rig.longLine(400))
        await r.open(keys: true)
        // Russian: the key types я, with and without ⌥; the card stays open and the lines stop wrapping.
        #expect(r.presenter.handle(key: r.optionKey("я", base: "я")))
        #expect(!r.presenter.preferences.wrapsLines)
        #expect(r.presenter.isCardOpen)
        #expect(r.pane.keys.isEmpty)
        // Another key that types a non-Latin letter is not ⌥Z.
        #expect(SmartCardPresenter.isOptionZ(r.optionKey("ч", base: "ч", code: 7)) == false)
        // AZERTY: Z is elsewhere, and key 6 is W there.
        #expect(SmartCardPresenter.isOptionZ(r.optionKey("Â", base: "z", code: 13)))
        #expect(!SmartCardPresenter.isOptionZ(r.optionKey("‹", base: "w", code: 6)))
    }

    @Test func onlyTheAxisPulledIsKeptAndOnlyForTextAndCode() async throws {
        let r = Rig()
        await r.open()
        #expect(r.card.frame.size == CGSize(width: 520, height: 560))
        // The bottom edge, 100 pt up: the height only.
        let bottom = r.onCard(200, -2)
        r.drag(from: bottom, to: CGPoint(x: bottom.x, y: bottom.y + 100))
        #expect(r.card.frame.height == 460)
        #expect(r.presenter.chosenHeight == 460 && r.presenter.chosenWidth == nil)
        // A file with long lines is as wide as they need, and as tall as chosen.
        await r.open(r.scratch.put("uzun.ts", Rig.longLine(400)))
        #expect(r.card.frame.size == CGSize(width: 900, height: 460), "\(r.card.frame)")
        // Its left edge, 200 pt in: the width is chosen now.
        let left = r.onCard(2, 200)
        r.drag(from: left, to: CGPoint(x: left.x + 200, y: left.y))
        #expect(r.presenter.chosenWidth == 700 && r.presenter.chosenHeight == 460)
        // A picture keeps its own size: today's width, as tall as it needs.
        let picture = try r.picture("genis.png", 800, 200)
        await r.open(picture)
        #expect(r.card.frame.width == 520, "\(r.card.frame)")
        // Resizing a picture is for that card only.
        let pictureLeft = r.onCard(2, 100)
        r.drag(from: pictureLeft, to: CGPoint(x: pictureLeft.x - 100, y: pictureLeft.y))
        #expect(r.card.frame.width == 620)
        #expect(r.presenter.chosenWidth == 700)
        // The next code card has the chosen width and height.
        await r.open(r.file)
        #expect(r.card.frame.size == CGSize(width: 700, height: 460), "\(r.card.frame)")
        #expect(r.presenter.describe.contains("chosen=700x460"))
    }

    @Test func aMovedCardKeepsItsCornerAndTakesEachFilesSize() async throws {
        let r = Rig()
        await r.open()
        let name = r.onCard(80, 25)
        r.drag(from: name, to: CGPoint(x: name.x - 120, y: name.y + 40))
        let moved = r.card.frame
        #expect(r.presenter.describe.contains("placed=moved"))
        // A folder: as tall as the folder needs, its top-left corner where the card was put.
        r.presenter.switchTo(target: SmartTarget(url: r.file.deletingLastPathComponent(), sourcePaneID: "p1"))
        await r.settle(150)
        let folder = try #require(r.card.body as? FolderBody)
        let want = min(560, SmartCardView.headerHeight + folder.preferredHeight + SmartCardView.inset)
        #expect(r.card.frame.height == want, "\(r.card.frame)")
        #expect(r.card.frame.height < moved.height)
        #expect(r.card.frame.minX == moved.minX && r.card.frame.maxY == moved.maxY, "\(moved) → \(r.card.frame)")
        // A resize after the move pins the whole frame.
        let bottom = r.onCard(100, -2)
        r.drag(from: bottom, to: CGPoint(x: bottom.x, y: bottom.y - 60))
        let sized = r.card.frame
        #expect(r.presenter.describe.contains("placed=resized"))
        r.presenter.switchTo(target: SmartTarget(url: r.file, sourcePaneID: "p1"))
        await r.settle(150)
        #expect(r.card.frame == sized)
    }

    @Test func aPressJustBeyondTheEdgeTakesTheRimInsideTheRoom() async {
        let r = Rig()
        await r.open()
        let before = r.card.frame
        // 2 pt left of the left edge, over the terminal: the edge, not a click outside.
        let p = CGPoint(x: before.minX - 2, y: before.midY)
        #expect(r.hit(p) === r.card.grips)
        let view = r.drag(from: p, to: CGPoint(x: p.x - 100, y: p.y))
        #expect(view === r.card.grips)
        #expect(r.presenter.isCardOpen)
        #expect(r.card.frame.width == before.width + 100 && r.card.frame.maxX == before.maxX, "\(before) → \(r.card.frame)")
        // Beyond the right edge the room ends (the margin): a click there is still a click outside.
        let q = CGPoint(x: r.card.frame.maxX + 2, y: r.card.frame.midY)
        #expect(r.hit(q) !== r.card.grips)
        #expect(r.click(q))
        #expect(!r.presenter.isCardOpen)
    }

    @Test func theHeaderNeverGoesUnderItsButtons() async {
        // Markdown in Source: the segment, Edit, VS Code, the toggle and ✕, the most buttons a card has.
        let r = Rig()
        await r.open(r.scratch.put("BENIOKU.md", (1 ... 40).map { "Satır \($0) için uzunca bir açıklama metni burada duruyor" }.joined(separator: "\n")))
        #expect(r.presenter.press("source"))
        await r.until { !(r.presenter.codeView?.string.isEmpty ?? true) }
        let right = r.onCard(-2, 200)
        r.drag(from: right, to: CGPoint(x: right.x - 2000, y: right.y))
        #expect(r.card.frame.width == max(SmartCardPresenter.smallest.width, ceil(r.card.header.leastWidth)), "\(r.card.frame)")
        #expect(r.nameClearsTheButtons(), "\(r.card.header.name.frame) \(r.card.header.actions.map(\.frame))")
        print("card header least width, Markdown in Source: \(r.card.frame.width) pt")
        // Code at its least width, then editing: Save is wider than Edit, and the card grows back for it.
        await r.open(r.file)
        let edge = r.onCard(-2, 200)
        r.drag(from: edge, to: CGPoint(x: edge.x - 2000, y: edge.y))
        #expect(r.nameClearsTheButtons())
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        r.code.insertText("x", replacementRange: NSRange(location: 0, length: 0))
        await r.until { r.presenter.isShowingUnsaved }
        #expect(r.card.frame.width >= ceil(r.card.header.leastWidth), "\(r.card.frame) \(r.card.header.leastWidth)")
        #expect(r.nameClearsTheButtons(), "\(r.card.header.name.frame) \(r.card.header.actions.map(\.frame))")
    }

    @Test func aWiderCardWithoutWrappingHasTextToItsRightEdge() async {
        let r = Rig()
        r.presenter.preferences.wrapsLines = false
        await r.open()
        let left = r.onCard(2, 200)
        r.drag(from: left, to: CGPoint(x: left.x - 300, y: left.y))
        let clip = r.codePane.scroll.contentView
        #expect(r.code.frame.width >= clip.bounds.width, "\(r.code.frame) \(clip.bounds)")
    }

    @Test func aLongLineOffScreenIsRevealedSideways() async {
        // The long line is far below the first screen, so its width is not known when it is asked for (find, go to).
        let r = Rig(text: Rig.longLine(400, at: 75))
        r.presenter.preferences.wrapsLines = false
        await r.open(r.file, line: 1)
        r.layOut()
        let clip = r.codePane.scroll.contentView
        #expect(clip.bounds.minX == 0)
        let end = NSMaxRange(r.code.map.range(of: 74)) - 3
        r.code.scrollRangeToVisible(NSRange(location: end, length: 2))
        r.layOut()
        #expect(clip.bounds.minX > 0, "\(clip.bounds) \(r.code.frame)")
        let x = r.drawnX(end) ?? -1
        #expect(x >= clip.bounds.minX && x <= clip.bounds.maxX, "\(x) \(clip.bounds)")
        // A reload from disk that drops the long line gives its room back.
        r.code.replaceAll(with: (1 ... 80).map { "const satir\($0) = \($0)" }.joined(separator: "\n") + "\n", undoable: false)
        r.layOut()
        #expect(r.code.frame.width <= clip.bounds.width + 0.5, "\(r.code.frame) \(clip.bounds)")
    }

    /// The cost of a live resize: 20 steps of an edge on a big file, wrapping on (each step lays the text out again).
    @Test func aLiveResizeOfABigFileStaysQuick() async {
        let text = (1 ... 90000).map { i in "    let satir\(i) = hesapla(\(i), \"değer \(i)\") // satır \(i) " + String(repeating: "ab ", count: i % 40) }
            .joined(separator: "\n") + "\n"
        let r = Rig(text: text)
        await r.open(r.file, line: 45000, wait: 60)
        r.layOut()
        #expect(r.code.string.utf8.count > 9_000_000, "\(r.code.string.utf8.count)")
        let width = r.card.frame.width
        let edge = r.onCard(2, 200)
        let down = r.mouse(.leftMouseDown, at: edge)
        r.card.grips.mouseDown(with: down)
        var times: [Double] = []
        for i in 1 ... 20 {
            let started = CACurrentMediaTime()
            r.card.grips.mouseDragged(with: r.mouse(.leftMouseDragged, at: CGPoint(x: edge.x - CGFloat(i) * 12, y: edge.y)))
            r.code.textLayoutManager?.textViewportLayoutController.layoutViewport()
            times.append((CACurrentMediaTime() - started) * 1000)
        }
        r.card.grips.mouseUp(with: r.mouse(.leftMouseUp, at: CGPoint(x: edge.x - 240, y: edge.y)))
        let sorted = times.sorted(), median = sorted[sorted.count / 2], worst = sorted.last ?? 0
        print("card live resize, \(r.code.string.utf8.count) bytes: median \(String(format: "%.1f", median)) ms, worst \(String(format: "%.1f", worst)) ms per step")
        #expect(r.card.frame.width == width + 240)
        #expect(median < 50, "median \(median) ms per step")
    }
}

/// Pictures of the new card, when asked for (ZEMBIL_CARD_PICTURES=DIR): a wide card with wrapping off, a resized one and a
/// Markdown card in Source at its least width.
@MainActor
@Suite("Smart card: size pictures", .serialized)
struct CardSizePictureTests {
    @Test func pictures() async throws {
        guard let dir = ProcessInfo.processInfo.environment["ZEMBIL_CARD_PICTURES"] else { return }
        let out = URL(fileURLWithPath: dir)
        let text = (1 ... 60).map { i -> String in
            switch i {
            case 3: "import { okuDizin, yazDizin, birlestir, ayikla, siniflandir } from \"../yardimcilar/dizin-islemleri\" // bütün dizin işleri tek yerden"
            case 8: "export async function tara(kok: string, secenekler: TaramaSecenekleri = { derinlik: 4, gizliler: false, izle: true }): Promise<Dizin[]> {"
            case 9: "    const sonuc = await okuDizin(kok, { ...secenekler, filtre: (ad) => !ad.startsWith(\".\") && !secenekler.haric.includes(ad) })"
            case 10: "    return sonuc.filter((d) => d.boyut > 0).sort((a, b) => b.degisti.getTime() - a.degisti.getTime() || a.ad.localeCompare(b.ad, \"tr\"))"
            default: i % 7 == 0 ? "" : "    const satir\(i) = hesapla(\(i), \"değer \(i)\") // satır \(i)"
            }
        }.joined(separator: "\n") + "\n"
        for dark in [true, false] {
            let r = Rig(text: text, size: CGSize(width: 1400, height: 760))
            r.presenter.theme = dark ? .wombat : .gun
            r.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            r.presenter.preferences.wrapsLines = false
            var ready = false
            r.presenter.onReady = { _, _ in ready = true }
            r.presenter.show(target: SmartTarget(url: r.file, line: 9, sourcePaneID: "p1"), from: CGRect(x: 60, y: 400, width: 120, height: 20), in: r.host, keysToCard: true)
            await r.until { ready }
            await r.settle(500)
            r.layOut()
            try FolderCardTests().write(r, to: out.appendingPathComponent("card-wide-nowrap-\(dark ? "dark" : "light").png"), dark: dark)
            // Resized by its bottom-left corner, wrapping on.
            #expect(r.presenter.handle(key: r.optionZ))
            let corner = r.onCard(3, -3)
            r.drag(from: corner, to: CGPoint(x: corner.x + 380, y: corner.y + 160))
            await r.settle(300)
            r.layOut()
            try FolderCardTests().write(r, to: out.appendingPathComponent("card-resized-wrap-\(dark ? "dark" : "light").png"), dark: dark)
            // Markdown in Source pulled to its least width: the most buttons a header has, the name clear of them.
            await r.open(r.scratch.put("BENIOKU.md", (1 ... 40).map { "Satır \($0): kartın en dar hâlinde başlık düğmeleri adın üstüne binmez" }.joined(separator: "\n")))
            #expect(r.presenter.press("source"))
            await r.until { !(r.presenter.codeView?.string.isEmpty ?? true) }
            let right = r.onCard(-2, 200)
            r.drag(from: right, to: CGPoint(x: right.x - 2000, y: right.y))
            await r.settle(300)
            r.layOut()
            #expect(r.nameClearsTheButtons())
            try FolderCardTests().write(r, to: out.appendingPathComponent("card-least-source-\(dark ? "dark" : "light").png"), dark: dark)
        }
    }
}
