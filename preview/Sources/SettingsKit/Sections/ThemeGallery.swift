import AppKit
import LocaleKit
import SwiftUI

/// Where the cards are. Dark themes first, then light ones under their own caption.
struct GalleryLayout: Equatable {
    var frames: [CGRect] = []
    var captions: [(text: String, symbol: String, y: CGFloat)] = []
    var height: CGFloat = 0

    static let card = CGSize(width: 77.5, height: 55)
    static let nameHeight: CGFloat = 20
    static let captionHeight: CGFloat = 24
    static let gap: CGFloat = 10

    init(dark: Int, light: Int, width: CGFloat, columns: Int = 4) {
        let gap = (width - CGFloat(columns) * Self.card.width) / CGFloat(columns - 1)
        var y: CGFloat = 0
        let groups = [(dark, SettingsKitStrings.darkThemes, "moon.fill"), (light, SettingsKitStrings.lightThemes, "sun.max.fill")]
        for (count, text, symbol) in groups where count > 0 {
            captions.append((text, symbol, y))
            y += Self.captionHeight
            for i in 0 ..< count {
                let row = i / columns, column = i % columns
                frames.append(CGRect(origin: CGPoint(x: CGFloat(column) * (Self.card.width + gap), y: y + CGFloat(row) * (Self.card.height + Self.nameHeight + 7)), size: Self.card))
            }
            y += CGFloat((count + columns - 1) / columns) * (Self.card.height + Self.nameHeight + 7) + 5
        }
        height = y - 10
    }

    static func == (a: GalleryLayout, b: GalleryLayout) -> Bool { a.frames == b.frames && a.height == b.height }
}

/// How large the gallery is. Closed it is four cards wide and shows all it has. Open it takes the columns and the height
/// the panel has room for, so that the controls below stay in sight; what does not fit scrolls.
struct GalleryFit: Equatable {
    var columns = 4
    /// Of the cards, without the margins.
    var width = SurfaceMetrics.contentWidth
    var layout: GalleryLayout
    /// Height of the part that scrolls, below the first caption.
    var viewport: CGFloat

    static let mostColumns = 7

    private static func width(columns: Int) -> CGFloat {
        (CGFloat(columns) * (GalleryLayout.card.width + GalleryLayout.gap) - GalleryLayout.gap).rounded(.up)
    }

    /// - Parameters:
    ///   - available: the largest surface the panel has room for.
    ///   - others: height of everything on the surface but the gallery.
    init(isOpen: Bool, dark: Int, light: Int, closed: (dark: Int, light: Int), available: CGSize, others: CGFloat) {
        let small = GalleryLayout(dark: closed.dark, light: closed.light, width: width)
        layout = small
        viewport = small.height - GalleryLayout.captionHeight
        guard isOpen else { return }
        let step = GalleryLayout.card.width + GalleryLayout.gap
        let room = available.width.isFinite ? available.width : SurfaceMetrics.width
        columns = min(Self.mostColumns, max(4, Int((room - 2 * SurfaceMetrics.padding + GalleryLayout.gap) / step)))
        width = Self.width(columns: columns)
        layout = GalleryLayout(dark: dark, light: light, width: width, columns: columns)
        viewport = min(content, max(viewport, (available.height - others - GalleryLayout.captionHeight).rounded(.down)))
    }

    var content: CGFloat { layout.height - GalleryLayout.captionHeight }
    var height: CGFloat { viewport + GalleryLayout.captionHeight }
    var scrolls: Bool { content > viewport + 0.5 }
    var surfaceWidth: CGFloat { width + 2 * SurfaceMetrics.padding }
    /// The cards in what scrolls: the first caption stays above it.
    var frames: [CGRect] { layout.frames.map { $0.offsetBy(dx: 0, dy: -GalleryLayout.captionHeight) } }
    /// Where the light ones begin.
    var lightCaption: CGFloat { (layout.captions.last?.y ?? 0) - GalleryLayout.captionHeight }
}

