// Every word ResourceKit gives the resource card and the tabs' gauges. English source, translations in
// Resources/Localizable.xcstrings (docs/v2/i18n.md).

import Foundation
import LocaleKit

enum ResourceKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    static var openedJustNow: String {
        String(localized: "Opened just now", bundle: bundle, comment: "Resource card, under the tab's name: the tab was opened less than a minute ago. One short line.")
    }

    static func opened(ago duration: String) -> String {
        String(localized: "Opened \(duration) ago", bundle: bundle, comment: "Resource card, under the tab's name: how long ago the tab was opened. Argument: a short duration, already formatted ('3 hr 12 min'). One short line.")
    }

    static func cpu(_ percent: String) -> String {
        String(localized: "CPU \(percent)", bundle: bundle, comment: "VoiceOver, a tab's resource use: processor load. Argument: a percentage, already formatted ('42%'). CPU is the usual abbreviation.")
    }

    static var cpuIdle: String {
        String(localized: "CPU idle", bundle: bundle, comment: "VoiceOver, a tab's resource use: the processes use no processor time.")
    }

    static func memory(_ amount: String) -> String {
        String(localized: "memory \(amount)", bundle: bundle, comment: "VoiceOver, a tab's resource use after the CPU part: memory in use. Argument: a size, already formatted ('1.8 GB'). Lowercase: it follows a comma.")
    }

    static func gpu(_ percent: String) -> String {
        String(localized: "GPU \(percent)", bundle: bundle, comment: "VoiceOver, a tab's resource use: graphics processor load. Argument: a percentage, already formatted ('3%').")
    }
}
