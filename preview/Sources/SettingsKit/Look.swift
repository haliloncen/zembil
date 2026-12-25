import AppKit
import PanelKit
import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// Colours of the surface. Labels follow design B; the accent is the terminal theme's own blue, so the controls belong
/// to the theme that is being looked at.
struct Look: Equatable {
    var theme = ThemeCatalog.palette(ThemeCatalog.defaultID)
    var increasedContrast = false
    var reduceMotion = false
    /// Reduce Transparency: what floats over the surface (an open list) is solid instead of glass.
    var reducedTransparency = false
    /// The settings window's own palette: the window follows macOS light or dark, not the terminal theme (owner,
    /// 2026-12-19), so its glass, labels and rims are the house palette of the system's appearance (`house(dark:)`), and
    /// browsing themes never turns it from dark to light. The accent and the other tones are still the theme's, lifted to
    /// read on that palette. `theme` stays the terminal's, for what pictures the terminal (miniatures, swatches). nil: the
    /// theme's own (the surface in the panel).
    var chrome: TerminalPalette?

    /// What the controls and the glass are drawn on.
    var base: TerminalPalette { chrome ?? theme }
    var dark: Bool { base.isDark }
    var label: Color { dark ? .white.opacity(0.95) : .black.opacity(0.88) }
    var label2: Color { dark ? .white.opacity(increasedContrast ? 0.92 : 0.72) : .black.opacity(increasedContrast ? 0.84 : 0.62) }
    var label3: Color { dark ? .white.opacity(increasedContrast ? 0.8 : 0.46) : .black.opacity(increasedContrast ? 0.74 : 0.46) }
    var hairline: Color { dark ? .white.opacity(increasedContrast ? 0.5 : 0.13) : .black.opacity(increasedContrast ? 0.5 : 0.11) }
    /// Wells: the track, the segmented control, an empty card.
    var well: Color { dark ? .black.opacity(0.24) : .black.opacity(0.07) }
    var wellRim: Color { dark ? .white.opacity(increasedContrast ? 0.5 : 0.09) : .black.opacity(increasedContrast ? 0.5 : 0.08) }
    var raised: Color { dark ? .white.opacity(0.09) : .white.opacity(0.55) }
    /// A small raised capsule or card that is not a well (a button, "More", the chosen font): dark, a white tint; light,
    /// a faint grey, as white on the window's near-white wash all but disappears (review round 2 of feat/v2-settings-window).
    func capsuleFill(hovered: Bool) -> Color { dark ? .white.opacity(hovered ? 0.18 : 0.10) : .black.opacity(hovered ? 0.08 : 0.05) }
    /// Light only: the hairline that draws such a capsule or card on the wash (dark: the rim alone does). Clear in dark.
    var capsuleEdge: Color { dark ? .clear : .black.opacity(increasedContrast ? 0.5 : 0.10) }
    /// The off switch's track: in light deeper than a well (black 0.10), so that an off switch reads on the wash.
    var toggleTrack: Color { dark ? well : .black.opacity(0.10) }
    var accent: Color { Color(hex: accentHex) }
    var accentHex: UInt32 { chrome.map { Contrast.lifted(theme.ansi[4], on: $0.background, towards: $0.foreground, ratio: 3) } ?? theme.accent }
    var accent2: Color { Color(hex: tone(dark ? 6 : 5)) }
    var good: Color { Color(hex: tone(2)) }
    var bad: Color { Color(hex: tone(1)) }

    /// One of the theme's ANSI colours as the controls show it: on the window's palette, lifted to read there.
    func tone(_ index: Int) -> UInt32 {
        chrome.map { Contrast.lifted(theme.ansi[index], on: $0.background, towards: $0.foreground, ratio: 3) } ?? theme.ansi[index]
    }

    /// The house palette of each appearance: Wombat (the default theme) in dark, Gün in light.
    static func house(dark: Bool) -> TerminalPalette { ThemeCatalog.palette(dark ? ThemeCatalog.defaultID : "gun") }
    /// Text that needs attention; readable on both kinds of glass.
    var warning: Color { dark ? Color(hex: 0xFFB340) : Color(hex: 0x9A5200) }
    var knob: Color { .white }

    func spring(_ response: Double, _ damping: Double) -> Animation? {
        reduceMotion ? nil : .spring(response: response, dampingFraction: damping)
    }

    /// The two edges of a travelling lens: the leading one runs ahead, the other follows.
    var lensLead: Animation? { spring(0.22, 0.78) }
    var lensTrail: Animation? { spring(0.36, 0.76) }
    var swell: Animation? { spring(0.30, 0.62) }
    var settle: Animation? { spring(0.34, 0.74) }
    var follow: Animation? { reduceMotion ? nil : .interactiveSpring(response: 0.11, dampingFraction: 0.86) }
    /// Design B: settings and menus.
    var surface: Animation { reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.30, dampingFraction: 0.84) }
    var fade: Animation { .easeOut(duration: 0.16) }
}

