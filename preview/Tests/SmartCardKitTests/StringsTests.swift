import Foundation
import Testing

/// The package root, from this file: Tests/SmartCardKitTests/…
private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Suite("Smart card: strings")
struct StringsTests {
    /// Every string of the code is in the catalog. What the catalog holds is checked for every module in LocaleKitTests.
    @Test func everyStringIsInTheCatalog() throws {
        let catalog = root.appendingPathComponent("Sources/SmartCardKit/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any]
        let strings = json?["strings"] as? [String: [String: Any]] ?? [:]
        let code = try String(contentsOf: root.appendingPathComponent("Sources/SmartCardKit/SmartCardKitStrings.swift"), encoding: .utf8)
        let literal = try Regex(#"String\(localized: "((?:[^"\\]|\\.)*)""#)
        let used = code.matches(of: literal)
        #expect(!used.isEmpty)
        for match in used {
            var key = String(match.output[1].substring ?? "")
            key = key.replacing(try Regex(#"\\\((line|count)\)"#), with: "%lld").replacing(try Regex(#"\\\(\w+\)"#), with: "%@")
            #expect(strings[key] != nil, "missing in the catalog: \(key)")
        }
    }
}
