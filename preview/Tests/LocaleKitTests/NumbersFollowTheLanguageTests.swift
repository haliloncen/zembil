import Foundation
@testable import LocaleKit
import Testing

/// pack9: numbers follow the language Zembil is shown in, never the Mac's region. Before it an English Zembil on a Turkish
/// Mac said "%42" and "6,5" (the region's percent sign and decimal comma), and a Turkish one on an American Mac "6.5 sa.".
/// The region keeps what no language decides: the measurement system, the first weekday, the 12- or 24-hour clock.
struct NumbersFollowTheLanguageTests {
    private static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    /// What each language writes, whatever the region: percent, decimal, count, size, duration, a moment ago.
    struct Expected: Sendable, CustomTestStringConvertible {
        let code: String
        let percent: String, decimal: String, count: String, bytes: String, duration: String, relative: String
        var testDescription: String { code }
    }

    static let languages: [Expected] = [
        Expected(code: "en", percent: "42%", decimal: "6.5", count: "1,234,567", bytes: "1.43 GB", duration: "1 hr 4 min", relative: "3 min. ago"),
        Expected(code: "tr", percent: "%42", decimal: "6,5", count: "1.234.567", bytes: "1,43 GB", duration: "1 sa. 4 dk.", relative: "3 dk. önce"),
        Expected(code: "de", percent: "42 %", decimal: "6,5", count: "1.234.567", bytes: "1,43 GB", duration: "1 Std. 4 Min.", relative: "vor 3 Min."),
        Expected(code: "fr", percent: "42 %", decimal: "6,5", count: "1 234 567", bytes: "1,43 Go", duration: "1 h 4 min", relative: "il y a 3 min"),
        Expected(code: "ja", percent: "42%", decimal: "6.5", count: "1,234,567", bytes: "1.43 GB", duration: "1時間4分", relative: "3 分前"),
    ]

    /// Macs in other regions than the language's own, and in its own.
    static let regions = ["tr_TR", "en_US", "de_DE", "fr_FR", "ja_JP", "de_CH", "en_GB"]

    @Test(arguments: languages)
    func everyRegionWritesTheLanguagesNumbers(_ e: Expected) {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        for region in Self.regions {
            let locale = AppLocale.numbers(shown: e.code, base: Locale(identifier: region))
            let said = "\(e.code) on a \(region) Mac"
            #expect(Self.plain(LocaleFormat.percent(0.42, locale: locale)) == e.percent, "\(said)")
            #expect(Self.plain(LocaleFormat.decimal(6.5, locale: locale)) == e.decimal, "\(said)")
            #expect(Self.plain(LocaleFormat.count(1_234_567, locale: locale)) == e.count, "\(said)")
            #expect(Self.plain(LocaleFormat.bytes(1_536_000_000, locale: locale)) == e.bytes, "\(said)")
            #expect(Self.plain(LocaleFormat.duration(3840, locale: locale)) == e.duration, "\(said)")
            #expect(Self.plain(LocaleFormat.relative(now.addingTimeInterval(-180), to: now, locale: locale)) == e.relative, "\(said)")
        }
    }

    /// The two the owner saw.
    @Test func theOwnersTwoCases() {
        let turkey = Locale(identifier: "tr_TR"), america = Locale(identifier: "en_US")
        #expect(LocaleFormat.percent(0.42, locale: AppLocale.numbers(shown: "en", base: turkey)) == "42%")
        #expect(LocaleFormat.decimal(6.5, locale: AppLocale.numbers(shown: "tr", base: america)) == "6,5")
        // The dates' locale keeps the region as before: English words with Turkey's rules.
        #expect(AppLocale.make(shown: "en", base: turkey).region == "TR")
    }

    /// What no language decides stays the user's.
    @Test func theRegionKeepsWhatTheLanguageDoesNotDecide() {
        let turkey = AppLocale.numbers(shown: "en", base: Locale(identifier: "tr_TR"))
        #expect(turkey.hourCycle == .zeroToTwentyThree && turkey.firstDayOfWeek == .monday && turkey.measurementSystem == .metric)
        #expect(turkey.currency == "TRY")
        let america = AppLocale.numbers(shown: "de", base: Locale(identifier: "en_US"))
        #expect(america.hourCycle == .oneToTwelve && america.firstDayOfWeek == .sunday && america.measurementSystem == .us)
        // The language's own script and the region its name carries stay.
        #expect(AppLocale.numbers(shown: "zh-Hans", base: Locale(identifier: "zh_TW")).language.script == "Hans")
        #expect(AppLocale.numbers(shown: "pt-BR", base: Locale(identifier: "tr_TR")).language.region == "BR")
        // A localisation Zembil does not have is English.
        #expect(AppLocale.numbers(shown: "fi", base: Locale(identifier: "fi_FI")).language.languageCode == "en")
    }

    /// Every `LocaleFormat` call without a locale takes the numbers' locale, and a test's `LanguageScope` sets it.
    @Test(arguments: languages)
    func theDefaultFollowsTheScope(_ e: Expected) {
        LanguageScope.$code.withValue(e.code) {
            #expect(AppLocale.numbers == Locale(identifier: e.code))
            #expect(Self.plain(LocaleFormat.percent(0.42)) == e.percent)
            #expect(Self.plain(LocaleFormat.decimal(6.5)) == e.decimal)
            #expect(Self.plain(LocaleFormat.duration(3840)) == e.duration)
        }
    }
}
