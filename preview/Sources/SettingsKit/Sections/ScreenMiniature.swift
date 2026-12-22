import AppKit
import PanelKit
import SwiftUI

/// The screen at a small scale. The panel in it is the real control: its edges resize it, the rest of it can be picked up
/// and dropped at the top, in the middle or over the whole screen.
struct ScreenMiniature: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var screen: SettingsScreen
    /// The most room it may take: the surface's column gives it `surfaceLimit`, the settings window's more.
    var limit = ScreenMiniature.surfaceLimit

    static let surfaceLimit = CGSize(width: 312, height: 184)
    /// Around it the bezel (5 pt) and the pointer's reach beyond its edges (`margin`) stand outside its frame.
    static var outside: CGFloat { margin }

    private enum Grip: Equatable {
        case edge(PanelPlacement.Edge)
        case body
    }

    @State private var grip: Grip?
    @State private var over: Grip?
    @State private var isFocused = false
    /// Where the panel was picked up, and how far it has been carried (screen points).
    @State private var start = CGPoint.zero
    /// The middle catches the pulled edge (`PanelPlacement.resized`).
    @State private var catches = false
    @State private var carried = CGSize.zero
    @State private var landing: PanelPreset?

    static func size(for screen: SettingsScreen, limit: CGSize = surfaceLimit) -> CGSize {
        let scale = min(limit.width / screen.size.width, limit.height / screen.size.height)
        return CGSize(width: (screen.size.width * scale).rounded(), height: (screen.size.height * scale).rounded())
    }

    private var size: CGSize { Self.size(for: screen, limit: limit) }
    private var scale: CGFloat { size.width / screen.size.width }
    private var placement: PanelPlacement { PanelPlacement(screen) }
    private static let margin: CGFloat = 8

    var body: some View {
        let frame = placement.frame(model.position, model.size)
        let shown = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 13, style: .continuous).fill(.black)
                .overlay(Rim(shape: RoundedRectangle(cornerRadius: 13, style: .continuous), strength: 0.8))
                .frame(width: size.width + 10, height: size.height + 10)
                .offset(x: -5, y: -5)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
            desktop.frame(width: size.width, height: size.height).clipShape(RoundedRectangle(cornerRadius: 8.5, style: .continuous))
            MiniDock(room: screen.dock, scale: scale, dark: look.dark).frame(width: size.width, height: size.height)
            if let landing {
                let target = placement.frame(landing, model.sizes[landing] ?? SettingsModel.defaultSizes[landing]!)
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(look.accent.opacity(0.22))
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(look.accent, lineWidth: 1.5))
                    .frame(width: target.width * scale, height: target.height * scale)
                    .offset(x: target.minX * scale, y: target.minY * scale)
                    .transition(.opacity)
            }
            panel(shown)
            grips(shown)
            menuBar
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .overlay {
            PointerSurface(
                voice: ControlVoice(role: .slider, label: SettingsKitStrings.panelPlaceAndSize, value: spoken),
                onDown: down, onDrag: drag, onUp: { _ in up() },
                onHover: { point in
                    let next = point.flatMap { find($0, shown) }
                    if next != over { withAnimation(look.swell) { over = next } }
                },
                onKey: key,
                onFocus: { isFocused = $0 },
                onAdjust: { by in step(position: by) },
                cursor: { point in cursor(for: find(point, shown)) }
            )
            .padding(-Self.margin)
        }
        .overlay { FocusHalo(shape: RoundedRectangle(cornerRadius: 15, style: .continuous), isOn: isFocused).padding(-5) }
    }

    private var radius: CGFloat { max(2.5, CGFloat(model.cornerRadius) * scale * 1.25) }
    private var spoken: String { SettingsKitStrings.panelSpoken(model.position.label, width: Readout.percent(model.width), height: Readout.percent(model.height)) }

    // MARK: drawing

    private var desktop: some View {
        ZStack {
            DesktopPicture(image: context.wallpaper, dark: look.dark)
            OtherWindows(dark: look.dark)
        }
    }

    private var menuBar: some View {
        let height = max(4, screen.menuBarHeight * scale)
        return ZStack(alignment: .top) {
            Rectangle().fill(look.dark ? Color.black.opacity(0.28) : .white.opacity(0.4))
            HStack(spacing: 4) {
                ForEach([7, 12, 9, 8] as [CGFloat], id: \.self) { Capsule().frame(width: $0, height: 1.6) }
                Spacer()
                ForEach([3, 4, 14] as [CGFloat], id: \.self) { Capsule().frame(width: $0, height: 1.6) }
            }
            .foregroundStyle(look.dark ? .white.opacity(0.7) : .black.opacity(0.6))
            .padding(.horizontal, 7)
            .frame(height: height)
            if let notch = screen.notchSize {
                UnevenRoundedRectangle(bottomLeadingRadius: 2.2, bottomTrailingRadius: 2.2, style: .continuous)
                    .fill(.black)
                    .frame(width: notch.width * scale, height: max(4, notch.height * scale))
            }
        }
        .frame(width: size.width, height: height)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 8.5, topTrailingRadius: 8.5, style: .continuous))
    }

    private func panel(_ r: CGRect) -> some View {
        let isCarried = grip == .body && carried != .zero
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return ZStack {
            if model.backdrop != .opaque {
                desktop.frame(width: size.width, height: size.height)
                    .blur(radius: model.backdrop == .blur ? 6 : 3)
                    .position(x: size.width / 2 - r.minX - carried.width * scale, y: size.height / 2 - r.minY - carried.height * scale)
                    .brightness(look.dark ? -0.14 : 0.1)
            }
            Color(hex: look.theme.background, opacity: model.backdrop == .opaque ? 1 : model.opacity)
            MiniOutput(theme: look.theme, scale: scale)
        }
        .frame(width: max(8, r.width), height: max(8, r.height))
        .clipShape(shape)
        .overlay(shape.strokeBorder(look.dark ? .white.opacity(0.34) : .black.opacity(0.2), lineWidth: 0.75))
        .overlay { if grip != nil { readout.transition(.scale(scale: 0.7).combined(with: .opacity)) } }
        .shadow(color: .black.opacity(isCarried ? 0.55 : 0.4), radius: isCarried ? 12 : 5, y: isCarried ? 8 : 3)
        .scaleEffect(isCarried ? 0.94 : 1)
        .offset(x: r.minX + carried.width * scale, y: r.minY + carried.height * scale)
    }

    private var readout: some View {
        let frame = placement.frame(landing ?? model.position, landing.flatMap { model.sizes[$0] } ?? model.size)
        return Text(grip == .body ? (landing ?? model.position).label : "\(Int(frame.width)) × \(Int(frame.height))")
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .foregroundStyle(look.label)
            .fixedSize()
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(Capsule().fill(look.dark ? Color.black.opacity(0.4) : .white.opacity(0.6)))
            .overlay(Rim(shape: Capsule(), isMoving: true))
            .glassEffect(.clear, in: .capsule)
    }

    /// Glass handles on the edges that can be pulled; the one under the pointer swells.
    private func grips(_ r: CGRect) -> some View {
        GlassEffectContainer(spacing: 0) {
            ZStack(alignment: .topLeading) {
                handle(.bottom, at: CGPoint(x: r.midX, y: r.maxY), isWide: true)
                handle(.left, at: CGPoint(x: r.minX, y: r.midY), isWide: false)
                handle(.right, at: CGPoint(x: r.maxX, y: r.midY), isWide: false)
                if model.position == .orta { handle(.top, at: CGPoint(x: r.midX, y: r.minY), isWide: true) }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .opacity(grip == .body ? 0 : 1)
    }

    private func handle(_ edge: PanelPlacement.Edge, at point: CGPoint, isWide: Bool) -> some View {
        let now = grip ?? over
        let isOn: Bool = switch now {
        case .edge(edge): true
        case .edge(.bottomLeft): edge == .left || edge == .bottom
        case .edge(.bottomRight): edge == .right || edge == .bottom
        default: false
        }
        let length: CGFloat = isOn ? 34 : 22, width: CGFloat = isOn ? 8 : 5
        return GlassDrop(size: isWide ? CGSize(width: length, height: width) : CGSize(width: width, height: length),
                         glaze: isOn ? 0.95 : 0.72, tone: isOn ? look.accent : look.dark ? .white : Color(white: 0.3))
            .position(point)
    }

    // MARK: input

    private func toScreen(_ point: CGPoint) -> CGPoint { CGPoint(x: (point.x - Self.margin) / scale, y: (point.y - Self.margin) / scale) }

    private func find(_ point: CGPoint, _ shown: CGRect) -> Grip? {
        let p = CGPoint(x: point.x - Self.margin, y: point.y - Self.margin)
        if let edge = PanelPlacement.edge(at: p, of: shown, position: model.position) { return .edge(edge) }
        return shown.contains(p) ? .body : nil
    }

    private func cursor(for grip: Grip?) -> NSCursor {
        switch grip {
        case .edge(.left), .edge(.right): .frameResize(position: .right, directions: .all)
        case .edge(.bottom), .edge(.top): .frameResize(position: .bottom, directions: .all)
        case .edge(.bottomLeft): .frameResize(position: .bottomLeft, directions: .all)
        case .edge(.bottomRight): .frameResize(position: .bottomRight, directions: .all)
        case .body: self.grip == nil ? .openHand : .closedHand
        case nil: .arrow
        }
    }

    private func down(_ press: PointerSurface.Press) {
        let frame = placement.frame(model.position, model.size)
        let shown = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        start = toScreen(press.point)
        catches = false
        if press.clicks == 2 {
            // Back to the position's own size, in the middle.
            withAnimation(look.settle) { model.size = SettingsModel.defaultSizes[model.position]! }
            return
        }
        withAnimation(look.swell) { grip = find(press.point, shown) }
        if grip == .body { NSCursor.closedHand.set() }
    }

    private func drag(_ press: PointerSurface.Press) {
        let point = toScreen(press.point)
        switch grip {
        case let .edge(edge):
            let next = placement.resized(model.position, from: model.size, edge: edge, to: point, bothSides: press.modifiers.contains(.option), catches: &catches)
            guard next != model.size else { return }
            if next.place == PanelSize.centred, model.size.place != PanelSize.centred { Haptics.level() }
            for (old, new) in [(model.width, next.width), (model.height, next.height)] where old != new && (new == 100 || new == 50) { Haptics.snap() }
            withAnimation(look.follow) { model.drag { $0.size = next } }
        case .body:
            let target = placement.position(at: point)
            if landing != target {
                if landing != nil { Haptics.level() }
                withAnimation(look.settle) { landing = target }
            }
            withAnimation(look.follow) { carried = CGSize(width: point.x - start.x, height: point.y - start.y) }
        case nil: break
        }
    }

    private func up() {
        switch grip {
        case .edge: model.endDrag(.size)
        case .body:
            withAnimation(look.spring(0.36, 0.76)) {
                if let landing { model.position = landing }
                carried = .zero
                landing = nil
            }
        case nil: break
        }
        withAnimation(look.swell) { grip = nil }
    }

    private func key(_ event: NSEvent) -> Bool {
        guard let arrow = event.arrow else { return false }
        if event.modifierFlags.contains(.shift) {
            withAnimation(look.settle) {
                switch arrow {
                case .left: model.width -= 2
                case .right: model.width += 2
                case .up: model.height -= 2
                case .down: model.height += 2
                }
            }
        } else {
            step(position: arrow == .left || arrow == .up ? -1 : 1)
        }
        return true
    }

    private func step(position by: Int) {
        let all = PanelPreset.allCases
        let next = all.firstIndex(of: model.position)! + by
        if all.indices.contains(next) { withAnimation(look.settle) { model.position = all[next] } }
    }
}
