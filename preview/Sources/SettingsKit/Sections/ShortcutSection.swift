import AppKit
import HotKeyKit
import SwiftUI

/// One of the app's shortcuts: its name and its keys. Shared with the settings window's two columns.
struct ShortcutLine: View {
    @Environment(\.look) private var look
    var shortcut: ShortcutInfo

    static let keyHeight: CGFloat = 23, minHeight: CGFloat = 37
    /// Between two ways of pressing it (next and previous).
    static let combinationGap: CGFloat = 8

    var body: some View {
        HStack(spacing: 4) {
            // A long name takes a second line; the keys keep their size.
            Text(shortcut.title).font(.system(size: 13)).foregroundStyle(look.label).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            ForEach(Array(shortcut.keys.enumerated()), id: \.offset) { index, combination in
                if index > 0 { Spacer().frame(width: Self.combinationGap) }
                ForEach(Array(combination.enumerated()), id: \.offset) { _, key in KeyCap(text: key, height: Self.keyHeight) }
            }
        }
        .frame(minHeight: Self.minHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut.title)
        .accessibilityValue(shortcut.keys.map { $0.joined(separator: " ") }.joined(separator: ", "))
    }
}

/// The global key as a real key. A click pushes it in and waits for the new one; modifiers light up as they are held.
struct ShortcutRecorder: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext

    @State private var capture = HotKeyCapture()
    @State private var monitor = KeyMonitor()
    @State private var isPressed = false
    @State private var isHovered = false
    @State private var isFocused = false
    /// The new key lights up for a moment when it has been taken.
    @State private var isAccepted = false
    @State private var shake: CGFloat = 0

    private static let height: CGFloat = 124

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Caption(text: SettingsKitStrings.showAndHide)
                // The way back to the default; while the key is not ours the two ways out below take its place.
                if capture.isActive || problem == nil && model.hotKey != .standard {
                    GlassButton(title: capture.isActive ? SettingsKitStrings.cancel : SettingsKitStrings.use(HotKeyCombo.standard.label), height: 24) {
                        if capture.isActive { stop() } else { take(.standard) }
                    }
                    .transition(.opacity)
                }
            }
            .frame(height: 26)
            key
            if let problem, !capture.isActive {
                // Another app holds the key too (or the system refused it): the other plain key, unless that one is held
                // elsewhere as well, or another one.
                HStack(spacing: 8) {
                    if let other = problem.alternative {
                        GlassButton(title: SettingsKitStrings.use(other.label), height: 28) { take(other) }
                    }
                    GlassButton(title: HotKeyKitStrings.changeShortcut, height: 28) { start() }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
                .transition(.opacity)
            }
        }
        .animation(look.spring(0.28, 0.7), value: capture)
        .animation(look.fade, value: problem)
        .animation(look.fade, value: isAccepted)
        .holdsKeys(capture.isActive) { stop() }
        .onAppear { recordIfAsked() }
        .onChange(of: context.hotKeyStatus.wantsRecording) { recordIfAsked() }
    }

    /// The key the settings hold is not wholly ours (the app's `HotKeyStatus`, live).
    private var problem: HotKeyProblem? { context.hotKeyStatus.problem(for: model.hotKey) }

    /// "Change Shortcut…" was chosen elsewhere (the island's card, the menu): record now.
    private func recordIfAsked() {
        guard context.hotKeyStatus.wantsRecording else { return }
        context.hotKeyStatus.wantsRecording = false
        if !capture.isActive { start() }
    }

    private var key: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return ZStack {
            Well(shape: shape)
            if capture.isActive {
                shape.strokeBorder(look.accent.opacity(0.9), lineWidth: 1.5).shadow(color: look.accent.opacity(0.6), radius: 7)
                    .clipShape(shape)
                    .transition(.opacity)
            }
            VStack(spacing: 13) {
                HStack(spacing: 7) {
                    ForEach(Array(caps.enumerated()), id: \.offset) { _, cap in
                        KeyCap(text: cap.text, height: 56, isDown: isPressed || cap.isDown, isLit: cap.isLit || isAccepted)
                            .transition(look.reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .modifier(Shake(travel: shake))
                // Two lines fit under the caps before a long sentence gets smaller.
                Text(line.text).font(.system(size: 12, weight: line.warns ? .medium : .regular)).foregroundStyle(line.warns ? look.warning : look.label2)
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85).padding(.horizontal, 14)
                    .id(line.text)
                    .transition(.opacity)
            }
            .scaleEffect(isHovered && !capture.isActive ? 1.015 : 1)
            PointerSurface(
                voice: ControlVoice(role: .button, label: SettingsKitStrings.globalKey,
                                    value: capture.isActive ? SettingsKitStrings.pressNewShortcut : problem?.message ?? model.hotKey.label),
                onDown: { _ in withAnimation(look.spring(0.14, 0.7)) { isPressed = true } },
                onUp: { press in
                    withAnimation(look.spring(0.26, 0.55)) { isPressed = false }
                    if press.isInside { capture.isActive ? stop() : start() }
                },
                onHover: { point in withAnimation(look.swell) { isHovered = point != nil } },
                onFocus: { isFocused = $0 },
                onBlur: { if capture.isActive { stop() } },
                onActivate: { if !capture.isActive { start() } },
                cursor: { _ in .pointingHand }
            )
            FocusHalo(shape: shape, isOn: isFocused)
        }
        .frame(height: Self.height)
    }

    private struct Cap {
        var text: String
        var isDown = false
        var isLit = false
    }

    private var caps: [Cap] {
        switch capture.state {
        case .idle: model.hotKey.caps.map { Cap(text: $0) }
        case .listening: capture.held.caps.map { Cap(text: $0, isDown: true, isLit: true) } + [Cap(text: " · · · ")]
        case let .refused(combo, _): combo.caps.map { Cap(text: $0) }
        }
    }

    private var line: (text: String, warns: Bool) {
        switch capture.state {
        case .listening: (SettingsKitStrings.pressNewShortcut, false)
        case let .refused(_, reason): (reason, true)
        case .idle where problem != nil: (problem?.message ?? "", true)
        case .idle where context.functionKeysNeedFn && model.hotKey.isFunctionKey: (SettingsKitStrings.pressWithFn, false)
        case .idle: (SettingsKitStrings.clickToChange, false)
        }
    }

    // MARK: recording

    private func start() {
        context.suspendHotKey()
        capture.begin()
        // A monitor sees ⌘ combinations before the app's own shortcuts do.
        monitor.start(
            onKey: { combo in press(combo) },
            onModifiers: { modifiers in capture.hold(modifiers) }
        )
    }

    private func stop() {
        monitor.stop()
        capture.cancel()
        context.resumeHotKey()
    }

    private func press(_ combo: HotKeyCombo) {
        switch capture.press(combo, register: context.registerHotKey) {
        case .ignored: break
        case .cancelled: stop()
        case .refused:
            NSSound.beep()
            withAnimation(look.reduceMotion ? nil : .linear(duration: 0.34)) { shake += 1 }
        case let .accepted(combo):
            monitor.stop()
            forgetOtherProblem(combo)
            model.hotKey = combo
            confirm()
        }
    }

    private func take(_ combo: HotKeyCombo) {
        context.suspendHotKey()
        if let reason = context.registerHotKey(combo) {
            capture.begin()
            _ = capture.press(combo) { _ in reason }
            monitor.start(onKey: { press($0) }, onModifiers: { capture.hold($0) })
        } else {
            forgetOtherProblem(combo)
            model.hotKey = combo
            confirm()
        }
    }

    /// The app took `combo`: a problem with the key before it is over. One with `combo` itself (another app holds it too)
    /// is the app's word and stays.
    private func forgetOtherProblem(_ combo: HotKeyCombo) {
        if context.hotKeyStatus.problem.map({ $0.combo != combo }) == true { context.hotKeyStatus.problem = nil }
    }

    private func confirm() {
        isAccepted = true
        withAnimation(look.spring(0.12, 0.7)) { isPressed = true }
        Task {
            try? await Task.sleep(for: .seconds(0.16))
            withAnimation(look.spring(0.3, 0.5)) { isPressed = false }
            try? await Task.sleep(for: .seconds(0.35))
            isAccepted = false
        }
    }
}

/// A short "no": three swings that die down.
private struct Shake: GeometryEffect {
    var travel: CGFloat
    var animatableData: CGFloat {
        get { travel }
        set { travel = newValue }
    }

    func effectValue(size _: CGSize) -> ProjectionTransform {
        let t = travel - travel.rounded(.down)
        return ProjectionTransform(CGAffineTransform(translationX: 9 * (1 - t) * sin(t * .pi * 6), y: 0))
    }
}

@MainActor
private final class KeyMonitor {
    private var token: Any?

    func start(onKey: @escaping @MainActor (HotKeyCombo) -> Void, onModifiers: @escaping @MainActor (HotKeyCombo.Modifiers) -> Void) {
        stop()
        token = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            // Local monitors run on the main thread.
            nonisolated(unsafe) let event = event
            return MainActor.assumeIsolated { () -> Bool in
                if event.type == .flagsChanged {
                    onModifiers(HotKeyCombo.Modifiers(event.modifierFlags))
                } else if !event.isARepeat, let combo = HotKeyCombo(event: event) {
                    onKey(combo)
                }
                return true
            } ? nil : event
        }
    }

    func stop() {
        if let token { NSEvent.removeMonitor(token) }
        token = nil
    }
}
