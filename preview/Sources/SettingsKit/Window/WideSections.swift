import AppKit
import SwiftUI

// The two sections laid out for the settings window's wider pane (feat/v2-settings-window, the prototype's examples of the
// direction; docs/v2/settingswindow.md, "The pane"). The controls are the surface's own; only where they stand changes.
// Below `SettingsWindowMetrics.twoColumns` both fall back to one column.

// MARK: - Appearance

/// Where the theme cards are in the window: the dark ones and the light ones side by side (four columns and two) when the
/// pane is wide, one group under the other when it is not. The cards grow with the pane. "More themes" has one place in
/// every language and at every width: under the cards, at the gallery's trailing edge, so that it reads as the whole
/// gallery's and not as one group's.
@MainActor
struct ThemeGridLayout: Equatable {
    var card: CGSize
    var frames: [CGRect] = []
    /// The two group captions: whether light, and where.
    var captions: [(isLight: Bool, origin: CGPoint)] = []
    var height: CGFloat = 0
    var split: Bool
    /// Where "More themes" stands: under the last row of cards and their names, its trailing edge at the gallery's.
    var disclosure: CGRect = .zero
    /// The cards and their names, the part that takes the pointer (`ChoiceSurface`); the captions and "More themes" lie
    /// outside it.
    var cards: CGRect = .zero

    static let gap: CGFloat = 10
    static let groupGap: CGFloat = 22
    static let name: CGFloat = 20
    static let rowGap: CGFloat = 7
    static let caption: CGFloat = 26
    /// Between the last names and "More themes", and the capsule's own height (`DisclosureCapsule`).
    static let disclosureGap: CGFloat = 6, disclosureHeight: CGFloat = 22
    /// The surface's card: the window's are never smaller.
    static let least = GalleryLayout.card

    init(width: CGFloat, dark: Int, light: Int, split: Bool) {
        self.split = split
        let gap = Self.gap
        var right: CGFloat
        if split {
            let w = max(Self.least.width, ((width - 4 * gap - Self.groupGap) / 6).rounded(.down))
            card = CGSize(width: w, height: (w * Self.least.height / Self.least.width).rounded())
            let pitch = card.height + Self.name + Self.rowGap
            let lightX = 4 * w + 3 * gap + Self.groupGap
            captions = [(false, .zero), (true, CGPoint(x: lightX, y: 0))]
            for i in 0 ..< dark { frames.append(CGRect(x: CGFloat(i % 4) * (w + gap), y: Self.caption + CGFloat(i / 4) * pitch, width: w, height: card.height)) }
            for i in 0 ..< light { frames.append(CGRect(x: lightX + CGFloat(i % 2) * (w + gap), y: Self.caption + CGFloat(i / 2) * pitch, width: w, height: card.height)) }
            right = lightX + 2 * w + gap
        } else {
            let columns = max(4, Int((width + gap) / (Self.least.width + 12 + gap)))
            let w = ((width - CGFloat(columns - 1) * gap) / CGFloat(columns)).rounded(.down)
            card = CGSize(width: w, height: (w * Self.least.height / Self.least.width).rounded())
            let pitch = card.height + Self.name + Self.rowGap
            var y: CGFloat = 0
            for (count, isLight) in [(dark, false), (light, true)] where count > 0 {
                captions.append((isLight, CGPoint(x: 0, y: y)))
                y += Self.caption
                for i in 0 ..< count { frames.append(CGRect(x: CGFloat(i % columns) * (w + gap), y: y + CGFloat(i / columns) * pitch, width: w, height: card.height)) }
                y += CGFloat((count + columns - 1) / columns) * pitch + 6
            }
            right = CGFloat(columns) * (w + gap) - gap
        }
        let names = (frames.map(\.maxY).max() ?? Self.caption) + Self.name
        cards = CGRect(x: 0, y: Self.caption, width: width, height: names - Self.caption)
        disclosure = CGRect(x: right - Self.disclosureWidth, y: names + Self.disclosureGap, width: Self.disclosureWidth, height: Self.disclosureHeight)
        height = disclosure.maxY
    }

    /// A group caption's width (GroupCaption: the 10 pt symbol, 6 apart, the word).
    @MainActor static func captionWidth(isLight: Bool) -> CGFloat {
        16 + PopUpMetrics.measure(isLight ? SettingsKitStrings.lightThemes : SettingsKitStrings.darkThemes, .systemFont(ofSize: 12, weight: .semibold))
    }

