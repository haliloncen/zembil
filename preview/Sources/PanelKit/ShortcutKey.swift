import AppKit

/// What a key means as a ⌘ shortcut, as a menu's key equivalent would match it. Zembil is an accessory app without a main
/// menu, so nothing gives it the Latin letter on layouts that type none: on Russian or Ukrainian ⌘W alone types "ц".
/// First what the key types with its modifiers (a layout's own ⌘ map gives the Latin letter), then what it types alone
/// (Dvorak's ⌘W is where QWERTY has the comma, and stays ⌘W), and only when neither is Latin the key's place on the ANSI
/// keyboard. The settings window's keys follow the same rule (`SettingsWindowView.isKey`).
public enum ShortcutKey {
    /// The ANSI places of the letters and marks the panel's shortcuts use.
    static let places: [UInt16: String] = [0: "a", 2: "d", 13: "w", 17: "t", 43: ",", 46: "m"]

    /// The lowercased Latin letter or mark of the shortcut, nil when the key has none.
    public static func character(_ event: NSEvent) -> String? {
        let typed = [event.characters, event.charactersIgnoringModifiers].compactMap { $0?.lowercased() }
        if let latin = typed.first(where: isLatin) { return latin }
        return places[event.keyCode]
    }

    static func isLatin(_ text: String) -> Bool {
        guard text.unicodeScalars.count == 1, let scalar = text.unicodeScalars.first else { return false }
        return scalar.isASCII && (scalar.properties.isAlphabetic || ",.;/".unicodeScalars.contains(scalar))
    }
}
