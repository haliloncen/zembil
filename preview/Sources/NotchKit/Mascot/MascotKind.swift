import Foundation

/// The creatures that can live beside the notch. One at a time; the user picks by looking.
public enum MascotKind: String, CaseIterable, Sendable, Codable {
    /// A terminal cursor block with eyes. Types when you work, lies down as an underscore to sleep.
    case cursor
    /// A grey tabby lying in the notch, paws and tail over the edge.
    case cat
    /// A bat that hangs from the top edge, wrapped in its wings.
    case bat
    /// A drop of liquid glass that stretches and sways from the top edge, and melts to sleep.
    case drop
    /// A woven basket let down on a rope, two eyes looking over its rim. The app is named after it.
    case zembil
    /// A small living flame that stands on the edge and burns higher the more there is to do.
    case flame

    /// The cast the settings picker shows, in its order. `cursor` and `drop` are still here for mascot-demo, but nobody is offered them.
    public static let offered: [MascotKind] = [.bat, .cat, .flame, .zembil]
    /// The main mascot: the bat of the app icon.
    public static let standard: MascotKind = .bat

    /// Name for the settings picker.
    public var title: String {
        switch self {
        case .cursor: return NotchKitStrings.cursor
        // Yarasa is a word, not a name: it is translated ("Bat"). Tekir, Alev and Zembil are the characters' proper names
        // and stay as they are in every language (the owner's decision, 2026-12-18; docs/v2/i18n.md rule 8). l10n-scan: off
        case .cat: return "Tekir"
        case .zembil: return "Zembil"
        case .flame: return "Alev"
        // l10n-scan: on
        case .bat: return NotchKitStrings.bat
        case .drop: return NotchKitStrings.drop
        }
    }
}

/// How often the mascot does something. Every level stays inside the cost budget (docs/v2/mascot.md).
public enum MascotEnergy: String, CaseIterable, Sendable, Codable {
    case calm, normal, playful

    public var title: String {
        switch self {
        case .calm: return NotchKitStrings.calm
        case .normal: return NotchKitStrings.normal
        case .playful: return NotchKitStrings.playful
        }
    }

    /// For the second mascot, in another display's capsule.
    var quieter: MascotEnergy { self == .playful ? .normal : .calm }
}
