import AppKit
import Testing
@testable import PanelKit

/// Titles in several lengths, and names given in the strip. The window is never shown.
@MainActor @Suite struct TabNameTests {
    @MainActor final class Rig {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        let terminal = Terminal(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        var strip: TabStripView { chrome.tabStrip }
        var names: [String] = [], selected: [Int] = [], moves = 0, ends = 0

        final class Terminal: NSView { override var acceptsFirstResponder: Bool { true } }

        init(_ items: [TabItem]) {
            window.isReleasedWhenClosed = false
            let content = NSView(frame: CGRect(x: 0, y: 0, width: 1180, height: 520))
            window.contentView = content
            content.addSubview(terminal)
            content.addSubview(chrome)
            chrome.frame = content.bounds
            chrome.layoutSubtreeIfNeeded()
            strip.onSelect = { [unowned self] in selected.append($0) }
            strip.onMove = { [unowned self] _, _ in moves += 1 }
            strip.onRename = { [unowned self] in names.append("\($0)=\($1 ?? "-")") }
            strip.onRenameEnd = { [unowned self] in ends += 1; window.makeFirstResponder(terminal) }
            strip.update(items, selected: 0)
            chrome.layoutSubtreeIfNeeded()
            window.makeFirstResponder(terminal)
        }

        convenience init(_ count: Int) { self.init((0 ..< count).map { TabItem("sekme \($0)", id: "t\($0)") }) }

        func click(_ x: CGFloat, count: Int = 1, dragTo end: CGFloat? = nil) {
            func event(_ type: NSEvent.EventType, _ x: CGFloat) -> NSEvent {
                NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: 520 - 26), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                   context: nil, eventNumber: 0, clickCount: count, pressure: 1)!
            }
            strip.mouseDown(with: event(.leftMouseDown, x))
            if let end { strip.mouseDragged(with: event(.leftMouseDragged, end)) }
            strip.mouseUp(with: event(.leftMouseUp, end ?? x))
        }

