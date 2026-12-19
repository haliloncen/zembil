import SwiftUI

/// Cam, Bulanık and Opak over the same small scene. Moving the pointer moves what is behind the panel.
struct BackdropSwatches: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var wallpaper: NSImage?
    var width: CGFloat
    /// The scenes' height; their names take 22 pt under them. The settings window's wider scenes are a little taller.
    var height: CGFloat = 72

    @State private var hover: ChoiceSurface.Hover?
    @State private var pressed: Int?
    @State private var isFocused = false

    private static let gap: CGFloat = 11

    var body: some View {
        let all = SettingsBackdrop.allCases
        let each = (width - CGFloat(all.count - 1) * Self.gap) / CGFloat(all.count)
        let frames = all.indices.map { CGRect(x: CGFloat($0) * (each + Self.gap), y: 0, width: each, height: height) }
        let selected = all.firstIndex(of: model.backdrop) ?? 0
        ZStack(alignment: .topLeading) {
            ForEach(Array(all.enumerated()), id: \.element) { index, mode in
                VStack(spacing: 6) {
                    Swatch(mode: mode, opacity: model.opacity, wallpaper: wallpaper, pointer: hover?.index == index ? hover?.offset : nil)
                        .frame(width: each, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(look.hairline, lineWidth: 1))
                        .scaleEffect(pressed == index ? 0.96 : hover?.index == index ? 1.03 : 1)
                        .shadow(color: .black.opacity(hover?.index == index ? 0.36 : 0.16), radius: hover?.index == index ? 8 : 2, y: hover?.index == index ? 5 : 1)
                    Text(mode.label)
                        .font(.system(size: 11.5, weight: index == selected ? .semibold : .medium))
                        .foregroundStyle(index == selected || hover?.index == index ? look.label : look.label2)
                }
                .offset(x: frames[index].minX)
                .animation(look.spring(0.28, 0.7), value: hover)
                .animation(look.spring(0.2, 0.6), value: pressed)
                .accessibilityHidden(true)
            }
            GlidingRing(frame: frames[selected], cornerRadius: 13, isFocused: isFocused)
            ChoiceSurface(title: SettingsKitStrings.background, labels: all.map(\.label), frames: frames.map { CGRect(x: $0.minX, y: 0, width: $0.width, height: height + 22) },
                          selected: selected, hover: $hover, pressed: $pressed, onFocus: { isFocused = $0 }) {
                model.backdrop = all[$0]
            }
        }
        .frame(width: width, height: height + 22, alignment: .topLeading)
    }
}

private struct Swatch: View {
    @Environment(\.look) private var look
    var mode: SettingsBackdrop
    var opacity: Double
    var wallpaper: NSImage?
    var pointer: CGPoint?

    var body: some View {
        GeometryReader { box in
            let shift = look.reduceMotion ? CGSize.zero : CGSize(width: (pointer?.x ?? 0) * -13, height: (pointer?.y ?? 0) * -8)
            let panel = CGRect(x: box.size.width * 0.2, y: box.size.height * 0.2, width: box.size.width * 0.8 + 14, height: box.size.height * 0.8 + 14)
            let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
            ZStack(alignment: .topLeading) {
                scene(shift).frame(width: box.size.width, height: box.size.height)
                Group {
                    switch mode {
                    case .glass:
                        shape.fill(Color(hex: look.theme.background, opacity: opacity * 0.58)).glassEffect(.clear, in: shape)
                    case .blur:
                        ZStack {
                            scene(shift).frame(width: box.size.width, height: box.size.height)
                                .blur(radius: 8)
                                .position(x: box.size.width / 2 - panel.minX, y: box.size.height / 2 - panel.minY)
                                .brightness(look.dark ? -0.16 : 0.1)
                            Color(hex: look.theme.background, opacity: opacity * 0.86)
                        }
                        .clipShape(shape)
                    case .opaque:
                        shape.fill(Color(hex: look.theme.background))
                    }
                }
                .frame(width: panel.width, height: panel.height)
                .overlay(shape.strokeBorder(look.dark ? .white.opacity(mode == .glass ? 0.55 : 0.26) : .black.opacity(0.16), lineWidth: mode == .glass ? 1 : 0.75))
                .shadow(color: .black.opacity(0.35), radius: 5, y: 2)
                .offset(x: panel.minX, y: panel.minY)
                VStack(alignment: .leading, spacing: 3) {
                    // A prompt and a listing: a command and folder names, as a terminal shows them. l10n-scan: off
                    HStack(spacing: 3) {
                        Text(verbatim: "❯").foregroundStyle(look.good)
                        Text(verbatim: "ls").foregroundStyle(Color(hex: look.theme.foreground))
                    }
                    HStack(spacing: 5) {
                        Text(verbatim: "src").foregroundStyle(look.accent)
                        // l10n-scan: on
                        Text(SettingsKitStrings.sampleScript).foregroundStyle(look.good)
                    }
                }
                .font(.custom("Menlo", fixedSize: 9.5).weight(.medium))
                .offset(x: panel.minX + 10, y: panel.minY + 10)
            }
        }
    }

    private func scene(_ shift: CGSize) -> some View {
        ZStack {
            DesktopPicture(image: wallpaper, dark: look.dark)
            Circle().fill(Color(hex: 0xFFC36B)).frame(width: 30, height: 30).offset(x: 24, y: -10)
            Circle().fill(Color(hex: 0x5AC8F5)).frame(width: 17, height: 17).offset(x: -18, y: 14)
            VStack(spacing: 6) {
                ForEach(0 ..< 4, id: \.self) { i in
                    Capsule().fill(.white.opacity(0.9)).frame(width: [84, 56, 96, 64][i], height: 2.5)
                }
            }
            .offset(y: 4)
        }
        .scaleEffect(1.25)
        .offset(shift)
    }
}
