import Foundation
@testable import LocaleKit
import Testing

/// What Foundation writes for each language, with its narrow and no-break spaces made plain.
struct LocaleFormatTests {
    private static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    private static let en = Locale(identifier: "en_US"), tr = Locale(identifier: "tr_TR"), de = Locale(identifier: "de_DE"), ja = Locale(identifier: "ja_JP")

    @Test(arguments: [(en, "42%"), (tr, "%42"), (de, "42 %"), (ja, "42%")])
    func percent(_ locale: Locale, _ expected: String) {
        #expect(Self.plain(LocaleFormat.percent(0.42, locale: locale)) == expected)
    }

    @Test func percentWithDecimals() {
        #expect(Self.plain(LocaleFormat.percent(0.4251, digits: 1, locale: Self.en)) == "42.5%")
        #expect(Self.plain(LocaleFormat.percent(0.4251, digits: 1, locale: Self.tr)) == "%42,5")
    }

    @Test(arguments: [(en, "1.43 GB"), (tr, "1,43 GB"), (de, "1,43 GB"), (ja, "1.43 GB")])
    func bytes(_ locale: Locale, _ expected: String) {
        #expect(Self.plain(LocaleFormat.bytes(1_536_000_000, locale: locale)) == expected)
    }

    @Test func fileBytesCountInThousands() {
        #expect(Self.plain(LocaleFormat.fileBytes(1_500_000, locale: Self.en)) == "1.5 MB")
        #expect(Self.plain(LocaleFormat.fileBytes(1_500_000, locale: Self.tr)) == "1,5 MB")
    }

    @Test(arguments: [(en, "1 hr 4 min"), (tr, "1 sa. 4 dk."), (de, "1 Std. 4 Min."), (ja, "1時間4分")])
    func duration(_ locale: Locale, _ expected: String) {
        #expect(Self.plain(LocaleFormat.duration(3840, locale: locale)) == expected)
    }

    @Test func durationKeepsTheTwoLargestUnits() {
        #expect(Self.plain(LocaleFormat.duration(42, locale: Self.en)) == "42 sec")
        #expect(Self.plain(LocaleFormat.duration(252, locale: Self.en)) == "4 min 12 sec")
        #expect(Self.plain(LocaleFormat.duration(3600 + 64, locale: Self.en)) == "1 hr 1 min")
        #expect(Self.plain(LocaleFormat.duration(-5, locale: Self.en)) == "0 sec")
        #expect(Self.plain(LocaleFormat.duration(.nan, locale: Self.tr)) == "0 sn.")
    }

    @Test(arguments: [(en, "3 min. ago"), (tr, "3 dk. önce"), (de, "vor 3 Min."), (ja, "3 分前")])
    func relative(_ locale: Locale, _ expected: String) {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(Self.plain(LocaleFormat.relative(now.addingTimeInterval(-180), to: now, locale: locale)) == expected)
    }

    @Test func relativeNamesNow() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(LocaleFormat.relative(now, to: now, locale: Self.en) == "now")
        #expect(LocaleFormat.relative(now, to: now, locale: Self.tr) == "şimdi")
    }

    @Test(arguments: [(en, "1,234"), (tr, "1.234"), (de, "1.234"), (ja, "1,234")])
    func count(_ locale: Locale, _ expected: String) {
        #expect(Self.plain(LocaleFormat.count(1234, locale: locale)) == expected)
    }

    @Test func decimal() {
        #expect(LocaleFormat.decimal(1.5, locale: Self.en) == "1.5")
        #expect(LocaleFormat.decimal(1.5, locale: Self.tr) == "1,5")
        #expect(LocaleFormat.decimal(1.5, locale: Self.de) == "1,5")
        #expect(LocaleFormat.decimal(1.5, locale: Self.ja) == "1.5")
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