/// Every theme as a small living terminal. The card under the pointer rises and leans towards it.
struct ThemeGallery: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var fit: GalleryFit
    var isOpen: Bool
    var onToggle: () -> Void

    @State private var hover: ChoiceSurface.Hover?
    @State private var pressed: Int?
    @State private var isFocused = false
    @State private var position = ScrollPosition(edge: .top)
    @State private var scrolled = Scrolled()
    @State private var offset = Offset()

    /// Room above the first row for the ring and for a raised card, where the scrolling part would cut them.
    private static let bleed: CGFloat = 8

    /// What the scrolling changes around the cards.
    private struct Scrolled: Equatable { var isInLight = false, hasAbove = false, hasBelow = false }
    /// Not observed: it changes with every frame of a scroll.
    private final class Offset { var y: CGFloat = 0 }

    var body: some View {
        let shown = ThemeCatalog.shown(all: isOpen, chosen: model.themeID)
        let themes = shown.dark + shown.light
        let frames = fit.frames
        let selected = themes.firstIndex { $0.id == model.theme.id } ?? 0
        let lightCaption = fit.lightCaption
        VStack(alignment: .leading, spacing: 0) {
            heading
            ScrollView(.vertical) {
                cards(themes, frames: frames, selected: selected)
                    .padding(.horizontal, SurfaceMetrics.padding)
                    .padding(.top, Self.bleed)
            }
            .scrollPosition($position)
            .scrollIndicators(.hidden)
            .scrollDisabled(!fit.scrolls)
            .scrollClipDisabled(!fit.scrolls)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { offset.y = $1 }
            .onScrollGeometryChange(for: Scrolled.self) { scroll in
                let y = scroll.contentOffset.y
                return Scrolled(isInLight: y > lightCaption + Self.bleed, hasAbove: y > 1, hasBelow: y + scroll.containerSize.height < scroll.contentSize.height - 1)
            } action: { _, now in withAnimation(look.fade) { scrolled = now } }
            .frame(height: fit.viewport + Self.bleed)
            .mask { edges }
            .padding(.horizontal, -SurfaceMetrics.padding)
            .padding(.top, -Self.bleed)
        }
        .frame(width: fit.width, height: fit.height, alignment: .topLeading)
        .onChange(of: isOpen) { if isOpen { reveal(frames[selected], centred: true) } else { position.scrollTo(edge: .top) } }
        .onChange(of: model.themeID) { if isOpen { withAnimation(look.surface) { reveal(frames[selected]) } } }
    }

    /// The caption of the group on top, and the way to the rest. The row was there before the button was, so the closed
    /// gallery is as it always has been.
    private var heading: some View {
        HStack(alignment: .top) {
            GroupCaption(isLight: isOpen && scrolled.isInLight)
                .id(isOpen && scrolled.isInLight)
                .transition(.opacity)
            Spacer(minLength: 8)
            DisclosureCapsule(title: isOpen ? SettingsKitStrings.fewerThemes : SettingsKitStrings.moreThemes, isOpen: isOpen, action: onToggle)
                .offset(y: -4)
        }
        .frame(height: GalleryLayout.captionHeight, alignment: .top)
    }

    private func cards(_ themes: [TerminalPalette], frames: [CGRect], selected: Int) -> some View {
        ZStack(alignment: .topLeading) {
            GroupCaption(isLight: true).offset(y: fit.lightCaption)
            ForEach(Array(themes.enumerated()), id: \.element.id) { index, theme in
                ThemeCard(theme: theme, family: model.fontFamily, hover: hover?.index == index ? hover?.offset : nil,
                          isPressed: pressed == index, isSelected: index == selected)
                    .frame(width: GalleryLayout.card.width)
                    .offset(x: frames[index].minX, y: frames[index].minY)
                    .zIndex(hover?.index == index ? 2 : 0)
                    .transition(.opacity)
            }
            GlidingRing(frame: frames[selected], cornerRadius: 10, isFocused: isFocused)
                // Another arrangement is not a way to glide along.
                .id(isOpen)
                .transition(.opacity)
                .zIndex(1)
            ChoiceSurface(title: SettingsKitStrings.theme, labels: themes.map(\.name), frames: frames.map { $0.union(CGRect(x: $0.minX, y: $0.maxY, width: $0.width, height: GalleryLayout.nameHeight)) },
                          selected: selected, hover: $hover, pressed: $pressed, onFocus: { isFocused = $0 }) {
                model.themeID = themes[$0].id
            }
            .zIndex(3)
        }
        .frame(width: fit.width, height: fit.content, alignment: .topLeading)
    }

    /// Cards fade at an edge behind which there are more. Raised cards may reach over the edge where there is none.
    private var edges: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(fit.scrolls && scrolled.hasAbove ? 0 : 1), .black], startPoint: .top, endPoint: .bottom).frame(height: 18)
            Color.black
            LinearGradient(colors: [.black, .black.opacity(fit.scrolls && scrolled.hasBelow ? 0 : 1)], startPoint: .top, endPoint: .bottom).frame(height: 30)
        }
        .padding(.vertical, fit.scrolls ? 0 : -20)
    }

    private func reveal(_ card: CGRect, centred: Bool = false) {
        guard fit.scrolls else { return }
        let card = card.insetBy(dx: 0, dy: -14).union(CGRect(x: card.minX, y: card.maxY, width: 1, height: GalleryLayout.nameHeight + 14)).offsetBy(dx: 0, dy: Self.bleed)
        let height = fit.viewport + Self.bleed
        if card.minY >= offset.y, card.maxY <= offset.y + height { return }
        let wanted = centred ? card.midY - height / 2 : card.minY < offset.y ? card.minY : card.maxY - height
        position.scrollTo(y: min(fit.content - fit.viewport, max(0, wanted)))
    }
}

