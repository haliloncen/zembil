import Foundation
import Testing
@testable import TourKit

private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Suite("Tour: words")
struct TourStringsTests {
    @Test func everyStringHasTurkish() throws {
        let url = root.appendingPathComponent("Sources/TourKit/Resources/Localizable.xcstrings")
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        #expect(catalog["sourceLanguage"] as? String == "en")
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        #expect(strings.count >= 40)
        for (key, entry) in strings {
            #expect((entry["comment"] as? String)?.isEmpty == false, "no comment: \(key)")
            let tr = (entry["localizations"] as? [String: Any])?["tr"] as? [String: Any]
            let unit = (tr?["stringUnit"] as? [String: Any])?["value"] as? String
            let plural = ((tr?["variations"] as? [String: Any])?["plural"] as? [String: Any])?["other"]
            #expect(unit?.isEmpty == false || plural != nil, "no Turkish: \(key)")
        }
    }

    @Test func theBuiltBundleSpeaksTurkish() throws {
        let path = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj"))
        let tr = try #require(Bundle(path: path))
        #expect(tr.localizedString(forKey: "Later", value: nil, table: nil) == "Sonra")
        #expect(tr.localizedString(forKey: "Zembil Tour", value: nil, table: nil) == "Zembil Turu")
        #expect(tr.localizedString(forKey: "There you go.", value: nil, table: nil) == "Oldu.")
        #expect(String(localized: "\(3) tasks left", bundle: tr) == "3 görev kaldı")
        #expect(String(localized: "Step \(2) of \(11)", bundle: tr) == "Adım 2 / 11")
    }

    @Test func englishPlurals() throws {
        let path = try #require(Bundle.module.path(forResource: "en", ofType: "lproj"))
        let en = try #require(Bundle(path: path))
        #expect(String(localized: "\(1) tasks left", bundle: en) == "1 task left")
        #expect(String(localized: "\(4) tasks left", bundle: en) == "4 tasks left")
    }

    @Test(arguments: TourTask.allCases)
    func everyTaskSpeaks(task: TourTask) {
        for context in [TourContext(), TourContext(keyLabel: "⌥Space", tabCount: 3, paneCount: 2, island: .capsule)] {
            #expect(!TourStrings.title(task, context: context).isEmpty)
            #expect(!TourStrings.detail(task, context: context).isEmpty)
            #expect(!TourStrings.praise(task).isEmpty)
        }
        #expect(TourStrings.detail(.toggle, context: TourContext(keyLabel: "⌥Space")).contains("⌥Space"))
    }

    /// The toggle task names the key the app gives it (the live setting, AppController.tourContext); without one, F1, the
    /// default since 2026-12-18 (docs/v2/hotkey.md).
    @Test func theToggleTaskNamesTheKeyItIsGiven() {
        #expect(TourContext().keyLabel == "F1")
        let plain = TourStrings.detail(.toggle, context: TourContext())
        #expect(plain.contains("F1") && !plain.contains("F2"))
        let f2 = TourStrings.detail(.toggle, context: TourContext(keyLabel: "F2"))
        #expect(f2.contains("F2") && !f2.contains("F1"))
        #expect(KeyCaps.tokens(keyLabel: "F1").contains("F1"))
        // No key while the global key is not Zembil's alone (the app passes the shown label, empty then): the menu instead.
        let noKey = TourStrings.detail(.toggle, context: TourContext(keyLabel: ""))
        #expect(!noKey.isEmpty && noKey != plain && !noKey.contains("F1") && !noKey.contains("  "))
        #expect(!KeyCaps.tokens(keyLabel: "").contains(""))
    }

    @Test func theToggleTaskWithoutAKeyInTurkish() throws {
        let path = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj"))
        let tr = try #require(Bundle(path: path))
        let key = "Choose Hide Panel in Zembil’s menu in the menu bar. Show Panel brings it back down."
        #expect(tr.localizedString(forKey: key, value: nil, table: nil) == "Menü çubuğundaki Zembil menüsünden “Paneli gizle”yi seç. “Paneli aç” ile yeniden iner.")
    }

    @Test func praiseFitsAFinishedAction() {
        // "Exactly." read like agreeing with a statement after "Split the view" or "Meet the others".
        let words = Set(TourTask.allCases.map(TourStrings.praise))
        #expect(!words.contains("Exactly."))
        #expect(words.count == 4)
    }

    @Test func keyCapsFindTheKeys() {
        #expect(KeyCaps.tokens(keyLabel: "F2").first?.count == 2)
        let text = KeyCaps.text("Press ⌘T, or ⌘D. F2 too.", keys: KeyCaps.tokens(keyLabel: "F2"), font: .systemFont(ofSize: 12), color: .white, look: .dark)
        var attachments = 0
        text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in if value != nil { attachments += 1 } }
        #expect(attachments == 3)
        #expect(text.string.contains("Press "))
    }
}
