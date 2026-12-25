import AppKit
import PanelKit
import SwiftUI

/// Panel in the settings window (feat/v2-sw-sections-a, docs/v2/settingswindow.md, "The pane"): the screen miniature as
/// large as the column lets it be, with Top, Center and Full under it; the panel's width, height, corners and opacity
/// beside it, each with its label and value above a track; under both, across the pane, the three kinds of background
/// with the text's contrast on their caption's line, and what the panel does when another app gets the keyboard. The
/// controls are the surface's own.
/// One column below `SettingsWindowMetrics.twoColumns`.
struct WidePanelSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat

    static let columnGap: CGFloat = 24
    /// The sliders' column at its narrowest, for the tracks' sake (160 pt of travel for the thumb).
    static let leastSliders: CGFloat = 186

    /// The value boxes of these sliders: as wide as their own longest value (four digits of points, a percentage) in the
    /// language shown, not as the window's longest value (a word such as Russian "Нормальный" makes that 86 pt).
    @MainActor static var fieldWidth: CGFloat {
        ValueField.boxWidth(fitting: [SettingsKitStrings.points(Readout.plain(2560)), SettingsKitStrings.points(Readout.plain(64)), Readout.percent(100)])
    }

    /// The sliders' column: `leastSliders`, or wider where a label and its value need more on their line (Russian
    /// "Непрозрачность"), so that every label is whole at its full size (`SettingsWindowSectionsTests.panelFitsTheFirstSize`).
    @MainActor static var slidersWidth: CGFloat {
        let S = SettingsKitStrings.self
        let widest = [S.width, S.height, S.corners, S.opacity].map { PopUpMetrics.measure($0, .systemFont(ofSize: 13)) }.max() ?? 0
        return max(leastSliders, ceil(widest) + 8 + 4 + fieldWidth)
    }
    /// The miniature is never taller than this: wider panes give their room to the sliders, so the page needs no scrolling
    /// at the window's first height at any width.
    static let tallestMiniature: CGFloat = 250
    /// Between the sliders in their column.
    static let sliderGap: CGFloat = 10
    /// No taller, so that the last row has its room at the window's first height (12 pt are left under it).
    static let swatchHeight: CGFloat = 72

    /// Where things stand at a pane of `width`: the miniature's size, the left column (the miniature and its margins, the
    /// position under it) and the sliders' column. One column: both are the pane.
    struct Columns: Equatable {
        var miniature: CGSize
        var left: CGFloat
        var right: CGFloat
        var split: Bool
    }

    @MainActor static func columns(width: CGFloat, screen: SettingsScreen) -> Columns {
        let margin = ScreenMiniature.outside
        guard width >= SettingsWindowMetrics.twoColumns else {
            let size = ScreenMiniature.size(for: screen, limit: CGSize(width: width - 2 * margin - 1, height: tallestMiniature))
            return Columns(miniature: size, left: width, right: width, split: false)
        }
        // As wide as the room beside the narrowest slider column allows, as tall as `tallestMiniature`; what it leaves
        // goes to the sliders.
        let room = width - columnGap - slidersWidth - 2 * margin
        let size = ScreenMiniature.size(for: screen, limit: CGSize(width: room - 1, height: tallestMiniature))
        let left = size.width + 2 * margin
        return Columns(miniature: size, left: left, right: width - columnGap - left, split: true)
    }

    var body: some View {
        let screen = context.screen()
        let columns = Self.columns(width: width, screen: screen)
        let grid = PanelSection.grid(model, context, screen: screen)
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: SettingsKitStrings.positionAndSize, trailing: SettingsKitStrings.grid(columns: grid.columns, rows: grid.rows))
                .padding(.bottom, 6)
            if columns.split {
                HStack(alignment: .top, spacing: Self.columnGap) {
                    place(screen: screen, columns: columns).frame(width: columns.left).environment(\.readingGroup, .leftColumn)
                    sliders(screen: screen).frame(width: columns.right).padding(.top, ScreenMiniature.outside - 4)
                        .environment(\.readingGroup, .rightColumn)
                }
            } else {
                place(screen: screen, columns: columns).environment(\.readingGroup, .leftColumn)
                sliders(screen: screen).padding(.top, 10).environment(\.readingGroup, .rightColumn)
            }
            background.padding(.top, columns.split ? 16 : 14).environment(\.readingGroup, .below)
            leaving.environment(\.readingGroup, .below)
        }
        .frame(width: width, alignment: .leading)
        .animation(look.surface, value: model.backdrop == .opaque)
    }

    /// The miniature, centred in its column with room for its bezel and the pointer's reach at its edges, and the three
    /// positions under it.
    private func place(screen: SettingsScreen, columns: Columns) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ScreenMiniature(model: model, context: context, screen: screen, limit: columns.miniature)
                .frame(width: columns.miniature.width, height: columns.miniature.height)
                .padding(ScreenMiniature.outside)
                .frame(maxWidth: .infinity)
            LensSegments(title: SettingsKitStrings.position, choices: PanelPreset.arrangements.map { ($0, $0.label) }, selection: model.position) { choice in
                withAnimation(look.settle) { model.position = choice }
            }
            .padding(.top, 8)
        }
    }

    /// The panel's size and its look: each slider with its label and value above its track, so that the track has the
    /// column's whole width. An opaque panel has no opacity to set.
    private func sliders(screen: SettingsScreen) -> some View {
        let usable = PanelPlacement(screen).usable
        let own = model.position.defaultSize
        let field = Self.fieldWidth
        return VStack(alignment: .leading, spacing: Self.sliderGap) {
            StackedSliderRow(title: SettingsKitStrings.width, value: model.width, scale: PanelSection.sizeScale(own.width), defaultValue: own.width,
                             unit: 100 / usable.width, fieldWidth: field, format: { SettingsKitStrings.points(Readout.plain((usable.width * $0 / 100).rounded())) }) { value, phase in
                withAnimation(look.follow) { model.write(.size, phase, value, to: \.width) }
            }
            StackedSliderRow(title: SettingsKitStrings.height, value: model.height, scale: PanelSection.sizeScale(own.height), defaultValue: own.height,
                             unit: 100 / usable.height, fieldWidth: field, format: { SettingsKitStrings.points(Readout.plain((usable.height * $0 / 100).rounded())) }) { value, phase in
                withAnimation(look.follow) { model.write(.size, phase, value, to: \.height) }
            }
            StackedSliderRow(title: SettingsKitStrings.corners, value: model.cornerRadius, scale: PanelSection.cornerScale, defaultValue: 26, fieldWidth: field,
                             format: { SettingsKitStrings.points(Readout.plain($0)) }) { value, phase in
                withAnimation(look.follow) { model.write(.cornerRadius, phase, value, to: \.cornerRadius) }
            }
            if model.backdrop != .opaque {
                StackedSliderRow(title: SettingsKitStrings.opacity, value: model.opacity, scale: PanelSection.opacityScale, defaultValue: 0.8, unit: 0.01, fieldWidth: field,
                                 format: { Readout.percent($0 * 100) }) {
                    model.write(.opacity, $1, $0, to: \.opacity)
                }
                .transition(.opacity)
            }
        }
    }

    /// The three kinds of background across the pane; the text's contrast over the worst desktop on their caption's line,
    /// where it answers both the kind and the opacity.
    private var background: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Caption(text: SettingsKitStrings.background).fixedSize()
                Spacer(minLength: 8)
                ContrastLine(model: model, context: context).fixedSize()
            }
            .padding(.bottom, 10)
            BackdropSwatches(model: model, wallpaper: context.wallpaper, width: width, height: Self.swatchHeight)
        }
    }

    /// What the panel does when another app gets the keyboard: one choice of three, because two switches make the page scroll.
    /// The way back stands on the caption's line, and only while there is something to bring back and the shortcut is wholly
    /// Zembil's.
    private var leaving: some View {
        let S = SettingsKitStrings.self
        let key = context.hotKeyStatus.shownLabel(for: model.hotKey)
        let wayBack = model.onFocusLoss == .stay || key.isEmpty ? nil : S.bringsItBack(key)
        return VStack(alignment: .leading, spacing: 0) {
            Caption(text: S.whenYouSwitchApps, trailing: wayBack, tells: true)
                .padding(.top, 14).padding(.bottom, 6)
            LensSegments(title: S.whenYouSwitchApps, choices: SettingsFocusLoss.allCases.map { ($0, $0.label) }, selection: model.onFocusLoss, help: wayBack) { choice in
                withAnimation(look.settle) { model.onFocusLoss = choice }
            }
        }
    }
}

/// The text's contrast over the desktop at its worst, as a ratio, with a warning below what reads comfortably.
struct ContrastLine: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext

    var body: some View {
        let value = PanelSection.contrast(model, context)
        let isLow = value < Contrast.comfortable
        HStack(spacing: 5) {
            Text(SettingsKitStrings.textContrast).foregroundStyle(look.label2)
            if isLow { Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 10)).foregroundStyle(look.warning) }
            Text(Readout.contrast(value)).fontWeight(.semibold).monospacedDigit().foregroundStyle(isLow ? look.warning : look.label)
                .contentTransition(.numericText(value: value))
        }
        .font(.system(size: 12))
        .lineLimit(1)
        .frame(height: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SettingsKitStrings.textContrast)
        .accessibilityValue(isLow ? SettingsKitStrings.lowContrast(Readout.contrast(value)) : Readout.contrast(value))
    }
}