struct GroupCaption: View {
    @Environment(\.look) private var look
    var isLight: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: isLight ? "sun.max.fill" : "moon.fill").font(.system(size: 10, weight: .semibold))
            Text(isLight ? SettingsKitStrings.lightThemes : SettingsKitStrings.darkThemes).font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(look.label2)
    }
}

struct ThemeCard: View {
    @Environment(\.look) private var look
    var theme: TerminalPalette
    var family: String
    var hover: CGPoint?
    var isPressed: Bool
    var isSelected: Bool
    /// The gallery's size; the settings window's grid has larger cards, whose terminal is written larger as well.
    var size = GalleryLayout.card

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        let lean = look.reduceMotion ? .zero : hover ?? .zero
        let grown = size.width / GalleryLayout.card.width
        VStack(spacing: 5) {
            MiniTerminal(theme: theme, family: family, fontSize: 5.6 * grown)
                .frame(width: size.width, height: size.height)
                .clipShape(shape)
                .overlay(shape.strokeBorder(theme.isDark ? Color.white.opacity(0.16) : .black.opacity(0.13), lineWidth: 1))
                .overlay {
                    // A light that follows the pointer over the raised card.
                    RadialGradient(colors: [.white.opacity(theme.isDark ? 0.22 : 0.5), .clear], center: UnitPoint(x: 0.5 + lean.x / 2, y: 0.5 + lean.y / 2), startRadius: 0, endRadius: 44 * grown)
                        .clipShape(shape)
                        .opacity(hover == nil ? 0 : 1)
                }
                .rotation3DEffect(.degrees(Double(-lean.y) * 11), axis: (1, 0, 0), perspective: 0.55)
                .rotation3DEffect(.degrees(Double(lean.x) * 13), axis: (0, 1, 0), perspective: 0.55)
                .scaleEffect(isPressed ? 0.96 : hover == nil ? 1 : 1.07)
                .shadow(color: .black.opacity(hover == nil ? 0.16 : 0.42), radius: hover == nil ? 2 : 9, y: hover == nil ? 1 : 6)
            Text(theme.label)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected || hover != nil ? look.label : look.label2)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(height: 14)
        }
        .animation(look.spring(0.26, 0.68), value: hover)
        .animation(look.spring(0.2, 0.6), value: isPressed)
        .accessibilityHidden(true)
    }
}

