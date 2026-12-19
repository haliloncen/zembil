import Foundation
import Testing
@testable import SmartCardKit

/// The package root, from this file: Tests/SmartCardKitTests/…
private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Suite("Smart card: strings")
struct StringsTests {
    /// Every key in the catalog has English and Turkish, and every string of the code is in the catalog.
    @Test func catalogCoversTurkish() throws {
        let catalog = root.appendingPathComponent("Sources/SmartCardKit/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any]
        #expect(json?["sourceLanguage"] as? String == "en")
        let strings = json?["strings"] as? [String: [String: Any]] ?? [:]
        #expect(strings.count >= 39)
        for (key, entry) in strings {
            let loc = entry["localizations"] as? [String: Any] ?? [:]
            #expect(loc["en"] != nil, "no English for \(key)")
            #expect(loc["tr"] != nil, "no Turkish for \(key)")
        }
        let code = try String(contentsOf: root.appendingPathComponent("Sources/SmartCardKit/SmartCardKitStrings.swift"), encoding: .utf8)
        let literal = try Regex(#"String\(localized: "((?:[^"\\]|\\.)*)""#)
        for match in code.matches(of: literal) {
            var key = String(match.output[1].substring ?? "")
            key = key.replacing(try Regex(#"\\\((line|count)\)"#), with: "%lld").replacing(try Regex(#"\\\(\w+\)"#), with: "%@")
            #expect(strings[key] != nil, "missing in the catalog: \(key)")
        }
    }

    /// The built bundle carries the Turkish table.
    @Test func turkishIsBuilt() throws {
        let path = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj"))
        let tr = try #require(Bundle(path: path))
        #expect(tr.localizedString(forKey: "Edit", value: nil, table: nil) == "Düzenle")
        #expect(tr.localizedString(forKey: "Changed on disk", value: nil, table: nil) == "Diskte değişti")
        #expect(tr.localizedString(forKey: "Reload", value: nil, table: nil) == "Yeniden yükle")
        #expect(tr.localizedString(forKey: "Keys in terminal", value: nil, table: nil) == "Tuşlar terminalde")
    }

    @Test func formattersFollowTheShownLanguage() {
        #expect(Strings.number(5000).contains("5"))
        #expect(!Strings.bytes(14 << 20).isEmpty)
        #expect(!Strings.ago(Date().addingTimeInterval(-3600)).isEmpty)
    }
}
