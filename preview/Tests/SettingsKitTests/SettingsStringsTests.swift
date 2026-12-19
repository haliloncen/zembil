import AppKit
import Foundation
import LocaleKit
import Testing
@testable import SettingsKit

private let package = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// The words of the settings (docs/v2/i18n.md): every one in the catalog with English and Turkish, English that reads as
/// English, numbers in the language's own way, and room for languages longer than English.
@MainActor @Suite struct SettingsStringsTests {
    private static let catalog: [String: [String: Any]] = {
        let url = package.appendingPathComponent("Sources/SettingsKit/Resources/Localizable.xcstrings")
        let root = (try? JSONSerialization.jsonObject(with: Data(contentsOf: url))) as? [String: Any]
        return root?["strings"] as? [String: [String: Any]] ?? [:]
    }()

    /// The keys the code asks for: interpolations become %lld for whole numbers, %@ for the rest.
    private static func keysInTheCode() throws -> [String] {
        let source = try String(contentsOf: package.appendingPathComponent("Sources/SettingsKit/SettingsKitStrings.swift"), encoding: .utf8)
        let regex = try NSRegularExpression(pattern: #"String\(localized: "((?:[^"\\]|\\.)*)", bundle: bundle"#)
        return regex.matches(in: source, range: NSRange(source.startIndex..., in: source)).compactMap { Range($0.range(at: 1), in: source).map { String(source[$0]) } }
            .map { $0.replacingOccurrences(of: #"\\\((count|columns|rows|code)\)"#, with: "%lld", options: .regularExpression)
                .replacingOccurrences(of: #"\\\(\w+\)"#, with: "%@", options: .regularExpression)
                .replacingOccurrences(of: #"\""#, with: "\"") }
    }

    @Test func everyKeyInTheCodeIsInTheCatalogAndNoOtherOne() throws {
        let keys = try Self.keysInTheCode()
        #expect(keys.count >= 130)
        #expect(Set(keys) == Set(Self.catalog.keys), "only in the code: \(Set(keys).subtracting(Self.catalog.keys)); only in the catalog: \(Set(Self.catalog.keys).subtracting(keys))")
        for (key, entry) in Self.catalog {
            #expect((entry["comment"] as? String ?? "").count > 10, "\(key)")
            let localizations = entry["localizations"] as? [String: Any] ?? [:]
            #expect(localizations["en"] != nil && localizations["tr"] != nil, "\(key)")
        }
    }

    /// No Turkish is left in the source text, and no Turkish letter in the English.
    @Test func theSourceIsEnglish() {
        for (key, entry) in Self.catalog {
            #expect(!key.contains { "çğıöşüÇĞİÖŞÜ".contains($0) }, "\(key)")
            let en = ((entry["localizations"] as? [String: Any])?["en"] as? [String: Any]).flatMap { ($0["stringUnit"] as? [String: Any])?["value"] as? String }
            if let en { #expect(en == key, "\(key): English differs from its key") }
        }
    }

    @Test(.english) func englishWordsAndNumbers() {
        #expect(SettingsWindowSection.allCases.prefix(4).map(\.title) == ["Appearance", "Panel", "Shortcuts", "Notch"])
        #expect(Readout.plain(1.4, decimals: 2) == "1.40")
        #expect(Readout.percent(79.6) == "80%")
        #expect(Readout.seconds(5) == "5 sec")
        #expect(Readout.seconds(0, zero: SettingsKitStrings.off) == "Off")
        #expect(Readout.contrast(6.98) == "6.9:1")
        #expect(Readout.decimalMark == ".")
        #expect(SettingsKitStrings.applied(1) == "1 setting applied." && SettingsKitStrings.applied(3) == "3 settings applied.")
        #expect(SettingsKitStrings.grid(columns: 120, rows: 1) == "120 columns × 1 row")
        #expect(SettingsKitStrings.skipped(1) == "Skipped 1 unknown setting.")
        #expect(SettingsKitStrings.choiceMissing(SettingsKitStrings.tabTitle, "x") == "“x” isn’t a choice for Tab title in this version; it stays the same.")
        #expect(SettingsTransfer.suggestedName(on: Date(timeIntervalSince1970: 1_797_000_000)).hasPrefix("Zembil Settings 2026-"))
        #expect(SettingsTransfer.Failure.tooLarge.message == "The file is larger than 1 MB, so it can’t be a Zembil settings file.")
        #expect(SettingsTransfer.Failure.damaged(SettingsTransfer.Failure.inSentence(SettingsKitStrings.fileFontSize)).message
            == "The file is damaged: couldn’t read font size.")
        #expect(SettingsContext.defaultShortcuts.first?.title == "New Tab")
    }

    @Test(.turkish) func turkishWordsAndNumbers() {
        #expect(SettingsWindowSection.allCases.prefix(4).map(\.title) == ["Görünüm", "Panel", "Kısayol", "Çentik"])
        #expect(SettingsKitStrings.applied(1) == "1 ayar uygulandı." && SettingsKitStrings.applied(3) == "3 ayar uygulandı.")
        #expect(SettingsKitStrings.grid(columns: 120, rows: 40) == "120 sütun × 40 satır")
        #expect(SettingsKitStrings.choiceMissing(SettingsKitStrings.tabTitle, "x") == "Sekme başlığı için “x” bu sürümde yok; aynı kaldı.")
        #expect(SettingsKitStrings.moreChanges(2) == "ve 2 ayar daha")
        #expect(SettingsTransfer.Failure.tooLarge.message == "Dosya 1 MB'tan büyük; bir Zembil ayar dosyası olamaz.")
        #expect(SettingsTransfer.Failure.damaged(SettingsTransfer.Failure.inSentence("Sekme başlığı")).message == "Dosya bozuk: sekme başlığı okunamadı.")
        #expect(SettingsContext.defaultShortcuts.map(\.title) == ["Yeni sekme", "Sekmeyi kapat", "Sekmeye git", "Sonraki, önceki sekme", "Sağa böl, aşağı böl",
                                                                  "Bölmeler arasında geç", "Ayarlar"])
        #expect(Readout.decimalMark == ",")
    }

    /// German nouns keep their capital inside the sentence; English and Turkish titles are lower case there.
    @Test func titlesInASentence() {
        let german = SettingsKitStrings.Language(folder: SettingsKitStrings.Language.shipped("en")!.folder, locale: Locale(identifier: "de"))
        SettingsKitStrings.$language.withValue(german) { #expect(SettingsTransfer.Failure.inSentence("Schriftgröße") == "Schriftgröße") }
        SettingsKitStrings.$language.withValue(.shipped("tr")) { #expect(SettingsTransfer.Failure.inSentence("Işık") == "ışık") }
    }

    /// Typed numbers follow the language's decimal mark, and either mark may be typed.
    @Test func typingUsesTheLanguagesMark() {
        var entry = NumberEntry("1.40", decimals: 2, mark: ".")
        #expect(entry.value == 1.4)
        entry.type("1,5")
        #expect(entry.text == "1.5" && entry.value == 1.5)
    }

    // MARK: room for longer languages

    // The surface's `everyControlHasRoom` (every control inside the 372-pt surface, the foot's buttons in one row) went
    // with the surface (feat/v2-settings-window). The window's: each section's `…FitsTheFirstSize` in
    // `SettingsWindowTests`, `SettingsWindowSectionsTests` and `SettingsWindowSectionsBTests` (every control inside the
    // pane's column, in every language and the pseudo one) and `SettingsWindowTests.theSidebarFootSpeaksEveryLanguage`.

    /// The slider labels' column follows the longest label, within its bounds; the value box fits the longest value.
    @Test func columnsFollowTheWords() throws {
        let pseudo = try #require(PseudoLanguage.make())
        let widths = [SettingsKitStrings.Language.shipped("en")!, .shipped("tr")!, pseudo].map { language in
            SettingsKitStrings.$language.withValue(language) { (RowLabel.width, ValueField.width) }
        }
        for (label, value) in widths {
            #expect(label >= RowLabel.least && label <= RowLabel.most)
            #expect(value >= ValueField.least)
        }
        #expect(widths[2].0 > widths[0].0, "the pseudo language's labels are longer")
        #expect(widths[2].1 > widths[0].1, "and so are its values")
    }
}

/// English made 40 % longer, for checking room (docs/v2/i18n.md): each text keeps its placeholders and gets letters at
/// its end, without a space, as a long compound word would.
enum PseudoLanguage {
    private nonisolated(unsafe) static var made: SettingsKitStrings.Language?

    static func longer(_ text: String) -> String {
        let extra = Int((Double(text.count) * 0.4).rounded(.up))
        let filler = String(String(repeating: "ēāō", count: extra / 3 + 1).prefix(extra))
        return text + filler
    }

    private static func longerAll(_ value: Any) -> Any {
        switch value {
        case let text as String: text.hasPrefix("%#@") || text == "NSStringPluralRuleType" || text == "lld" ? text : longer(text)
        case let map as [String: Any]: map.mapValues(longerAll)
        default: value
        }
    }

    @MainActor static func make() -> SettingsKitStrings.Language? {
        if let made { return made }
        guard let english = SettingsKitStrings.Language.shipped("en") else { return nil }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-pseudo-\(getpid())/pseudo.lproj", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["Localizable.strings", "Localizable.stringsdict"] {
            let source = URL(fileURLWithPath: english.folder).appendingPathComponent(name)
            guard let data = try? Data(contentsOf: source),
                  let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
                  let out = try? PropertyListSerialization.data(fromPropertyList: longerAll(plist), format: .xml, options: 0) else { return nil }
            try? out.write(to: folder.appendingPathComponent(name))
        }
        made = SettingsKitStrings.Language(folder: folder.path, locale: Locale(identifier: "en"))
        return made
    }
}

/// With `ZEMBIL_SETTINGS_PICTURES=<folder>` in the environment, the views the tests lay out are written there as PNG:
/// drawn off screen into a bitmap, no window shown. The glass itself is not drawn that way; layout and text are.
@MainActor enum Pictures {
    static func write(_ view: NSView, name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty else { return }
        let frame = NSView(frame: view.bounds.insetBy(dx: -12, dy: -12).offsetBy(dx: 12, dy: 12))
        frame.wantsLayer = true
        frame.layer?.backgroundColor = NSColor(white: 0.13, alpha: 1).cgColor
        let superview = view.superview
        let origin = view.frame.origin
        frame.addSubview(view)
        view.setFrameOrigin(CGPoint(x: 12, y: 12))
        defer {
            superview?.addSubview(view)
            view.setFrameOrigin(origin)
        }
        frame.layoutSubtreeIfNeeded()
        let rep = try #require(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        frame.cacheDisplay(in: frame.bounds, to: rep)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }
}
