import SwiftUI

enum FootMetrics {
    /// Lines of the preview before "ve N ayar daha".
    static let lines = 4
    /// A note from the file never takes more lines than this.
    static let remarkLines = 2
    /// The card leaves the header and a strip of the section under it in sight.
    static let keepAbove: CGFloat = SurfaceMetrics.header + 40
    /// The card around the part that may scroll: the file's name, the buttons, the padding.
    static let cardChrome: CGFloat = 96
    /// Beyond this a card scrolls, however much room the panel has.
    static let tallest: CGFloat = 300
    /// A card that scrolls fades out at its lower edge, so that the cut line says there is more.
    static let fade: CGFloat = 16

    /// How tall the changing part of a card may be, in a surface with room for `available`.
    static func scrollRoom(_ available: CGFloat) -> CGFloat {
        guard available.isFinite else { return tallest }
        return max(48, min(tallest, available - keepAbove - cardChrome)).rounded(.down)
    }
}

/// The foot of the settings window's pane: while there is something to say, a small card (what a file would change,
/// what it did, or one sentence). Export, Import and Tour stand at the foot of the sidebar (`SidebarActions`), About is a
/// section of its own.
struct TransferFoot: View {
    @Environment(\.look) private var look
    @Environment(\.surface) private var surface
    var transfer: TransferState

    private var room: CGFloat { FootMetrics.scrollRoom(surface?.available.height ?? .infinity) }

    var body: some View {
        card
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .animation(look.surface, value: transfer.phase)
    }

    // MARK: the card

    @ViewBuilder private var card: some View {
        switch transfer.phase {
        case .idle:
            EmptyView()
        case let .preview(file, name):
            FootCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.text").font(.system(size: 11, weight: .semibold))
                        Text(name).font(.system(size: 12, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                    }
                    .foregroundStyle(look.label2)
                    .padding(.bottom, 8)
                    .accessibilityElement(children: .combine)
                    // However long the file, Vazgeç and Uygula stay in sight: the lines scroll instead.
                    Capped(height: room) {
                        VStack(alignment: .leading, spacing: 0) {
                            ChangeLines(changes: file.changes)
                            Remarks(lines: file.remarks).padding(.top, 6)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack(spacing: 8) {
                        Spacer(minLength: 0)
                        FootButton(title: SettingsKitStrings.cancel, prominent: false) { transfer.cancel() }
                        FootButton(title: SettingsKitStrings.apply, prominent: true) { transfer.apply() }
                    }
                    .padding(.top, 10)
                }
            }
            .transition(cardTransition)
        case let .applied(done):
            FootCard {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: done.count > 0 ? "checkmark.circle.fill" : "minus.circle").font(.system(size: 14)).foregroundStyle(done.count > 0 ? look.good : look.label3)
                        Text(done.count == 0 ? SettingsKitStrings.nothingChanged : SettingsKitStrings.applied(done.count)).font(.system(size: 12.5, weight: .medium)).foregroundStyle(look.label)
                        Spacer(minLength: 8)
                        if done.undo != nil, done.count > 0 {
                            FootButton(title: SettingsKitStrings.undo, prominent: false) { transfer.undo() }
                        }
                    }
                    if let exported = done.exported {
                        Label { Text(exported ? SettingsKitStrings.saved : SettingsKitStrings.notWritten) } icon: {
                            Image(systemName: exported ? "square.and.arrow.up" : "exclamationmark.triangle.fill")
                        }
                            .font(.system(size: 11.5))
                            .foregroundStyle(exported ? look.label2 : look.warning)
                            .transition(.opacity)
                    }
                    if !done.remarks.isEmpty {
                        Capped(height: room) { Remarks(lines: done.remarks).frame(maxWidth: .infinity, alignment: .leading) }
                    }
                }
            }
            .transition(cardTransition)
        case let .message(text, problem):
            FootCard {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: problem ? "exclamationmark.triangle.fill" : "checkmark.circle.fill").font(.system(size: 12))
                        .foregroundStyle(problem ? look.warning : look.good)
                    Capped(height: room) {
                        Text(text).font(.system(size: 12.5)).foregroundStyle(look.label).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .transition(cardTransition)
        }
    }

    private var cardTransition: AnyTransition {
        look.reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)).combined(with: .offset(y: 6))
    }
}

/// "Theme  Wombat → Nord", at most a few lines, then how many more.
private struct ChangeLines: View {
    @Environment(\.look) private var look
    var changes: [SettingsImport.Change]

    /// The column of names: as wide as the longest name shown, at least as before (124 pt), at most half the card, so
    /// that the values keep room.
    private func titleColumn(_ shown: [SettingsImport.Change]) -> CGFloat {
        let widest = SegmentFit.measure(shown.map(\.title), size: 12.5, weight: .regular).max() ?? 0
        return min(150, max(124, ceil(widest) + 4))
    }

    var body: some View {
        // Five fit as well as four and a line saying there is one more.
        let shown = changes.count <= FootMetrics.lines + 1 ? changes : Array(changes.prefix(FootMetrics.lines))
        let titles = titleColumn(shown)
        VStack(alignment: .leading, spacing: 5) {
            ForEach(shown, id: \.setting) { change in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(change.title).foregroundStyle(look.label2).frame(width: titles, alignment: .leading).lineLimit(1).minimumScaleFactor(0.85)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(change.from).foregroundStyle(look.label3).lineLimit(1).truncationMode(.middle)
                        Image(systemName: "arrow.right").font(.system(size: 9, weight: .bold)).foregroundStyle(look.label3)
                        Text(change.to).foregroundStyle(look.label).fontWeight(.medium).lineLimit(1).truncationMode(.middle)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 0)
                }
                .font(.system(size: 12.5).monospacedDigit())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(SettingsKitStrings.changeSpoken(change.title, change.from, change.to))
            }
            if shown.count < changes.count {
                Text(SettingsKitStrings.moreChanges(changes.count - shown.count)).font(.system(size: 12)).foregroundStyle(look.label3)
            }
        }
    }
}

