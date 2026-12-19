// Every word of the split layout: preset names, the preset menu and shelf, and what a drop preview says. English source,
// translations in Resources/Localizable.xcstrings (docs/v2/i18n.md).

import Foundation
import LocaleKit

enum SplitKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: presets

    static var columns2: String { String(localized: "2 columns", bundle: bundle, comment: "Preset layout of panes: two side by side. Caption of the preset menu and the preset shelf; keep short.") }
    static var columns3: String { String(localized: "3 columns", bundle: bundle, comment: "Preset layout of panes: three side by side. Caption of the preset menu and the preset shelf; keep short.") }
    static var grid4: String { String(localized: "4 quarters", bundle: bundle, comment: "Preset layout of panes: a two by two grid. Caption of the preset menu and the preset shelf; keep short.") }
    static var grid6: String { String(localized: "3 on top, 3 below", bundle: bundle, comment: "Preset layout of panes: three in a row above, three below. Caption of the preset menu and the preset shelf; keep short.") }
    static var leftAnd2: String { String(localized: "Left half, 2 on the right", bundle: bundle, comment: "Preset layout of panes: one fills the left half, two are stacked on the right. Caption of the preset menu and the preset shelf; keep short.") }
    static var leftAnd3: String { String(localized: "Left half, 3 on the right", bundle: bundle, comment: "Preset layout of panes: one fills the left half, three are stacked on the right. Caption of the preset menu and the preset shelf; keep short.") }
    static var topAnd2: String { String(localized: "Top half, 2 below", bundle: bundle, comment: "Preset layout of panes: one fills the top half, two sit side by side below. Caption of the preset menu and the preset shelf; keep short.") }
    static var topAnd3: String { String(localized: "Top half, 3 below", bundle: bundle, comment: "Preset layout of panes: one fills the top half, three sit side by side below. Caption of the preset menu and the preset shelf; keep short.") }

    static var layout: String {
        String(localized: "Layout", bundle: bundle, comment: "Caption at the top left of the preset layouts in the split menu; one short word.")
    }

    static func layout(_ preset: String) -> String {
        String(localized: "Layout: \(preset)", bundle: bundle, comment: "VoiceOver name of a preset in the split menu. Argument: the preset's name, e.g. '2 columns'.")
    }

    static var presetLayout: String {
        String(localized: "Preset layouts", bundle: bundle, comment: "Caption of the shelf of preset layouts that appears while a pane is dragged, before the pointer is over one.")
    }

    // MARK: drop preview (a glass plate over where the pane would go; the words are hidden when the plate is too small)

    static func split(_ edge: PaneEdge) -> String {
        switch edge {
        case .left: String(localized: "Split Left", bundle: bundle, comment: "Drop preview over a pane: dropping a tab here splits this pane, the new pane on the left. Keep short.")
        case .right: String(localized: "Split Right", bundle: bundle, comment: "Drop preview over a pane: dropping a tab here splits this pane, the new pane on the right. Keep short.")
        case .top: String(localized: "Split Up", bundle: bundle, comment: "Drop preview over a pane: dropping a tab here splits this pane, the new pane on top. Keep short.")
        case .bottom: String(localized: "Split Down", bundle: bundle, comment: "Drop preview over a pane: dropping a tab here splits this pane, the new pane below. Keep short.")
        }
    }

    static func move(_ edge: PaneEdge) -> String {
        switch edge {
        case .left: String(localized: "Move Left", bundle: bundle, comment: "Drop preview while a pane is dragged: it goes to the left of this pane. Keep short.")
        case .right: String(localized: "Move Right", bundle: bundle, comment: "Drop preview while a pane is dragged: it goes to the right of this pane. Keep short.")
        case .top: String(localized: "Move Up", bundle: bundle, comment: "Drop preview while a pane is dragged: it goes above this pane. Keep short.")
        case .bottom: String(localized: "Move Down", bundle: bundle, comment: "Drop preview while a pane is dragged: it goes below this pane. Keep short.")
        }
    }

    static func splitAtEdge(_ edge: PaneEdge) -> String {
        switch edge {
        case .left: String(localized: "Split at Far Left", bundle: bundle, comment: "Drop preview at the edge of the whole layout: a new pane along its whole left side. Keep short.")
        case .right: String(localized: "Split at Far Right", bundle: bundle, comment: "Drop preview at the edge of the whole layout: a new pane along its whole right side. Keep short.")
        case .top: String(localized: "Split at Very Top", bundle: bundle, comment: "Drop preview at the edge of the whole layout: a new pane along its whole top. Keep short.")
        case .bottom: String(localized: "Split at Very Bottom", bundle: bundle, comment: "Drop preview at the edge of the whole layout: a new pane along its whole bottom. Keep short.")
        }
    }

    static func moveToEdge(_ edge: PaneEdge) -> String {
        switch edge {
        case .left: String(localized: "Move to Far Left", bundle: bundle, comment: "Drop preview at the edge of the whole layout while a pane is dragged: it goes along the whole left side. Keep short.")
        case .right: String(localized: "Move to Far Right", bundle: bundle, comment: "Drop preview at the edge of the whole layout while a pane is dragged: it goes along the whole right side. Keep short.")
        case .top: String(localized: "Move to Very Top", bundle: bundle, comment: "Drop preview at the edge of the whole layout while a pane is dragged: it goes along the whole top. Keep short.")
        case .bottom: String(localized: "Move to Very Bottom", bundle: bundle, comment: "Drop preview at the edge of the whole layout while a pane is dragged: it goes along the whole bottom. Keep short.")
        }
    }

    static var swap: String {
        String(localized: "Swap Places", bundle: bundle, comment: "Drop preview in the middle of a pane while another pane is dragged: the two change places. Keep short.")
    }
}
