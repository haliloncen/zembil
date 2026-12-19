import AppKit
import SwiftUI

/// Input for a set of cards: which one the pointer is over and where on it, press, arrow keys by geometry, VoiceOver.
struct ChoiceSurface: View {
    struct Hover: Equatable {
        var index: Int
        /// −1 … 1 from the middle of the card.
        var offset: CGPoint
    }

    var title: String
    var labels: [String]
    var frames: [CGRect]
    var selected: Int?
    @Binding var hover: Hover?
    @Binding var pressed: Int?
    var onFocus: (Bool) -> Void = { _ in }
    var select: (Int) -> Void

    var body: some View {
        PointerSurface(
            voice: ControlVoice(role: .radioGroup, label: title, value: selected.map { labels[$0] }),
            choices: frames.indices.map { VoiceChoice(label: labels[$0], isSelected: $0 == selected, frame: frames[$0]) },
            onDown: { press in pressed = frames.firstIndex { $0.contains(press.point) } },
            onDrag: { press in
                hover = find(press.point)
                if let down = pressed, !frames[down].insetBy(dx: -6, dy: -6).contains(press.point) { pressed = nil }
            },
            onUp: { _ in
                if let down = pressed { select(down) }
                pressed = nil
            },
            onHover: { hover = $0.flatMap(find) },
            onKey: { event in
                guard let arrow = event.arrow else { return false }
                if let next = neighbour(arrow) { select(next) }
                return true
            },
            onFocus: onFocus,
            onChoose: select
        )
    }

    private func find(_ point: CGPoint) -> Hover? {
        guard let index = frames.firstIndex(where: { $0.contains(point) }) else { return nil }
        let frame = frames[index]
        return Hover(index: index, offset: CGPoint(x: (point.x - frame.midX) / (frame.width / 2), y: (point.y - frame.midY) / (frame.height / 2)))
    }

    private func neighbour(_ arrow: NSEvent.Arrow) -> Int? { Self.neighbour(of: selected, arrow, in: frames) }

    /// Left and right follow the reading order, up and down go to the closest card in the next row.
    static func neighbour(of selected: Int?, _ arrow: NSEvent.Arrow, in frames: [CGRect]) -> Int? {
        guard let selected else { return frames.isEmpty ? nil : 0 }
        let here = frames[selected]
        switch arrow {
        case .left: return selected > 0 ? selected - 1 : nil
        case .right: return selected + 1 < frames.count ? selected + 1 : nil
        case .up, .down:
            let sign: CGFloat = arrow == .down ? 1 : -1
            return frames.indices.filter { (frames[$0].midY - here.midY) * sign > here.height / 2 }
                .min { distance(frames[$0], here) < distance(frames[$1], here) }
        }
    }

    private static func distance(_ a: CGRect, _ b: CGRect) -> CGFloat { abs(a.midY - b.midY) * 3 + abs(a.midX - b.midX) }
}

/// A ring that glides from card to card, stretching on the way like the lenses do.
struct GlidingRing: View {
    @Environment(\.look) private var look
    var frame: CGRect
    var cornerRadius: CGFloat
    var isFocused = false

    @State private var minX: CGFloat?
    @State private var maxX: CGFloat?
    @State private var minY: CGFloat?
    @State private var maxY: CGFloat?

    var body: some View {
        Animated(minX ?? frame.minX) { x0 in
            Animated(maxX ?? frame.maxX) { x1 in
                Animated(minY ?? frame.minY) { y0 in
                    Animated(maxY ?? frame.maxY) { y1 in
                        RoundedRectangle(cornerRadius: cornerRadius + 3, style: .continuous)
                            .strokeBorder(look.accent, lineWidth: isFocused ? 3 : 2)
                            .shadow(color: look.accent.opacity(isFocused ? 0.9 : 0.45), radius: isFocused ? 8 : 5)
                            .frame(width: max(1, x1 - x0) + 6, height: max(1, y1 - y0) + 6)
                            .position(x: (x0 + x1) / 2, y: (y0 + y1) / 2)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: frame) { old, new in
            if minX == nil { (minX, maxX, minY, maxY) = (old.minX, old.maxX, old.minY, old.maxY) }
            let right = new.midX >= old.midX, down = new.midY >= old.midY
            // One transaction per edge, so that each keeps its own spring.
            withAnimation(right ? look.lensLead : look.lensTrail) { maxX = new.maxX }
            withAnimation(right ? look.lensTrail : look.lensLead) { minX = new.minX }
            withAnimation(down ? look.lensLead : look.lensTrail) { maxY = new.maxY }
            withAnimation(down ? look.lensTrail : look.lensLead) { minY = new.minY }
        }
    }
}

/// A small glass button: a symbol in a circle, or words in a capsule.
struct GlassButton: View {
    @Environment(\.look) private var look
    var title: String
    var symbol: String?
    var height: CGFloat = 30
    var action: () -> Void

    @State private var isPressed = false
    @State private var isHovered = false
    @State private var isFocused = false

    var body: some View {
        Group {
            if let symbol {
                Image(systemName: symbol).font(.system(size: height * 0.38, weight: .semibold)).frame(width: height, height: height)
            } else {
                Text(title).font(.system(size: 12.5, weight: .medium)).lineLimit(1).fixedSize().padding(.horizontal, 13).frame(height: height)
            }
        }
        .foregroundStyle(isHovered ? look.label : look.label2)
        .background(Capsule().fill(look.capsuleFill(hovered: isHovered)))
        .overlay(Capsule().strokeBorder(look.capsuleEdge, lineWidth: 0.5))
        .overlay(Rim(shape: Capsule(), strength: isHovered ? 0.9 : 0.6))
        .glassEffect(.clear, in: .capsule)
        .scaleEffect(isPressed ? 1.12 : 1)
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

/// A small glass capsule in a caption row that opens and closes what lies below it.
struct DisclosureCapsule: View {
    @Environment(\.look) private var look
    var title: String
    var isOpen: Bool
    var action: () -> Void

    @State private var isPressed = false
    @State private var isHovered = false
    @State private var isFocused = false

    var body: some View {
        HStack(spacing: 5) {
            Text(title).font(.system(size: 11, weight: .medium)).lineLimit(1).fixedSize()
            Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)).rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .foregroundStyle(isHovered ? look.label : look.label2)
        .padding(.horizontal, 10)
        .frame(height: 22)
        .background(Capsule().fill(look.capsuleFill(hovered: isHovered)))
        .overlay(Capsule().strokeBorder(look.capsuleEdge, lineWidth: 0.5))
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