    /// "More themes" or "Fewer themes", whichever is longer, so that the capsule keeps its place when it is pressed
    /// (DisclosureCapsule: 10 on each side, the word, 5, the chevron).
    @MainActor static var disclosureWidth: CGFloat {
        let font = NSFont.systemFont(ofSize: 11, weight: .medium)
        return 20 + max(PopUpMetrics.measure(SettingsKitStrings.moreThemes, font), PopUpMetrics.measure(SettingsKitStrings.fewerThemes, font)) + 5 + 9
    }

    nonisolated static func == (a: Self, b: Self) -> Bool { a.frames == b.frames && a.height == b.height && a.disclosure == b.disclosure }
}

/// Every theme as a living card, larger than the surface's; the twelve of design B first, "More themes" shows the rest
/// (the pane scrolls then; nothing scrolls inside the grid).
struct WideThemeGrid: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var width: CGFloat
    var split: Bool
    @Binding var showsAll: Bool

    @State private var hover: ChoiceSurface.Hover?
    @State private var pressed: Int?
    @State private var isFocused = false

    var body: some View {
        let shown = ThemeCatalog.shown(all: showsAll, chosen: model.themeID)
        let themes = shown.dark + shown.light
        let layout = ThemeGridLayout(width: width, dark: shown.dark.count, light: shown.light.count, split: split)
        let selected = themes.firstIndex { $0.id == model.theme.id } ?? 0
        ZStack(alignment: .topLeading) {
            ForEach(layout.captions.indices, id: \.self) { i in
                GroupCaption(isLight: layout.captions[i].isLight).offset(x: layout.captions[i].origin.x, y: layout.captions[i].origin.y + 2)
            }
            ForEach(Array(themes.enumerated()), id: \.element.id) { index, theme in
                ThemeCard(theme: theme, family: model.fontFamily, hover: hover?.index == index ? hover?.offset : nil,
                          isPressed: pressed == index, isSelected: index == selected, size: layout.card)
                    .frame(width: layout.card.width)
                    .offset(x: layout.frames[index].minX, y: layout.frames[index].minY)
                    .zIndex(hover?.index == index ? 2 : 0)
                    .transition(.opacity)
            }
            GlidingRing(frame: layout.frames[selected], cornerRadius: 10, isFocused: isFocused)
                .id(showsAll)
                .transition(.opacity)
                .zIndex(1)
            // Only over the cards and their names: the capsule under them takes its own clicks.
            let area = layout.cards
            ChoiceSurface(title: SettingsKitStrings.theme, labels: themes.map(\.name),
                          frames: layout.frames.map { $0.union(CGRect(x: $0.minX, y: $0.maxY, width: $0.width, height: ThemeGridLayout.name)).offsetBy(dx: 0, dy: -area.minY) },
                          selected: selected, hover: $hover, pressed: $pressed, onFocus: { isFocused = $0 }) { model.themeID = themes[$0].id }
                .frame(width: area.width, height: area.height)
                .padding(.top, area.minY)
                .zIndex(3)
            DisclosureCapsule(title: showsAll ? SettingsKitStrings.fewerThemes : SettingsKitStrings.moreThemes, isOpen: showsAll) {
                withAnimation(look.surface) { showsAll.toggle() }
            }
            .frame(width: layout.disclosure.width, height: layout.disclosure.height, alignment: .trailing)
            .padding(.leading, layout.disclosure.minX)
            .padding(.top, layout.disclosure.minY)
            .zIndex(4)
        }
        .frame(width: width, height: layout.height, alignment: .topLeading)
    }
}

