import AppKit
import Foundation
import Testing
@testable import SmartKit

/// The checker's findings of 2026-12-18: a closing popup no longer counts as open, popups fit narrow panes, the chip keeps
/// the name, quiet text reads, and ⌘O without an editor stays the program's.
@MainActor
@Suite("Popups, chip and editor fallback", .serialized)
struct PopupAndChipTests {
    let things: Things
    let opener = RecordingOpener()
    let presenter = FakePresenter()
    let router: SmartRouter

    init() throws {
        things = try Things()
        router = SmartRouter(opener: opener)
        router.folderAction = .card // written for the card; Finder: FolderActionTests
        router.presenter = presenter
    }

    func view(_ width: CGFloat, _ height: CGFloat) -> SmartTerminalView {
        let view = SmartTerminalView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        view.paneID = "pane-1"
        view.router = router
        return view
    }

    func found(_ name: String, line: Int? = nil) -> SmartFound {
        SmartFound(kind: .path(FoundPath(path: things.path(name), isFolder: false, line: line, column: nil, spans: [])), spans: [])
    }

    func key(_ code: UInt16, _ characters: String) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                         characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!
    }

    func showMenu(in view: SmartTerminalView, at point: NSPoint = NSPoint(x: 40, y: 60)) -> SmartMenuView? {
        let file = found("a.swift", line: 2)
        router.showMenu(for: file, target: view.target(for: file)!, selection: nil, at: point, in: view)
        return router.openMenu
    }

    // MARK: A closing popup is not open

    @Test func aPickedMenuIsClosedAtOnce() throws {
        let view = view(600, 300)
        let menu = try #require(showMenu(in: view))
        #expect(router.liveMenu(of: view) === menu)
        #expect(menu.handle(key(125, "\u{F701}")))
        #expect(menu.handle(key(36, "\r")))
        #expect(presenter.calls == ["show a.swift line=2 keys=false pane=pane-1"])
        // Still fading on screen, but no longer open: a second Return is the program's, not a second pick.
        #expect(menu.superview === view)
        #expect(router.openMenu == nil)
        #expect(router.liveMenu(of: view) == nil)
        #expect(!router.hasOpenPopup)
        #expect(!router.dismissPopups(), "the next click goes on to the program")
        #expect(presenter.calls.count == 1)
    }

    @Test func escapeClosesAtOnce() throws {
        let view = view(600, 300)
        let menu = try #require(showMenu(in: view))
        #expect(menu.handle(key(53, "\u{1B}")))
        #expect(menu.isClosing)
        #expect(!router.dismissPopups())
        #expect(opener.take().isEmpty)
        #expect(presenter.calls.isEmpty)
    }

    /// A held Esc (the owner, 2026-12-18): a repeat while the menu is open closes nothing; the press closes it. After that
    /// the menu is gone and takes no key.
    @Test func aHeldEscapeClosesTheMenuOnce() throws {
        let view = view(600, 300)
        let menu = try #require(showMenu(in: view))
        let held = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                    characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: true, keyCode: 53)!
        #expect(menu.handle(held))
        #expect(!menu.isClosing && router.liveMenu(of: view) === menu)
        #expect(menu.handle(key(53, "\u{1B}")))
        #expect(menu.isClosing && router.liveMenu(of: view) == nil)
        #expect(opener.take().isEmpty && presenter.calls.isEmpty)
    }

    @Test func anAnsweredQuestionIsClosedAtOnce() throws {
        let view = view(600, 300)
        router.ask(URL(string: "vscode://file/etc/hosts")!, in: view, near: nil)
        let question = try #require(router.openQuestion)
        question.finish(false)
        #expect(router.openQuestion == nil)
        #expect(!router.dismissPopups())
        // A fresh one still counts, and a click spent on closing it is reported as such.
        router.ask(URL(string: "vscode://file/etc/hosts")!, in: view, near: nil)
        #expect(router.dismissPopups())
        #expect(!router.dismissPopups())
    }

    // MARK: Narrow and small panes

    @Test func narrowPaneMenuStaysInside() throws {
        // 24 columns by 9 rows, as the checker measured.
        let view = view(204.5, 160.5)
        let menu = try #require(showMenu(in: view, at: NSPoint(x: 150, y: 120)))
        #expect(menu.superview === view)
        #expect(view.bounds.insetBy(dx: 5, dy: 5).contains(menu.frame), "\(menu.frame)")
        #expect(menu.frame.width < menu.idealSize.width)
    }

    @Test func tinyPaneMenuMovesToTheViewAround() throws {
        let around = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 400))
        let view = view(150, 66)
        view.frame.origin = NSPoint(x: 480, y: 300)
        around.addSubview(view)
        let menu = try #require(showMenu(in: view, at: NSPoint(x: 100, y: 40)))
        #expect(menu.superview === around)
        #expect(around.bounds.contains(menu.frame))
        #expect(menu.frame.width == menu.idealSize.width)
        // Its keys still come through the pane it belongs to.
        #expect(router.liveMenu(of: view) === menu)
        // The pane goes away: so does its menu.
        router.dismissPopups(of: view)
        #expect(!router.hasOpenPopup)
    }

    @Test func narrowPaneQuestionWrapsAndStaysInside() throws {
        let view = view(204.5, 160.5)
        router.ask(URL(string: "vscode://file/Users/someone/project/src/a.swift:12")!, in: view, near: NSRect(x: 20, y: 140, width: 120, height: 14))
        let question = try #require(router.openQuestion)
        #expect(question.superview === view)
        #expect(view.bounds.contains(question.frame), "\(question.frame)")
        question.layoutSubtreeIfNeeded()
        let inside = question.bounds
        for part in [question.title, question.address, question.handler, question.cancel, question.open] as [NSView] {
            #expect(inside.contains(part.frame), "\(part) \(part.frame)")
        }
        #expect(!question.cancel.frame.intersects(question.open.frame))
        // The title is whole: what it needs at its width fits its frame.
        let needed = question.title.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: question.title.frame.width, height: 1000)).height
        #expect(needed <= question.title.frame.height + 0.5)
        #expect(question.cancel.frame.width >= question.cancel.intrinsicContentSize.width)
        #expect(question.open.frame.width >= question.open.intrinsicContentSize.width)
    }

    @Test func wideQuestionIsUnchanged() throws {
        let view = view(800, 400)
        router.ask(URL(string: "vscode://file/etc/hosts")!, in: view, near: nil)
        let question = try #require(router.openQuestion)
        #expect(question.frame.size == NSSize(width: 340, height: 132))
    }

    @Test func tinyPaneQuestionMovesToTheViewAround() throws {
        let around = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 400))
        let view = view(160, 66)
        around.addSubview(view)
        router.ask(URL(string: "vscode://file/etc/hosts")!, in: view, near: nil)
        let question = try #require(router.openQuestion)
        #expect(question.superview === around)
        #expect(around.bounds.contains(question.frame))
    }

    @Test func flippedViewAroundStillPutsTheMenuBelow() throws {
        final class Flipped: NSView { override var isFlipped: Bool { true } }
        let around = Flipped(frame: NSRect(x: 0, y: 0, width: 640, height: 400))
        let view = view(150, 66)
        view.frame.origin = NSPoint(x: 20, y: 20)
        around.addSubview(view)
        let menu = try #require(showMenu(in: view, at: NSPoint(x: 60, y: 30)))
        let point = around.convert(NSPoint(x: 60, y: 30), from: view)
        #expect(menu.superview === around)
        // Flipped: below means a larger y.
        #expect(menu.frame.minY >= point.y)
        #expect(around.bounds.contains(menu.frame))
    }

    @Test func noChipUnderAPopup() throws {
        let view = view(600, 300)
        view.chip.fill(ChipView.Content(icon: .file, name: "a.swift", hint: "x"))
        view.chip.showNow()
        #expect(view.chip.alphaValue == 1)
        _ = try #require(showMenu(in: view))
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        #expect(view.chip.alphaValue < 0.01)
        #expect(router.hasOpenPopup)
    }

    // MARK: The chip in a narrow pane

    func chip(width: CGFloat) -> ChipView {
        let chip = ChipView(frame: NSRect(x: 0, y: 0, width: width, height: ChipView.height))
        chip.fill(ChipView.Content(icon: .file, lead: "/var/folders/ab/cdefghijk_lmnopqrstu/T/zembil-bench-12345/src/", name: "a.swift", badge: "2",
                                   hint: SmartKitStrings.preview, accessibility: "x"))
        chip.layoutSubtreeIfNeeded()
        chip.layout()
        return chip
    }

    @Test func narrowChipKeepsTheNameAndBadge() {
        let chip = chip(width: 188.5)
        let name = ceil(chip.nameField.intrinsicContentSize.width)
        // A label draws 2 pt inside its frame on each side: the frame needs the text's width plus 4 to show it whole.
        #expect(!chip.nameField.isHidden && chip.nameField.frame.width >= name + 4, "the name is whole")
        #expect(!chip.badge.isHidden && chip.badge.frame.width >= ceil(chip.badge.intrinsicContentSize.width))
        #expect(chip.hint.isHidden, "the hint goes first")
        #expect(chip.leadField.frame.width < ceil(chip.leadField.intrinsicContentSize.width), "the folder is cut")
        #expect(chip.leadField.lineBreakMode == .byTruncatingHead)
        for part in [chip.leadField, chip.nameField, chip.badge] { #expect(part.frame.maxX <= chip.bounds.width - 6) }
        // The folder's text ends where the name's begins.
        #expect(chip.leadField.frame.maxX - 2 <= chip.nameField.frame.minX + 2)
    }

    @Test func wideChipShowsEverything() {
        let wide = chip(width: 900)
        let natural = wide.natural
        let fitted = wide.fit(wide.idealWidth)
        #expect(fitted == natural)
        #expect(!wide.hint.isHidden && !wide.leadField.isHidden)
        // Only the hint gone: the folder stays whole.
        let withoutHint = wide.fit(wide.idealWidth - natural.hint - 8)
        #expect(withoutHint.hint == 0 && withoutHint.lead == natural.lead)
        // Very narrow: only then does the name give way.
        let tiny = wide.fit(90)
        #expect(tiny.lead == 0 && tiny.hint == 0 && tiny.name < natural.name)
    }

    @Test func aHintAloneShortensInsteadOfGoing() {
        let chip = ChipView(frame: NSRect(x: 0, y: 0, width: 80, height: ChipView.height))
        chip.fill(ChipView.Content(icon: .remote, hint: SmartKitStrings.linksOnly("ssh")))
        #expect(chip.fit(80).hint > 0)
    }

    // MARK: Quiet text reads

    /// WCAG contrast of `color` over the chip's stand-in over the terminal's background.
    func contrast(_ color: NSColor, theme: SmartTheme, terminal: NSColor) -> Double {
        func rgba(_ c: NSColor) -> [Double] {
            let s = c.usingColorSpace(.sRGB)!
            return [s.redComponent, s.greenComponent, s.blueComponent, s.alphaComponent].map(Double.init)
        }
        func over(_ top: [Double], _ bottom: [Double]) -> [Double] { (0 ..< 3).map { top[$0] * top[3] + bottom[$0] * (1 - top[3]) } + [1] }
        func luminance(_ c: [Double]) -> Double {
            let l = c.prefix(3).map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
        }
        let ground = over(rgba(theme.chipStandIn), rgba(terminal))
        let text = over(rgba(color), ground)
        let (a, b) = (luminance(text), luminance(ground))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @Test func quietTextReadsInBothThemes() {
        let dark = NSColor(srgbRed: 0x17 / 255, green: 0x17 / 255, blue: 0x17 / 255, alpha: 1)
        let light = NSColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 0xFD / 255, alpha: 1)
        for (theme, terminal) in [(SmartTheme.dark, dark), (.light, light)] {
            let quiet = contrast(theme.quietText(strong: false), theme: theme, terminal: terminal)
            let strong = contrast(theme.quietText(strong: true), theme: theme, terminal: terminal)
            #expect(quiet >= 4.5, "\(theme.dark ? "dark" : "light") \(quiet)")
            #expect(strong >= 7, "\(theme.dark ? "dark" : "light") \(strong)")
            #expect(strong > quiet)
        }
    }

    @Test func chipHintFollowsIncreaseContrast() {
        defer { ChipView.increaseContrastOverride = nil }
        for strong in [false, true] {
            ChipView.increaseContrastOverride = strong
            let chip = chip(width: 900)
            #expect(chip.hint.textColor == SmartTheme.dark.quietText(strong: strong))
            #expect(chip.leadField.textColor == SmartTheme.dark.quietText(strong: strong))
        }
    }

    // MARK: Editor

    @Test func noEditorNoHandOff() {
        opener.apps = ["com.apple.Preview": URL(filePath: "/System/Applications/Preview.app")]
        #expect(!router.canHandOff)
        let view = view(600, 300)
        let file = found("a.swift", line: 3)
        #expect(router.menuItems(for: file, target: view.target(for: file)!, selection: nil).map(\.id) == ["preview", "finder", "copy-path"])
        var lines: [String] = []
        router.onAction = { lines.append($0) }
        router.handOff(view.target(for: file)!, in: view)
        #expect(opener.take().isEmpty)
        #expect(lines == ["editor-missing com.microsoft.VSCode"])
    }

    @Test func aMissingEditorFallsBackAsTheSettingsShow() {
        let zed = URL(filePath: "/Applications/Zed.app")
        opener.apps = ["dev.zed.Zed": zed]
        router.editorID = EditorCatalog.defaultID
        #expect(router.editor?.0.name == "Zed")
        #expect(EditorCatalog.effective(EditorCatalog.defaultID, among: EditorCatalog.installed(opener))?.name == "Zed")
        #expect(EditorCatalog.effective("dev.zed.Zed", among: []) == nil)
        let view = view(600, 300)
        router.handOff(view.target(for: found("a.swift", line: 3))!, in: view)
        #expect(opener.take() == ["run /Applications/Zed.app/Contents/MacOS/cli \(things.path("a.swift")):3"])
        let file = found("a.swift", line: 3)
        #expect(router.menuItems(for: file, target: view.target(for: file)!, selection: nil)[1].title == "Open in Zed at line 3")
    }

    // MARK: Pointer

    @Test func switchingDoesNotTouchThePointer() {
        let view = view(600, 300)
        var cursors: [NSCursor] = []
        view.setCursor = { cursors.append($0) }
        view.isSmartEnabled = false
        view.isSmartEnabled = true
        view.engineShapeDidChange(.text)
        view.engineShapeDidChange(.pointer)
        #expect(cursors.isEmpty)
    }
}
