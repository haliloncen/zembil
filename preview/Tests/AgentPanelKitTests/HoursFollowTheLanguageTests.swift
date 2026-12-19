import AgentKit
@testable import AgentPanelKit
import Foundation
import LocaleKit
import Testing

/// pack9: the dashboard's numbers follow the language Zembil is shown in (`AppLocale.numbers`), never the Mac's region.
/// A Turkish dashboard said "6.5 sa." (the region's decimal point) and an English one on a Turkish Mac "%42".
@MainActor
@Suite struct HoursFollowTheLanguageTests {
    private static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    nonisolated static let cases: [(code: String, hours: String, minutes: String, percent: String)] = [
        ("en", "6.5 hr", "42 min", "92.5%"),
        ("tr", "6,5 sa.", "42 dk.", "%92,5"),
        ("de", "6,5 Std.", "42 Min.", "92,5 %"),
        ("fr", "6,5 h", "42 min", "92,5 %"),
        ("ja", "6.5時間", "42分", "92.5%"),
    ]

    @Test(arguments: 0 ..< cases.count)
    func hoursAndSharesAreTheLanguages(_ index: Int) {
        let c = Self.cases[index]
        for region in ["tr_TR", "en_US", "de_DE", "ja_JP"] {
            let f = Format(locale: AppLocale.numbers(shown: c.code, base: Locale(identifier: region)))
            #expect(Self.plain(f.hours(6.5 * 3600)) == c.hours, "\(c.code) on a \(region) Mac")
            #expect(Self.plain(f.hours(42 * 60)) == c.minutes, "\(c.code) on a \(region) Mac")
            #expect(Self.plain(f.percent(0.925)) == c.percent, "\(c.code) on a \(region) Mac")
        }
    }

    /// A dashboard nobody gave a locale takes the numbers' locale (a test's `LanguageScope` here), not the Mac's.
    @Test(arguments: 0 ..< cases.count)
    func theDashboardTakesTheShownLanguage(_ index: Int) {
        let c = Self.cases[index]
        LanguageScope.$code.withValue(c.code) {
            let view = AgentDashboardView()
            #expect(view.locale == Locale(identifier: c.code))
            #expect(Self.plain(Format(locale: view.locale).hours(6.5 * 3600)) == c.hours)
        }
    }

    /// Dates keep the region's order when one is given, numbers stay the language's.
    @Test func datesAndNumbersApart() {
        let f = Format(locale: AppLocale.numbers(shown: "en", base: Locale(identifier: "tr_TR")), dates: Locale(identifier: "en_GB"))
        #expect(f.day("2026-11-03") == "3 Nov 2026")
        #expect(f.percent(0.42) == "42%")
    }
}
