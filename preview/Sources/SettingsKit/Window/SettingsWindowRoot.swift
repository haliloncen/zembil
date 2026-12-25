import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The window's content: a wash of the theme over the window's own glass, the sidebar on its glass card at the left (with
/// Export, Import and Tour at its foot), the chosen section's pane at the right with its name above, and an open list over
/// everything.
struct SettingsWindowRoot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var model: SettingsModel
    var context: SettingsContext
    var state: SurfaceState
    var nav: WindowState
    var transfer: TransferState
    /// The pane's top fade: none at rest, the whole fade once the page has scrolled that far.
    @State private var topFade: CGFloat = 0

    /// The window is light or dark by the system's appearance, never by the terminal theme (owner, 2026-12-19): browsing
    /// themes changes only the accent and the tiles' tones, lifted to read on the window's palette.
    private var look: Look {
        Look(theme: model.theme, increasedContrast: state.increaseContrast ?? (contrast == .increased), reduceMotion: state.reduceMotion ?? reduceMotion,
             reducedTransparency: state.reduceTransparency ?? reduceTransparency, chrome: Look.house(dark: nav.dark))
    }

    var body: some View {
        let look = look
        GeometryReader { geometry in
            let width = geometry.size.width
            HStack(spacing: 0) {
                SidebarCard(nav: nav, transfer: transfer) { next in withAnimation(look.fade) { nav.section = next } }
                    .frame(width: SettingsWindowMetrics.sidebar)
                pane(window: width)
                    // The pane's room starts at the card's edge, not at the end of the sidebar's strip: its column is
                    // centred between that edge and the window's (`SettingsWindowMetrics.columnLeft`).
                    .padding(.leading, -SettingsWindowMetrics.inset)
            }
        }
        .background { WindowWash(model: model, look: look) }
        .overlay { DropRim(isOn: transfer.isDropTarget, radius: 12).padding(4) }
        // An open list hangs over everything, the sidebar and the foot included.
        .overlay(alignment: .topLeading) { PopUpLayer(state: state) }
        .coordinateSpace(.named(PopUpLayer.space))
        .onDrop(of: [.fileURL], isTargeted: Binding(get: { transfer.isDropTarget }, set: { transfer.isDropTarget = $0 })) { transfer.drop($0) }
        .onChange(of: look.reduceMotion, initial: true) { transfer.animation = look.surface }
        .environment(\.look, look)
        .environment(\.surface, state)
        .environment(\.pageScrolls, nav.paneScrolls)
        .environment(\.pageRevision, nav.pageRevision)
        .environment(\.colorScheme, look.dark ? .dark : .light)
        .ignoresSafeArea()
    }

    // MARK: the pane

    /// The title, the page and the foot's card in one column, `columnInset` from the pane's leading edge, whatever room
    /// the page's scroller takes (`SettingsWindowMetrics.columnInset`).
    private func pane(window: CGFloat) -> some View {
        let section = nav.section
        let width = SettingsWindowMetrics.contentWidth(window: window), inset = SettingsWindowMetrics.columnInset(window: window)
        return VStack(alignment: .leading, spacing: 0) {
            // The section's name in the title bar's strip, where the window is dragged.
            Text(section.title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(look.label)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: width, alignment: .leading)
                .tellsWhere(section.title)
                .padding(.leading, inset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: SettingsWindowMetrics.titleBar, alignment: .bottom)
                .padding(.bottom, 6)
                .accessibilityAddTraits(.isHeader)
                .id("title-" + section.rawValue)
                .transition(.opacity)
            ScrollView(.vertical) {
                content(section, width: width)
                    .frame(width: width, alignment: .topLeading)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                    // From the pane's edge, not centred in the scroll view's clip: a mouse's legacy scroller takes its
                    // width from the clip while the page scrolls, and the column would move half of it off its title.
                    .padding(.leading, inset)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(section)
                    .transition(.opacity)
            }
            .scrollIndicators(.automatic)
            .onScrollGeometryChange(for: Bool.self) { $0.contentSize.height > $0.containerSize.height + 0.5 } action: { _, scrolls in
                if nav.paneScrolls != scrolls { nav.paneScrolls = scrolls }
            }
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height } action: { _, height in nav.pageHeight = height }
            .onScrollGeometryChange(for: CGFloat.self) { SettingsWindowMetrics.topFade(scrolledBy: $0.contentOffset.y + $0.contentInsets.top) } action: { _, fade in
                if topFade != fade { topFade = fade }
            }
            .mask {
                // Rows fade out under the title and at the window's lower edge instead of being cut. At rest nothing
                // has gone under the title: the top fades in over the first points of scrolling, so the first caption
                // is never dimmed.
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom).frame(height: topFade)
                    Color.black
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: SettingsWindowMetrics.fade)
                }
            }
            // No foot row: Export, Import and Tour are the sidebar's. The card (a file's changes, what it did, a sentence)
            // stands here only while there is something to say, and takes its room from the page while it does.
            TransferFoot(transfer: transfer)
                .frame(width: width + 20)
                .padding(.leading, inset - 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.readingGroup, .footCard)
        }
        .padding(.bottom, SettingsWindowMetrics.inset)
    }

    @ViewBuilder private func content(_ section: SettingsWindowSection, width: CGFloat) -> some View {
        switch section {
        case .appearance: WideAppearanceSection(model: model, context: context, width: width)
        case .notch: WideNotchSection(model: model, context: context, width: width) { withAnimation(look.fade) { nav.section = .sounds } }
        // Laid out for the pane in phase 2 (feat/v2-sw-sections-a): the miniature beside its sliders, the global key
        // over two columns of key caps.
        case .panel: WidePanelSection(model: model, context: context, width: width)
        case .shortcuts: WideShortcutsSection(model: model, context: context, width: width)
        // As it is, at the pane's width: each event's words take one line beside the chip instead of three, and the page
        // needs no scrolling at the window's first size (`SettingsWindowTests.soundsFitsTheFirstSize`).
        case .sounds: SoundsPage(model: model, context: context).frame(width: width, alignment: .topLeading)
        case .smartLinks: WideSmartSection(model: model, editors: context.smartEditors, width: width)
        case .accounts: WideAccountsSection(model: model, context: context, width: width)
        case .general: WideGeneralSection(model: model, context: context, width: width)
        case .about: AboutPane(context: context, width: width)
        }
    }
}

