import AppKit
import LocaleKit
import SoundKit
import Testing
@testable import SettingsKit

/// feat/v2-settings-window: the settings in a window of their own, with a sidebar (docs/v2/settingswindow.md): every
/// sidebar name whole on one line, the sections inside the pane at every width the window allows, Appearance, Notch and
/// Sounds without scrolling at the size the window opens at, the keys (Esc also with nothing focused), the reading order,
/// the sidebar's foot, and where the window opens and what gets the keyboard when it closes. The window is never shown:
/// views in a window that is never ordered in.
@MainActor @Suite(.english) struct SettingsWindowTests {
    /// The sidebar's list is this wide (the card, its margins and its padding).
    static let listWidth = SettingsWindowMetrics.sidebar - 2 * SettingsWindowMetrics.inset - 2 * SidebarMetrics.padding

    private func window(_ section: SettingsWindowSection, size: CGSize = SettingsWindowMetrics.defaultSize, scrollers: NSScroller.Style = .overlay,
                        model configure: (SettingsModel) -> Void = { _ in }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo", "Monaco", "SF Mono"], mascots: SettingsRig.mascots)
        context.showTour = {}
        context.functionKeysNeedFn = true
        context.sounds = SettingsSoundsTests.catalog
        context.screen = { SettingsRig.screen }
        let model = SettingsModel()
        model.mascotID = "bat"
        configure(model)
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = section
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        view.pinScrollers(scrollers)
        settleNew(view)
        return (view, window)
    }

