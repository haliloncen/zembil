import AppKit
import Foundation
import LocaleKit
import Testing
@testable import SmartKit

/// Hints on hover: when the tip shows, where it stands, what it says, and how the setting is stored.
@MainActor
@Suite("Hints on hover: rules")
struct HintRulesTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    func day(_ d: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    @Test func fiveTimesThenOnceADayUntilOpened() {
        var ledger = HintTipLedger()
        for _ in 0 ..< HintTipLedger.firstTimes {
            #expect(ledger.allows(.folder, now: day(18, 9), calendar: calendar))
            ledger.read(.folder, at: day(18, 9))
        }
        // The sixth the same day: no. Other kinds are counted on their own.
        #expect(!ledger.allows(.folder, now: day(18, 23), calendar: calendar))
        #expect(ledger.allows(.file, now: day(18, 23), calendar: calendar))
        // The next day once, then not again that day.
        #expect(ledger.allows(.folder, now: day(19, 0), calendar: calendar))
        ledger.read(.folder, at: day(19, 0))
        #expect(!ledger.allows(.folder, now: day(19, 20), calendar: calendar))
        #expect(ledger.allows(.folder, now: day(20, 8), calendar: calendar))
        // Opened with ⌘-click once: that kind is known, its tip never shows again; others still do.
        ledger.open(.folder)
        #expect(!ledger.allows(.folder, now: day(25, 8), calendar: calendar))
        #expect(ledger.allows(.link, now: day(25, 8), calendar: calendar))
    }

    @Test func theLedgerIsStoredAndReadBack() throws {
        let suite = "works.halil.terminal.tests.hints-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let book = HintTipBook.stored(in: defaults)
        book.now = { day(18, 9) }
        book.read(.file)
        book.read(.file)
        book.open(.link)
        let again = HintTipBook.stored(in: defaults)
        #expect(again.ledger == book.ledger)
        #expect(again.ledger.seen == ["file": 2] && again.ledger.opened == ["link"])
        // Damaged: a fresh ledger, nothing breaks.
        defaults.set(Data("nonsense".utf8), forKey: HintTipBook.defaultsKey)
        #expect(HintTipBook.stored(in: defaults).ledger == HintTipLedger())
    }

    /// The tip stands near the pointer, under the target (above it on the last rows), never over the target's text and
    /// never out of the pane.
    @Test func theTipNeverCoversTheTarget() {
        let bounds = NSRect(x: 0, y: 0, width: 600, height: 400)
        let row: CGFloat = 19
        for (targetRows, x) in [([10], 40.0), ([10, 9], 300.0), ([0], 500.0), ([20], 580.0), ([1, 0], 20.0)] as [([Int], CGFloat)] {
            let rects = targetRows.map { NSRect(x: x, y: CGFloat($0) * row, width: 90, height: row) }
            let pointer = NSPoint(x: x + 20, y: rects[0].midY)
            let tip = HintPlacement.tip(width: 260, height: 24, pointer: pointer, target: rects, in: bounds)
            #expect(bounds.insetBy(dx: 7.5, dy: -0.5).contains(tip), "\(targetRows) \(tip)")
            #expect(!rects.contains { $0.intersects(tip) }, "\(targetRows) \(tip)")
            // Beside the arrow's tip, not under it, while the pane has room on the right.
            if pointer.x + 12 + 260 <= bounds.width - 8 { #expect(tip.minX >= pointer.x + 11) }
        }
        // A pane narrower than the tip: the tip gets as narrow as the pane.
        let narrow = HintPlacement.tip(width: 400, height: 24, pointer: NSPoint(x: 30, y: 100), target: [NSRect(x: 10, y: 95, width: 60, height: 19)],
                                       in: NSRect(x: 0, y: 0, width: 200, height: 200))
        #expect(narrow.width <= 184 && narrow.minX >= 8)
    }

    /// The tip and the ⌘ chip promise what the click does (`SmartRouter.outcome`): a compiled binary and an Xcode project,
    /// common in build logs, are only shown in Finder, so their tip is the Finder one, not the file's or the folder's. The
    /// click reports the kind it answered, and only that kind's tip is retired: after ⌘-clicking a binary, the file and
    /// folder tips still come.
    @Test func theTipSaysWhatTheClickDoes() throws {
        let things = try Things()
        let project = things.root.appending(path: "App.xcodeproj", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try Data("// !$*UTF8*$!\n{}".utf8).write(to: project.appending(path: "project.pbxproj"))
        let presenter = FakePresenter()
        let router = SmartRouter(opener: RecordingOpener())
        router.folderAction = .card // written for the card; Finder: FolderActionTests
        router.presenter = presenter
        var did: [String] = []
        router.onAction = { did.append($0) }
        let view = SmartTerminalView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
        view.router = router
        let cases: [(name: String, folder: Bool, kind: HintKind, action: String, chip: String)] = [
            ("ikili", false, .app, "reveal", SmartKitStrings.showInFinderHint),
            ("App.xcodeproj", true, .app, "reveal", SmartKitStrings.showInFinderHint),
            ("Uygulama.app", true, .app, "reveal", SmartKitStrings.showInFinderHint),
            ("Klasör", true, .folder, "card", SmartKitStrings.folderPreview),
            ("betik.sh", false, .file, "card", SmartKitStrings.preview),
            ("a.swift", false, .file, "card", SmartKitStrings.preview),
            ("ikon.svg", false, .file, "card", SmartKitStrings.preview),
            ("resim.png", false, .picture, "preview-app", SmartKitStrings.openInPreviewHint),
            ("belge.pdf", false, .picture, "preview-app", SmartKitStrings.openInPreviewHint),
        ]
        for c in cases {
            let found = SmartFound(kind: .path(FoundPath(path: things.path(c.name), isFolder: c.folder, line: nil, column: nil, spans: [])), spans: [])
            #expect(HintKind(found, folders: .card, remote: false) == c.kind, "\(c.name)")
            #expect(view.chipContent(for: found).hint == c.chip, "\(c.name)")
            presenter.isShowingCard = false
            did = []
            let opened = router.activate(found, target: try #require(view.target(for: found)), in: view, rect: .zero)
            #expect(opened == c.kind, "\(c.name)")
            #expect(did.count == 1 && did[0].hasPrefix(c.action + " "), "\(c.name): \(did)")
        }
        LanguageScope.$code.withValue("en") {
            #expect(view.tipText(HintKind(SmartFound(kind: .path(FoundPath(path: things.path("ikili"), isFolder: false, line: nil, column: nil, spans: [])), spans: []),
                                          folders: .card, remote: false))
                == "⌘-click to show in Finder")
        }
        let link = SmartFound(kind: .web("https://example.com/a"), spans: [])
        let linkTarget = try #require(view.target(for: link))
        #expect(HintKind(link, folders: .card, remote: false) == .link && router.activate(link, target: linkTarget, in: view, rect: .zero) == .link)
        // Nothing opened (no card to show it in): no kind is retired.
        router.presenter = nil
        let folder = SmartFound(kind: .path(FoundPath(path: things.path("Klasör"), isFolder: true, line: nil, column: nil, spans: [])), spans: [])
        let folderTarget = try #require(view.target(for: folder))
        #expect(router.activate(folder, target: folderTarget, in: view, rect: .zero) == nil)
        // A binary ⌘-clicked: only the Finder tip retires.
        var ledger = HintTipLedger()
        ledger.open(.app)
        #expect(!ledger.allows(.app, now: day(18, 9), calendar: calendar))
        #expect(ledger.allows(.file, now: day(18, 9), calendar: calendar) && ledger.allows(.folder, now: day(18, 9), calendar: calendar))
    }

    /// First on the target's last row after its text, as the ⌘ chip: the rows above and below stay free. Under or above
    /// the target only when that row has no room, or when the tip would touch another row of the target.
    @Test func theTipStandsOnTheTargetsRowWhenThereIsRoom() {
        let bounds = NSRect(x: 0, y: 0, width: 600, height: 400)
        let row: CGFloat = 19
        func rect(_ r: Int, _ x: CGFloat, _ w: CGFloat = 90) -> NSRect { NSRect(x: x, y: CGFloat(r) * row, width: w, height: row) }
        // Room after the text: on the row, 14 pt after the text's end, not over the rows above or below more than the
        // ⌘ chip is (24 pt on a 19 pt row).
        let target = [rect(10, 40)]
        let onRow = HintPlacement.tip(width: 200, height: 24, pointer: NSPoint(x: 60, y: target[0].midY), target: target, rowEnd: 300, in: bounds)
        #expect(onRow.minX == 314 && abs(onRow.midY - target[0].midY) <= 1, "\(onRow)")
        #expect(!target[0].intersects(onRow))
        // No room after the text: under the target, as before.
        let full = HintPlacement.tip(width: 200, height: 24, pointer: NSPoint(x: 60, y: target[0].midY), target: target, rowEnd: 420, in: bounds)
        #expect(full.maxY <= target[0].minY && full.minX >= 72, "\(full)")
        // A path over two rows whose first row reaches past the second row's text: on the second row the tip would touch
        // the first, so it goes under.
        let broken = [rect(11, 300, 280), rect(10, 0, 60)]
        let under = HintPlacement.tip(width: 200, height: 24, pointer: NSPoint(x: 20, y: broken[1].midY), target: broken, rowEnd: 120, in: bounds)
        #expect(!broken.contains { $0.intersects(under) }, "\(under)")
        #expect(under.maxY <= broken[1].minY)
        // Never out of the pane, never over the target, whatever the text's end.
        for end in stride(from: 0.0, through: 600, by: 37) {
            let tip = HintPlacement.tip(width: 180, height: 24, pointer: NSPoint(x: 50, y: target[0].midY), target: target, rowEnd: max(130, end), in: bounds)
            #expect(bounds.insetBy(dx: 7.5, dy: -0.5).contains(tip) && !target[0].intersects(tip), "\(end) \(tip)")
        }
    }

    @Test func theWordsPerKind() {
        let router = SmartRouter(opener: RecordingOpener())
        let view = SmartTerminalView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
        view.router = router
        // With an editor ⌘O can reach, the file's tip says so; without one it does not promise it.
        #expect(router.canHandOff)
        #expect(view.tipText(.file) == SmartKitStrings.tipFileAndEditor)
        router.editorID = "none"
        let without = SmartRouter(opener: RecordingOpener(apps: [:]))
        view.router = without
        #expect(!without.canHandOff && view.tipText(.file) == SmartKitStrings.tipFile)
        LanguageScope.$code.withValue("en") {
            #expect(view.tipText(.folder) == "⌘-click to look inside")
            #expect(view.tipText(.picture) == "⌘-click to open in Preview")
            #expect(view.tipText(.link) == "⌘-click to open")
            #expect(view.tipText(.app) == "⌘-click to show in Finder")
            #expect(SmartKitStrings.tipFileAndEditor == "⌘-click to preview · ⌘O opens in your editor")
            #expect(SmartHoverHints.allCases.map(\.label) == ["Off", "Underline only", "Underline and tip"])
        }
        LanguageScope.$code.withValue("tr") {
            #expect(view.tipText(.folder) == "İçine bakmak için ⌘ ile tıkla")
            #expect(view.tipText(.link) == "Açmak için ⌘ ile tıkla")
            #expect(SmartKitStrings.tipFileAndEditor == "Önizlemek için ⌘ ile tıkla · ⌘O editöründe açar")
            #expect(SmartKitStrings.hintsTitle == "Üzerine gelince")
            #expect(SmartHoverHints.allCases.map(\.label) == ["Kapalı", "Yalnız alt çizgi", "Alt çizgi ve ipucu"])
        }
    }

    @Test func theSettingReadsOldFiles() throws {
        #expect(SmartSettings().hints == .underlineAndTip)
        let old = try JSONDecoder().decode(SmartSettings.self, from: Data(#"{"enabled": false, "editorID": "dev.zed.Zed"}"#.utf8))
        #expect(old == SmartSettings(enabled: false, editorID: "dev.zed.Zed", hints: .underlineAndTip))
        let unknown = try JSONDecoder().decode(SmartSettings.self, from: Data(#"{"hints": "sparkles"}"#.utf8))
        #expect(unknown.hints == .underlineAndTip)
        let off = SmartSettings(hints: .off)
        #expect(try JSONDecoder().decode(SmartSettings.self, from: JSONEncoder().encode(off)) == off)
    }

    /// The underline is the accent, quieter than the mark's solid line, stronger with Increase Contrast, dashed.
    @Test func theUnderlineIsQuiet() {
        for theme in [SmartTheme.dark, .light] {
            var alpha: CGFloat = 0
            HintLineView.stroke(theme, strong: false).getRed(nil, green: nil, blue: nil, alpha: &alpha)
            #expect(alpha >= 0.5 && alpha <= 0.65)
            HintLineView.stroke(theme, strong: true).getRed(nil, green: nil, blue: nil, alpha: &alpha)
            #expect(alpha >= 0.85)
        }
        let line = HintLineView(frame: NSRect(x: 0, y: 0, width: 200, height: 40))
        line.show([NSRect(x: 10, y: 10, width: 80, height: 19)])
        let layer = line.layer?.sublayers?.first as? CAShapeLayer
        #expect(layer?.lineDashPattern == [3, 2.5])
        line.clear()
        #expect(line.layer?.sublayers == nil && line.frames.isEmpty)
    }
}