/// The window's palette (the system's appearance) over its glass (`SettingsWindowView`'s visual effect view), stronger
/// than the surface's wash: the window stands over any app, not over the terminal. Reduce Transparency: solid.
private struct WindowWash: View {
    var model: SettingsModel
    var look: Look

    var body: some View {
        let base = Color(hex: look.base.background, opacity: look.reducedTransparency ? 1 : (look.dark ? 0.84 : 0.86))
        Rectangle().fill(base)
            .overlay(LinearGradient(colors: [.white.opacity(look.dark ? 0.06 : 0.3), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.3)))
            .accessibilityHidden(true)
    }
}

/// The sidebar's glass card: room for the window's buttons at the top, then the list of sections, and at its foot the
/// app's own actions.
private struct SidebarCard: View {
    @Environment(\.look) private var look
    var nav: WindowState
    var transfer: TransferState
    var select: (SettingsWindowSection) -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let list = SettingsWindowMetrics.sidebar - 2 * SettingsWindowMetrics.inset - 2 * SidebarMetrics.padding
        VStack(alignment: .leading, spacing: 0) {
            SettingsSidebar(nav: nav, width: list, select: select)
                .padding(.top, SettingsWindowMetrics.titleBar - SettingsWindowMetrics.inset)
                .padding(.horizontal, SidebarMetrics.padding)
            Spacer(minLength: SidebarMetrics.groupGap)
            SidebarActions(transfer: transfer, width: list)
                .padding(.horizontal, SidebarMetrics.padding)
                .padding(.bottom, SidebarMetrics.padding)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background {
            // Light: a faint grey over the wash and a hairline, as white on the near-white wash hardly stood apart from the
            // pane (1.03:1, review round 2).
            shape.fill(look.reducedTransparency ? Color(hex: look.base.background) : look.dark ? Color.white.opacity(0.06) : .black.opacity(0.04))
                .overlay(shape.strokeBorder(look.capsuleEdge.opacity(0.8), lineWidth: 0.5))
                .overlay(Rim(shape: shape, strength: 0.7))
                .glassEffect(look.reducedTransparency ? .identity : .regular, in: shape)
                .accessibilityHidden(true)
        }
        .padding(SettingsWindowMetrics.inset)
    }
}

/// Export, Import and Tour at the sidebar's foot (docs/v2/settingswindow.md, "The pane"): the app's actions, not a
/// section's, so they stay in sight whichever section is chosen and cost no pane any room. One under the other, each with
/// the sidebar's whole width for its word in every language. While a file is dragged over the window the place says what
/// a drop does; while a file's changes wait for Apply, Export and Import step aside (the card at the pane's foot holds
/// the choice), as in the surface's foot.
struct SidebarActions: View {
    @Environment(\.look) private var look
    var transfer: TransferState
    var width: CGFloat

