import AppKit
import PanelKit
import SwiftUI

/// The screen at a small scale. The panel in it is the real control: its edges resize it, the rest of it can be picked up and
/// put anywhere.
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

    @State private var pull: PanelPull?
    /// The free panel before the hold.
    @State private var freeBefore: SettingsSize?
    @State private var over: PanelGrip?
    @State private var isFocused = false
    private var grip: PanelGrip? { pull?.grip }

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
        let isCarried = grip == .body && pull?.moved == true
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return ZStack {
            if model.backdrop != .opaque {
                desktop.frame(width: size.width, height: size.height)
                    .blur(radius: model.backdrop == .blur ? 6 : 3)
                    .position(x: size.width / 2 - r.minX, y: size.height / 2 - r.minY)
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
        .offset(x: r.minX, y: r.minY)
    }

    private var readout: some View {
        let frame = placement.frame(model.position, model.size)
        return Text("\(Int(frame.width)) × \(Int(frame.height))")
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
                handle(.top, at: CGPoint(x: r.midX, y: r.minY), isWide: true)
                handle(.bottom, at: CGPoint(x: r.midX, y: r.maxY), isWide: true)
                handle(.left, at: CGPoint(x: r.minX, y: r.midY), isWide: false)
                handle(.right, at: CGPoint(x: r.maxX, y: r.midY), isWide: false)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .opacity(grip == .body ? 0 : 1)
    }

    private func handle(_ edge: ResizeEdge, at point: CGPoint, isWide: Bool) -> some View {
        let now = grip ?? over
        let isOn: Bool = switch now {
        case .edge(edge): true
        case .edge(.topLeft): edge == .left || edge == .top
        case .edge(.topRight): edge == .right || edge == .top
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

    private func find(_ point: CGPoint, _ shown: CGRect) -> PanelGrip? {
        PanelPlacement.grip(at: CGPoint(x: point.x - Self.margin, y: point.y - Self.margin), of: shown)
    }

    private func cursor(for grip: PanelGrip?) -> NSCursor {
        switch grip {
        case .edge(.left), .edge(.right): .frameResize(position: .right, directions: .all)
        case .edge(.bottom), .edge(.top): .frameResize(position: .bottom, directions: .all)
        case .edge(.topLeft): .frameResize(position: .topLeft, directions: .all)
        case .edge(.topRight): .frameResize(position: .topRight, directions: .all)
        case .edge(.bottomLeft): .frameResize(position: .bottomLeft, directions: .all)
        case .edge(.bottomRight): .frameResize(position: .bottomRight, directions: .all)
        case .body: self.grip == nil ? .openHand : .closedHand
        case nil: .arrow
        }
    }

    private func down(_ press: PointerSurface.Press) {
        let frame = placement.frame(model.position, model.size)
        let shown = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        if press.clicks == 2 {
            // Back to the size and the place it came with.
            withAnimation(look.settle) { model.size = model.position.defaultSize }
            return
        }
        freeBefore = model.sizes[.free]
        withAnimation(look.swell) {
            pull = find(press.point, shown).map { placement.pull($0, at: toScreen(press.point), model.position, model.size) }
        }
        if grip == .body { NSCursor.closedHand.set() }
    }

    private func drag(_ press: PointerSurface.Press) {
        guard var pull else { return }
        let caught = pull.caught
        guard let next = placement.follow(&pull, to: toScreen(press.point), bothSides: press.modifiers.contains(.option)) else { return }
        if pull.caught > caught { Haptics.snap() }
        withAnimation(look.follow) {
            self.pull = pull
            var sizes = model.sizes
            sizes[.free] = freeBefore // back where it was taken nothing is left of the way there
            sizes[next.preset] = next.size
            model.drag {
                $0.sizes = sizes
                $0.position = next.preset
            }
        }
    }

    private func up() {
        if pull?.moved == true {
            model.endDrag(.size)
            model.endDrag(.position)
        }
        withAnimation(look.swell) { pull = nil }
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
        let all = PanelPreset.arrangements
        let next = all.firstIndex(of: model.position).map { $0 + by } ?? (by > 0 ? 0 : all.count - 1)
        if all.indices.contains(next) { withAnimation(look.settle) { model.position = all[next] } }
    }
}
