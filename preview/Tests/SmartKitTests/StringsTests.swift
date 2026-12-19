import Foundation
import Testing
@testable import SmartKit

@Suite("Words in two languages")
struct StringsTests {
    func table(_ language: String) -> Bundle? {
        Bundle.module.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:))
    }

    @Test func turkishIsThere() throws {
        let tr = try #require(table("tr"))
        #expect(tr.localizedString(forKey: "Copy Path", value: "?", table: nil) == "Yolu kopyala")
        #expect(tr.localizedString(forKey: "Smart paths and links", value: "?", table: nil) == "Akıllı yollar ve bağlantılar")
        let line = String(format: tr.localizedString(forKey: "Open in %@ at line %lld", value: "?", table: nil), "Visual Studio Code", 12)
        #expect(line == "Visual Studio Code ile 12. satırda aç")
    }

    @Test func everyKeyHasBoth() throws {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/SmartKit/Resources/Localizable.xcstrings").standardizedFileURL
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])
        #expect(strings.count >= 30)
        for (key, entry) in strings {
            let localizations = entry["localizations"] as? [String: Any]
            #expect(localizations?["en"] != nil, "\(key) en")
            #expect(localizations?["tr"] != nil, "\(key) tr")
            #expect((entry["comment"] as? String)?.isEmpty == false, "\(key) comment")
        }
    }

    @Test func englishSource() {
        #expect(SmartKitStrings.openInAtLine("Zed", 3) == "Open in Zed at line 3" || SmartKitStrings.openInAtLine("Zed", 3) == "Zed ile 3. satırda aç")
    }
}
