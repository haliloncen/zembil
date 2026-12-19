import Foundation

/// What the user chose in the card itself and the next cards keep: whether long lines wrap (⌥Z or the header's toggle).
///
/// Not a setting of the settings window, and not carried in settings files: like the hover tips' ledger
/// (`HintTipBook`), the app keeps it in its own defaults (`stored(in:)`), and agent runs and tests keep it in memory.
@MainActor
public final class CardPreferences {
    /// Long lines wrap at words, under their own indentation (the default, as before 2026-12-19); off: one row per line and
    /// a horizontal scroller.
    public var wrapsLines: Bool {
        didSet { if wrapsLines != oldValue { onChange?(self) } }
    }

    /// After every change, to store it.
    public var onChange: ((CardPreferences) -> Void)?

    public init(wrapsLines: Bool = true) {
        self.wrapsLines = wrapsLines
    }

    /// In UserDefaults under `wrapKey`. A missing or damaged value is the default (wrap).
    public static func stored(in defaults: UserDefaults, wrapKey: String = CardPreferences.wrapKey) -> CardPreferences {
        let wraps = (defaults.object(forKey: wrapKey) as? Bool) ?? true
        let preferences = CardPreferences(wrapsLines: wraps)
        preferences.onChange = { p in defaults.set(p.wrapsLines, forKey: wrapKey) }
        return preferences
    }

    public nonisolated static let wrapKey = "smartCardWrapsLines"
}
