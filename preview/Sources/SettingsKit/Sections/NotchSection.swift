import SwiftUI

/// Notch's scales, shared with the settings window's section (`WideNotchSection`); the surface's column layout went with
/// the surface (feat/v2-settings-window). Its rows (`PlaceRow`, `EnergyRow`, `MascotPicker`) stand in the window's.
enum NotchSection {
    static let minimumScale = SliderScale(SettingsLimits.minimumSeconds, step: 1, keyStep: 5, magnets: [0, 10, 30, 60], reach: 0.03)
    static let cardScale = SliderScale.stops(SettingsLimits.cardSeconds, step: 1)
}

/// Under the notch or beside it.
struct PlaceRow: View {
    @Environment(\.look) private var look
    var model: SettingsModel

    var body: some View {
        HStack(spacing: 10) {
            RowLabel(text: SettingsKitStrings.place)
            LensSegments(title: SettingsKitStrings.mascotPlace, choices: SettingsMascotPlace.allCases.map { ($0, $0.label) }, selection: model.mascotPlace,
                         textSize: 12, height: 30) { model.mascotPlace = $0 }
        }
        .frame(height: 38)
    }
}

/// Three stops: calm, normal, playful. As the island's times beside it (`StackedSliderRow`): the name and the stop's word on
/// a line, the track under them across the column (review round 2: inline, the track was some 90 pt).
struct EnergyRow: View {
    @Environment(\.look) private var look
    var model: SettingsModel

    private static let scale = SliderScale.stops(0 ... 2, step: 1)

    var body: some View {
        let all = SettingsMascotEnergy.allCases
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(SettingsKitStrings.motion).font(.system(size: 13)).foregroundStyle(look.label).lineLimit(1).minimumScaleFactor(0.8)
                    .accessibilityHidden(true)
                Spacer(minLength: 4)
                Text(model.mascotEnergy.label).font(.system(size: 12.5, weight: .medium)).foregroundStyle(look.label2)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .frame(height: 26)
            GlassSlider(title: SettingsKitStrings.mascotMotion, value: Double(all.firstIndex(of: model.mascotEnergy) ?? 1), scale: Self.scale, defaultValue: 1,
                        format: { all[min(2, max(0, Int($0.rounded())))].label }) { value, phase in
                let next = all[min(2, max(0, Int(value.rounded())))]
                switch phase {
                case .drag: model.drag { $0.mascotEnergy = next }
                case .end: model.endDrag(.mascotEnergy)
                case .jump: model.mascotEnergy = next
                }
            }
        }
    }
}

/// The characters, alive in their cards, and none. Five to a row in the surface; the settings window gives it more
/// (`columns`).
struct MascotPicker: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat
    var columns = 5

    @State private var hover: ChoiceSurface.Hover?
    @State private var pressed: Int?
    @State private var isFocused = false

    private static let gap: CGFloat = 9
    private static let cardHeight: CGFloat = 58
    private static let figure = CGSize(width: 53, height: 56)
    private static let pitch: CGFloat = 86

    var body: some View {
        let choices = context.mascots.map { MascotChoice?.some($0) } + [nil]
        let each = (width - CGFloat(columns - 1) * Self.gap) / CGFloat(columns)
        let frames = choices.indices.map {
            CGRect(x: CGFloat($0 % columns) * (each + Self.gap), y: CGFloat($0 / columns) * Self.pitch, width: each, height: Self.cardHeight)
        }
        let selected = choices.firstIndex { $0?.id == model.mascotID } ?? choices.count - 1
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        ZStack(alignment: .topLeading) {
            ForEach(choices.indices, id: \.self) { index in
                let choice = choices[index]
                VStack(spacing: 5) {
                    ZStack {
                        // The island is black, so the characters are shown on black.
                        shape.fill(LinearGradient(colors: [Color(hex: 0x1C1C20), .black], startPoint: .top, endPoint: .bottom))
                        if let choice {
                            MascotHost(key: choice.id) { context.mascotView?(choice.id, Self.figure) }
                                .frame(width: Self.figure.width, height: Self.figure.height)
                                .scaleEffect(hover?.index == index ? 1.1 : 1)
                        } else {
                            Image(systemName: "nosign").font(.system(size: 19, weight: .medium)).foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .frame(width: each, height: Self.cardHeight)
                    .clipShape(shape)
                    .overlay(Rim(shape: shape, strength: hover?.index == index ? 0.7 : 0.35))
                    .scaleEffect(pressed == index ? 0.95 : 1)
                    .shadow(color: .black.opacity(hover?.index == index ? 0.45 : 0.15), radius: hover?.index == index ? 7 : 2, y: hover?.index == index ? 4 : 1)
                    Text(choice?.name ?? SettingsKitStrings.noMascot)
                        .font(.system(size: 11, weight: index == selected ? .semibold : .medium))
                        .foregroundStyle(index == selected || hover?.index == index ? look.label : look.label2)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(width: each)
                .offset(x: frames[index].minX, y: frames[index].minY)
                .animation(look.spring(0.28, 0.6), value: hover)
                .animation(look.spring(0.2, 0.6), value: pressed)
                .accessibilityHidden(true)
            }
            GlidingRing(frame: frames[selected], cornerRadius: 14, isFocused: isFocused)
            ChoiceSurface(title: SettingsKitStrings.mascot, labels: choices.map { $0?.name ?? SettingsKitStrings.noMascot }, frames: frames.map { CGRect(x: $0.minX, y: $0.minY, width: $0.width, height: $0.height + 20) },
                          selected: selected, hover: $hover, pressed: $pressed, onFocus: { isFocused = $0 }) { model.mascotID = choices[$0]?.id }
        }
        .frame(width: width, height: (frames.last?.maxY ?? 0) + 20, alignment: .topLeading)
    }
}
