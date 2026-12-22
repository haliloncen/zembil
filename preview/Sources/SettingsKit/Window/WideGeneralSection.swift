import AppKit
import LocaleKit
import SwiftUI

extension VerticalAlignment {
    private enum FirstControl: AlignmentID {
        static func defaultValue(in d: ViewDimensions) -> CGFloat { d[.top] }
    }

    /// The line of a column's first control, for columns that stand side by side: a switch beside a pop-up button that
    /// has a caption above it stands on the button's line, not on the caption's.
    static let firstControl = VerticalAlignment(FirstControl.self)
}

/// General in the settings window (feat/v2-sw-sections-a, docs/v2/settingswindow.md, "The pane"): the language on the
/// left, "Open at login" on the right on the language button's line, each with what may come under it (the next-launch
/// line; the wait for approval and its button, or a failed turn). The surface's rows, unchanged; the smart links and the
/// Claude accounts have sections of their own. One column below `SettingsWindowMetrics.twoColumns`, and also where the
/// right column would be too narrow for its words. Under both, across the pane: "Bring back tabs when Zembil opens"
/// with what comes back (feat/session-restore, docs/v2/tabs.md, "Restoring tabs").
struct WideGeneralSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat

    static let columnGap: CGFloat = 24
    /// The language's column is never narrower than the surface's: the list hangs from the button at its width, and every
    /// language's two names fit there (`SettingsWindowSectionsTests.generalFitsTheFirstSize`).
    static var leastLanguage: CGFloat { SurfaceMetrics.contentWidth }

    /// What the right column needs: the button that opens Login Items, whole on its line (it does not wrap), and the
    /// switch with its title's longest word beside it.
    @MainActor static var leastLogin: CGFloat {
        let button = 26 + PopUpMetrics.measure(SettingsKitStrings.openLoginItems, .systemFont(ofSize: 12.5, weight: .medium))
        let word = SettingsKitStrings.openAtLogin.split(separator: " ").map { PopUpMetrics.measure(String($0), .systemFont(ofSize: 13)) }.max() ?? 0
        return max(button, word + 12 + 48)
    }

    /// The two columns' widths at a pane of `width`, or nil for one column.
    @MainActor static func columns(width: CGFloat) -> (left: CGFloat, right: CGFloat)? {
        guard width >= SettingsWindowMetrics.twoColumns else { return nil }
        let left = max(leastLanguage, ((width - columnGap) * 0.6).rounded(.down))
        let right = width - columnGap - left
        return right >= leastLogin ? (left, right) : nil
    }

    /// Space between the columns and the row under them.
    static let restoreGap: CGFloat = 22

    var body: some View {
        VStack(alignment: .leading, spacing: Self.restoreGap) {
            columns
            // The same switch as the quit warning's box; the line says what comes back and what does not. Across the pane,
            // its switch under "Open at login"'s.
            GlassToggle(title: SettingsKitStrings.restoreTabs, detail: SettingsKitStrings.restoreTabsDetail, isOn: model.restoreTabs) { model.restoreTabs = $0 }
                .frame(width: width, alignment: .leading)
                .environment(\.readingGroup, .below)
        }
        .frame(width: width, alignment: .topLeading)
    }

    @ViewBuilder private var columns: some View {
        Group {
            if let columns = Self.columns(width: width) {
                HStack(alignment: .firstControl, spacing: Self.columnGap) {
                    LanguageRow(preference: context.language).frame(width: columns.left, alignment: .leading)
                        .environment(\.readingGroup, .leftColumn)
                    OpenAtLoginRow(preference: context.loginItem).frame(width: columns.right, alignment: .leading)
                        .environment(\.readingGroup, .rightColumn)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    LanguageRow(preference: context.language).environment(\.readingGroup, .leftColumn)
                    OpenAtLoginRow(preference: context.loginItem).padding(.top, 16).environment(\.readingGroup, .rightColumn)
                }
            }
        }
        .frame(width: width, alignment: .topLeading)
    }
}
