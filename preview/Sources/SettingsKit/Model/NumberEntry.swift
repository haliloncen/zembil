import Foundation
import LocaleKit

/// The little editor behind a clicked value: digits and one decimal mark, nothing else. Comma and point both work; the
/// text shows the language's own mark.
public struct NumberEntry: Equatable, Sendable {
    public private(set) var text = ""
    public var decimals: Int
    /// The decimal mark the text is written with: "," in Turkish, "." in English.
    public var mark: Character
    /// The old value is still shown and the first digit replaces it.
    public private(set) var isFresh: Bool

    public init(_ text: String, decimals: Int, mark: Character = ",") {
        self.text = text
        self.decimals = decimals
        self.mark = mark
        isFresh = true
    }

    public mutating func type(_ characters: String) {
        for character in characters {
            if isFresh, character.isASCII, character.isNumber || ",.".contains(character) {
                text = ""
                isFresh = false
            }
            if character.isASCII, character.isNumber {
                if let at = text.firstIndex(of: mark), text.distance(from: at, to: text.endIndex) > decimals { continue }
                if text.count < 6 { text.append(character) }
            } else if ",.".contains(character), decimals > 0, !text.contains(mark) {
                text += text.isEmpty ? "0\(mark)" : String(mark)
            }
        }
    }

    public mutating func deleteBackward() {
        if isFresh {
            text = ""
            isFresh = false
        } else if !text.isEmpty {
            text.removeLast()
        }
    }

    public var value: Double? { Double(text.replacingOccurrences(of: String(mark), with: ".")) }
}

/// Numbers as the surface shows them, in the language it is shown in: "1.40" or "1,40", "80%" or "%80", "5 sec" or
/// "5 sn". Through Foundation's formatters and the module's strings, never by hand.
public enum Readout {
    public static func plain(_ value: Double, decimals: Int = 0) -> String {
        value.formatted(.number.precision(.fractionLength(decimals)).grouping(.never).locale(SettingsKitStrings.locale))
    }

    public static func percent(_ value: Double) -> String { LocaleFormat.percent(value.rounded() / 100, locale: SettingsKitStrings.locale) }
    public static func seconds(_ value: Double, zero: String? = nil) -> String {
        value == 0 ? zero ?? SettingsKitStrings.seconds(plain(0)) : SettingsKitStrings.seconds(plain(value))
    }

    public static func contrast(_ value: Double) -> String { SettingsKitStrings.contrastRatio(plain((value * 10).rounded(.down) / 10, decimals: 1)) }

    /// What `plain` writes between the whole number and its decimals.
    static var decimalMark: Character { SettingsKitStrings.locale.decimalSeparator?.first ?? "." }
}