/// A terminal at a seventh of its size: tab capsule, prompt, a diff and a result, in the theme's own colours and the
/// chosen font.
struct MiniTerminal: View {
    var theme: TerminalPalette
    var family: String
    var fontSize: CGFloat = 5.6
    /// The distance from line to line; nil spreads the four lines over the height (the cards).
    var pitch: CGFloat?
    /// The prompt names the sample folder ("~/catalog ❯"); false: only "~ ❯" (the settings window's preview, where the
    /// lines are at the real size beside the text's column).
    var folder = true

    private typealias Run = (text: String, color: UInt32, bold: Bool)

    private var lines: [(runs: [Run], wash: UInt32?)] { Self.lines(theme, folder: folder) }

    private static func lines(_ theme: TerminalPalette, folder: Bool) -> [(runs: [Run], wash: UInt32?)] {
        let a = theme.readable
        return [
            // l10n-scan: off
            ([((folder ? "~/" + SettingsKitStrings.sampleFolder : "~") + " ", a[4], true), ("❯ ", a[2], true), ("git diff", theme.foreground, false)], nil),
            // l10n-scan: on
            ([(SettingsKitStrings.sampleOld, a[1], false)], a[1]),
            ([(SettingsKitStrings.sampleNew, a[2], false)], a[2]),
            ([("✓ ", a[2], true), (LocaleFormat.count(214, locale: SettingsKitStrings.locale) + " ", a[3], false), (SettingsKitStrings.samplePassed, a[6], false)], nil),
        ]
    }

    /// How far each line reaches from the terminal's left edge at a size (5 pt in, the runs, and after the last line its
    /// cursor), measured as the canvas sets them, for the tests' budgets.
    @MainActor static func lineWidths(family: String, fontSize: CGFloat, folder: Bool) -> [CGFloat] {
        let all = lines(ThemeCatalog.palette(ThemeCatalog.defaultID), folder: folder)
        return all.enumerated().map { row, line in
            let runs = line.runs.reduce(CGFloat(0)) { sum, run in
                let base = NSFont(name: family, size: fontSize) ?? .monospacedSystemFont(ofSize: fontSize, weight: .regular)
                let font = NSFontManager.shared.convert(base, toHaveTrait: run.bold ? .boldFontMask : .unboldFontMask)
                return sum + ceil((run.text as NSString).size(withAttributes: [.font: font]).width)
            }
            return 5 + runs + (row == all.count - 1 ? 3 + 3.2 : 0)
        }
    }

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: theme.background)))
            let soft = theme.isDark ? Color.white : .black
            context.fill(Path(roundedRect: CGRect(x: 4, y: 4, width: size.width * 0.5, height: 7), cornerRadius: 3.5), with: .color(soft.opacity(0.10)))
            context.fill(Path(roundedRect: CGRect(x: 5, y: 5, width: size.width * 0.22, height: 5), cornerRadius: 2.5), with: .color(soft.opacity(0.22)))
            context.fill(Path(ellipseIn: CGRect(x: size.width - 11, y: 4, width: 7, height: 7)), with: .color(soft.opacity(0.10)))
            let pitch = pitch ?? (size.height - 15) / 4.6
            for (row, line) in lines.enumerated() {
                let y = 14 + CGFloat(row) * pitch
                // At a fixed line height only whole lines: a terminal shows fewer of them at a larger size.
                if self.pitch != nil, y + pitch > size.height - 2 { break }
                if let wash = line.wash {
                    context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: pitch)), with: .color(Color(hex: wash, opacity: 0.17)))
                }
                var x: CGFloat = 5
                for run in line.runs {
                    let text = context.resolve(Text(run.text).font(.custom(family, fixedSize: fontSize).weight(run.bold ? .bold : .medium)).foregroundStyle(Color(hex: run.color)))
                    let width = text.measure(in: CGSize(width: 300, height: 20)).width
                    context.draw(text, at: CGPoint(x: x, y: y + pitch / 2), anchor: .leading)
                    x += width
                }
                if row == lines.count - 1 {
                    context.fill(Path(CGRect(x: x + 3, y: y + pitch / 2 - 2.8, width: 3.2, height: 5.8)), with: .color(Color(hex: theme.cursor)))
                }
            }
        }
    }
}
