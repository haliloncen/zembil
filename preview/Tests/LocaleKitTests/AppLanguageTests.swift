import Foundation
@testable import LocaleKit
import Testing

struct AppLanguageTests {
    @Test func twentyLanguagesEnglishFirst() {
        #expect(AppLanguages.codes == ["en", "tr", "de", "fr", "es", "it", "pt-BR", "nl", "pl", "ru", "uk", "ja", "ko", "zh-Hans", "zh-Hant", "sv", "cs", "id", "vi", "hi"])
        #expect(AppLanguages.english.code == AppLanguages.source)
        #expect(Set(AppLanguages.all.map(\.nativeName)).count == 20)
        #expect(Set(AppLanguages.all.map(\.englishName)).count == 20)
    }

    @Test func everyCodeIsALanguageFoundationKnows() {
        let english = Locale(identifier: "en")
        for language in AppLanguages.all {
            #expect(Locale.Language(identifier: language.code).languageCode != nil, "\(language.code)")
            // The system's own name for the language agrees with ours, up to capitals (Indonesian is "Bahasa Indonesia" here).
            let own = Locale(identifier: language.code).localizedString(forIdentifier: language.code) ?? ""
            if language.code != "id" { #expect(own.lowercased() == language.nativeName.lowercased(), "\(language.code): \(own)") }
            #expect(english.localizedString(forIdentifier: language.code) == language.englishName, "\(language.code)")
        }
    }

    @Test func findIsLenientAboutCaseAndUnderscore() {
        #expect(AppLanguages.find("pt_BR")?.code == "pt-BR")
        #expect(AppLanguages.find("ZH-hans")?.code == "zh-Hans")
        #expect(AppLanguages.find("tr")?.nativeName == "Türkçe")
        #expect(AppLanguages.find("fi") == nil)
    }

    @Test func theSystemsRulesPickTheLanguage() {
        #expect(AppLanguages.match(["tr-TR", "en-TR"]).code == "tr")
        #expect(AppLanguages.match(["de-AT"]).code == "de")
        #expect(AppLanguages.match(["zh-HK"]).code == "zh-Hant")
        #expect(AppLanguages.match(["zh-Hans-CN"]).code == "zh-Hans")
        #expect(AppLanguages.match(["pt-PT"]).code == "pt-BR")
        #expect(AppLanguages.match(["en-GB"]).code == "en")
        // Not shipped: the next one in the list, else English.
        #expect(AppLanguages.match(["fi-FI", "de-DE"]).code == "de")
        #expect(AppLanguages.match(["fi-FI"]).code == "en")
        #expect(AppLanguages.match([]).code == "en")
    }

    @Test func aChoiceIsTheAppsAppleLanguages() {
        #expect(LanguageChoice(override: nil) == .system)
        #expect(LanguageChoice(override: []) == .system)
        #expect(LanguageChoice(override: ["de"]) == .language("de"))
        #expect(LanguageChoice(override: ["pt_BR", "en"]) == .language("pt-BR"))
        // A language Zembil does not ship is no choice of ours.
        #expect(LanguageChoice(override: ["fi"]) == .system)
        #expect(LanguageChoice.system.override == nil)
        #expect(LanguageChoice.language("ja").override == ["ja"])
        for language in AppLanguages.all {
            let choice = LanguageChoice.language(language.code)
            #expect(LanguageChoice(override: choice.override) == choice)
        }
    }

    @Test func aLanguageKeepsTheRegion() {
        let locale = AppLanguages.find("de")!.locale(region: Locale(identifier: "tr_TR"))
        #expect(locale.language.languageCode == "de")
        #expect(locale.region == "TR")
    }
}