    var body: some View {
        Group {
            if transfer.isDropTarget {
                Label(SettingsKitStrings.dropSettingsFile, systemImage: "arrow.down.doc")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(look.accent)
                    .lineLimit(2)
                    .frame(width: width, height: SidebarMetrics.actionsHeight, alignment: .bottomLeading)
                    .transition(.opacity)
            } else {
                VStack(alignment: .leading, spacing: SidebarMetrics.actionGap) {
                    if !transfer.isPreview {
                        QuietButton(title: SettingsKitStrings.export, symbol: "square.and.arrow.up") { transfer.chooseExport() }
                        QuietButton(title: SettingsKitStrings.import, symbol: "square.and.arrow.down") { transfer.chooseImport() }
                    }
                    if let tour = transfer.context.showTour {
                        QuietButton(title: SettingsKitStrings.tour, symbol: "sparkles") { tour() }
                    }
                }
                .frame(width: width, height: SidebarMetrics.actionsHeight, alignment: .bottomLeading)
                .transition(.opacity)
            }
        }
        .environment(\.readingGroup, .sidebarFoot)
        .animation(look.surface, value: transfer.phase)
        .animation(look.fade, value: transfer.isDropTarget)
    }
}

enum SidebarMetrics {
    static let row: CGFloat = 30
    /// The actions at the foot: three quiet buttons (24 pt) one under the other.
    static let actionGap: CGFloat = 2
    static let actionsHeight: CGFloat = 3 * 24 + 2 * actionGap
    /// Between groups, with a hairline in the middle.
    static let groupGap: CGFloat = 13
    static let padding: CGFloat = 8
    static let tile: CGFloat = 22
    static let textSize: CGFloat = 13

    /// The rows from the top of the list, in the sidebar's coordinates.
    static func frames(width: CGFloat) -> [CGRect] {
        var y: CGFloat = 0
        return SettingsWindowSection.allCases.map { section in
            if section.startsGroup { y += groupGap }
            defer { y += row }
            return CGRect(x: 0, y: y, width: width, height: row)
        }
    }

    /// Room for a section's name in a row of this width: the tile and the padding take the rest.
    static func textRoom(width: CGFloat) -> CGFloat { width - 2 * 8 - tile - 9 }
}

/// The list of sections, one control for the pointer, the keyboard and VoiceOver (a tab group of radio buttons, as the
/// agents dashboard's tabs): a click chooses, ↑ ↓ Home End move while it has the keyboard, the lens glides to the choice.
struct SettingsSidebar: View {
    @Environment(\.look) private var look
    var nav: WindowState
    var width: CGFloat
    var select: (SettingsWindowSection) -> Void

    @State private var hover: Int?
    @State private var pressed: Int?
    @State private var isFocused = false

    var body: some View {
        let all = SettingsWindowSection.allCases
        let frames = SidebarMetrics.frames(width: width)
        let selected = all.firstIndex(of: nav.section) ?? 0
        let lens = RoundedRectangle(cornerRadius: 9, style: .continuous)
        ZStack(alignment: .topLeading) {
            ForEach(all.indices.filter { all[$0].startsGroup }, id: \.self) { index in
                Rectangle().fill(look.hairline).frame(width: width - 16, height: 0.5)
                    .offset(x: 8, y: frames[index].minY - SidebarMetrics.groupGap / 2)
            }
            if let hover, hover != selected {
                lens.fill(look.dark ? Color.white.opacity(0.07) : .black.opacity(0.05))
                    .frame(width: width, height: SidebarMetrics.row)
                    .offset(y: frames[hover].minY)
                    .transition(.opacity)
            }
            // The choice: a lens in the theme's accent that glides from row to row.
            lens.fill(look.accent.opacity(look.dark ? 0.30 : 0.20))
                .overlay(Rim(shape: lens, strength: look.dark ? 0.7 : 0.9, isMoving: true))
                .overlay { FocusHalo(shape: lens, isOn: isFocused) }
                .frame(width: width, height: SidebarMetrics.row)
                .scaleEffect(pressed == selected ? 0.98 : 1)
                .offset(y: frames[selected].minY)
                .animation(look.lensLead, value: selected)
            ForEach(all.indices, id: \.self) { index in
                row(all[index], isSelected: index == selected, isHovered: hover == index)
                    .frame(width: width, height: SidebarMetrics.row, alignment: .leading)
                    // Before the offset, as the lens: a scale's centre is the frame's, which an offset leaves at the list's top
                    // (the text of a pressed row went up).
                    .scaleEffect(pressed == index && index != selected ? 0.98 : 1)
                    .offset(y: frames[index].minY)
            }
            PointerSurface(
                voice: ControlVoice(role: .tabGroup, label: SettingsKitStrings.sidebarSections, value: nav.section.title),
                choices: all.indices.map { VoiceChoice(label: all[$0].title, isSelected: $0 == selected, frame: frames[$0]) },
                onDown: { press in pressed = frames.firstIndex { $0.contains(press.point) } },
                onDrag: { press in
                    let over = frames.firstIndex { $0.contains(press.point) }
                    if over != hover { hover = over }
                    if let down = pressed, !frames[down].insetBy(dx: -6, dy: -6).contains(press.point) { pressed = nil }
                },
                onUp: { _ in
                    if let down = pressed { select(all[down]) }
                    pressed = nil
                },
                onHover: { point in
                    let over = point.flatMap { p in frames.firstIndex { $0.contains(p) } }
                    if over != hover { withAnimation(look.fade) { hover = over } }
                },
                onKey: { event in
                    switch event.keyCode {
                    case 125: if selected + 1 < all.count { select(all[selected + 1]) }
                    case 126: if selected > 0 { select(all[selected - 1]) }
                    case 115: select(all[0]) // Home
                    case 119: select(all[all.count - 1]) // End
                    default: return false
                    }
                    return true
                },
                onFocus: { isFocused = $0 },
                onChoose: { select(all[$0]) }
            )
        }
        .frame(width: width, height: frames.last.map(\.maxY) ?? 0, alignment: .topLeading)
        .animation(look.spring(0.2, 0.6), value: pressed)
    }

