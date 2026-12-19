import AppKit
import SwiftUI

/// The fonts pass under a glass lens, each written in itself. Drag, wheel, arrows or a click on a card; the one that
/// comes to rest in the lens is used.
struct FontCarousel: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var families: [String]
    var width: CGFloat

    /// The card in the middle, as a number that may lie between two cards.
    @State private var at: CGFloat?
    @State private var isHeld = false
    @State private var isFocused = false
    @State private var grabX: CGFloat = 0
    @State private var grabAt: CGFloat = 0
    @State private var moved = false
    @State private var last: (x: CGFloat, time: TimeInterval) = (0, 0)
    @State private var speed: CGFloat = 0
    @State private var passed = 0
    @State private var wheel: CGFloat?
    @State private var wheelTurn = 0

    private static let pitch: CGFloat = 108
    private static let card = CGSize(width: 108, height: 70)
    private static let height: CGFloat = 78

    /// A stored family that is not installed here still has its card, so the choice does not silently change.
    private var cards: [String] { families.contains(model.fontFamily) ? families : [model.fontFamily] + families }
    private var index: Int { cards.firstIndex(of: model.fontFamily) ?? 0 }
    /// With enough fonts the row is a ring, so there is always one on either side.
    private var isRing: Bool { cards.count >= 5 }

    /// How far a card is from the lens, in cards.
    private func distance(_ i: Int, from at: CGFloat) -> CGFloat { Self.distance(i, from: at, count: cards.count, isRing: isRing) }

    static func distance(_ i: Int, from at: CGFloat, count: Int, isRing: Bool) -> CGFloat {
        let d = CGFloat(i) - at, n = CGFloat(count)
        return isRing ? d - n * (d / n).rounded() : d
    }

    var body: some View {
        Animated(at ?? CGFloat(index)) { at in
            ZStack {
                GlassEffectContainer(spacing: 0) {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(look.dark ? Color.white.opacity(0.11) : look.capsuleFill(hovered: false))
                        .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(look.capsuleEdge, lineWidth: 0.5))
                        .overlay(Rim(shape: RoundedRectangle(cornerRadius: 17, style: .continuous), isMoving: true))
                        .frame(width: Self.card.width + (isHeld ? 8 : 0), height: Self.card.height + (isHeld ? 6 : 0))
                        .glassEffect(.clear, in: .rect(cornerRadius: 17))
                        .frame(width: width, height: Self.height)
                }
                .overlay { FocusHalo(shape: RoundedRectangle(cornerRadius: 17, style: .continuous), isOn: isFocused).frame(width: Self.card.width, height: Self.card.height) }
                ForEach(Array(cards.enumerated()), id: \.element) { i, family in
                    let d = distance(i, from: at)
                    if abs(d) < 2.6 { card(family, d) }
                }
            }
            .frame(width: width, height: Self.height)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.1), .init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                                 startPoint: .leading, endPoint: .trailing).padding(.vertical, -14))
        }
        .accessibilityHidden(true)
        .overlay {
            PointerSurface(
                voice: ControlVoice(role: .radioGroup, label: SettingsKitStrings.font, value: model.fontFamily),
                choices: cards.indices.map { i in
                    VoiceChoice(label: cards[i], isSelected: i == index,
                                frame: CGRect(x: width / 2 + (distance(i, from: CGFloat(index)) - 0.5) * Self.pitch, y: 0, width: Self.pitch, height: Self.height))
                },
                onDown: down, onDrag: drag, onUp: up,
                onScroll: scroll,
                onKey: { event in
                    switch event.arrow {
                    case .left: go(index - 1)
                    case .right: go(index + 1)
                    default: return false
                    }
                    return true
                },
                onFocus: { isFocused = $0 },
                onAdjust: { go(index + $0) },
                onChoose: go
            )
        }
        .frame(width: width, height: Self.height)
        .onChange(of: model.fontFamily) { if !isHeld { rest(on: index) } }
    }

    private func card(_ family: String, _ d: CGFloat) -> some View {
        let far = min(1, abs(d))
        return VStack(spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                // A type specimen, the same in every language. l10n-scan: off
                Text(verbatim: "Aa").font(.custom(family, fixedSize: 21))
                // l10n-scan: on
                Text(SettingsKitStrings.fontSample).font(.custom(family, fixedSize: 14))
            }
            Text(verbatim: "{} =>").font(.custom(family, fixedSize: 12)).foregroundStyle(look.accent)
            Text(family).font(.system(size: 10.5, weight: .medium)).foregroundStyle(look.label2).lineLimit(1).padding(.top, 3)
        }
        .foregroundStyle(look.label)
        .frame(width: Self.card.width - 8, height: Self.card.height)
        .scaleEffect(1 - 0.14 * far)
        .opacity(1 - 0.5 * far)
        .rotation3DEffect(.degrees(look.reduceMotion ? 0 : Double(max(-1, min(1, d))) * -24), axis: (0, 1, 0), perspective: 0.5)
        .offset(x: d * Self.pitch)
    }

    // MARK: input

    private func down(_ press: PointerSurface.Press) {
        grabX = press.point.x
        grabAt = at ?? CGFloat(index)
        last = (press.point.x, ProcessInfo.processInfo.systemUptime)
        speed = 0
        moved = false
        passed = index
        withAnimation(look.swell) { isHeld = true }
    }

    private func drag(_ press: PointerSurface.Press) {
        guard isHeld else { return }
        let travel = press.point.x - grabX
        if !moved, abs(travel) < 4 { return }
        moved = true
        let now = ProcessInfo.processInfo.systemUptime
        if now > last.time { speed = speed * 0.4 + (press.point.x - last.x) / CGFloat(now - last.time) * 0.6 }
        last = (press.point.x, now)
        show(grabAt - travel / Self.pitch)
    }

    private func up(_ press: PointerSurface.Press) {
        guard isHeld else { return }
        withAnimation(look.swell) { isHeld = false }
        if moved {
            let idle = ProcessInfo.processInfo.systemUptime - last.time > 0.08
            let throwing = idle ? 0 : min(2, max(-2, speed * 0.11 / Self.pitch))
            go(Int(((at ?? CGFloat(index)) - throwing).rounded()))
        } else {
            go(index + Int(((press.point.x - width / 2) / Self.pitch).rounded()))
        }
    }

    private func show(_ raw: CGFloat) {
        let top = CGFloat(cards.count - 1)
        let limited = isRing ? raw : raw < 0 ? SliderScale.rubberBand(raw, limit: 0.35) : raw > top ? top + SliderScale.rubberBand(raw - top, limit: 0.35) : raw
        if at == nil { at = CGFloat(index) }
        withAnimation(look.follow) { at = limited }
        let near = Int(limited.rounded())
        if near != passed {
            passed = near
            Haptics.snap()
        }
    }

    /// `target` counts on past the ends of a ring.
    private func go(_ target: Int) {
        let next = isRing ? ((target % cards.count) + cards.count) % cards.count : min(cards.count - 1, max(0, target))
        let family = cards[next]
        rest(on: next)
        model.fontFamily = family
    }

    private func rest(on target: Int) {
        let here = at ?? CGFloat(index)
        if at == nil { at = here }
        // The short way round.
        withAnimation(look.spring(0.38, 0.74)) { at = here + distance(target, from: here) }
    }

    private func scroll(_ event: NSEvent) -> Bool {
        guard abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) || wheel != nil else { return !event.momentumPhase.isEmpty }
        guard event.momentumPhase.isEmpty else { return true }
        if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            endWheel()
            return true
        }
        if !event.hasPreciseScrollingDeltas {
            go(index + (event.scrollingDeltaX < 0 ? 1 : -1))
            return true
        }
        let now = ProcessInfo.processInfo.systemUptime
        if now > last.time { speed = min(3000, max(-3000, event.scrollingDeltaX / CGFloat(max(0.004, now - last.time)))) }
        last = (0, now)
        wheel = (wheel ?? at ?? CGFloat(index)) - event.scrollingDeltaX / Self.pitch
        show(wheel ?? 0)
        if event.phase.isEmpty {
            // Some mice scroll smoothly but never say when they stop.
            wheelTurn += 1
            let mine = wheelTurn
            Task {
                try? await Task.sleep(for: .seconds(0.2))
                if mine == wheelTurn {
                    speed = 0
                    endWheel()
                }
            }
        }
        return true
    }

    private func endWheel() {
        guard let end = wheel else { return }
        wheel = nil
        go(Int((end - min(2, max(-2, speed * 0.11 / Self.pitch))).rounded()))
    }
}