        var editor: NSTextView? { window.firstResponder as? NSTextView }
        func type(_ text: String) { editor?.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0)) }
        func press(_ selector: Selector) { editor?.doCommand(by: selector) }
        var shown: [String] { strip.debugState["shown"] as? [String] ?? [] }
    }

    private let enter = #selector(NSResponder.insertNewline(_:)), escape = #selector(NSResponder.cancelOperation(_:))

    @Test func twoClicksEditAndReturnKeepsTheName() {
        let r = Rig(4)
        r.click(300)
        r.click(300, count: 2)
        #expect(r.strip.isRenaming)
        #expect(r.selected == [1, 1] && r.moves == 0)
        #expect(r.editor?.string == "sekme 1")
        #expect(r.editor?.selectedRange() == NSRange(location: 0, length: 7)) // typing replaces it
        r.type("Sunucu")
        r.press(enter)
        #expect(r.names == ["t1=Sunucu"])
        #expect(!r.strip.isRenaming)
        #expect(r.ends == 1 && r.window.firstResponder === r.terminal)
    }

    @Test func escapeLeavesItAndAnEmptyFieldTakesTheNameAway() {
        let r = Rig(4)
        r.strip.beginRename(at: 2)
        r.type("yanlış")
        r.press(escape)
        #expect(r.names.isEmpty && !r.strip.isRenaming)
        #expect(r.window.firstResponder === r.terminal)
        for text in ["", "  "] {
            r.names = []
            r.strip.beginRename(at: 2)
            r.type(text)
            if text.isEmpty { r.editor?.deleteBackward(nil) }
            r.press(enter)
            #expect(r.names == ["t2=-"])
        }
    }

    @Test func theSameWordsAreNoName() {
        let r = Rig(2)
        r.strip.beginRename(at: 0)
        r.press(enter)
        #expect(r.names.isEmpty && r.ends == 1)
    }

    @Test func elsewhereTheNameIsKeptAndTheKeyboardLeftAlone() {
        let r = Rig(4)
        r.strip.beginRename(at: 0)
        r.type("a")
        r.window.makeFirstResponder(r.terminal) // a click into the terminal
        #expect(r.names == ["t0=a"] && r.ends == 0)
        #expect(r.window.firstResponder === r.terminal)
        r.strip.beginRename(at: 0)
        r.type("b")
        r.click(300) // another tab
        #expect(r.names == ["t0=a", "t0=b"] && r.selected == [1] && !r.strip.isRenaming)
        r.strip.beginRename(at: 0)
        r.type("c")
        r.strip.beginRename(at: 1)
        #expect(r.names.last == "t0=c" && r.strip.isRenaming)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        #expect(!r.strip.isRenaming)
    }

    @Test func twoQuickClicksOnTwoTabsAndADragEditNothing() {
        let r = Rig(4)
        r.click(190)
        r.click(230, count: 2) // the first is tab 0, the second tab 1
        #expect(r.selected == [0, 1] && !r.strip.isRenaming)
        r.click(300)
        r.click(300, count: 2, dragTo: 560)
        #expect(r.moves == 1 && !r.strip.isRenaming)
    }

    @Test func aTabThatEndsTakesItsFieldAlong() {
        let r = Rig(3)
        r.strip.beginRename(at: 1)
        r.type("x")
        r.strip.update([r.strip.tabs[0], r.strip.tabs[2]], selected: 0)
        #expect(!r.strip.isRenaming && r.names.isEmpty)
        #expect(r.window.firstResponder === r.terminal)
    }

    @Test func titlesMayChangeUnderTheField() {
        let r = Rig(3)
        r.strip.beginRename(at: 1)
        r.type("Ad")
        var items = r.strip.tabs
        items[1].title = "başka"
        items[0].accessory = .progress(nil)
        r.strip.update(items, selected: 0)
        #expect(r.strip.isRenaming && r.editor?.string == "Ad")
        r.press(enter)
        #expect(r.names == ["t1=Ad"])
    }

    @Test func clicksInTheFieldBelongToIt() {
        let r = Rig(3)
        #expect(r.chrome.hitTest(CGPoint(x: 100, y: 520 - 26)) === r.strip)
        r.strip.beginRename(at: 0)
        #expect(r.chrome.hitTest(CGPoint(x: 100, y: 520 - 26)) !== r.strip)
        // All of the glass is the field: above and below the words, the icon, the end. A click there puts the caret
        // somewhere instead of ending the naming.
        let strip = r.strip.convert(r.strip.bounds, to: nil), words = r.editor.map { $0.convert($0.visibleRect, to: nil) } ?? .zero
        let glass = strip.insetBy(dx: 0, dy: PanelMetrics.lensInset + 1)
        let points = [CGPoint(x: 100, y: glass.minY), CGPoint(x: 100, y: glass.maxY), CGPoint(x: 18, y: strip.midY), CGPoint(x: words.maxX + 4, y: strip.midY)]
        for p in points {
            #expect(!words.contains(p))
            #expect(r.editor != nil && r.chrome.hitTest(p) === r.editor) // the content view is the whole window
            #expect(r.strip.isInName(p))
        }
        // The next tab is not part of it.
        #expect(r.chrome.hitTest(CGPoint(x: 300, y: strip.midY)) === r.strip)
        #expect(!r.strip.isInName(CGPoint(x: 300, y: strip.midY)))
    }

    @Test func theLongestTitleThatFitsIsShown() {
        var item = TabItem("~/işler/mac-terminal/repos/panel", id: "a")
        item.shorter = ["…/mac-terminal/repos/panel", "…/repos/panel", "…/panel", "panel"]
        let wide = Rig([item])
        #expect(wide.shown == ["…/repos/panel"])
        // At 128 pt there is room for one folder; the text is the same with the pointer on the tab.
        let narrow = Rig([item] + (1 ..< 8).map { TabItem("\($0)", id: "t\($0)") })
        #expect(narrow.shown[0] == "…/panel")
        narrow.strip.mouseMoved(with: NSEvent.mouseEvent(with: .mouseMoved, location: CGPoint(x: 60, y: 520 - 26), modifierFlags: [], timestamp: 0,
                                                         windowNumber: 0, context: nil, eventNumber: 0, clickCount: 0, pressure: 0)!)
        #expect(narrow.shown[0] == "…/panel")
        #expect(TabTitleFit.choose(["uzun bir ad", "kısa"], room: 5, font: .systemFont(ofSize: 13)) == "kısa")
    }

    @Test func theFieldStartsWithTheWordsOnTheTab() {
        var path = TabItem("~/işler/mac-terminal/repos/panel", id: "a"), program = TabItem("claude · web", id: "b")
        path.shorter = ["…/mac-terminal/repos/panel", "…/repos/panel", "…/panel", "panel"]
        program.shorter = ["claude"]
        let r = Rig([path, program])
        r.strip.beginRename(at: 0)
        #expect(r.editor?.string == "panel") // not "…/repos/panel"
        r.press(enter)
        r.strip.beginRename(at: 1)
        #expect(r.editor?.string == "claude · web")
        r.press(enter)
        #expect(r.names.isEmpty)
    }

    /// A topic that was cut is edited whole.
    @Test func theFieldHasAllOfATopic() {
        var item = TabItem("Move the whole settings page to SwiftUI.", id: "a")
        item.agent = "Claude Code"
        item.tipTitle = "Claude Code · " + item.title
        let r = Rig([item])
        #expect(r.shown[0].hasSuffix("…"))
        r.strip.beginRename(at: 0)
        #expect(r.editor?.string == item.title)
        r.press(enter)
        #expect(r.names.isEmpty)
    }

    /// The tip's first line has room for the agent and a topic of 40 letters.
    @Test func theTipHasRoomForATopic() {
        let tip = ChromeTip()
        tip.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
        for topic in ["Move the whole settings page to SwiftUI.", "Ayarlar penceresindeki yazı boyunu düzelt"] {
            tip.show("Claude Code · " + topic, more: ["~/web", "claude"], keys: "⌘1", under: CGRect(x: 400, y: 470, width: 150, height: 30))
            #expect(tip.text.frame.width >= ceil(tip.text.intrinsicContentSize.width), "\(topic): \(tip.text.intrinsicContentSize.width)")
        }
    }

    @Test func theTipSaysEverythingOnce() {
        var item = TabItem("claude · web")
        item.shorter = ["claude"]
        item.path = "~/işler/web"
        item.command = "claude --resume"
        #expect(item.tip.title == "claude" && item.tip.more == ["~/işler/web", "claude --resume"])
        item.command = "claude"
        #expect(item.tip.more == ["~/işler/web"])
        #expect(TabItem("x").tip.more.isEmpty)
        // The shortest title is only the folder: the tip still says what runs.
        var running = TabItem("vite dev server · web")
        running.shorter = ["pnpm · web", "web"]
        running.tipTitle = "vite dev server"
        running.path = "~/işler/web"
        running.command = "pnpm dev"
        #expect(running.tip.title == "vite dev server" && running.tip.more == ["~/işler/web", "pnpm dev"])
    }

    /// In a narrow tab the folder that tells two equal programs apart is what stays.
    @Test func aNarrowTabKeepsTheFolderThatTellsItApart() {
        var item = TabItem("vite dev server · panel", id: "a")
        item.shorter = ["pnpm · panel", "panel"]
        let narrow = Rig([item] + (1 ..< 8).map { TabItem("\($0)", id: "t\($0)") })
        #expect(narrow.shown[0] != item.title && narrow.shown[0].hasSuffix("panel"))
    }

    /// The words in the field are as heavy as the tab's own title, while they are typed and before: the title is a text
    /// layer, which draws without font smoothing, and so does the field. Rendered off screen; the window is never shown.
    @Test(arguments: [1.0, 2.0] as [CGFloat])
    func theFieldDrawsItsWordsAsTheTabDoes(scale: CGFloat) throws {
        let words = "Sunucu Web", font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        func ink(_ size: CGSize, _ draw: (NSBitmapImageRep) -> Void) -> (amount: Double, left: Int) {
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
                                       samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            rep.size = size
            draw(rep)
            var amount = 0.0, left = Int.max
            for y in 0 ..< rep.pixelsHigh { for x in 0 ..< rep.pixelsWide {
                let a = rep.colorAt(x: x, y: y)?.alphaComponent ?? 0
                amount += a
                if a > 0.25 { left = min(left, x) }
            } }
            return (amount / (scale * scale), left)
        }
        let size = CGSize(width: 150, height: 16)
        let layer = CATextLayer()
        layer.frame = CGRect(x: 0, y: 0, width: size.width, height: 22)
        (layer.string, layer.font, layer.fontSize, layer.contentsScale) = (words, font, 13, scale)
        layer.foregroundColor = NSColor.white.cgColor
        let title = ink(CGSize(width: size.width, height: 22)) { rep in
            layer.render(in: NSGraphicsContext(bitmapImageRep: rep)!.cgContext)
        }

        // Before it has the keyboard the field's cell draws the words, then its editor does.
        let idle = TabNameField(key: "a", item: TabItem(words), shown: words, style: ChromeStyle(dark: true, increaseContrast: false))
        (idle.text.font, idle.text.textColor) = (font, .white)
        idle.text.frame = CGRect(origin: .zero, size: size)
        let before = ink(size) { idle.text.cacheDisplay(in: idle.text.bounds, to: $0) }
        let r = Rig([TabItem(words, id: "a")])
        r.strip.beginRename(at: 0)
        let editor = try #require(r.editor), field = try #require(editor.delegate as? NSTextField)
        (field.font, field.textColor, editor.textColor) = (font, .white, .white)
        editor.setSelectedRange(NSRange(location: 0, length: 0))
        editor.insertionPointColor = .clear
        let typing = ink(field.bounds.size) { field.cacheDisplay(in: field.bounds, to: $0) }
        #expect(abs(before.amount / title.amount - 1) < 0.06, "before \(before.amount), title \(title.amount)")
        #expect(abs(typing.amount / title.amount - 1) < 0.06, "typing \(typing.amount), title \(title.amount)")
        #expect(abs(typing.left - before.left) <= 1) // the editor puts the words where the field had them
    }

    /// While the tip glides to one with more or fewer lines, its first line stays under the top edge of the glass.
    @Test func theFirstLineOfTheTipStaysUnderTheTop() {
        let tip = ChromeTip()
        tip.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
        let under = CGRect(x: 100, y: 470, width: 150, height: 30)
        func gap() -> CGFloat { tip.glass.frame.maxY - tip.convert(tip.text.frame, from: tip.body).maxY }
        tip.show("sekme", more: ["~/web"], keys: "⌘1", under: under)
        let small = tip.glass.frame.height
        #expect(gap() == 5)
        tip.show("vite dev server", more: ["~/web", "pnpm dev"], keys: "⌘2", under: under)
        let large = tip.glass.frame.height
        #expect(large > small && gap() == 5)
        // On the way, as `step` lays it out: the glass keeps its top and changes its height.
        for height in [small, (small + large) / 2, large + 6] {
            tip.glass.frame = CGRect(x: tip.glass.frame.minX, y: tip.glass.frame.maxY - height, width: tip.glass.frame.width, height: height)
            tip.body.frame = tip.glass.bounds
            #expect(gap() == 5)
        }
    }
}