    private func key(_ characters: String, _ code: UInt16, _ modifiers: NSEvent.ModifierFlags = .command, isARepeat: Bool = false) throws -> NSEvent {
        try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0, context: nil,
                                      characters: characters, charactersIgnoringModifiers: characters, isARepeat: isARepeat, keyCode: code))
    }

    // MARK: the sections

    /// Every name whole on one line at 95 % of its size or more, the chosen row's semibold weight, in every shipped
    /// language (the longest are de, ru, uk, pl; "Smart paths and links" did not fit, the sidebar has its own "Smart
    /// links").
    @Test(arguments: AppLanguages.codes) func everySidebarNameFits(language code: String) throws {
        let language = try #require(SettingsKitStrings.Language.shipped(code))
        LanguageScope.$code.withValue(code) { SettingsKitStrings.$language.withValue(language) {
            let room = SidebarMetrics.textRoom(width: Self.listWidth)
            let font = NSFont.systemFont(ofSize: SidebarMetrics.textSize, weight: .semibold)
            for section in SettingsWindowSection.allCases {
                let width = ceil((section.title as NSString).size(withAttributes: [.font: font]).width)
                #expect(!section.title.isEmpty && !section.title.contains("\n"), "\(code): \(section)")
                #expect(width * 0.95 <= room, "\(code): \(section.title) is \(width) pt in \(room)")
            }
        } }
    }

    // MARK: keys and focus

    @Test func theKeysChooseAndClose() throws {
        let (view, window) = window(.appearance)
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        for (digit, code) in zip(1 ... 9, [18, 19, 20, 21, 23, 22, 26, 28, 25] as [UInt16]) {
            #expect(view.performKeyEquivalent(with: try key("\(digit)", code)))
            #expect(view.section.number == digit)
        }
        // Another modifier with the digit is not the window's.
        #expect(!view.performKeyEquivalent(with: try key("2", 19, [.command, .shift])))
        #expect(view.section == .about)
        #expect(view.performKeyEquivalent(with: try key("w", 13)))
        #expect(closed == 1)
        #expect(view.performKeyEquivalent(with: try key("w", 13, isARepeat: true)))
        #expect(closed == 1)
        view.keyDown(with: try key("\u{1b}", 53, []))
        #expect(closed == 2)
        view.keyDown(with: try key("\u{1b}", 53, [], isARepeat: true))
        #expect(closed == 2)
    }

    /// A click opens the window without a ring: nothing inside has the keyboard and the window is its own first
    /// responder. Esc must still close it (once per press), and with the sidebar focused it reaches the window too; the
    /// events go through the window as the app would send them, not to the view directly.
    @Test func escapeClosesThroughTheWindow() throws {
        let (view, holder) = window(.notch)
        defer { holder.close() }
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view)
        let window = controller.window
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        settle(view)
        let escape = try key("\u{1b}", 53, [])
        let held = try key("\u{1b}", 53, [], isARepeat: true)
        #expect(window.makeFirstResponder(nil))
        #expect(window.firstResponder === window)
        window.sendEvent(escape)
        #expect(closed == 1)
        window.sendEvent(held)
        #expect(closed == 1)
        window.keyDown(with: escape)
        #expect(closed == 2)
        // The sidebar has the keyboard: it has no use for Esc, which goes up to the window's view.
        let sidebar = try #require(view.focusOrder().first)
        #expect(window.makeFirstResponder(sidebar))
        window.sendEvent(escape)
        #expect(closed == 3)
        window.sendEvent(held)
        #expect(closed == 3)
    }

    /// Tab starts at the sidebar (one stop, a tab group of nine), then the pane top to bottom, then the foot.
    @Test func theSidebarIsTheFirstStop() throws {
        let (view, window) = window(.notch)
        defer { window.close() }
        let order = view.focusOrder()
        let first = try #require(order.first)
        #expect(first.surface.voice.role == .tabGroup)
        #expect(first.accessibilityLabel() == SettingsKitStrings.sidebarSections) // "Sections", the sidebar's own word (the surface's header row is "Section")
        #expect(first.accessibilityValue() as? String == SettingsWindowSection.notch.title)
        let choices = (first.accessibilityChildren() ?? []).compactMap { ($0 as? NSAccessibilityElement)?.accessibilityLabel() }
        #expect(choices == SettingsWindowSection.allCases.map(\.title))
        #expect(order.dropFirst().allSatisfy { $0.surface.voice.role != .tabGroup })
        #expect(order.last?.accessibilityLabel() == SettingsKitStrings.tour)
    }

    /// Two columns are read one after the other, not across by height: Notch's stage and states, then the character's
    /// column top to bottom, then the island's, then the sidebar's foot; Appearance's themes and "More themes", the
    /// text's column, then the size and the line spacing side by side under the preview, each whole before the other.
    /// At every width (one column below 520 pt reads the same).
    @Test func thePaneReadsColumnByColumn() throws {
        let S = SettingsKitStrings.self
        for width in SettingsRig.widths {
            let size = CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height)
            let (notch, a) = window(.notch, size: size)
            defer { a.close() }
            let notchOrder = notch.focusOrder().compactMap { $0.accessibilityLabel() }
            // A slider with its label and value above it: the value's field, then the track.
            #expect(notchOrder == [S.sidebarSections, S.sounds, S.previewedState, S.mascot, S.mascotPlace, S.mascotMotion,
                                   S.showStatusWhileHidden, S.detailsOnHover, S.menuBarWithoutNotch,
                                   S.typeValue(S.minimumTime), S.minimumTime, S.typeValue(S.staysOpen), S.staysOpen,
                                   S.export, S.import, S.tour], "\(width): \(notchOrder)")
            let (appearance, b) = window(.appearance, size: size)
            defer { b.close() }
            let appearanceOrder = appearance.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(appearanceOrder == [S.sidebarSections, S.theme, S.moreThemes, S.font, S.tabTitle, S.typeValue(S.fontSize), S.fontSize,
                                        S.typeValue(S.lineSpacing), S.lineSpacing, S.export, S.import, S.tour], "\(width): \(appearanceOrder)")
        }
    }

    // MARK: the pane

    /// Appearance and Notch at the narrowest, the first and the widest window: every control inside the pane's column
    /// (centred between the sidebar's card and the window's edge), under the title strip, none in the sidebar; two columns
    /// from `twoColumns`, one below. Every language: each section's `…FitsTheFirstSize`. Panel, Shortcuts and General:
    /// `SettingsWindowSectionsTests`; Smart links, Claude accounts and Sounds: `SettingsWindowSectionsBTests`.
    @Test(arguments: SettingsRig.someLanguages) func theWideSectionsStandInThePane(language code: String) throws {
        for section in [SettingsWindowSection.appearance, .notch] {
            try SettingsRig.inLanguage(code) {
                for width in SettingsRig.widths {
                    let size = CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height)
                    let (view, window) = window(section, size: size)
                    defer { window.close() }
                    let column = SettingsWindowMetrics.contentWidth(window: width)
                    // Centred between the sidebar's card and the window's edge (feat/v2-sw-sections-a).
                    let left = SettingsWindowMetrics.columnLeft(window: width)
                    let controls = SettingsRig.paneControls(view)
                    let note: Comment = "\(code) \(section) at \(width)"
                    #expect(controls.count >= (section == .appearance ? 5 : 8), note)
                    SettingsRig.expectInsideTheColumn(view, note)
                    // Two columns from `twoColumns`: Notch's island beside its character, Appearance's text beside the
                    // preview (the tab title in the left column only); one column below.
                    let split = column >= SettingsWindowMetrics.twoColumns
                    let probe = section == .notch ? SettingsKitStrings.showStatusWhileHidden : SettingsKitStrings.tabTitle
                    let frame = try #require(controls.first { $0.label == probe }?.frame, "\(note): \(probe) in \(controls.map(\.label))")
                    if section == .notch {
                        #expect((frame.minX > left + column / 2 - 1) == split, "\(note): \(frame)")
                    } else {
                        #expect((frame.maxX < left + column * 0.7) == split, "\(note): \(frame)")
                    }
                }
            }
        }
    }

    /// The window opens at 820 × 600 and Appearance needs no scrolling there in any shipped language or the pseudo one:
    /// the twelve themes, "More themes", the text's controls and the tab title, at the largest size and line height
    /// (20 pt, 1.8), where the preview's lines are tallest. Also the sliders' tracks keep their room, and the preview's
    /// lines are not cut at 20 pt.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func appearanceFitsTheFirstSize(language code: String) throws {
        try SettingsRig.inLanguage(code) {
            let (view, window) = window(.appearance) { $0.fontSize = 20; $0.lineHeight = 1.8 }
            defer { window.close() }
            SettingsRig.expectNoScrolling(view, "\(code)")
            SettingsRig.expectInsideTheColumn(view, "\(code)")
            // The tracks: the label column is the section's own two labels, not every slider's of the app.
            for title in [SettingsKitStrings.fontSize, SettingsKitStrings.lineSpacing] {
                let track = try #require(view.focusOrder().first { $0.surface.voice.role == .slider && $0.accessibilityLabel() == title }, "\(code)")
                #expect(track.bounds.width >= Self.leastTrack, "\(code): \(title) track \(track.bounds.width)")
            }
            // The preview's lines at the largest size, in the column beside the text's controls, in every family offered.
            let column = SettingsWindowMetrics.contentWidth(window: SettingsWindowMetrics.defaultSize.width)
            let preview = column - WideAppearanceSection.controlsWidth(column) - WideAppearanceSection.columnGap
            for family in ["Fira Code", "Menlo", "Monaco", "SF Mono"] where code != "pseudo" {
                let widest = FontPreview.widestLine(family: family, fontSize: SettingsLimits.fontSize.upperBound)
                #expect(widest <= preview - 4, "\(code) \(family): widest line \(widest) in \(preview)")
            }
        }
    }

    /// The sliders' tracks in Appearance at the first size, in every language: half the pane each, no label beside them
    /// (before: 82 pt in ru and uk, 95 in de and pl, beside the surface's shared label column).
    static let leastTrack = WideAppearanceSection.trackWidth(SettingsWindowMetrics.contentWidth(window: SettingsWindowMetrics.defaultSize.width)) - 1

    /// The measure is live: a window too short for the page scrolls.
    @Test func aShortWindowScrolls() throws {
        let (view, window) = window(.appearance, size: CGSize(width: SettingsWindowMetrics.defaultSize.width, height: SettingsWindowMetrics.minimumSize.height))
        defer { window.close() }
        #expect(view.nav.paneScrolls)
    }

    /// Notch at 820 × 600 needs no scrolling either, in any shipped language or the pseudo one, with the sounds on and off
    /// (the stage's capsule says which): the stage 150 pt high, the states, the app's four characters and "None" in two
    /// rows of three beside the island's switches and sliders, the place and motion rows of a character that hangs. The
    /// capsule lies whole inside the stage's lower right corner, under the island's card.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func notchFitsTheFirstSize(language code: String) throws {
        try SettingsRig.inLanguage(code) {
            let S = SettingsKitStrings.self
            for on in [true, false] {
                let (view, window) = window(.notch) { $0.soundsEnabled = on }
                defer { window.close() }
                let note: Comment = "\(code), sounds \(on ? "on" : "off")"
                SettingsRig.expectNoScrolling(view, note)
                SettingsRig.expectInsideTheColumn(view, note)
                let stage = try SettingsSoundsTests.stage(in: view)
                let capsule = try #require(view.focusOrder().first { $0.accessibilityLabel() == S.sounds }, note)
                let frame = capsule.convert(capsule.bounds, to: view)
                #expect(stage.insetBy(dx: 4, dy: 4).contains(frame), "\(note): \(frame) on \(stage)")
                // Under the island's card (98 pt from the stage's top; AppKit's y goes up) and in its right half.
                #expect(frame.maxY <= stage.maxY - 98 && frame.midX > stage.midX, "\(note): \(frame) on \(stage)")
                // Its words whole: 10 + the speaker (≈ 14) + 5 + the name + 5 + the state + 5 + the chevron (≈ 6) + 10.
                let name = (S.sounds as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .semibold)]).width
                let state = ((on ? S.on : S.off) as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .medium)]).width
                #expect(frame.width + 0.5 >= 10 + 5 + name + 5 + state + 5 + 10, "\(note): \(name) + \(state) in \(frame.width)")
            }
        }
    }

    /// Sounds, a section of its own at the pane's width, needs no scrolling at 820 × 600 in every shipped language and
    /// the pseudo one, with the accounts' event too: every control inside the column, and no event's words cut (each name
    /// and line at most two lines beside the chip; the pseudo language's words are longer than any and are not asked).
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func soundsFitsTheFirstSize(language code: String) throws {
        try SettingsRig.inLanguage(code) {
            let (view, window) = window(.sounds) { $0.claudeAccounts = true }
            defer { window.close() }
            SettingsRig.expectNoScrolling(view, "\(code)")
            SettingsRig.expectInsideTheColumn(view, "\(code)")
            let S = SettingsKitStrings.self
            let width = SettingsWindowMetrics.defaultSize.width
            let left = SettingsWindowMetrics.columnLeft(window: width)
            let page = Set(SettingsSoundsTests.pageLabels(accounts: true)).subtracting([S.notch])
            let controls = SettingsRig.paneControls(view).filter { page.contains($0.label) }
            #expect(controls.count == page.count, "\(code): \(controls.count) of \(page.count)")
            let play = try #require(controls.first { $0.label == S.playSound(SoundEvent.needsYou.defaultSound) }?.frame)
            let room = play.minX - 8 - left - 1
            let minimum = Readout.seconds(view.model.notchMinimumSeconds)
            for event in SoundsPage.events(accounts: true) where code != "pseudo" {
                let name = SettingsSoundsTests.lines(S.name(of: event), size: 13, width: room)
                let line = SettingsSoundsTests.lines(S.line(of: event, minimum: minimum), size: 11, width: room)
                #expect(name <= 2 && line <= 2, "\(code): \(event) needs \(name) + \(line) lines in \(room) pt")
            }
        }
    }

    /// Export, Import and Tour at the sidebar's foot, in every language and the pseudo one, at the smallest window: inside
    /// the sidebar's list, under its last section, apart, each word whole; they are the last stops.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func theSidebarFootSpeaksEveryLanguage(language code: String) throws {
        try SettingsRig.inLanguage(code) {
            let S = SettingsKitStrings.self
            let size = SettingsWindowMetrics.minimumSize
            let (view, window) = window(.general, size: size)
            defer { window.close() }
            let list = CGRect(x: SettingsWindowMetrics.inset + SidebarMetrics.padding, y: 0, width: Self.listWidth, height: size.height)
            let foot = view.focusOrder().filter { $0.readingGroup == .sidebarFoot }
            #expect(foot.compactMap { $0.accessibilityLabel() } == [S.export, S.import, S.tour], "\(code)")
            #expect(Array(view.focusOrder().suffix(3)) == foot, "\(code)")
            var above = SettingsWindowMetrics.titleBar + (SidebarMetrics.frames(width: Self.listWidth).last?.maxY ?? 0)
            for button in foot {
                let frame = button.convert(button.bounds, to: view.host)
                #expect(frame.minX >= list.minX - 0.5 && frame.maxX <= list.maxX + 0.5, "\(code): \(button.accessibilityLabel() ?? "") \(frame)")
                #expect(frame.minY >= above && frame.maxY <= size.height - SettingsWindowMetrics.inset, "\(code): \(button.accessibilityLabel() ?? "") \(frame)")
                above = frame.maxY
            }
            // Each word whole: the button is as wide as its word needs (the word does not shrink), and that fits.
            for title in [S.export, S.import, S.tour] {
                let needs = 9 + 14 + 5 + ceil(PopUpMetrics.measure(title, .systemFont(ofSize: 11.5, weight: .medium))) + 9
                #expect(needs <= Self.listWidth, "\(code): \(title) needs \(needs)")
            }
        }
    }

    /// The theme grid at every width: cards inside the column and apart, and "More themes" under them, clear of both group
    /// captions in every language (its words and the captions' set how wide they are).
    @Test(arguments: AppLanguages.codes) func theThemeGridHoldsItsCaptions(language code: String) throws {
        try SettingsRig.inLanguage(code) {
            for window in SettingsRig.widths {
                let width = SettingsWindowMetrics.contentWidth(window: window)
                for all in [false, true] {
                    let shown = ThemeCatalog.shown(all: all, chosen: ThemeCatalog.defaultID)
                    let grid = ThemeGridLayout(width: width, dark: shown.dark.count, light: shown.light.count, split: width >= SettingsWindowMetrics.twoColumns)
                    let note: Comment = "\(code) at \(width), all \(all)"
                    // No word moves the cards.
                    if code == "en" {
                        #expect(grid.card.width >= GalleryLayout.card.width, note)
                        for (i, frame) in grid.frames.enumerated() {
                            #expect(frame.minX >= 0 && frame.maxX <= width + 0.5 && frame.maxY <= grid.height + 0.5, "\(note): \(i) \(frame)")
                            #expect(!grid.frames[(i + 1)...].contains { $0.intersects(frame) }, "\(note): \(i) \(frame)")
                        }
                    }
                    // "More themes": under every card and name, its trailing edge at the gallery's, inside the column.
                    let capsule = grid.disclosure
                    let names = (grid.frames.map(\.maxY).max() ?? 0) + ThemeGridLayout.name
                    #expect(capsule.minY >= names && capsule.maxY <= grid.height + 0.5, "\(note): \(capsule) under \(names)")
                    #expect(abs(capsule.maxX - (grid.frames.map(\.maxX).max() ?? 0)) < 0.5, "\(note): \(capsule)")
                    #expect(capsule.minX >= 0 && capsule.maxX <= width + 0.5, note)
                    #expect(!grid.cards.intersects(capsule), "\(note): \(capsule) in \(grid.cards)")
                    for caption in grid.captions {
                        let words = CGRect(x: caption.origin.x, y: caption.origin.y, width: ThemeGridLayout.captionWidth(isLight: caption.isLight), height: ThemeGridLayout.caption)
                        #expect(!words.intersects(capsule), "\(note): capsule \(capsule) over caption \(words)")
                    }
                }
            }
        }
    }

    /// The cards' pointer layer covers only the cards: a click on "More themes" reaches the capsule.
    @Test func moreThemesTakesItsClick() throws {
        for width in SettingsRig.widths {
            let (view, window) = window(.appearance, size: CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height))
            defer { window.close() }
            let capsule = try #require(view.focusOrder().first { $0.accessibilityLabel() == SettingsKitStrings.moreThemes })
            let centre = capsule.convert(CGPoint(x: capsule.bounds.midX, y: capsule.bounds.midY), to: view)
            let hit = view.hitTest(centre)
            #expect(hit === capsule, "\(width): \(String(describing: hit))")
        }
    }

    // MARK: the window

    @Test func theWindowIsANormalResizableWindow() {
        _ = NSApplication.shared
        let memory = MemorySettingsWindowMemory()
        memory.section = SettingsWindowSection.notch.rawValue
        let (view, holder) = window(.appearance)
        defer { holder.close() }
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view, memory: memory)
        defer { controller.window.close() }
        #expect(view.section == .notch)
        #expect(controller.window.styleMask.isSuperset(of: [.titled, .closable, .resizable, .fullSizeContentView]))
        #expect(controller.window.contentMinSize == SettingsWindowMetrics.minimumSize, "\(controller.window.contentMinSize) \(controller.window.minSize)")
        #expect(controller.window.contentMaxSize == SettingsWindowMetrics.maximumSize, "\(controller.window.contentMaxSize) \(controller.window.maxSize)")
        #expect(controller.window.level == .normal)
        #expect(controller.window.collectionBehavior.contains(.moveToActiveSpace))
        #expect(controller.window.tabbingMode == .disallowed)
        #expect(!controller.window.isVisible)
        view.show(.sounds)
        #expect(memory.section == "sounds")
    }

    @Test func theFirstPlaceIsCentredAndClearOfAPanelAtTheTop() {
        let area = CGRect(x: 0, y: 0, width: 1728, height: 1080)
        let alone = SettingsWindowController.firstFrame(in: area, avoiding: nil)
        #expect(alone.size == SettingsWindowMetrics.defaultSize)
        #expect(abs(alone.midX - area.midX) <= 1 && abs(alone.midY - area.midY) <= 1)
        // A short panel from the top: the window under it, whole.
        let short = CGRect(x: 12, y: 1080 - 320, width: 1704, height: 320)
        let below = SettingsWindowController.firstFrame(in: area, avoiding: short)
        #expect(below.maxY <= short.minY && below.minY >= area.minY)
        // A tall one leaves no room: centred, the level keeps the window over it while Zembil is in front.
        let tall = CGRect(x: 12, y: 1080 - 704, width: 1704, height: 704)
        #expect(SettingsWindowController.firstFrame(in: area, avoiding: tall) == alone)
        // A small screen: never larger than it.
        let small = CGRect(x: 0, y: 0, width: 1024, height: 560)
        let fitted = SettingsWindowController.firstFrame(in: small, avoiding: nil)
        #expect(small.contains(fitted))
    }

    /// The built-in display (with a notch, the menu bar's room taken off) and the HP beside it, taller.
    static let laptop = SettingsScreenArea(frame: CGRect(x: 0, y: 0, width: 1728, height: 1117), visible: CGRect(x: 0, y: 0, width: 1728, height: 1084))
    static let hp = SettingsScreenArea(frame: CGRect(x: 1728, y: -323, width: 2560, height: 1440), visible: CGRect(x: 1728, y: -323, width: 2560, height: 1415))

    /// The screen the user works on wins over the remembered one: the panel's (or the pointer's) screen, with the size
    /// the window was left at, at the same place relative to the screen; always inside the visible part with its title
    /// strip, never larger than it, never smaller than the window's minimum.
    @Test func theRememberedPlaceFollowsTheScreenInUse() {
        let screens = [Self.laptop, Self.hp]
        typealias C = SettingsWindowController
        // Where the user works.
        let panel = CGRect(x: 1740, y: 700, width: 1000, height: 400)
        #expect(C.workingScreen(screens, panel: panel, pointer: CGPoint(x: 10, y: 10)) == Self.hp)
        #expect(C.workingScreen(screens, panel: nil, pointer: CGPoint(x: 10, y: 10)) == Self.laptop)
        #expect(C.workingScreen(screens, panel: nil, pointer: CGPoint(x: 3000, y: 100)) == Self.hp)
        // Left on its own screen: as it was.
        let onLaptop = CGRect(x: 300, y: 200, width: 900, height: 640)
        #expect(C.frame(stored: onLaptop, on: Self.laptop, screens: screens, avoiding: nil) == onLaptop)
        // Left on the HP, opened from the laptop: on the laptop, the same size, the same place relative to the screen.
        let onHP = CGRect(x: 1728 + 2560 - 900 - 40, y: -323 + 1415 - 640 - 20, width: 900, height: 640)
        let moved = C.frame(stored: onHP, on: Self.laptop, screens: screens, avoiding: nil)
        #expect(moved.size == onHP.size)
        #expect(Self.laptop.visible.contains(moved), "\(moved)")
        #expect(moved.maxX > Self.laptop.visible.maxX - 60 && moved.maxY > Self.laptop.visible.maxY - 40, "\(moved)")
        // Half off the screen, the title strip above it: back inside, whole.
        let off = CGRect(x: 1500, y: 700, width: 820, height: 600)
        let fixed = C.frame(stored: off, on: Self.laptop, screens: screens, avoiding: nil)
        #expect(Self.laptop.visible.contains(fixed) && fixed.size == off.size, "\(fixed)")
        // A tall frame from the HP: no taller than the laptop's visible part, the top strip inside.
        let tall = CGRect(x: 2000, y: -300, width: 900, height: 1380)
        let shortened = C.frame(stored: tall, on: Self.laptop, screens: screens, avoiding: nil)
        #expect(shortened.height == Self.laptop.visible.height && Self.laptop.visible.contains(shortened), "\(shortened)")
        // Its screen is gone: centred on the one in use, at its size.
        let gone = CGRect(x: -3000, y: 0, width: 900, height: 640)
        let centred = C.frame(stored: gone, on: Self.laptop, screens: screens, avoiding: nil)
        #expect(centred.size == gone.size && abs(centred.midX - Self.laptop.visible.midX) <= 1 && abs(centred.midY - Self.laptop.visible.midY) <= 1, "\(centred)")
        // A screen smaller than the window's minimum: the minimum, its top left corner inside.
        let small = SettingsScreenArea(frame: CGRect(x: 0, y: 0, width: 640, height: 440), visible: CGRect(x: 0, y: 0, width: 640, height: 420))
        let least = C.frame(stored: onLaptop, on: small, screens: [small], avoiding: nil)
        #expect(least.size == SettingsWindowMetrics.minimumSize && least.minX == 0 && least.maxY == 420, "\(least)")
        // Nothing stored: the first place.
        #expect(C.frame(stored: nil, on: Self.laptop, screens: screens, avoiding: nil) == C.firstFrame(in: Self.laptop.visible, avoiding: nil))
    }

    /// The controller places by those rules with the screens it is given: the remembered frame from the HP comes to the
    /// laptop where the pointer is.
    @Test func showPlacesOnTheScreenInUse() {
        _ = NSApplication.shared
        let memory = MemorySettingsWindowMemory()
        memory.frame = NSStringFromRect(CGRect(x: 2400, y: 200, width: 900, height: 640))
        let (view, holder) = window(.appearance)
        defer { holder.close() }
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view, memory: memory)
        defer { controller.window.close() }
        controller.screens = { [Self.laptop, Self.hp] }
        controller.pointer = { CGPoint(x: 800, y: 500) }
        controller.place()
        #expect(Self.laptop.visible.contains(controller.window.frame), "\(controller.window.frame)")
        #expect(controller.window.frame.size == CGSize(width: 900, height: 640))
    }

    /// What gets the keyboard once the window has gone, decided on the next turn (at close the window is still key):
    /// the panel while it is on screen (typing goes on in its pane), Zembil stays active for another of its windows,
    /// else the app that was in front. Only while Zembil is active: a window closed by its ✕ while another app is in front
    /// leaves the keyboard with that app (the panel is not made key over it, nothing is deactivated).
    @Test func closingGivesTheKeyboardBack() {
        _ = NSApplication.shared
        typealias C = SettingsWindowController
        #expect(C.handback(panelOnScreen: true, otherWindowOnScreen: false) == .panel)
        #expect(C.handback(panelOnScreen: true, otherWindowOnScreen: true) == .panel)
        #expect(C.handback(panelOnScreen: false, otherWindowOnScreen: true) == .stay)
        #expect(C.handback(panelOnScreen: false, otherWindowOnScreen: false) == .previousApp)
        for (panel, other, active) in [(true, false, true), (false, true, true), (false, false, true), (true, false, false), (false, false, false)] {
            let (view, holder) = window(.appearance)
            defer { holder.close() }
            view.removeFromSuperview()
            let controller = SettingsWindowController(view: view)
            defer { controller.window.close() }
            var calls: [String] = []
            controller.panelFrame = { panel ? CGRect(x: 0, y: 600, width: 1000, height: 400) : nil }
            controller.otherWindowOnScreen = { other }
            controller.focusPanel = { calls.append("panel") }
            let activator = RecordingActivator()
            activator.isActive = active
            activator.onDeactivate = { calls.append("deactivate") }
            controller.activator = activator
            controller.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: controller.window))
            #expect(calls.isEmpty, "decided on the next turn")
            let expected = !active ? [] : panel ? ["panel"] : other ? [] : ["deactivate"]
            settle(view) { calls == expected }
            #expect(calls == expected, "panel \(panel), other \(other), active \(active): \(calls)")
        }
    }

    /// Open while minimised to the Dock: the next opening brings it back where it was, not placed anew.
    @Test func aMiniatureIsStillOpen() {
        #expect(SettingsWindowController.isOpen(visible: false, miniaturized: true))
        #expect(SettingsWindowController.isOpen(visible: true, miniaturized: false))
        #expect(!SettingsWindowController.isOpen(visible: false, miniaturized: false))
    }

    /// ⌘W, ⌘M and ⌘, go by what the key types with ⌘, as a menu's key equivalents: on Russian and Ukrainian, whose keys
    /// type Cyrillic letters alone, the layout's ⌘ map gives the Latin letter; without one the key's place stands in.
    /// Dvorak's ⌘W (where QWERTY has the comma) closes, and its ⌘, (where QWERTY has W) does not.
    @Test func theLettersWorkOnEveryLayout() throws {
        func event(_ characters: String, ignoring: String, _ code: UInt16) throws -> NSEvent {
            try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: 0, context: nil,
                                          characters: characters, charactersIgnoringModifiers: ignoring, isARepeat: false, keyCode: code))
        }
        let (view, window) = window(.appearance)
        defer { window.close() }
        var closed = 0, commas = 0
        view.onClose = { closed += 1 }
        view.onComma = { commas += 1 }
        // Russian without a ⌘ map: ц is W's key, б the comma's.
        #expect(view.performKeyEquivalent(with: try event("ц", ignoring: "ц", 13)))
        #expect(closed == 1)
        #expect(view.performKeyEquivalent(with: try event("б", ignoring: "б", 43)))
        #expect(commas == 1 && closed == 1)
        // With the layout's ⌘ map: the Latin letter.
        #expect(view.performKeyEquivalent(with: try event("w", ignoring: "ц", 13)))
        #expect(closed == 2)
        // Dvorak: W types "," there, and the comma's key types "w".
        #expect(view.performKeyEquivalent(with: try event(",", ignoring: ",", 13)))
        #expect(commas == 2 && closed == 2)
        #expect(view.performKeyEquivalent(with: try event("w", ignoring: "w", 43)))
        #expect(closed == 3 && commas == 2)
        // AZERTY: Z's key types "w".
        #expect(view.performKeyEquivalent(with: try event("w", ignoring: "w", 6)))
        #expect(closed == 4)
        // Another letter on W's key in a Latin layout is not ⌘W.
        #expect(!view.performKeyEquivalent(with: try event("z", ignoring: "z", 13)))
        #expect(closed == 4)
    }

    /// Dropping to the normal level puts the window under the front window of the app the user went to: the first
    /// normal-layer window of that app in the window server's front-to-back list.
    @Test func theFrontWindowOfTheAppInFront() {
        let list: [[String: Any]] = [
            [kCGWindowOwnerPID as String: 77, kCGWindowLayer as String: 25, kCGWindowNumber as String: 1],
            [kCGWindowOwnerPID as String: 42, kCGWindowLayer as String: 0, kCGWindowNumber as String: 2],
            [kCGWindowOwnerPID as String: 77, kCGWindowLayer as String: 0, kCGWindowNumber as String: 3],
            [kCGWindowOwnerPID as String: 77, kCGWindowLayer as String: 0, kCGWindowNumber as String: 4],
        ]
        #expect(SettingsWindowController.topWindow(of: 77, in: list) == 3)
        #expect(SettingsWindowController.topWindow(of: 42, in: list) == 2)
        #expect(SettingsWindowController.topWindow(of: 9, in: list) == nil)
    }
}

/// Records instead of activating: no test takes the focus from the user's app.
@MainActor
final class RecordingActivator: SettingsWindowActivator {
    var isActive = false
    var onDeactivate: (() -> Void)?
    func activate() {}
    func deactivate() { onDeactivate?() }
}
