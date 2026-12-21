import AppKit
import LocaleKit
import SmartKit
import Testing
@testable import SmartCardKit

/// Every kind of file the card shows, made fresh in a rig's folder.
@MainActor
enum CardSamples {
    static func pdf() -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 200, height: 280)
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        context.beginPDFPage(nil)
        context.endPDFPage()
        context.closePDF()
        return data as Data
    }

    /// One long name per kind: the narrow header has to cut it, never a button.
    static func all(_ r: Rig) throws -> [(kind: CardKind, url: URL)] {
        let s = r.scratch, long = "sunucu-yapilandirmasi-ve-gecis-notlari"
        let package = s.url.appendingPathComponent("\(long).rtfd", isDirectory: true)
        try FileManager.default.createDirectory(at: package, withIntermediateDirectories: true)
        s.put("\(long).rtfd/TXT.rtf", #"{\rtf1 satir}"#)
        let folder = s.url.appendingPathComponent("\(long)-klasoru", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let big = s.put("\(long).log", String(repeating: "2026-12-21 istek geldi, yanit verildi\n", count: TextFile.editLimit / 38 + 2))
        let clip = s.put("\(long).mp4", try Data(contentsOf: Rig.fixture("silent.mp4")))
        let sound = s.put("\(long).m4a", try Data(contentsOf: Rig.fixture("silent.m4a")))
        return [
            (.code, s.put("\(long).ts", "const a = 1\nconst b = 2\n")),
            (.bigText, big),
            (.markdown, s.put("\(long).md", "# Notlar\n\nbir\n")),
            (.table, s.put("\(long).csv", "ad,fiyat\nbir,1\n")),
            (.page, s.put("\(long).html", "<title>Notlar</title><p>bir\n")),
            (.image, try r.picture("\(long).png", 80, 40)),
            (.pdf, s.put("\(long).pdf", pdf())),
            (.folder, folder),
            (.package, package),
            (.media, clip),
            (.media, sound),
            (.other, s.put("\(long).bin", Data([0, 1, 2, 3, 0, 255]))),
        ]
    }
}

extension Rig {
    static func fixture(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/\(name)")
    }

    var optionCommandR: NSEvent { key("r", code: 15, [.command, .option]) }

    /// The names of the header's buttons, left to right.
    var buttons: [String] {
        card.header.actions.map { ($0 as? PillButton)?.name ?? ($0 as? IconButton)?.name ?? ($0 as? SegmentPill)?.name ?? "?" }
    }
}

/// "Every file that can be previewed should have a Show in Finder option" (the owner, 2026-12-21).
@MainActor
@Suite("Smart card: Show in Finder everywhere", .serialized)
struct FinderEverywhereTests {
    @Test func everyKindHasTheButton() async throws {
        let r = Rig()
        var acted: [String] = []
        r.presenter.onAction = { acted.append("\($0.rawValue) \($1.url.lastPathComponent)") }
        for (kind, url) in try CardSamples.all(r) {
            await r.open(url)
            #expect(r.presenter.facts?.kind == kind, "\(url.lastPathComponent): \(r.presenter.describe)")
            #expect(r.buttons.contains("finder"), "\(kind): \(r.buttons)")
            #expect(r.buttons.last == "close", "\(kind): \(r.buttons)")
            acted = []
            #expect(r.presenter.press("finder"), "\(kind)")
            #expect(acted == ["revealInFinder \(url.lastPathComponent)"], "\(kind)")
            #expect(r.presenter.isCardOpen)
        }
    }

    @Test func theShortcutWorksInEveryCardAndInTheList() async throws {
        let r = Rig()
        var acted: [String] = []
        r.presenter.onAction = { acted.append("\($0.rawValue) \($1.url.lastPathComponent)") }
        for (kind, url) in try CardSamples.all(r) {
            await r.open(url)
            // Without the keys it is the program's, as every key.
            #expect(!r.presenter.handle(key: r.optionCommandR), "\(kind)")
            r.click(r.onCard(80, 25))
            acted = []
            #expect(r.presenter.handle(key: r.optionCommandR), "\(kind)")
            #expect(acted == ["revealInFinder \(url.lastPathComponent)"], "\(kind)")
            #expect(r.presenter.isCardOpen, "\(kind)")
        }
        r.presenter.close()
        let other = r.scratch.put("README.md", "# x\n")
        r.presenter.showList(targets: [r.target, SmartTarget(url: other, sourcePaneID: "p1")])
        _ = r.presenter.handle(key: r.key("\u{F701}", code: 125))
        acted = []
        #expect(r.presenter.handle(key: r.optionCommandR))
        #expect(acted == ["revealInFinder README.md"])
        #expect(r.presenter.isListOpen)
    }

    @Test func whileEditingItChangesNothingAboutTheEdits() async throws {
        let r = Rig()
        var acted: [SmartCardAction] = []
        r.presenter.onAction = { a, _ in acted.append(a) }
        await r.edit()
        #expect(r.buttons.contains("finder"), "\(r.buttons)")
        r.type("XY")
        let typed = try #require(r.presenter.codeView?.string)
        #expect(r.presenter.handle(key: r.optionCommandR))
        #expect(acted == [.revealInFinder])
        #expect(r.presenter.isEditing && r.presenter.isShowingUnsaved)
        #expect(r.presenter.codeView?.string == typed)
        #expect(r.window.firstResponder === r.code)
    }

    /// At the narrowest card the rule makes (380 pt), in every language, for every kind, reading, editing and in Source:
    /// no button over another one, over the name or over the edge.
    @Test func theHeaderFitsTheNarrowestCardInEveryLanguage() async throws {
        let r = Rig()
        // The words really change with the language here.
        #expect(Set(AppLanguages.codes.map { code in LanguageScope.$code.withValue(code) { Strings.edit } }).count > 12)
        for (kind, url) in try CardSamples.all(r) {
            await r.open(url, line: kind == .code ? 2 : nil)
            check(r, "\(kind)")
            if kind.hasSource {
                #expect(r.presenter.press("source"))
                await r.until { r.presenter.codeView?.string.isEmpty == false }
                check(r, "\(kind) in Source")
            }
            if kind.isText {
                #expect(r.presenter.press("edit"))
                await r.until { r.presenter.isEditing }
                r.code.insertText("x", replacementRange: NSRange(location: 0, length: 0))
                #expect(r.presenter.isShowingUnsaved)
                check(r, "\(kind) while editing")
                r.presenter.discardAndClose()
            }
        }
    }

    /// Where there is room the buttons keep their words; pulled narrow they turn into symbols one by one, the last first,
    /// and the words come back.
    @Test func wordsBeforeSymbols() async throws {
        let r = Rig()
        await r.open(r.scratch.put("BENIOKU.md", "# Notlar\n"))
        let header = r.card.header
        func short(at width: CGFloat) -> [String] {
            r.card.setFrameSize(NSSize(width: width, height: 400))
            r.card.layoutSubtreeIfNeeded()
            header.layoutSubtreeIfNeeded()
            return header.actions.compactMap { v in (v as? any Shortening)?.isShort == true ? (v as? PillButton)?.name ?? "mode" : nil }
        }
        #expect(short(at: 660).isEmpty)
        var seen: [[String]] = []
        for width in stride(from: 660, through: 360, by: -4) {
            let now = short(at: CGFloat(width))
            if seen.last != now { seen.append(now) }
        }
        #expect(seen.first == [] && seen.dropFirst().first == ["editor"], "\(seen)")
        for (a, b) in zip(seen, seen.dropFirst()) { #expect(Set(a).isSubset(of: b), "\(seen)") }
        #expect(short(at: 660).isEmpty)
        // As symbols the two halves still say their words, to the pointer and to VoiceOver.
        let seg = try #require(header.actions.compactMap { $0 as? SegmentPill }.first)
        seg.isShort = true
        seg.setFrameSize(seg.intrinsicContentSize)
        #expect(seg.view(seg, stringForToolTip: 0, point: NSPoint(x: 10, y: 14), userData: nil) == Strings.view)
        #expect(seg.view(seg, stringForToolTip: 0, point: NSPoint(x: 50, y: 14), userData: nil) == Strings.source)
        let halves = try #require(seg.accessibilityChildren() as? [NSAccessibilityElement])
        #expect(halves.map { $0.accessibilityLabel() } == [Strings.view, Strings.source])
        #expect(halves[1].accessibilityPerformPress())
        #expect(seg.selected == 1)
    }

    func check(_ r: Rig, _ what: String) {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                r.presenter.refreshStyle()
                r.card.setFrameSize(NSSize(width: SmartCardPresenter.narrowest, height: r.card.frame.height))
                r.card.layoutSubtreeIfNeeded()
                r.card.header.layoutSubtreeIfNeeded()
                let header = r.card.header
                let frames = header.actions.map(\.frame)
                for (a, b) in zip(frames, frames.dropFirst()) { #expect(a.maxX <= b.minX, "\(what), \(code): \(r.buttons) \(frames)") }
                #expect((frames.last?.maxX ?? 0) <= header.bounds.maxX - 8, "\(what), \(code): \(frames)")
                #expect(header.name.frame.maxX <= (frames.first?.minX ?? .infinity), "\(what), \(code): the name \(header.name.frame) under \(frames)")
                #expect(header.name.frame.width >= 40, "\(what), \(code): \(header.name.frame)")
                for a in header.actions {
                    // Nothing is cut: every button has the width it asks for, in words or as its symbol.
                    #expect(a.frame.width == a.intrinsicContentSize.width, "\(what), \(code): \(a)")
                    guard let b = a as? PillButton else { continue }
                    #expect(b.accessibilityLabel() == b.title)
                    #expect(b.isShort ? b.toolTip?.hasPrefix(b.title) == true && b.symbol != nil : b.frame.width > 28, "\(what), \(code): \(b.name)")
                }
            }
        }
    }
}
