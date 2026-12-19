/// The digit keys by their place on the keyboard, not by what they type. On Turkish Q some of the number row needs ⌥, and
/// on AZERTY the row types & é " ' ( … without ⇧, so ⌘1 … ⌘9 (tabs in the panel, sections in the settings window) go by key
/// code, as the app's other position keys do (⌘] and ⌘[, ⌃⌘=).
public enum NumberRow {
    /// The key codes of 1 … 9, in that order.
    public static let keyCodes: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]

    /// 1 … 9 for a key of the number row, nil for any other key.
    public static func digit(keyCode: UInt16) -> Int? { keyCodes.firstIndex(of: keyCode).map { $0 + 1 } }
}
