import Foundation
@testable import LocaleKit
import Testing

/// Guards for every module: each string catalog of the package carries English and Turkish for every key, with the same
/// arguments; the app bundle's Info.plist texts exist in every shipped language (docs/v2/i18n.md).
struct CatalogTests {
    /// `preview/`, from this file's place in the package.
    private static let package = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private struct Catalog {
        var target: String
        var source: String?
        /// Without the stale ones and those that are never translated.
        var strings: [String: [String: Any]]
    }

    /// Read once, never changed.
    nonisolated(unsafe) private static let catalogs: [Catalog] = {
        let sources = package.appendingPathComponent("Sources")
        let walker = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        var found: [Catalog] = []
        while let url = walker?.nextObject() as? URL {
            guard url.pathExtension == "xcstrings", url.path.contains("/Resources/") else { continue }
            let json = (try? JSONSerialization.jsonObject(with: Data(contentsOf: url))) as? [String: Any] ?? [:]
            let strings = (json["strings"] as? [String: [String: Any]] ?? [:])
                .filter { $0.value["extractionState"] as? String != "stale" && $0.value["shouldTranslate"] as? Bool != false }
            found.append(Catalog(target: url.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,
                                 source: json["sourceLanguage"] as? String, strings: strings))
        }
        return found
    }()