extension EnvironmentValues {
    @Entry var look = Look()
    /// The section is taller than the surface: vertical scrolling belongs to the page, not to the slider under the pointer.
    @Entry var pageScrolls = false
    @Entry var surface: SurfaceState?
    /// Where a control stands in the reading order of the settings window's pane (`SettingsWindowView.focusOrder`): the
    /// pane reads group by group, each top to bottom, so that two columns are read one after the other, not across.
    @Entry var readingGroup = ReadingGroup.pane
}

/// The settings window's reading groups, in their order. A section laid out in columns names its columns; everything else
/// is `pane` and is read top to bottom, then left to right.
enum ReadingGroup: Int, Comparable {
    case pane, leftColumn, rightColumn
    /// Under the two columns: what spans the pane, or the left one of two controls side by side, each with its label
    /// above it; then the right one.
    case below, belowRight
    /// The foot's card at the pane's lower edge (a file's changes, Apply), after the section.
    case footCard
    /// Export, Import and Tour at the foot of the sidebar: the last stops.
    case sidebarFoot

    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

extension View {
    /// While `active`, Escape and the app's shortcuts go to this control (`SettingsWindowView.wantsEveryKey`). `stop` is called
    /// when the surface leaves its window in the middle of it.
    func holdsKeys(_ active: Bool, stop: @escaping () -> Void) -> some View { modifier(HoldsKeys(active: active, stop: stop)) }
}

private struct HoldsKeys: ViewModifier {
    @Environment(\.surface) private var surface
    @State private var isCounted = false
    var active: Bool
    var stop: () -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: active, initial: true) { count(active) }
            .onChange(of: surface?.isShown) { if surface?.isShown == false, active { stop() } }
            .onDisappear {
                if active { stop() }
                count(false)
            }
    }

    private func count(_ on: Bool) {
        guard on != isCounted else { return }
        isCounted = on
        surface?.keyHolders += on ? 1 : -1
    }
}

/// A light tap on the trackpad, only while a finger is doing the dragging.
@MainActor
enum Haptics {
    static func snap() { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
    static func level() { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
}

/// Glass rim: the light comes from the top left, as on the rest of design B.
struct Rim<S: InsettableShape>: View {
    @Environment(\.look) private var look
    var shape: S
    var strength = 1.0
    /// For thumbs and lenses. A stroke with a gradient is a picture that is drawn again whenever it moves, and the main
    /// thread then waits for the window server; a plain stroke under a gradient mask is only moved.
    var isMoving = false

    private typealias Light = [(at: CGFloat, alpha: Double)]
    private var white: Light { look.dark ? [(0, 0.62), (0.32, 0.18), (0.62, 0.06), (1, 0.34)] : [(0, 0.95), (0.4, 0.5), (0.55, 0.2), (0.7, 0), (0.85, 0.4), (1, 0.8)] }
    private var black: Light { look.dark ? [] : [(0.45, 0), (0.7, 0.10), (0.95, 0)] }
    private var lineWidth: CGFloat { look.increasedContrast ? 1.5 : 1 }

    var body: some View {
        Group {
            if isMoving {
                ZStack {
                    shape.strokeBorder(.white, lineWidth: lineWidth).mask(gradient(white, .black))
                    if !black.isEmpty { shape.strokeBorder(.black, lineWidth: lineWidth).mask(gradient(black, .black)) }
                }
            } else {
                ZStack {
                    shape.strokeBorder(gradient(white, .white), lineWidth: lineWidth)
                    if !black.isEmpty { shape.strokeBorder(gradient(black, .black), lineWidth: lineWidth) }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func gradient(_ light: Light, _ color: Color) -> LinearGradient {
        LinearGradient(stops: light.map { .init(color: color.opacity($0.alpha * strength), location: $0.at) }, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// A sunken well for controls that carry a lens.
struct Well<S: InsettableShape>: View {
    @Environment(\.look) private var look
    var shape: S
    /// The well's fill; nil: `look.well`.
    var fill: Color?

    var body: some View {
        shape.fill((fill ?? look.well).shadow(.inner(color: .black.opacity(look.dark ? 0.35 : 0.12), radius: 2.5, y: 1)))
            .overlay(shape.strokeBorder(look.wellRim, lineWidth: look.increasedContrast ? 1 : 0.5))
            .allowsHitTesting(false)
    }
}

struct Caption: View {
    @Environment(\.look) private var look
    var text: String
    var trailing: String?
    var warns = false
    /// Both texts tell where they stand (`tellsWhere`).
    var tells = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.system(size: 12, weight: .semibold)).foregroundStyle(look.label2).lineLimit(1).tellsWhere(tells ? text : nil).layoutPriority(1)
            Spacer(minLength: 8)
            if let trailing {
                // In a long language the note on the right gets smaller rather than taking a second line.
                Text(trailing).font(.system(size: 12, weight: .medium).monospacedDigit()).foregroundStyle(warns ? look.warning : look.label3)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                    .tellsWhere(tells ? trailing : nil)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