/// Appearance in the window: the themes across the pane; the font and the tab title beside a preview at the real size, as
/// tall as their column; the size and the line spacing side by side under the preview they shape, each with its label and
/// value above a track half the pane wide.
struct WideAppearanceSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat

    @State private var showsAll = false

    static let columnGap: CGFloat = 24
    /// The text's column: the font carousel's three cards and the tab title's four segments need this much in every
    /// language.
    static let controls: CGFloat = 300

    /// The width of the left column at a pane of `width` (two columns).
    static func controlsWidth(_ width: CGFloat) -> CGFloat { max(controls, ((width - columnGap) * 0.55).rounded(.down)) }

    /// A slider's track under its label and value: half the pane, less half the gap.
    static func trackWidth(_ width: CGFloat) -> CGFloat { ((width - columnGap) / 2).rounded(.down) }

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        VStack(alignment: .leading, spacing: 0) {
            WideThemeGrid(model: model, width: width, split: split, showsAll: $showsAll)
            if split {
                let left = Self.controlsWidth(width)
                // The preview is as tall as the text's column (no empty block beside it), whatever the size: at a larger
                // size it shows fewer of its lines, as a terminal does.
                HStack(alignment: .top, spacing: Self.columnGap) {
                    textControls(width: left).environment(\.readingGroup, .leftColumn)
                    FontPreview(model: model, width: width - left - Self.columnGap, fills: true)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .environment(\.readingGroup, .rightColumn)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
            } else {
                textControls(width: width).padding(.top, 12).environment(\.readingGroup, .leftColumn)
                FontPreview(model: model, width: width).padding(.top, 14).environment(\.readingGroup, .rightColumn)
            }
            HStack(alignment: .top, spacing: Self.columnGap) {
                StackedSliderRow(title: SettingsKitStrings.fontSize, value: model.fontSize, scale: AppearanceSection.fontScale, defaultValue: 14,
                                 format: { SettingsKitStrings.points(Readout.plain($0)) }) {
                    model.write(.fontSize, $1, $0, to: \.fontSize)
                }
                .frame(width: Self.trackWidth(width))
                .environment(\.readingGroup, .below)
                StackedSliderRow(title: SettingsKitStrings.lineSpacing, value: model.lineHeight, scale: AppearanceSection.lineScale, defaultValue: 1.4, decimals: 2,
                                 format: { Readout.plain($0, decimals: 2) }) {
                    model.write(.lineHeight, $1, $0, to: \.lineHeight)
                }
                .frame(width: Self.trackWidth(width))
                .environment(\.readingGroup, .belowRight)
            }
            .padding(.top, 12)
        }
    }

    private func textControls(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: SettingsKitStrings.text).padding(.bottom, 4)
            FontCarousel(model: model, families: context.fontFamilies, width: width)
            TabTitleRow(model: model).padding(.top, 14)
        }
        .frame(width: width, alignment: .leading)
    }
}

/// The chosen theme, font, size and line height as the terminal will show them: lines at the real size, one under the other
/// at the real line height. The surface had no room for it; there the font's own card in the carousel was the preview.
struct FontPreview: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var width: CGFloat
    /// Beside the text's column: as tall as the column, the lines at the top as in a terminal (as many as fit at the size
    /// chosen), the rest its background.
    var fills = false

    /// The terminal's height for its four lines at this size and line height (`MiniTerminal`: 14 pt above the first line,
    /// four lines and a little under the last).
    static func height(fontSize: CGFloat, lineHeight: CGFloat) -> CGFloat { (15 + 4.6 * fontSize * lineHeight).rounded() }

    /// The widest of its lines at a size, in points from the terminal's left edge (the cursor after the last line
    /// included). The first line is the prompt without its folder: a folder's name in some languages would not fit
    /// beside the text's column at the largest size.
    @MainActor static func widestLine(family: String, fontSize: CGFloat) -> CGFloat {
        MiniTerminal.lineWidths(family: family, fontSize: fontSize, folder: false).max() ?? 0
    }

    var body: some View {
        let theme = model.theme
        let line = model.fontSize * model.lineHeight
        let height = Self.height(fontSize: model.fontSize, lineHeight: model.lineHeight)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: model.fontFamily, trailing: SettingsKitStrings.points(Readout.plain(model.fontSize))).padding(.bottom, 4)
            MiniTerminal(theme: theme, family: model.fontFamily, fontSize: model.fontSize, pitch: line, folder: false)
                .frame(width: width)
                .frame(minHeight: fills ? 0 : height, maxHeight: fills ? .infinity : height)
                .clipShape(shape)
                .overlay(shape.strokeBorder(theme.isDark ? Color.white.opacity(0.16) : .black.opacity(0.13), lineWidth: 1))
                .shadow(color: .black.opacity(look.dark ? 0.35 : 0.12), radius: 6, y: 3)
                .animation(look.follow, value: model.fontSize)
                .animation(look.follow, value: model.lineHeight)
                .accessibilityHidden(true)
        }
        .frame(width: width, alignment: .leading)
    }
}

// MARK: - Notch

