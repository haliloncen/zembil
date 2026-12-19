import AppKit
import LocaleKit
import SwiftUI

/// The island's outline: it hangs from the top edge, with small inward curves where it leaves it.
private struct IslandShape: Shape {
    var width: CGFloat
    var height: CGFloat
    var radius: CGFloat

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(width, .init(height, radius)) }
        set { (width, height, radius) = (newValue.first, newValue.second.first, newValue.second.second) }
    }

    func path(in rect: CGRect) -> Path {
        let ear: CGFloat = 5, r = min(radius, height / 2), x0 = rect.midX - width / 2, x1 = rect.midX + width / 2, y = rect.minY
        var p = Path()
        p.move(to: CGPoint(x: x0 - ear, y: y))
        p.addQuadCurve(to: CGPoint(x: x0, y: y + ear), control: CGPoint(x: x0, y: y))
        p.addLine(to: CGPoint(x: x0, y: y + height - r))
        p.addCurve(to: CGPoint(x: x0 + r, y: y + height), control1: CGPoint(x: x0, y: y + height - r * 0.4), control2: CGPoint(x: x0 + r * 0.4, y: y + height))
        p.addLine(to: CGPoint(x: x1 - r, y: y + height))
        p.addCurve(to: CGPoint(x: x1, y: y + height - r), control1: CGPoint(x: x1 - r * 0.4, y: y + height), control2: CGPoint(x: x1, y: y + height - r * 0.4))
        p.addLine(to: CGPoint(x: x1, y: y + ear))
        p.addQuadCurve(to: CGPoint(x: x1 + ear, y: y), control: CGPoint(x: x1, y: y))
        p.closeSubpath()
        return p
    }
}

