import Foundation
@testable import LocaleKit
import Testing

/// Guards for every lane: each string catalog of the package carries English and Turkish for every key, with the same
/// arguments; the app bundle's Info.plist texts exist in every shipped language (docs/v2/i18n.md).
struct CatalogTests {
    /// `preview/`, from this file's place in the package.
    private static let package = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private static var catalogs: [URL] {
        let sources = package.appendingPathComponent("Sources")
        let walker = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        var found: [URL] = []
        while let url = walker?.nextObject() as? URL {
            if url.pathExtension == "xcstrings", url.path.contains("/Resources/") { found.append(url) }
        }
        return found.sorted { $0.path < $1.path }
    }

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

    @Test func localeKitHasACatalog() {
        #expect(Self.catalogs.contains { $0.path.hasSuffix("Sources/LocaleKit/Resources/Localizable.xcstrings") })
    }

    @Test func everyKeyHasEnglishAndTurkishWithTheSameArguments() throws {
        for url in Self.catalogs {
            let name = url.pathComponents.dropFirst(url.pathComponents.firstIndex(of: "Sources")! + 1).first ?? url.lastPathComponent
            let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
            #expect(catalog["sourceLanguage"] as? String == "en", "\(name)")
            let strings = catalog["strings"] as? [String: [String: Any]] ?? [:]
            for (key, entry) in strings where entry["extractionState"] as? String != "stale" && entry["shouldTranslate"] as? Bool != false {
                let localizations = entry["localizations"] as? [String: [String: Any]] ?? [:]
                let english = Self.texts(localizations["en"]) ?? ["other": key]
                #expect((entry["comment"] as? String ?? "").count > 3, "\(name): \(key) has no comment for translators")
                guard let turkish = Self.texts(localizations["tr"]) else {
                    Issue.record("\(name): \(key) has no Turkish")
                    continue
                }
                #expect(turkish["other"] != nil, "\(name): \(key): a plural needs \"other\"")
                let wanted = Self.specifiers(english["other"] ?? key)
                for (form, text) in turkish {
                    #expect(!text.isEmpty, "\(name): \(key) [\(form)]")
                    // "one" may say the number in words; it never brings an argument of its own.
                    let have = Self.specifiers(text)
                    #expect(have == wanted || form != "other" && Set(have).isSubset(of: Set(wanted)), "\(name): \(key) [\(form)] \(have) ≠ \(wanted)")
                }
            }
        }
    }

    /// Every language a catalog holds (not only Turkish) keeps the English arguments, and a text with `%#@name@` carries
    /// the forms of `name` in its own `substitutions`: without them the bare token would show (docs/v2/i18n.md).
    @Test func everyTranslationKeepsTheArgumentsAndItsSubstitutions() throws {
        let shipped = Set(AppLanguages.codes)
        for url in Self.catalogs {
            let name = url.pathComponents.dropFirst(url.pathComponents.firstIndex(of: "Sources")! + 1).first ?? url.lastPathComponent
            let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
            let strings = catalog["strings"] as? [String: [String: Any]] ?? [:]
            for (key, entry) in strings where entry["extractionState"] as? String != "stale" && entry["shouldTranslate"] as? Bool != false {
                let localizations = entry["localizations"] as? [String: [String: Any]] ?? [:]
                let english = Self.texts(localizations["en"]) ?? ["other": key]
                let wanted = Self.specifiers(english["other"] ?? key)
                for (language, localization) in localizations {
                    #expect(shipped.contains(language), "\(name): \(key) has \(language), which Zembil does not ship")
                    let texts = try #require(Self.texts(localization), "\(name): \(key) [\(language)]")
                    #expect(texts["other"] != nil, "\(name): \(key) [\(language)]: a plural needs \"other\"")
                    for (form, text) in texts {
                        #expect(!text.isEmpty, "\(name): \(key) [\(language) \(form)]")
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
        for url in Self.catalogs {
            let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
            let strings = catalog["strings"] as? [String: [String: Any]] ?? [:]
            var held: Set<String> = ["en"]
            for entry in strings.values { held.formUnion((entry["localizations"] as? [String: Any])?.keys ?? [:].keys) }
            let target = url.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
            #expect(shipped.isSubset(of: held), "\(target): \(shipped.subtracting(held).sorted())")
        }
        let engine = Self.package.appendingPathComponent("Sources/GhosttyTerminalFixed/Resources/Localization")
        let folders = try FileManager.default.contentsOfDirectory(atPath: engine.path).filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }
        #expect(shipped.isSubset(of: Set(folders)), "GhosttyTerminalFixed: \(shipped.subtracting(folders).sorted())")
    }

    @Test func theCompiledBundleSpeaksTurkish() throws {
        #expect(Bundle.module.localizations.contains("tr"))
        #expect(Bundle.module.developmentLocalization == "en")
        let turkish = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(turkish.localizedString(forKey: "Language", value: nil, table: nil) == "Dil")
        #expect(turkish.localizedString(forKey: "Takes effect next time Zembil opens.", value: nil, table: nil) == "Zembil’in bir sonraki açılışında geçerli olur.")
        let plural = turkish.localizedString(forKey: "%lld languages", value: nil, table: nil)
        #expect(String(format: plural, locale: Locale(identifier: "tr"), 20) == "20 dil")
        let english = try #require(Bundle.module.path(forResource: "en", ofType: "lproj").flatMap(Bundle.init(path:)))
        let one = english.localizedString(forKey: "%lld languages", value: nil, table: nil)
        #expect(String(format: one, locale: Locale(identifier: "en"), 1) == "1 language")
        #expect(String(format: one, locale: Locale(identifier: "en"), 20) == "20 languages")
    }

    @Test func theStringsComeFromTheCatalog() {
        // Whatever language runs the tests, it is one of the two the catalog has, never the bare key of a missing one.
        #expect(["Language", "Dil"].contains(LocaleKitStrings.language))
        #expect(["20 languages", "20 dil"].contains(LocaleKitStrings.languages(20)))
        #expect(LocaleKitStrings.systemFollowing("Türkçe").hasSuffix(", Türkçe"))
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

    /// The demo's own Info.plist, linked into its binary, resolves languages as the app does: the same list.
    @Test func theSettingsDemoShipsTheSameLanguages() {
        let demo = Self.plist("Sources/settings-demo/Info.plist")
        #expect(demo["CFBundleDevelopmentRegion"] as? String == "en")
        #expect(demo["CFBundleLocalizations"] as? [String] == AppLanguages.codes)
        // Its own identifier: whatever it stores lands beside Zembil's preferences, never in them.
        #expect(demo["CFBundleIdentifier"] as? String != Self.infoPlist["CFBundleIdentifier"] as? String)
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