/// A slider with its label and value on a line above it, so that the track has the column's whole width: the window's
/// columns are narrower than the surface's line, and a long language's label no longer shortens the track.
struct StackedSliderRow: View {
    @Environment(\.look) private var look
    var title: String
    var value: Double
    var scale: SliderScale
    var defaultValue: Double
    var decimals = 0
    var unit = 1.0
    /// The value's box; nil: `ValueField.width`, as wide as the window's longest value.
    var fieldWidth: CGFloat? = nil
    var format: (Double) -> String
    var set: (Double, ControlPhase) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title).font(.system(size: 13)).foregroundStyle(look.label).lineLimit(1).minimumScaleFactor(0.8).accessibilityHidden(true)
                Spacer(minLength: 4)
                ValueField(title: title, text: format(value), digits: Readout.plain(value / unit, decimals: decimals), decimals: decimals, fieldWidth: fieldWidth) {
                    set(scale.quantised($0 * unit), .jump)
                }
            }
            .frame(height: 26)
            GlassSlider(title: title, value: value, scale: scale, defaultValue: defaultValue, format: format, set: set)
        }
    }
}

/// Notch in the window: the stage across the pane with the states under it, then the character on the left and the
/// island's switches and times on the right.
struct WideNotchSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat
    /// The speaker capsule on the stage goes to the Sounds section.
    var openSounds: (() -> Void)?

    @State private var state = NotchStageState.idle

    static let stageHeight: CGFloat = 150
    static let columnGap: CGFloat = 24

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        let column = split ? ((width - Self.columnGap) / 2).rounded(.down) : width
        VStack(alignment: .leading, spacing: 0) {
            NotchStage(model: model, context: context, state: state, openSounds: openSounds, width: width, stageHeight: Self.stageHeight, plainMenuBar: true)
            LensSegments(title: SettingsKitStrings.previewedState, choices: NotchStageState.allCases.map { ($0, $0.label) }, selection: model.notchStatus ? state : .idle,
                         textSize: 12, height: 30) { state = $0 }
                .padding(.top, 10)
                .opacity(model.notchStatus ? 1 : 0.4)
                .allowsHitTesting(model.notchStatus)
            if split {
                HStack(alignment: .top, spacing: Self.columnGap) {
                    character(width: column).environment(\.readingGroup, .leftColumn)
                    island(width: column).environment(\.readingGroup, .rightColumn)
                }
                .padding(.top, 14)
            } else {
                character(width: column).padding(.top, 12).environment(\.readingGroup, .leftColumn)
                island(width: column).padding(.top, 12).environment(\.readingGroup, .rightColumn)
            }
        }
        .animation(look.surface, value: model.mascotID)
    }

    @ViewBuilder private func character(width: CGFloat) -> some View {
        if !context.mascots.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Caption(text: SettingsKitStrings.mascot).padding(.bottom, 7)
                // As many to a row as keep a card wider than the character standing in it.
                let choices = context.mascots.count + 1
                MascotPicker(model: model, context: context, width: width, columns: max(2, min(choices, Int((width + 9) / (70 + 9)))))
                if context.mascots.first(where: { $0.id == model.mascotID })?.canHang == true {
                    PlaceRow(model: model).padding(.top, 4).transition(.opacity)
                }
                if model.mascotID != nil {
                    EnergyRow(model: model).padding(.top, 4).transition(.opacity)
                }
            }
            .frame(width: width, alignment: .leading)
        }
    }

    private func island(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GlassToggle(title: SettingsKitStrings.showStatusWhileHidden, isOn: model.notchStatus) { model.notchStatus = $0 }
            GlassToggle(title: SettingsKitStrings.detailsOnHover, isOn: model.notchHoverDetails) { model.notchHoverDetails = $0 }
            GlassToggle(title: SettingsKitStrings.menuBarWithoutNotch, isOn: model.capsuleWithoutNotch) { model.capsuleWithoutNotch = $0 }
            StackedSliderRow(title: SettingsKitStrings.minimumTime, value: model.notchMinimumSeconds, scale: NotchSection.minimumScale, defaultValue: 10,
                             format: { Readout.seconds($0) }) {
                model.write(.notchMinimumSeconds, $1, $0, to: \.notchMinimumSeconds)
            }
            .padding(.top, 8)
            StackedSliderRow(title: SettingsKitStrings.staysOpen, value: model.notchCardSeconds, scale: NotchSection.cardScale, defaultValue: 5,
                             format: { Readout.seconds($0, zero: SettingsKitStrings.off) }) {
                model.write(.notchCardSeconds, $1, $0, to: \.notchCardSeconds)
            }
            .padding(.top, 6)
        }
        .frame(width: width, alignment: .leading)
    }
}
