import AccountViewKit
import LocaleKit
import SwiftUI

/// The sections of the settings window's sidebar (feat/v2-settings-window, docs/v2/settingswindow.md), in their order,
/// which is also ⌘1 … ⌘9. Today's five sections keep their order; the pages and rows that had no room in the narrow
/// surface come after them as sections of their own: the sounds (a page of Notch), smart links and Claude accounts (rows
/// of General) and About (a button at the foot).
public enum SettingsWindowSection: String, CaseIterable, Sendable {
    case appearance, panel, shortcuts, notch, sounds, smartLinks, accounts, general, about

    /// Its name in the sidebar and over its pane, in the language shown.
    public var title: String {
        switch self {
        case .appearance: SettingsKitStrings.appearance
        case .panel: SettingsKitStrings.panel
        case .shortcuts: SettingsKitStrings.shortcuts
        case .notch: SettingsKitStrings.notch
        case .sounds: SettingsKitStrings.sounds
        case .smartLinks: SettingsKitStrings.smartLinks
        case .accounts: AccountStrings.settingsTitle
        case .general: LocaleKitStrings.general
        case .about: SettingsKitStrings.about
        }
    }

    /// The symbol on its tile. No two share a shape (`SettingsWindowSectionsTests.everyTileReadsApart`): the panel is the
    /// terminal itself, the notch its bar over the screen.
    var symbol: String {
        switch self {
        case .appearance: "paintpalette.fill"
        case .panel: "terminal.fill"
        case .shortcuts: "command"
        case .notch: "menubar.rectangle"
        case .sounds: "speaker.wave.2.fill"
        case .smartLinks: "link"
        case .accounts: "person.2.fill"
        case .general: "gearshape.fill"
        case .about: "info.circle.fill"
        }
    }

    /// The colour of its tile, one of its own for every section, as System Settings has them. Not the terminal theme's:
    /// the window follows the system's light and dark, and a theme's ANSI colours are not nine apart in every theme (One
    /// Light's green and cyan are one colour, Synthwave's blue and cyan). A little deeper on light glass than on dark.
    func tile(dark: Bool) -> UInt32 {
        switch self {
        case .appearance: dark ? 0xBF5AF2 : 0xAF52DE // purple
        case .panel: dark ? 0x0A84FF : 0x007AFF // blue
        case .shortcuts: dark ? 0x5E5CE6 : 0x5148D4 // indigo
        case .notch: dark ? 0x40C8E0 : 0x00A7C4 // cyan
        case .sounds: dark ? 0xFF375F : 0xFF2D55 // pink
        case .smartLinks: dark ? 0x30D158 : 0x28B94C // green
        case .accounts: dark ? 0xFF9F0A : 0xF28C00 // orange
        case .general: dark ? 0x8E8E93 : 0x8A8A8F // grey
        case .about: dark ? 0xFFD60A : 0xF5C400 // yellow
        }
    }

    /// A hairline above it in the sidebar: the terminal and its island, then what Zembil links to, then the app itself.
    var startsGroup: Bool { self == .smartLinks || self == .general }

    /// ⌘1 … ⌘9.
    public var number: Int { Self.allCases.firstIndex(of: self)! + 1 }

    public init?(number: Int) {
        guard (1 ... Self.allCases.count).contains(number) else { return nil }
        self = Self.allCases[number - 1]
    }
}
