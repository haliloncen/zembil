import SmartKit
import SwiftUI

/// Smart paths and links laid out for the settings window's pane (feat/v2-sw-sections-b, docs/v2/settingswindow.md, "The
/// pane"): the switch with its sentence, on or off (the surface hid it while on for room; the pane has it); while it
/// is on, "Hints on hover" and "⌘-click on a folder" side by side, each with its caption over its choices (the surface had
/// the caption beside them, squeezed into one line); and the editor for ⌘O as named tiles that wrap (six to a row at the
/// window's first size) where the surface had room for one row of icons beyond four editors. The controls are the
/// family's own, as the retired surface's row had them; only where they stand changes. One column under `SettingsWindowMetrics.twoColumns`.
///
/// No live example of a hint: the dashed underline and the tip are parts of the terminal's overlays (SmartKit's
/// `HintLineView`, `ChipView`), drawn over a live terminal's text, not views that stand alone.
struct WideSmartSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var editors: [(Editor, URL)]
    var width: CGFloat

    static let columnGap: CGFloat = 24

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        let column = split ? ((width - Self.columnGap) / 2).rounded(.down) : width
        VStack(alignment: .leading, spacing: 0) {
            GlassToggle(title: SmartKitStrings.settingTitle, detail: SmartKitStrings.settingDetail, help: SmartKitStrings.settingDetail,
                        isOn: model.smartLinks) { model.smartLinks = $0 }
            if model.smartLinks {
                VStack(alignment: .leading, spacing: 0) {
                    if split {
                        HStack(alignment: .top, spacing: Self.columnGap) {
                            hints.frame(width: column, alignment: .leading).environment(\.readingGroup, .leftColumn)
                            folders.frame(width: column, alignment: .leading).environment(\.readingGroup, .rightColumn)
                        }
                    } else {
                        hints.environment(\.readingGroup, .leftColumn)
                        folders.padding(.top, 12).environment(\.readingGroup, .rightColumn)
                    }
                    // The chosen editor by name beside the caption, as in the surface.
                    Caption(text: SmartKitStrings.editorTitle, trailing: EditorCatalog.effective(model.smartEditor, among: editors)?.name)
                        .padding(.top, 18)
                        .padding(.bottom, 8)
                    if editors.isEmpty {
                        Text(SmartKitStrings.noEditors).font(.system(size: 12)).foregroundStyle(look.label3).fixedSize(horizontal: false, vertical: true)
                    } else {
                        // Named tiles that wrap: all eight known editors take two rows at the window's first size.
                        SmartEditorTiles(editorID: model.smartEditor, editors: editors, accent: look.accent) { model.smartEditor = $0 }
                            .padding(.horizontal, -2)
                    }
                }
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .animation(look.fade, value: model.smartLinks)
    }

    /// What shows when the pointer rests on a file, folder or link without ⌘.
    private var hints: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: SmartKitStrings.hintsTitle).padding(.bottom, 6)
            LensSegments(title: SmartKitStrings.hintsTitle, choices: SmartHoverHints.allCases.map { ($0, $0.label) }, selection: model.smartHints,
                         textSize: 12, height: 30) { model.smartHints = $0 }
        }
    }

    /// ⌘-click on a folder: Finder or the card.
    private var folders: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: SmartKitStrings.folderActionTitle).padding(.bottom, 6)
            LensSegments(title: SmartKitStrings.folderActionTitle, choices: SmartFolderAction.allCases.map { ($0, $0.label) },
                         selection: model.smartFolderAction, textSize: 12, height: 30) { model.smartFolderAction = $0 }
        }
    }
}