    private func row(_ section: SettingsWindowSection, isSelected: Bool, isHovered: Bool) -> some View {
        HStack(spacing: 9) {
            SectionTile(section: section)
            Text(section.title)
                .font(.system(size: SidebarMetrics.textSize, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected || isHovered ? look.label : look.label2)
                // A name longer than the room gets a little smaller before it would take an ellipsis
                // (`SettingsWindowTests.everySidebarNameFits` holds every shipped language to 95 % or more).
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 8)
        .accessibilityHidden(true)
    }
}

/// A section's symbol on a small tile of its own colour in the system's appearance (not the theme's), as System Settings
/// has them.
struct SectionTile: View {
    @Environment(\.look) private var look
    var section: SettingsWindowSection

    var body: some View {
        let hex = section.tile(dark: look.dark)
        let shape = RoundedRectangle(cornerRadius: 6.5, style: .continuous)
        shape.fill(Color(hex: hex).gradient)
            .overlay(shape.strokeBorder(.white.opacity(look.increasedContrast ? 0.5 : 0.18), lineWidth: 0.5))
            .overlay(
                Image(systemName: section.symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Self.isLight(hex) ? Color.black.opacity(0.78) : .white)
            )
            .frame(width: SidebarMetrics.tile, height: SidebarMetrics.tile)
            .shadow(color: .black.opacity(look.dark ? 0.3 : 0.12), radius: 1.5, y: 0.5)
    }

    /// Light enough that a white symbol would not read on it.
    static func isLight(_ hex: UInt32) -> Bool {
        let r = Double((hex >> 16) & 0xFF) / 255, g = Double((hex >> 8) & 0xFF) / 255, b = Double(hex & 0xFF) / 255
        return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.6
    }
}

/// About as a section: the app's own page (AboutKit) when the app gives it, at the pane's width, in the window's colours:
/// asked again whenever they change (the system's appearance, the theme's accent), so that the page is never dark in a
/// light window.
private struct AboutPane: View {
    @Environment(\.look) private var look
    @Environment(\.pageRevision) private var revision
    var context: SettingsContext
    var width: CGFloat

    var body: some View {
        // Read, so that a change of the page's own height asks it again.
        let _ = revision
        let colors = SettingsPageColors(look)
        if let page = context.aboutPage?(width, colors) {
            HostedPage(view: page.view, dark: colors.isDark).frame(width: width, height: page.height)
        } else {
            // The app's name and its version number. l10n-scan: off
            Text("Zembil " + context.appVersion).font(.system(size: 13)).foregroundStyle(look.label2)
            // l10n-scan: on
        }
    }
}

private struct HostedPage: NSViewRepresentable {
    var view: NSView
    var dark: Bool
    func makeNSView(context _: Context) -> NSView {
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        return view
    }

    /// The window turned light or dark: the page's own drawing (and the system's, inside it) follows.
    func updateNSView(_ view: NSView, context _: Context) {
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        if view.appearance?.name != appearance?.name { view.appearance = appearance }
    }
}