    private static func specifiers(_ text: String) -> [String] {
        let pattern = /%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:hh|h|ll|l|q|z|t|j|L)?[@dDiuUxXoOfeEgGcCsSpaAF]/
        return text.matches(of: pattern).map { String($0.output).replacing(/^%\d+\$/, with: "%") }.sorted()
    }

    /// One text, or the forms of a plural.
    private static func texts(_ localization: [String: Any]?) -> [String: String]? {
        guard let localization else { return nil }
        if let unit = localization["stringUnit"] as? [String: Any], let value = unit["value"] as? String { return ["other": value] }
        guard let plural = (localization["variations"] as? [String: Any])?["plural"] as? [String: Any] else { return nil }
        return plural.compactMapValues { (($0 as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String }
    }

    /// Every key has a comment for translators and Turkish; every language a catalog holds keeps the English arguments, and
    /// a text with `%#@name@` carries the forms of `name` in its own `substitutions`: without them the bare token would show
    /// (docs/v2/i18n.md).
    @Test func everyTranslationKeepsTheArgumentsAndItsSubstitutions() throws {
        let shipped = Set(AppLanguages.codes)
        #expect(Self.catalogs.contains { $0.target == "LocaleKit" })
        for catalog in Self.catalogs {
            let name = catalog.target
            #expect(catalog.source == "en" && !catalog.strings.isEmpty, "\(name)")
            for (key, entry) in catalog.strings {
                let localizations = entry["localizations"] as? [String: [String: Any]] ?? [:]
                let english = Self.texts(localizations["en"]) ?? ["other": key]
                let wanted = Self.specifiers(english["other"] ?? key)
                #expect((entry["comment"] as? String ?? "").count > 3, "\(name): \(key) has no comment for translators")
                #expect(localizations["tr"] != nil, "\(name): \(key) has no Turkish")
                for (language, localization) in localizations {
                    #expect(shipped.contains(language), "\(name): \(key) has \(language), which Zembil does not ship")
                    let texts = try #require(Self.texts(localization), "\(name): \(key) [\(language)]")
                    #expect(texts["other"] != nil, "\(name): \(key) [\(language)]: a plural needs \"other\"")
                    for (form, text) in texts {
                        #expect(!text.isEmpty, "\(name): \(key) [\(language) \(form)]")
                        // "one" may say the number in words; it never brings an argument of its own.
                        let have = Self.specifiers(text)
                        #expect(have == wanted || form != "other" && Set(have).isSubset(of: Set(wanted)), "\(name): \(key) [\(language) \(form)] \(have) ≠ \(wanted)")
                        let substitutions = localization["substitutions"] as? [String: [String: Any]] ?? [:]
                        for match in text.matches(of: /%(?:\d+\$)?#@([A-Za-z0-9_]+)@/) {
                            let variable = String(match.output.1)
                            let forms = (substitutions[variable]?["variations"] as? [String: Any])?["plural"] as? [String: Any]
                            let other = ((forms?["other"] as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String
                            #expect(other?.contains("%arg") == true, "\(name): \(key) [\(language)] uses %#@\(variable)@ without its forms")
                        }
                    }
                }
            }
        }
    }

    /// Every resource bundle in Zembil.app has a folder for each shipped language: each catalog holds all 20 somewhere,
    /// and the engine's own words (GhosttyTerminalFixed, upstream's `.strings`) have them too.
    @Test func everyResourceBundleHasTheTwentyLanguages() throws {
        let shipped = Set(AppLanguages.codes)
        for catalog in Self.catalogs {
            var held: Set<String> = ["en"]
            for entry in catalog.strings.values { held.formUnion((entry["localizations"] as? [String: Any])?.keys ?? [:].keys) }
            #expect(shipped.isSubset(of: held), "\(catalog.target): \(shipped.subtracting(held).sorted())")
        }
        let engine = Self.package.appendingPathComponent("Sources/GhosttyTerminalFixed/Resources/Localization")
        let folders = try FileManager.default.contentsOfDirectory(atPath: engine.path).filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }
        #expect(shipped.isSubset(of: Set(folders)), "GhosttyTerminalFixed: \(shipped.subtracting(folders).sorted())")
    }

    /// The catalog is compiled into the bundle, plurals and all.
    @Test func theCompiledBundleSpeaksItsLanguages() {
        LanguageScope.$code.withValue("tr") {
            #expect(LocaleKitStrings.language == "Dil")
            #expect(LocaleKitStrings.languages(20) == "20 dil")
        }
        LanguageScope.$code.withValue("en") {
            #expect(LocaleKitStrings.languages(1) == "1 language")
            #expect(LocaleKitStrings.languages(20) == "20 languages")
        }
    }

    // MARK: the app bundle

    private static var infoPlist: [String: Any] { plist("bundle/Info.plist") }

    private static func plist(_ path: String) -> [String: Any] {
        (try? PropertyListSerialization.propertyList(from: Data(contentsOf: package.appendingPathComponent(path)), format: nil)) as? [String: Any] ?? [:]
    }

    private static func strings(_ language: String) -> [String: String]? {
        let url = package.appendingPathComponent("bundle/Localization/\(language).lproj/InfoPlist.strings")
        return (try? PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)) as? [String: String]
    }

    @Test func theBundleShipsTheTwentyLanguages() {
        #expect(Self.infoPlist["CFBundleDevelopmentRegion"] as? String == "en")
        #expect(Self.infoPlist["CFBundleLocalizations"] as? [String] == AppLanguages.codes)
    }

    /// Every demo that links an Info.plist (so that `-AppleLanguages (de)` works for it) names the same languages, under an
    /// identifier of its own.
    @Test func everyDemoShipsTheSameLanguages() throws {
        let sources = Self.package.appendingPathComponent("Sources")
        let demos = try FileManager.default.contentsOfDirectory(atPath: sources.path).filter { $0.hasSuffix("-demo") }
        let linked = demos.filter { FileManager.default.fileExists(atPath: sources.appendingPathComponent("\($0)/Info.plist").path) }
        #expect(linked.count >= 9, "\(linked)")
        var identifiers: Set<String> = []
        for demo in linked {
            let info = Self.plist("Sources/\(demo)/Info.plist")
            #expect(info["CFBundleLocalizations"] as? [String] == AppLanguages.codes, "\(demo)")
            #expect(info["CFBundleDevelopmentRegion"] as? String == "en", "\(demo)")
            let identifier = try #require(info["CFBundleIdentifier"] as? String, "\(demo)")
            #expect(identifier == "works.halil.terminal.\(demo)")
            identifiers.insert(identifier)
        }
        #expect(identifiers.count == linked.count)
        #expect(!identifiers.contains(Self.infoPlist["CFBundleIdentifier"] as? String ?? ""))
    }

    @Test func everyLanguageHasEveryUsageText() throws {
        let info = Self.infoPlist
        let keys = Set(info.keys.filter { $0.hasSuffix("UsageDescription") })
        #expect(keys.count >= 9)
        let english = try #require(Self.strings("en"))
        #expect(Set(english.keys) == keys)
        for key in keys { #expect(english[key] == info[key] as? String, "\(key): Info.plist holds the English source") }
        let turkish = try #require(Self.strings("tr"))
        for key in keys {
            let text = try #require(turkish[key])
            #expect(text != english[key] && text.contains { "çğıöşüÇĞİÖŞÜ".contains($0) }, "\(key): \(text)")
        }
        for language in AppLanguages.codes {
            let texts = try #require(Self.strings(language), "\(language).lproj/InfoPlist.strings")
            #expect(Set(texts.keys) == keys, "\(language)")
            #expect(texts.values.allSatisfy { !$0.isEmpty }, "\(language)")
        }
    }
}