/// A piece of the screen's top edge with the island on it. It follows the settings below it: the character, whether
/// states are shown at all, whether cards open, and the list that hovering opens.
struct NotchStage: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var state: NotchStageState
    /// The island's sounds (feat/v2-sounds): a speaker capsule in the stage's lower right corner says whether they play
    /// and opens their page, for the pointer, the keyboard and VoiceOver (pack9). It costs the section no height (Notch
    /// is the tallest section) and sits where the island's news are.
    var openSounds: (() -> Void)? = nil
    /// How wide the stage is laid out (the island hangs from its middle): the surface's column, or the settings window's
    /// wider pane.
    var width: CGFloat = SurfaceMetrics.contentWidth
    var stageHeight: CGFloat = NotchStage.height
    /// Kept for the callers that name it: the menu bar's left end is always quiet capsules for the menu titles now, in the
    /// surface as in the window (no Apple logo anywhere, feat/v2-sw-wire).
    var plainMenuBar = true

    @State private var isHovered = false

    static let height: CGFloat = 136
    private static let notch = CGSize(width: 132, height: 30)
    private static let atRest = CGSize(width: 37 * notch.height / 32, height: 39 * notch.height / 32)

    private enum Form: Equatable { case bare, ears, card, list }

    private var shownState: NotchStageState { model.notchStatus ? state : .idle }

    /// The character hangs under the island, which then has no ear for it.
    private var hangs: Bool { model.mascotPlace == .below && context.mascots.first { $0.id == model.mascotID }?.canHang == true }
    private var hasEar: Bool { model.mascotID != nil && !hangs }

    private var form: Form {
        switch shownState {
        case .idle: hasEar ? .ears : .bare
        case .busy: isHovered && model.notchHoverDetails ? .list : .ears
        case .waiting, .done, .failed: model.notchCardSeconds > 0 ? .card : .ears
        }
    }

    private var island: (width: CGFloat, height: CGFloat, radius: CGFloat) {
        let swell: CGFloat = isHovered && form != .list && form != .card ? 1 : 0
        switch form {
        case .bare: return (Self.notch.width + 10 * swell, Self.notch.height + 4 * swell, 10)
        case .ears: return (Self.notch.width + 2 * 48 + 8 * swell, Self.notch.height + 3 * swell, 12)
        case .card: return (312, 98, 25)
        case .list: return (312, 112, 25)
        }
    }

    var body: some View {
        let island = island
        ZStack(alignment: .top) {
            DesktopPicture(image: context.wallpaper, dark: look.dark)
            Rectangle().fill(look.dark ? Color.black.opacity(0.3) : .white.opacity(0.42)).frame(height: Self.notch.height + 1)
            menuTitles
            if hangs { mascot(Self.atRest).offset(y: island.height - 1).transition(.opacity) }
            IslandShape(width: island.width, height: island.height, radius: island.radius)
                .fill(.black)
                .shadow(color: .black.opacity(form == .card || form == .list ? 0.5 : 0), radius: 10, y: 5)
            content
                .frame(width: island.width, height: island.height, alignment: .top)
                .mask(alignment: .top) { Rectangle().frame(width: island.width, height: island.height + (form == .ears ? 10 : 0)) }
        }
        .frame(height: stageHeight)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(look.hairline, lineWidth: 1))
        .animation(look.spring(0.36, 0.72), value: form)
        .animation(look.spring(0.30, 0.66), value: isHovered)
        .animation(look.fade, value: shownState)
        .accessibilityHidden(true)
        .overlay {
            PointerSurface(voice: ControlVoice(role: .image, label: SettingsKitStrings.notchPreview, value: shownState.label), isFocusable: false,
                           onHover: { point in
                               let over = point.map { abs($0.x - width / 2) < island.width / 2 + 4 && $0.y < island.height + 4 } ?? false
                               if over != isHovered { isHovered = over }
                           })
        }
        .overlay(alignment: .bottomTrailing) {
            if let openSounds {
                // Below the card and the island; it steps aside only for the hover list, which reaches lower.
                SoundsCapsule(isOn: model.soundsEnabled, action: openSounds)
                    .padding(8)
                    .opacity(form == .list ? 0 : 1)
                    .allowsHitTesting(form != .list)
                    .animation(look.fade, value: form)
            }
        }
    }

    private var menuTitles: some View {
        HStack(spacing: 12) {
            // Neutral capsules for the menu titles, in the surface as in the window: no Apple logo anywhere.
            HStack(spacing: 9) {
                ForEach([18.0, 30, 24, 34], id: \.self) { Capsule().frame(width: $0, height: 5).opacity($0 == 18 ? 0.9 : 0.45) }
            }
            Spacer()
            Image(systemName: "wifi").font(.system(size: 11))
            Text(Self.clock).font(.system(size: 11).monospacedDigit())
        }
        .fontWeight(.medium)
        .foregroundStyle(look.dark ? .white.opacity(0.85) : .black.opacity(0.75))
        .padding(.horizontal, 14)
        .frame(height: Self.notch.height)
    }

    @ViewBuilder private var content: some View {
        switch form {
        case .bare: Color.clear
        case .ears:
            HStack(alignment: .top, spacing: 0) {
                if hasEar { mascot(Self.atRest).frame(width: 48) } else {
                    Circle().stroke(.white.opacity(shownState == .busy ? 0.22 : 0), lineWidth: 2.4)
                        .overlay(Circle().trim(from: 0, to: shownState == .busy ? 0.66 : 0).stroke(.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round)).rotationEffect(.degrees(-90)))
                        .frame(width: 15, height: 15)
                        .frame(width: 48, height: Self.notch.height)
                }
                Spacer(minLength: 0)
                Group {
                    switch shownState {
                    case .idle: Color.clear
                    case .busy: Text(LocaleFormat.percent(0.66, locale: SettingsKitStrings.locale)).font(.system(size: 12.5, weight: .semibold).monospacedDigit()).foregroundStyle(.white)
                    default: glyph(16)
                    }
                }
                .frame(width: 48, height: Self.notch.height)
            }
            .frame(height: Self.notch.height, alignment: .top)
            .transition(.opacity)
        case .card:
            HStack(spacing: 12) {
                if !hasEar { glyph(26).frame(width: 46) } else {
                    mascot(CGSize(width: 55, height: 58)).overlay(alignment: .bottomTrailing) { glyph(16).background(Circle().fill(.black).padding(-2)).offset(x: 3, y: -3) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.title).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(.white)
                    Text(card.detail).font(.system(size: 12)).foregroundStyle(.white.opacity(0.68))
                }
                Spacer(minLength: 0)
                if shownState == .waiting {
                    Text(SettingsKitStrings.open).font(.system(size: 12.5, weight: .semibold)).lineLimit(1).fixedSize().foregroundStyle(.black).padding(.horizontal, 14).frame(height: 27).background(.white, in: .capsule)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .frame(maxHeight: .infinity)
            .transition(.opacity.combined(with: .offset(y: -8)))
        case .list:
            VStack(spacing: 0) {
                listRow(Self.test, LocaleFormat.percent(0.66, locale: SettingsKitStrings.locale), ring: 0.66)
                listRow(Self.build, Duration.seconds(41).formatted(Duration.TimeFormatStyle(pattern: .minuteSecond, locale: SettingsKitStrings.locale)), ring: 0.3)
            }
            .padding(.top, 24)
            .padding(.horizontal, 18)
            .frame(maxHeight: .infinity)
            .transition(.opacity.combined(with: .offset(y: -8)))
        }
    }

    // Commands are names. l10n-scan: off
    private static let test = "pnpm test", build = "pnpm build"
    // l10n-scan: on

    /// The menu bar's clock at 14:32, as this language writes the time.
    private static var clock: String {
        let moment = Date(timeIntervalSince1970: 14 * 3600 + 32 * 60)
        return moment.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: SettingsKitStrings.locale, timeZone: .gmt))
    }

    private var card: (title: String, detail: String) {
        let S = SettingsKitStrings.self
        return switch shownState {
        case .waiting: (S.agentWaiting, S.sampleFolder)
        case .failed: (S.testsFailed(1), S.exitCode(Self.test, 1))
        default: (S.testsPassed, S.dotted(Self.test, LocaleFormat.duration(102, locale: S.locale)))
        }
    }

    private func listRow(_ name: String, _ value: String, ring: Double) -> some View {
        HStack(spacing: 12) {
            Circle().stroke(.white.opacity(0.22), lineWidth: 2.4)
                .overlay(Circle().trim(from: 0, to: ring).stroke(.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round)).rotationEffect(.degrees(-90)))
                .frame(width: 15, height: 15)
            Text(name).font(.system(size: 12.5, weight: .medium)).foregroundStyle(.white)
            Spacer()
            Text(value).font(.system(size: 12.5, weight: .semibold).monospacedDigit()).foregroundStyle(.white.opacity(0.86))
        }
        .frame(height: 36)
    }

    @ViewBuilder private func mascot(_ size: CGSize) -> some View {
        if let id = model.mascotID {
            MascotHost(key: "\(id)-\(shownState.rawValue)-\(model.mascotEnergy.rawValue)") {
                context.mascotStageView?(id, shownState, size) ?? context.mascotView?(id, size)
            }
            .frame(width: size.width, height: size.height)
            .id("\(id)-\(size.width)")
        } else {
            Color.clear.frame(width: size.width, height: size.height)
        }
    }

    @ViewBuilder private func glyph(_ size: CGFloat) -> some View {
        let (symbol, color): (String, Color) = switch shownState {
        case .waiting: ("questionmark", Color(hex: 0xFF9F0A))
        case .failed: ("xmark", Color(hex: 0xFF453A))
        default: ("checkmark", Color(hex: 0x30D158))
        }
        Circle().fill(color).frame(width: size, height: size)
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.55, weight: .heavy)).foregroundStyle(.black.opacity(0.82)))
    }
}

/// The app's own mascot view inside the surface. A new one is made only when `key` changes.
struct MascotHost: NSViewRepresentable {
    var key: String
    var make: () -> NSView?

    final class Box: NSView {
        var key = ""
        override func hitTest(_: NSPoint) -> NSView? { nil }
        override func layout() {
            super.layout()
            subviews.first?.frame = bounds
        }
    }

    func makeNSView(context _: Context) -> Box { Box() }

    func updateNSView(_ box: Box, context _: Context) {
        guard box.key != key else { return }
        box.key = key
        box.subviews.forEach { $0.removeFromSuperview() }
        if let view = make() { box.addSubview(view) }
        box.needsLayout = true
    }
}
