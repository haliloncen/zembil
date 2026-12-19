import AppKit
import SwiftUI

/// Shortcuts in the settings window (feat/v2-sw-sections-a, docs/v2/settingswindow.md, "The pane"): the global key across
/// the pane, as the surface has it (the key cap that records in place, its line, and while the key is not wholly ours
/// the problem with its two ways out under it); then the app's shortcuts as key caps in two columns, the first half on the
/// left and the rest on the right, read one column after the other. One column below `SettingsWindowMetrics.twoColumns`.
struct WideShortcutsSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat

    static let columnGap: CGFloat = 24

    /// The shortcuts of each column: the first half (the larger one when they are odd) on the left.
    static func columns(_ shortcuts: [ShortcutInfo], split: Bool) -> [[ShortcutInfo]] {
        guard split, shortcuts.count > 1 else { return [shortcuts] }
        let half = (shortcuts.count + 1) / 2
        return [Array(shortcuts[..<half]), Array(shortcuts[half...])]
    }

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        let column = split ? ((width - Self.columnGap) / 2).rounded(.down) : width
        let groups = Self.columns(context.shortcuts, split: split)
        VStack(alignment: .leading, spacing: 0) {
            ShortcutRecorder(model: model, context: context)
            Caption(text: SettingsKitStrings.inTheApp).padding(.top, 18).padding(.bottom, 2)
            HStack(alignment: .top, spacing: Self.columnGap) {
                ForEach(groups.indices, id: \.self) { index in
                    lines(groups[index]).frame(width: column, alignment: .topLeading)
                        // Read one column after the other, each top to bottom.
                        .accessibilityElement(children: .contain)
                        .environment(\.readingGroup, index == 0 ? .leftColumn : .rightColumn)
                }
            }
        }
        .frame(width: width, alignment: .leading)
    }

    private func lines(_ shortcuts: [ShortcutInfo]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(shortcuts.enumerated()), id: \.offset) { index, shortcut in
                if index > 0 { Rectangle().fill(look.hairline).frame(height: 0.5) }
                ShortcutLine(shortcut: shortcut)
            }
        }
    }
}
