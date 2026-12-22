import AppKit
import HotKeyKit
import LocaleKit
import LoginItemKit
import PanelKit
import SwiftUI
import Testing
@testable import SettingsKit

/// feat/v2-sw-sections-a (phase 2 of docs/v2/settingswindow.md): Panel, Shortcuts and General laid out for the settings
/// window's pane, the twins of the surface's budgets for them, and the review's points on the sidebar's tiles, the pane's
/// centre, its top fade and the light thumbs. At 820 × 600 none of the three scrolls in any shipped language or the pseudo
/// one, every control stands inside the pane's column at 660, 820 and 1180, Tab reads column by column, and no word is
/// cut. The window is never shown: views in a window that is never ordered in.
@MainActor @Suite(.english) struct SettingsWindowSectionsTests {
    static let screen = SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32))
    /// The HP beside the laptop: 16:9, no notch.
    static let hp = SettingsScreen(size: CGSize(width: 2560, height: 1440), menuBarHeight: 25, notchSize: nil)
    static let widths: [CGFloat] = [SettingsWindowMetrics.minimumSize.width, SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.maximumSize.width]
    static let mascots = [MascotChoice(id: "bat", name: "Yarasa", canHang: true), MascotChoice(id: "cat", name: "Tekir"),
                          MascotChoice(id: "flame", name: "Alev"), MascotChoice(id: "zembil", name: "Zembil", canHang: true)]
    static let paneBottom = SettingsWindowMetrics.defaultSize.height - SettingsWindowMetrics.inset

    private func settle(_ view: NSView) {
        for _ in 0 ..< 4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    /// What a section shows at its tallest: the global key held by another app too (the problem and both ways out), the
    /// login item waiting for approval (its line and button), a language chosen for the next launch (its line).
    @MainActor struct Tallest {
        var status = HotKeyStatus(problem: HotKeyProblem(combo: .f1, failure: .inUse))
        var login = MemoryLoginItemService(status: .requiresApproval)
        var language = LanguagePreference(store: MemoryLanguageStore(stored: ["de"], system: ["en"]), running: "en")
    }

    private func window(_ section: SettingsWindowSection, size: CGSize = SettingsWindowMetrics.defaultSize, language code: String = "en",
                        theme: String = ThemeCatalog.defaultID, screen: SettingsScreen = Self.screen, tallest: Tallest = Tallest(),
                        scrollers: NSScroller.Style = .overlay, model configure: (SettingsModel) -> Void = { _ in }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo", "Monaco", "SF Mono"], mascots: Self.mascots)
        context.showTour = {}
        context.functionKeysNeedFn = true
        context.screen = { screen }
        context.sounds = SettingsSoundsTests.catalog
        context.shortcuts = AppShortcuts.list(code)
        context.hotKeyStatus = tallest.status
        context.loginItem = LoginItemPreference(service: tallest.login)
        context.language = tallest.language
        let model = SettingsModel()
        model.themeID = theme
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

    private func language(_ code: String) throws -> SettingsKitStrings.Language {
        try #require(code == "pseudo" ? PseudoLanguage.make() : SettingsKitStrings.Language.shipped(code))
    }

    /// The pseudo language runs with English's formats and words of other modules, as in the surface's tests.
    private func inLanguage(_ code: String, _ body: () throws -> Void) throws {
        let language = try language(code)
        try LanguageScope.$code.withValue(code == "pseudo" ? "en" : code) { try SettingsKitStrings.$language.withValue(language) { try body() } }
    }

    /// The pane's controls (not the sidebar's list, not its foot), from the window's top left.
    private func paneControls(_ view: SettingsWindowView) -> [(label: String, frame: CGRect)] {
        view.focusOrder().filter { $0.surface.voice.role != .tabGroup && $0.readingGroup != .sidebarFoot }
            .map { ($0.accessibilityLabel() ?? "", $0.convert($0.bounds, to: view.host)) }
    }

    private func control(_ label: String, in view: SettingsWindowView) -> CGRect? {
        paneControls(view).first { $0.label == label }?.frame
    }

    /// No scrolling: the scroll view says the page fits, and its lowest control ends above the fade at the lower edge.
    @discardableResult
    private func expectNoScrolling(_ view: SettingsWindowView, _ note: Comment) -> CGFloat {
        let lowest = paneControls(view).map(\.frame.maxY).max() ?? 0
        #expect(!view.nav.paneScrolls, note)
        #expect(lowest <= Self.paneBottom - SettingsWindowMetrics.fade, "\(note): lowest \(lowest) under \(Self.paneBottom - SettingsWindowMetrics.fade)")
        return lowest
    }

    /// Every control inside the pane's column (centred between the sidebar card and the window's edge) and under the title.
    private func expectInsideTheColumn(_ view: SettingsWindowView, window width: CGFloat, _ note: Comment) {
        let left = SettingsWindowMetrics.columnLeft(window: width), column = SettingsWindowMetrics.contentWidth(window: width)
        for (label, frame) in paneControls(view) {
            #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
            #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
        }
    }

    private static func measure(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: weight)]).width)
    }

    /// Lines a text takes at a width, as AppKit breaks it (between words where it can).
    private static func lines(_ text: String, size: CGFloat, width: CGFloat) -> Int {
        let font = NSFont.systemFont(ofSize: size)
        let height = (text as NSString).boundingRect(with: CGSize(width: width, height: 1000), options: [.usesLineFragmentOrigin], attributes: [.font: font]).height
        return Int((height / ceil(font.ascender - font.descender + font.leading)).rounded())
    }

    /// The widest word, as the language splits its words: between the spaces, or by its dictionary where it writes none
    /// (Japanese and Chinese break between any two of their characters, so a long run of them is no word).
    private static func longestWord(_ text: String, _ size: CGFloat) -> CGFloat {
        var widest: CGFloat = 0
        let string = text as NSString
        string.enumerateSubstrings(in: NSRange(location: 0, length: string.length), options: .byWords) { word, _, _, _ in
            if let word { widest = max(widest, measure(word, size)) }
        }
        return widest
    }

    // MARK: Panel

    /// Panel at 820 × 600 in every shipped language and the pseudo one: no scrolling with the opacity row shown (the
    /// tallest page), every control inside the column, the miniature larger than the surface's both ways on the laptop and
    /// on the HP (the pane's width bounds a wide screen's: 323 × 182 against 312 × 176), and the words whole: the slider labels beside their values (pseudo at the label's least size, 0.8), Top/Center/Full at 95 %
    /// or more, the background caption beside the contrast, the swatches' names.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func panelFitsTheFirstSize(language code: String) throws {
        try inLanguage(code) {
            let width = SettingsWindowMetrics.defaultSize.width
            let column = SettingsWindowMetrics.contentWidth(window: width)
            for screen in [Self.screen, Self.hp] {
                let (view, window) = window(.panel, language: code, screen: screen) { $0.backdrop = .glass }
                defer { window.close() }
                let note: Comment = "\(code) \(screen.size)"
                let lowest = expectNoScrolling(view, note)
                expectInsideTheColumn(view, window: width, note)
                let miniature = try #require(control(SettingsKitStrings.panelPlaceAndSize, in: view), note).insetBy(dx: ScreenMiniature.outside, dy: ScreenMiniature.outside)
                let surface = ScreenMiniature.size(for: screen)
                #expect(miniature.width > surface.width && miniature.height > surface.height, "\(note): \(miniature.size) against the surface's \(surface)")
                if screen == Self.screen {
                    #expect(miniature.width >= surface.width * 1.1 && miniature.height >= surface.height * 1.1, "\(note): \(miniature.size) against \(surface)")
                }
                if screen == Self.screen {
                    print("Panel \(code): lowest control \(lowest) of \(Self.paneBottom - SettingsWindowMetrics.fade), miniature \(miniature.size) (surface \(surface))")
                }
                for title in [SettingsKitStrings.width, SettingsKitStrings.height, SettingsKitStrings.corners, SettingsKitStrings.opacity] {
                    #expect(control(title, in: view) != nil, "\(note): \(title)")
                }
            }
            let columns = WidePanelSection.columns(width: column, screen: Self.screen)
            #expect(columns.split && columns.right >= WidePanelSection.leastSliders, "\(code): \(columns)")
            // A slider's label and its value share the line above the track (8 apart, 4 at least between).
            let room = columns.right - 8 - 4 - WidePanelSection.fieldWidth
            for title in [SettingsKitStrings.width, SettingsKitStrings.height, SettingsKitStrings.corners, SettingsKitStrings.opacity] {
                let needs = Self.measure(title, 13)
                if code == "pseudo" {
                    #expect(needs * 0.8 <= room, "\(code): \(title) \(needs) in \(room)")
                    if needs > room { print("Panel pseudo: \(title) at \(Int(room / needs * 100)) %") }
                } else {
                    #expect(needs <= room, "\(code): \(title) \(needs) in \(room)")
                }
            }
            let positions = PanelPreset.allCases.map(\.label)
            let fit = SegmentFit(labels: SegmentFit.measure(positions, size: 12.5), width: columns.left)
            #expect(fit.scale >= (code == "pseudo" ? SegmentFit.smallest : 0.95), "\(code): Top/Center/Full at \(fit.scale)")
            let line = Self.measure(SettingsKitStrings.background, 12, .semibold) + 8 + Self.measure(SettingsKitStrings.textContrast, 12) + 5 + 10 + 5
                + Self.measure(Readout.contrast(12.5), 12, .semibold)
            #expect(line <= column, "\(code): the background's line \(line) in \(column)")
            let swatch = (column - 22) / 3
            for name in SettingsBackdrop.allCases.map(\.label) { #expect(Self.measure(name, 11.5, .semibold) <= swatch, "\(code): \(name)") }
        }
    }

    // MARK: Shortcuts

    /// Shortcuts at 820 × 600 with the app's twelve shortcuts and the global key held by another app too (its problem and
    /// both ways out, the tallest the key's card gets), in every shipped language and the pseudo one: no scrolling, every
    /// control inside the column; each name beside its keys in three lines at most with no word broken (Japanese and
    /// Chinese break between their characters; the pseudo language's glued run is measured and told, as in the surface's
    /// tests), the two columns as the first half and the rest.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func shortcutsFitTheFirstSize(language code: String) throws {
        try inLanguage(code) {
            let (view, window) = window(.shortcuts, language: code)
            defer { window.close() }
            let width = SettingsWindowMetrics.defaultSize.width
            let lowest = expectNoScrolling(view, "\(code)")
            expectInsideTheColumn(view, window: width, "\(code)")
            print("Shortcuts \(code): lowest control \(lowest) of \(Self.paneBottom - SettingsWindowMetrics.fade)")
            #expect(control(SettingsKitStrings.use(HotKeyCombo.f2.label), in: view) != nil && control(HotKeyKitStrings.changeShortcut, in: view) != nil, "\(code)")
            let column = SettingsWindowMetrics.contentWidth(window: width)
            let half = ((column - WideShortcutsSection.columnGap) / 2).rounded(.down)
            let shortcuts = AppShortcuts.list(code)
            #expect(shortcuts.count == 12)
            let groups = WideShortcutsSection.columns(shortcuts, split: true)
            #expect(groups.map(\.count) == [6, 6] && groups.flatMap { $0 } == shortcuts)
            var most = 0
            for shortcut in shortcuts {
                let room = half - Self.keysWidth(shortcut) - 4 - 8 - 4
                let word = Self.longestWord(shortcut.title, 13)
                if code == "pseudo" {
                    if word > room { print("Shortcuts pseudo: \(shortcut.title) has a word of \(word) in \(room)") }
                } else {
                    #expect(word <= room, "\(code): \(shortcut.title) has a word of \(word) in \(room)")
                }
                most = max(most, Self.lines(shortcut.title, size: 13, width: room))
            }
            #expect(most <= 3, "\(code): a name takes \(most) lines")
            print("Shortcuts \(code): the longest name takes \(most) lines")
        }
    }

    /// The keys of a line as `ShortcutLine` draws them: key caps 4 apart, 8 more between two ways of pressing.
    static func keysWidth(_ shortcut: ShortcutInfo) -> CGFloat {
        let height = ShortcutLine.keyHeight
        let caps = shortcut.keys.flatMap { $0 }.map { max(height * 1.08, measure($0, height * 0.5, .medium) + 2 * height * 0.3) }
        return caps.reduce(0, +) + CGFloat(caps.count - 1) * 4 + CGFloat(shortcut.keys.count - 1) * (ShortcutLine.combinationGap + 4)
    }

    // MARK: General

    /// General at 820 × 600 with the next-launch line and the wait for approval (line and button), in every shipped
    /// language and the pseudo one: no scrolling, every control inside the column. Where the right column has room for
    /// the Login Items button whole (English and Turkish among them), the switch stands on the language button's line in
    /// that column, its title in two lines at most; elsewhere (French, Polish, Russian, the pseudo language at this width)
    /// it stands under the language. The language's button as wide as the surface's at least, where every language's two
    /// names fit (the twin of `noNameIsCut`).
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func generalFitsTheFirstSize(language code: String) throws {
        try inLanguage(code) {
            let (view, window) = window(.general, language: code)
            defer { window.close() }
            let width = SettingsWindowMetrics.defaultSize.width
            expectNoScrolling(view, "\(code)")
            expectInsideTheColumn(view, window: width, "\(code)")
            let button = try #require(control(LocaleKitStrings.language, in: view), "\(code)")
            let toggle = try #require(control(SettingsKitStrings.openAtLogin, in: view), "\(code)")
            let approval = try #require(control(SettingsKitStrings.openLoginItems, in: view), "\(code)")
            let column = SettingsWindowMetrics.contentWidth(window: width)
            let columns = WideGeneralSection.columns(width: column)
            #expect(button.width >= SurfaceMetrics.contentWidth - 0.5, "\(code): \(button)")
            if ["en", "tr"].contains(code) { #expect(columns != nil, "\(code): the right one needs \(WideGeneralSection.leastLogin)") }
            if columns == nil {
                print("General \(code): one column (the right one would need \(WideGeneralSection.leastLogin))")
                #expect(toggle.minY > button.maxY && abs(toggle.minX - button.minX) <= 1, "\(code): \(toggle) under \(button)")
                #expect(approval.minY > toggle.maxY, "\(code)")
            } else {
                let two = try #require(columns)
                print("General \(code): two columns (\(two.left), \(two.right))")
                #expect(two.left >= SurfaceMetrics.contentWidth, "\(code)")
                #expect(abs(toggle.midY - button.midY) <= 1, "\(code): switch \(toggle) beside the button \(button)")
                #expect(toggle.minX >= button.maxX + WideGeneralSection.columnGap - 1, "\(code)")
                #expect(approval.minY > toggle.maxY && approval.minX >= toggle.minX - 0.5, "\(code)")
                let room = two.right - 12 - 48
                #expect(Self.longestWord(SettingsKitStrings.openAtLogin, 13) * 0.9 <= room && Self.lines(SettingsKitStrings.openAtLogin, size: 13 * 0.9, width: room) <= 2,
                        "\(code): \(SettingsKitStrings.openAtLogin) in \(room)")
                let pressed = 26 + Self.measure(SettingsKitStrings.openLoginItems, 12.5, .medium)
                #expect(pressed <= two.right, "\(code): \(SettingsKitStrings.openLoginItems) \(pressed) in \(two.right)")
            }
            // "Bring back tabs when Zembil opens" (feat/session-restore) under both columns, at the language's left edge, its
            // title in two lines at most beside its switch.
            let restore = try #require(control(SettingsKitStrings.restoreTabs, in: view), "\(code)")
            #expect(restore.minY > max(button.maxY, toggle.maxY, approval.maxY), "\(code): \(restore) under the columns")
            #expect(abs(restore.minX - button.minX) <= 1, "\(code): \(restore)")
            let restoreRoom = column - 12 - 48
            #expect(Self.lines(SettingsKitStrings.restoreTabs, size: 13 * 0.9, width: restoreRoom) <= 2, "\(code): \(SettingsKitStrings.restoreTabs) in \(restoreRoom)")
            // The language list at the button's width: every row's title whole, its second name at 85 % at least.
            let roomForNames = PopUpMetrics.room(width: button.width)
            for item in LanguageRow.items(LanguagePreference(store: MemoryLanguageStore(system: ["pt-BR"]), running: code == "pseudo" ? "en" : code)) {
                let (title, trailing) = PopUpMetrics.wanted(item)
                let between = item.trailing == nil ? 0 : PopUpMetrics.between
                #expect(title + between + 0.85 * trailing <= roomForNames, "\(code): \(item.title) · \(item.trailing ?? "") in \(roomForNames)")
            }
        }
    }

    // MARK: all three

    /// Panel, Shortcuts and General at the narrowest, the first and the widest window, in English, Turkish, German,
    /// Russian and the pseudo language: every control inside the pane's column and under the title strip; two columns
    /// exactly from `twoColumns` (the right column's first control beyond the column's middle), one below.
    @Test(arguments: [SettingsWindowSection.panel, .shortcuts, .general]) func theNewSectionsStandInThePane(section: SettingsWindowSection) throws {
        for code in ["en", "tr", "de", "ru", "pseudo"] {
            try inLanguage(code) {
                for width in Self.widths {
                    let (view, window) = window(section, size: CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height), language: code)
                    defer { window.close() }
                    let note: Comment = "\(code) \(section) at \(width)"
                    expectInsideTheColumn(view, window: width, note)
                    let left = SettingsWindowMetrics.columnLeft(window: width), column = SettingsWindowMetrics.contentWidth(window: width)
                    let split = column >= SettingsWindowMetrics.twoColumns
                    switch section {
                    case .panel:
                        let track = try #require(control(SettingsKitStrings.width, in: view), note)
                        #expect((track.minX > left + column / 2 - 1) == split, "\(note): \(track)")
                        // The miniature is larger than the surface's at every width, and as tall as it may be at the widest.
                        let miniature = try #require(control(SettingsKitStrings.panelPlaceAndSize, in: view), note)
                            .insetBy(dx: ScreenMiniature.outside, dy: ScreenMiniature.outside)
                        let surface = ScreenMiniature.size(for: Self.screen)
                        #expect(miniature.width > surface.width && miniature.height > surface.height, "\(note): \(miniature.size)")
                        if width == SettingsWindowMetrics.maximumSize.width {
                            #expect(abs(miniature.height - WidePanelSection.tallestMiniature) <= 1, "\(note): \(miniature.size)")
                        }
                    case .general:
                        // Two columns where the right one has room for its words, one elsewhere: the switch under the
                        // language, at the column's left edge.
                        let toggle = try #require(control(SettingsKitStrings.openAtLogin, in: view), note)
                        let language = try #require(control(LocaleKitStrings.language, in: view), note)
                        if WideGeneralSection.columns(width: column) != nil {
                            #expect(toggle.minX > left + column / 2 - 1 && abs(toggle.midY - language.midY) <= 1, "\(note): \(toggle)")
                        } else {
                            #expect(abs(toggle.minX - left) <= 1 && toggle.minY > language.maxY, "\(note): \(toggle)")
                        }
                    default:
                        let key = try #require(control(SettingsKitStrings.globalKey, in: view) ?? control(LocaleKitStrings.language, in: view), note)
                        #expect(key.minX >= left - 1, note)
                    }
                }
            }
        }
    }

    /// The exact Tab order at 660, 820 and 1180: Panel's miniature and its positions, then the sliders' column top to
    /// bottom (each value's field before its track), then the backgrounds; Shortcuts' key and its ways out; General's
    /// language, then the switch and its button. The sidebar first and its foot last.
    @Test func theNewSectionsReadColumnByColumn() throws {
        let S = SettingsKitStrings.self
        for width in Self.widths {
            let size = CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height)
            let (panel, a) = window(.panel, size: size)
            defer { a.close() }
            let panelOrder = panel.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(panelOrder == [S.sidebarSections, S.panelPlaceAndSize, S.position, S.typeValue(S.width), S.width, S.typeValue(S.height), S.height,
                                   S.typeValue(S.corners), S.corners, S.typeValue(S.opacity), S.opacity, S.background, S.export, S.import, S.tour],
                    "\(width): \(panelOrder)")
            let (shortcuts, b) = window(.shortcuts, size: size)
            defer { b.close() }
            let shortcutOrder = shortcuts.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(shortcutOrder == [S.sidebarSections, S.globalKey, SettingsKitStrings.use(HotKeyCombo.f2.label), HotKeyKitStrings.changeShortcut, S.export, S.import, S.tour],
                    "\(width): \(shortcutOrder)")
            let (general, c) = window(.general, size: size)
            defer { c.close() }
            let generalOrder = general.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(generalOrder == [S.sidebarSections, LocaleKitStrings.language, S.openAtLogin, S.openLoginItems, S.restoreTabs, S.export, S.import, S.tour],
                    "\(width): \(generalOrder)")
        }
    }

    /// "Bring back tabs when Zembil opens" (feat/session-restore) is the model's `restoreTabs`: shown as it is, turned by its
    /// switch. With `ZEMBIL_SETTINGS_PICTURES=<folder>`: General at 820 × 600 with the row, in English and Turkish, on and
    /// off, as `restore-general-<lang>-<on|off>.png`.
    @Test func theRestoreRowIsTheSetting() throws {
        for code in ["en", "tr"] {
            try inLanguage(code) {
                for on in [true, false] {
                    var shown: SettingsModel?
                    let (view, window) = window(.general, language: code, model: {
                        $0.restoreTabs = on
                        shown = $0
                    })
                    defer { window.close() }
                    let model = try #require(shown)
                    let row = try #require(view.focusOrder().first { $0.accessibilityLabel() == SettingsKitStrings.restoreTabs }, "\(code)")
                    #expect(row.accessibilityValue() as? Int == (on ? 1 : 0), "\(code) \(on)")
                    try Pictures.write(view, name: "restore-general-\(code)-\(on ? "on" : "off")")
                    #expect(row.accessibilityPerformPress())
                    #expect(model.restoreTabs == !on, "\(code)")
                }
            }
        }
    }

    /// The app's shortcuts read one column after the other: the left column's lines are the first half, top to bottom.
    @Test func theShortcutColumnsAreTheFirstHalfAndTheRest() {
        let seven = (1 ... 7).map { ShortcutInfo("\($0)", [["⌘", "\($0)"]]) }
        #expect(WideShortcutsSection.columns(seven, split: true).map { $0.map(\.title) } == [["1", "2", "3", "4"], ["5", "6", "7"]])
        #expect(WideShortcutsSection.columns(seven, split: false).map(\.count) == [7])
        #expect(WideShortcutsSection.columns(Array(seven.prefix(1)), split: true).map(\.count) == [1])
    }

    // MARK: the window's frame

    /// The review: Panel and Notch read alike, and Panel and About, Shortcuts and General shared their colours. Every
    /// section has a symbol of its own shape (no word of a symbol's name shared with another's but fill and the like), the
    /// system has every one, none is an Apple logo; and a colour of its own, well apart from every other in the light
    /// and the dark look, with its symbol readable on it.
    @Test func everyTileReadsApart() {
        let all = SettingsWindowSection.allCases
        #expect(Set(all.map(\.symbol)).count == all.count)
        let quiet: Set<Substring> = ["fill", "filled", "circle", "inset", "2"]
        for (i, a) in all.enumerated() {
            #expect(NSImage(systemSymbolName: a.symbol, accessibilityDescription: nil) != nil, "\(a.symbol)")
            #expect(!a.symbol.contains("apple"), "\(a.symbol)")
            for b in all[(i + 1)...] {
                let shared = Set(a.symbol.split(separator: ".")).intersection(b.symbol.split(separator: ".")).subtracting(quiet)
                #expect(shared.isEmpty, "\(a) and \(b) share \(shared)")
            }
        }
        for dark in [true, false] {
            var nearest: (CGFloat, String) = (.infinity, "")
            for (i, a) in all.enumerated() {
                for b in all[(i + 1)...] {
                    let distance = Self.deltaE(a.tile(dark: dark), b.tile(dark: dark))
                    if distance < nearest.0 { nearest = (distance, "\(a)/\(b)") }
                    #expect(distance >= 20, "\(dark ? "dark" : "light"): \(a) and \(b) are \(distance) apart")
                }
                // White on the tile, or black where white would not read.
                let tile = a.tile(dark: dark)
                let symbol: Double = SectionTile.isLight(tile) ? 0 : 1
                #expect(Self.contrast(Self.luminance(tile), symbol) >= 2.2, "\(a): \(String(tile, radix: 16))")
            }
            print("Tiles \(dark ? "dark" : "light"): nearest \(nearest.1) \(Int(nearest.0)) apart")
        }
    }

    /// The review: the pane's column stood `inset` further from the sidebar's card than from the window's edge. Now as much
    /// air on either side, at every width, measured on a control as wide as the column (Panel's backgrounds) and on the
    /// section's title, with a trackpad's overlay scrollers and with a mouse's legacy ones: at 660 the page scrolls, and a
    /// legacy scroller stands in the column's right margin, clear of it, without moving it (before, the column was centred
    /// in what the scroller left of the pane and stood half a scroller left of its title: 23.5 and 40.5 pt of air).
    @Test(arguments: [NSScroller.Style.overlay, .legacy]) func thePaneColumnIsCentred(scrollers: NSScroller.Style) throws {
        var scrolled = 0
        for width in Self.widths {
            let (view, window) = window(.panel, size: CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height), scrollers: scrollers)
            defer { window.close() }
            let note: Comment = "\(scrollers) at \(width)"
            #expect(view.paneScrollViewForTesting?.scrollerStyle == scrollers, note)
            let column = SettingsWindowMetrics.contentWidth(window: width)
            let swatches = try #require(control(SettingsKitStrings.background, in: view), note)
            let card = SettingsWindowMetrics.paneLeading
            #expect(abs(swatches.minX - SettingsWindowMetrics.columnLeft(window: width)) <= 1 && abs(swatches.width - column) <= 1, "\(note): \(swatches)")
            #expect(abs((swatches.minX - card) - (width - swatches.maxX)) <= 1.5, "\(note): \(swatches.minX - card) and \(width - swatches.maxX)")
            let title = try #require(view.textFramesForTesting()[SettingsWindowSection.panel.title], note)
            #expect(abs(title.minX - swatches.minX) <= 0.5 && abs(title.width - column) <= 0.5, "\(note): title \(title), swatches \(swatches)")
            if let scroller = view.legacyScrollerFrameForTesting {
                scrolled += 1
                #expect(swatches.maxX <= scroller.minX - 8, "\(note): \(swatches) beside the scroller \(scroller)")
            }
        }
        // The panel's page scrolls at 660 × 600: a legacy scroller takes its room there.
        #expect((scrolled > 0) == (scrollers == .legacy), "\(scrollers): \(scrolled)")
    }

    /// At every width the window allows, the column's right margin holds a legacy scroller with 8 pt of air or more
    /// (32 pt at the least; the scroller is 17 pt), so that the column never has to move for it.
    @Test func theRightMarginHoldsALegacyScroller() {
        let scroller = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
        for width in stride(from: SettingsWindowMetrics.minimumSize.width, through: SettingsWindowMetrics.maximumSize.width, by: 1) {
            let right = width - SettingsWindowMetrics.columnLeft(window: width) - SettingsWindowMetrics.contentWidth(window: width)
            #expect(right >= scroller + 8, "\(width): \(right) pt beside the column, the scroller \(scroller)")
        }
    }

    /// The column stands where it does whatever scrollers the Mac shows: overlay ones with a trackpad, legacy ones with a
    /// mouse or "Show scroll bars: Always", where the scroller takes 17 pt of the scroll view's clip while the page
    /// scrolls (a hosted CI runner, which has no trackpad, saw every control 8 pt left of the column wherever a page
    /// scrolled). Every section at 660, 820 and 1180, at its tallest, in English and the pseudo language: the same controls
    /// at the same frames with either, inside the column and under the title strip, the title over the column, and every
    /// control clear of a legacy scroller.
    @Test func theColumnStaysPutBesideALegacyScroller() throws {
        var scrolled: [String] = []
        for code in ["en", "pseudo"] {
            try inLanguage(code) {
                for section in SettingsWindowSection.allCases {
                    for width in Self.widths {
                        let size = CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height)
                        let (overlay, a) = window(section, size: size, language: code, scrollers: .overlay)
                        defer { a.close() }
                        let (legacy, b) = window(section, size: size, language: code, scrollers: .legacy)
                        defer { b.close() }
                        let note: Comment = "\(code) \(section) at \(width)"
                        #expect(overlay.paneScrollViewForTesting?.scrollerStyle == .overlay && legacy.paneScrollViewForTesting?.scrollerStyle == .legacy, note)
                        #expect(overlay.nav.paneScrolls == legacy.nav.paneScrolls, note)
                        let mouse = paneControls(legacy), trackpad = paneControls(overlay)
                        #expect(mouse.map(\.label) == trackpad.map(\.label), note)
                        for ((label, frame), (_, other)) in zip(mouse, trackpad) {
                            let moved = max(abs(frame.minX - other.minX), abs(frame.minY - other.minY), abs(frame.width - other.width), abs(frame.height - other.height))
                            #expect(moved <= 0.5, "\(note): \(label) \(frame) with a legacy scroller, \(other) with an overlay one")
                        }
                        expectInsideTheColumn(legacy, window: width, "\(code) \(section) at \(width), legacy")
                        let left = SettingsWindowMetrics.columnLeft(window: width), column = SettingsWindowMetrics.contentWidth(window: width)
                        for view in [overlay, legacy] {
                            let title = try #require(view.textFramesForTesting()[section.title], note)
                            #expect(abs(title.minX - left) <= 0.5 && abs(title.width - column) <= 0.5, "\(note): title \(title) over \(left)…\(left + column)")
                        }
                        if let scroller = legacy.legacyScrollerFrameForTesting {
                            scrolled.append("\(code) \(section) \(Int(width))")
                            #expect(legacy.nav.paneScrolls, note)
                            for (label, frame) in mouse {
                                #expect(frame.maxX <= scroller.minX - 8, "\(note): \(label) \(frame) beside the scroller \(scroller)")
                            }
                        }
                    }
                }
            }
        }
        print("Legacy scroller shown: \(scrolled.joined(separator: ", "))")
        // Appearance at 660 and 1180, Notch, Panel and Shortcuts at 660 scroll at 600 pt (their tallest), in both.
        for page in ["appearance 660", "appearance 1180", "notch 660", "panel 660", "shortcuts 660"] {
            #expect(scrolled.contains("en \(page)") && scrolled.contains("pseudo \(page)"), "\(page) no longer scrolls: a legacy scroller is not measured there")
        }
    }

    /// The review: the top fade dimmed the first caption at rest. It waits for the page to scroll, and is whole from
    /// `fade` points on.
    @Test func theTopFadeWaitsForTheScroll() {
        let fade = SettingsWindowMetrics.fade
        #expect(SettingsWindowMetrics.topFade(scrolledBy: 0) == 0)
        #expect(SettingsWindowMetrics.topFade(scrolledBy: -6) == 0)
        #expect(SettingsWindowMetrics.topFade(scrolledBy: 5) == 5)
        #expect(SettingsWindowMetrics.topFade(scrolledBy: 300) == fade)
    }

    /// The review: on a light look the slider's white thumb was lost on its pale track and its page. Drawn off screen on
    /// each featured theme's background at 2x, the thumb at rest has an edge at 3:1 or more from the unfilled track beside
    /// it and from the page above it (the contrast WCAG asks of a control's boundary), on the light themes and the dark.
    @Test func theThumbStandsOutFromItsTrack() throws {
        for theme in ThemeCatalog.featured {
            let (track, page) = try Self.thumbContrast(theme)
            print("Thumb \(theme.id) (\(theme.isDark ? "dark" : "light")): \(String(format: "%.2f", track)):1 on the track, \(String(format: "%.2f", page)):1 on the page")
            #expect(track >= 3 && page >= 3, "\(theme.id): \(track) on the track, \(page) on the page")
        }
    }

    /// A slider at its middle, 300 pt wide, on the theme's background at 2x. Along the track's middle line, the pixel across
    /// the thumb's right edge (its body, its edge, the shadow just outside) that differs most from the unfilled track 50 pt
    /// further on; down the thumb's middle line, the one across its top edge that differs most from the page above.
    static func thumbContrast(_ theme: TerminalPalette) throws -> (track: Double, page: Double) {
        let slider = GlassSlider(title: "t", value: 0.5, scale: SliderScale(0 ... 1, step: 0.01), defaultValue: 0.5, format: { "\($0)" }, set: { _, _ in })
        let root = slider.frame(width: 300).padding(20).background(Color(hex: theme.background)).environment(\.look, Look(theme: theme))
        let host = NSHostingView(rootView: root)
        host.frame = CGRect(x: 0, y: 0, width: 340, height: GlassSlider.height + 40)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 680, pixelsHigh: Int(host.frame.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                                                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = host.frame.size
        host.cacheDisplay(in: host.bounds, to: rep)
        if let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty {
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("thumb-\(theme.id).png"))
        }
        /// From the picture's top left, in points.
        func luminance(_ x: CGFloat, _ y: CGFloat) -> Double {
            let color = rep.colorAt(x: Int(x * 2), y: Int(y * 2))?.usingColorSpace(.sRGB) ?? .black
            func channel(_ v: CGFloat) -> Double { v <= 0.04045 ? Double(v) / 12.92 : pow((Double(v) + 0.055) / 1.055, 2.4) }
            return 0.2126 * channel(color.redComponent) + 0.7152 * channel(color.greenComponent) + 0.0722 * channel(color.blueComponent)
        }
        // The thumb's middle is at 20 + 13 + 0.5 × (300 − 26) = 170; at rest it is 26 × 17.
        let middle = 20 + GlassSlider.height / 2
        let track = luminance(230, middle), page = luminance(170, middle - 15)
        let acrossTheTrack = stride(from: CGFloat(176), through: 190, by: 0.5).map { contrast(track, luminance($0, middle)) }.max() ?? 1
        let acrossThePage = stride(from: middle - 13, through: middle - 3, by: 0.5).map { contrast(page, luminance(170, $0)) }.max() ?? 1
        return (acrossTheTrack, acrossThePage)
    }

    static func luminance(_ hex: UInt32) -> Double {
        func channel(_ v: UInt32) -> Double {
            let c = Double(v & 0xFF) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(hex >> 16) + 0.7152 * channel(hex >> 8) + 0.0722 * channel(hex)
    }

    static func contrast(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

    /// CIE76 distance in Lab between two sRGB colours.
    static func deltaE(_ a: UInt32, _ b: UInt32) -> CGFloat {
        func lab(_ hex: UInt32) -> (Double, Double, Double) {
            func lin(_ v: UInt32) -> Double {
                let c = Double(v & 0xFF) / 255
                return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            let r = lin(hex >> 16), g = lin(hex >> 8), b = lin(hex)
            let x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, y = 0.2126 * r + 0.7152 * g + 0.0722 * b, z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
            func f(_ t: Double) -> Double { t > 0.008856 ? pow(t, 1.0 / 3) : 7.787 * t + 16.0 / 116 }
            return (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))
        }
        let p = lab(a), q = lab(b)
        return CGFloat(((p.0 - q.0) * (p.0 - q.0) + (p.1 - q.1) * (p.1 - q.1) + (p.2 - q.2) * (p.2 - q.2)).squareRoot())
    }

    // MARK: pictures

    /// With `ZEMBIL_SETTINGS_PICTURES=<folder>`: Panel, Shortcuts and General in the window at 820 × 600, English dark
    /// (Wombat) and light (Gün), Turkish dark and light, German and Russian dark, each on a made-up desktop with the
    /// window's corners and shadow, as `<lang>-<dark|light>-<section>.png`; and English at the minimum (660 × 460) and wide
    /// (1100 × 720). Off screen at 2x; the window's blur draws nothing there, the theme's wash does.
    @Test func pictures() throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty else { return }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        var jobs: [(name: String, code: String, theme: String, section: SettingsWindowSection, size: CGSize, tallest: Bool)] = []
        for section in [SettingsWindowSection.panel, .shortcuts, .general] {
            for (code, theme) in [("en", "wombat"), ("en", "gun"), ("tr", "wombat"), ("tr", "gun"), ("de", "wombat"), ("ru", "wombat")] {
                jobs.append(("\(code)-\(theme == "gun" ? "light" : "dark")-\(section.rawValue)", code, theme, section, SettingsWindowMetrics.defaultSize, true))
            }
            jobs.append(("en-dark-minimum-\(section.rawValue)", "en", "wombat", section, SettingsWindowMetrics.minimumSize, true))
            jobs.append(("en-light-wide-\(section.rawValue)", "en", "gun", section, CGSize(width: 1100, height: 720), true))
        }
        // The calm states: the key wholly ours, the login item on, the language as it runs.
        for section in [SettingsWindowSection.shortcuts, .general] {
            jobs.append(("en-dark-calm-\(section.rawValue)", "en", "wombat", section, SettingsWindowMetrics.defaultSize, false))
        }
        for job in jobs {
            try inLanguage(job.code) {
                let calm = Tallest(status: HotKeyStatus(), login: MemoryLoginItemService(status: .enabled),
                                   language: LanguagePreference(store: MemoryLanguageStore(system: [job.code]), running: job.code))
                let (view, holder) = window(job.section, size: job.size, language: job.code, theme: job.theme, tallest: job.tallest ? Tallest() : calm)
                defer { holder.close() }
                let picture = try Self.render(view, dark: ThemeCatalog.palette(job.theme).isDark)
                try #require(picture.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: folder).appendingPathComponent(job.name + ".png"))
            }
        }
    }

    /// The window's content with its title bar's buttons, on a made-up desktop with the corners and the shadow the window
    /// server would give it (as `settings-demo --window-pictures` draws them).
    static func render(_ view: SettingsWindowView, dark: Bool) throws -> NSBitmapImageRep {
        let size = view.frame.size
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view)
        defer { controller.window.close() }
        controller.window.setContentSize(size)
        let frame = controller.window.contentView?.superview ?? view
        for _ in 0 ..< 6 {
            frame.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        func bitmap(_ size: CGSize) throws -> NSBitmapImageRep {
            let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                                    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            rep.size = size
            return rep
        }
        let shot = try bitmap(frame.bounds.size)
        frame.cacheDisplay(in: frame.bounds, to: shot)
        let margin: CGFloat = 36
        let out = try bitmap(CGSize(width: shot.size.width + 2 * margin, height: shot.size.height + 2 * margin))
        let context = try #require(NSGraphicsContext(bitmapImageRep: out))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        let colors = dark ? [NSColor(red: 0.10, green: 0.18, blue: 0.32, alpha: 1), NSColor(red: 0.36, green: 0.22, blue: 0.36, alpha: 1), NSColor(red: 0.62, green: 0.40, blue: 0.34, alpha: 1)]
            : [NSColor(red: 0.74, green: 0.84, blue: 0.95, alpha: 1), NSColor(red: 0.93, green: 0.86, blue: 0.90, alpha: 1), NSColor(red: 0.98, green: 0.90, blue: 0.80, alpha: 1)]
        NSGradient(colors: colors)?.draw(in: CGRect(origin: .zero, size: out.size), angle: -35)
        let rect = CGRect(x: margin, y: margin, width: shot.size.width, height: shot.size.height)
        let shape = NSBezierPath(roundedRect: rect, xRadius: 16, yRadius: 16)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = .black.withAlphaComponent(dark ? 0.55 : 0.3)
        shadow.shadowBlurRadius = 24
        shadow.shadowOffset = CGSize(width: 0, height: -10)
        shadow.set()
        NSColor.black.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        shot.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.withAlphaComponent(dark ? 0.16 : 0.5).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        return out
    }
}

