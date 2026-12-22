import Foundation
@testable import LocaleKit
import Testing

/// How the figures are rounded and counted, with Foundation's narrow and no-break spaces made plain. How each language
/// writes them is `NumbersFollowTheLanguageTests`.
struct LocaleFormatTests {
    private static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    private static let en = Locale(identifier: "en_US"), tr = Locale(identifier: "tr_TR")

    @Test func percentWithDecimals() {
        #expect(Self.plain(LocaleFormat.percent(0.4251, digits: 1, locale: Self.en)) == "42.5%")
        #expect(Self.plain(LocaleFormat.percent(0.4251, digits: 1, locale: Self.tr)) == "%42,5")
    }

    @Test func fileBytesCountInThousands() {
        #expect(Self.plain(LocaleFormat.fileBytes(1_500_000, locale: Self.en)) == "1.5 MB")
        #expect(Self.plain(LocaleFormat.fileBytes(1_500_000, locale: Self.tr)) == "1,5 MB")
    }

    @Test func durationKeepsTheTwoLargestUnits() {
        #expect(Self.plain(LocaleFormat.duration(42, locale: Self.en)) == "42 sec")
        #expect(Self.plain(LocaleFormat.duration(252, locale: Self.en)) == "4 min 12 sec")
        #expect(Self.plain(LocaleFormat.duration(3600 + 64, locale: Self.en)) == "1 hr 1 min")
        #expect(Self.plain(LocaleFormat.duration(-5, locale: Self.en)) == "0 sec")
        #expect(Self.plain(LocaleFormat.duration(.nan, locale: Self.tr)) == "0 sn.")
    }

    @Test func relativeNamesNow() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(LocaleFormat.relative(now, to: now, locale: Self.en) == "now")
        #expect(LocaleFormat.relative(now, to: now, locale: Self.tr) == "şimdi")
    }

    @Test func theLocaleFollowsTheShownLanguage() {
        let turkey = Locale(identifier: "tr_TR")
        // The shown language is the region's own: the user's locale as it is, preferences and all.
        #expect(AppLocale.make(shown: "tr", base: turkey) == turkey)
        // English shown in Turkey: English words, Turkish region.
        let english = AppLocale.make(shown: "en", base: turkey)
        #expect(english.language.languageCode == "en" && english.region == "TR")
        #expect(AppLocale.make(shown: "en", base: Locale(identifier: "en_GB")) == Locale(identifier: "en_GB"))
        // Simplified Chinese on a Mac set to Taiwan: the script follows the shown language.
        let chinese = AppLocale.make(shown: "zh-Hans", base: Locale(identifier: "zh_TW"))
        #expect(chinese.language.script == "Hans" && chinese.region == "TW")
        // A localisation Zembil does not have is English.
        #expect(AppLocale.make(shown: "fi", base: Locale(identifier: "fi_FI")).language.languageCode == "en")
    }
}