private struct Remarks: View {
    @Environment(\.look) private var look
    var lines: [String]

    var body: some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(lines, id: \.self) { line in
                    Text(line).font(.system(size: 11.5)).foregroundStyle(look.warning)
                        .lineLimit(FootMetrics.remarkLines).truncationMode(.middle).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// Its content as it is while that fits in `height`; taller, `height` high and scrolling, fading out at the lower edge.
private struct Capped<Content: View>: View {
    var height: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        AtMost(height: height) {
            ViewThatFits(in: .vertical) {
                content
                ScrollView(.vertical) {
                    // The last line can scroll clear of the fade.
                    content.padding(.bottom, FootMetrics.fade)
                }
                .scrollBounceBehavior(.basedOnSize)
                .mask {
                    VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: FootMetrics.fade)
                    }
                }
            }
        }
    }
}

/// Offers its one child at most `height` and is as tall as the child takes. (`.frame(maxHeight:)` would be `height`
/// tall even around a short child.)
private struct AtMost: Layout {
    var height: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        return child.sizeThatFits(ProposedViewSize(width: proposal.width, height: min(proposal.height ?? height, height)))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
}

/// A sunken pane in the glass, the same family as the wells of the controls.
private struct FootCard<Content: View>: View {
    @Environment(\.look) private var look
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(look.raised))
            .overlay(Rim(shape: shape, strength: 0.55))
            .padding(.bottom, 8)
    }
}

/// Text with a symbol, no glass until the pointer is on it.
struct QuietButton: View {
    @Environment(\.look) private var look
    var title: String
    var symbol: String
    var action: () -> Void

    @State private var isHovered = false
    @State private var isPressed = false
    @State private var isFocused = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 10.5, weight: .semibold))
            Text(title).font(.system(size: 11.5, weight: .medium)).lineLimit(1).fixedSize()
        }
        .foregroundStyle(isHovered ? look.label : look.label3)
        .padding(.horizontal, 9)
        .frame(height: 24)
        .background(Capsule().fill(look.dark ? Color.white.opacity(isHovered ? 0.10 : 0) : Color.white.opacity(isHovered ? 0.6 : 0)))
        .scaleEffect(isPressed ? 0.96 : 1)
        .accessibilityHidden(true)
        .overlay { FocusHalo(shape: Capsule(), isOn: isFocused) }
        .overlay {
            PointerSurface(
                voice: ControlVoice(role: .button, label: title),
                onDown: { _ in withAnimation(look.swell) { isPressed = true } },
                onUp: { press in
                    withAnimation(look.swell) { isPressed = false }
                    if press.isInside { action() }
                },
                onHover: { point in withAnimation(look.fade) { isHovered = point != nil } },
                onFocus: { isFocused = $0 },
                onActivate: action
            )
        }
    }
}

/// Uygula, Vazgeç, Geri al. The prominent one is filled with the theme's accent.
private struct FootButton: View {
    @Environment(\.look) private var look
    var title: String
    var prominent: Bool
    var action: () -> Void

    @State private var isHovered = false
    @State private var isPressed = false
    @State private var isFocused = false

    /// White on the accent, or near black where the accent is too pale for white (Nord's blue).
    private var ink: Color {
        let accent = Contrast.luminance(look.accentHex)
        return Contrast.ratio(1, accent) >= 3.6 ? .white : .black.opacity(0.85)
    }

    var body: some View {
        Text(title)
            .font(.system(size: 12.5, weight: prominent ? .semibold : .medium))
            .lineLimit(1).fixedSize()
            .foregroundStyle(prominent ? ink : isHovered ? look.label : look.label2)
            .padding(.horizontal, 14)
            .frame(height: 28)
            .background {
                if prominent {
                    Capsule().fill(look.accent.opacity(isHovered ? 1 : 0.88))
                        .overlay(Capsule().fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center)))
                } else {
                    Capsule().fill(look.dark ? Color.white.opacity(isHovered ? 0.18 : 0.10) : Color.white.opacity(isHovered ? 0.8 : 0.5))
                }
            }
            .overlay(Rim(shape: Capsule(), strength: isHovered ? 0.9 : 0.6))
            .scaleEffect(isPressed ? 1.08 : 1)
            .accessibilityHidden(true)
            .overlay { FocusHalo(shape: Capsule(), isOn: isFocused) }
            .overlay {
                PointerSurface(
                    voice: ControlVoice(role: .button, label: title),
                    onDown: { _ in withAnimation(look.swell) { isPressed = true } },
                    onUp: { press in
                        withAnimation(look.swell) { isPressed = false }
                        if press.isInside { action() }
                    },
                    onHover: { point in withAnimation(look.fade) { isHovered = point != nil } },
                    onFocus: { isFocused = $0 },
                    onActivate: action
                )
            }
    }
}

/// The surface's edge in the accent while a file hovers over it.
struct DropRim: View {
    @Environment(\.look) private var look
    var isOn: Bool
    var radius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .strokeBorder(look.accent.opacity(isOn ? 0.9 : 0), lineWidth: 2)
            .shadow(color: look.accent.opacity(isOn ? 0.45 : 0), radius: 6)
            .animation(look.fade, value: isOn)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
