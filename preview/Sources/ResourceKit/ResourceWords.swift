// Numbers as the reader's language writes them (LocaleKit), rounded so that they stand still.

import Foundation
import LocaleKit

public enum ResourceWords {
    /// A number and its sign, because they are set in different sizes.
    public struct Figure: Sendable, Equatable {
        /// The whole, as the language writes it: "%42" (tr), "42%" (en), "42 %" (de), "1.8 GB".
        public var text: String
        /// The digits inside `text`: the part set large.
        public var number: String

        public init(text: String, number: String) {
            self.text = text
            self.number = number
        }

        /// `text` around `number`: what comes before the digits and what comes after ("%" and "" in Turkish, "" and " GB").
        public var sign: (before: String, after: String) {
            guard let range = text.range(of: number) else { return ("", "") }
            return (String(text[..<range.lowerBound]), String(text[range.upperBound...]))
        }

        /// The digits of a formatted figure, with their grouping and decimal marks.
        static func digits(in text: String) -> String {
            text.firstMatch(of: /\d(?:[\d.,'\u{00A0}\u{202F} ]*\d)?/).map { String($0.output) } ?? text
        }
    }

    /// Share of one core, as Activity Monitor counts: two full cores are %200. nil below half a percent.
    public static func percent(_ share: Double?) -> Figure? {
        guard let share, share.isFinite, share >= 0.005 else { return nil }
        let value = share * 100, step: Double = value < 100 ? 1 : (value < 1000 ? 5 : 10)
        let shown = (value / step).rounded() * step
        let text = LocaleFormat.percent(shown / 100)
        return Figure(text: text, number: Figure.digits(in: text))
    }

    /// Multiples of 1024, like Activity Monitor; whole megabytes, tenths of a gigabyte.
    public static func memory(_ bytes: UInt64) -> Figure {
        let mega = Double(bytes) / 1_048_576
        let shown: Double
        if mega < 99.5 { shown = max(1, mega.rounded()) * 1_048_576 }
        else if mega < 995 { shown = (mega / 10).rounded() * 10 * 1_048_576 }
        else {
            let tenths = (mega / 1024 * 10).rounded()
            shown = (tenths < 1000 ? tenths / 10 : (tenths / 10).rounded()) * 1_073_741_824
        }
        let text = LocaleFormat.bytes(Int64(shown.rounded()))
        return Figure(text: text, number: Figure.digits(in: text))
    }

    /// "12 sec", "4 min 12 sec", "3 hr 12 min", "2 days 4 hr" (LocaleFormat). Without seconds nothing below a minute is said.
    public static func duration(_ seconds: Double, withSeconds: Bool = true) -> String {
        let total = seconds.isFinite ? max(0, seconds.rounded(.down)) : 0
        if withSeconds { return LocaleFormat.duration(total) }
        return total < 60 ? "" : LocaleFormat.duration((total / 60).rounded(.down) * 60)
    }

    /// "Opened 3 hr 12 min ago"
    public static func opened(_ seconds: Double) -> String {
        let words = duration(seconds, withSeconds: false)
        return words.isEmpty ? ResourceKitStrings.openedJustNow : ResourceKitStrings.opened(ago: words)
    }

    /// For VoiceOver: "CPU 42%, memory 1.8 GB".
    public static func spoken(_ use: ResourceUse) -> String {
        var parts: [String] = []
        if use.cpu != nil { parts.append(percent(use.cpu).map { ResourceKitStrings.cpu($0.text) } ?? ResourceKitStrings.cpuIdle) }
        parts.append(ResourceKitStrings.memory(memory(use.memory).text))
        if let gpu = percent(use.gpu) { parts.append(ResourceKitStrings.gpu(gpu.text)) }
        return parts.joined(separator: ", ")
    }
}