/// The app's own shortcut list (`AppController.shortcuts` in TerminalPreview: twelve lines, its words in the app's
/// catalog), in a language, read from the catalogs in the sources: SettingsKit's tests cannot link the app. The pseudo
/// language lengthens English's as `PseudoLanguage` does.
enum AppShortcuts {
    static let lines: [(String, [[String]])] = [
        ("Open a new tab", [["⌘", "T"]]),
        ("Close pane, then tab", [["⌘", "W"]]),
        ("Go to tab", [["⌘", "1 – 9"]]),
        ("Next, previous tab", [["⌃", "⇥"], ["⌃", "⇧", "⇥"]]),
        ("Split right, split down", [["⌘", "D"], ["⇧", "⌘", "D"]]),
        ("Next, previous pane", [["⌘", "]"], ["⌘", "["]]),
        ("Go to the pane beside", [["⌥", "⌘", "← ↑ ↓ →"]]),
        ("Resize pane", [["⌃", "⌘", "← ↑ ↓ →"]]),
        ("Zoom pane, restore", [["⇧", "⌘", "↩"]]),
        ("Equalize panes", [["⌃", "⌘", "="]]),
        ("Agents", [["⇧", "⌘", "A"]]),
        ("Open settings", [["⌘", ","]]),
    ]

    nonisolated(unsafe) private static var catalogs: [[String: Any]]?

    private static func strings() -> [[String: Any]] {
        if let catalogs { return catalogs }
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources")
        let found = ["TerminalPreview", "AgentPanelKit"].compactMap { module -> [String: Any]? in
            let url = sources.appendingPathComponent(module).appendingPathComponent("Resources/Localizable.xcstrings")
            guard let data = try? Data(contentsOf: url), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
            return json["strings"] as? [String: Any]
        }
        catalogs = found
        return found
    }

    static func word(_ english: String, _ code: String) -> String {
        if code == "pseudo" { return PseudoLanguage.longer(english) }
        for catalog in strings() {
            guard let entry = catalog[english] as? [String: Any] else { continue }
            let unit = ((entry["localizations"] as? [String: Any])?[code] as? [String: Any])?["stringUnit"] as? [String: Any]
            return unit?["value"] as? String ?? english
        }
        return english
    }

    static func list(_ code: String) -> [ShortcutInfo] {
        lines.map { ShortcutInfo(word($0.0, code), $0.1) }
    }
}
