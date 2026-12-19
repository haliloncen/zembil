import Foundation

/// Recording a shortcut, without a window: what has been pressed so far and what came of it. The settings' key cap uses
/// this; the rules are those of `HotKeyCombo.problem`.
public struct HotKeyCapture: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case idle
        case listening
        /// Still listening. The key was turned down, for this reason.
        case refused(HotKeyCombo, String)
    }

    public enum Outcome: Equatable, Sendable {
        case ignored, cancelled, refused
        case accepted(HotKeyCombo)
    }

    public private(set) var state = State.idle
    /// Modifiers that are down right now.
    public private(set) var held: HotKeyCombo.Modifiers = []

    public init() {}

    public var isActive: Bool { state != .idle }

    public mutating func begin() {
        state = .listening
        held = []
    }

    public mutating func cancel() {
        state = .idle
        held = []
    }

    /// The modifiers changed. Holding one starts over after a refusal.
    public mutating func hold(_ modifiers: HotKeyCombo.Modifiers) {
        guard isActive else { return }
        held = modifiers
        if !modifiers.isEmpty { state = .listening }
    }

    /// One key press. `register` takes the key and returns nil, or the reason why it cannot be had.
    @MainActor
    public mutating func press(_ combo: HotKeyCombo, register: (HotKeyCombo) -> String?) -> Outcome {
        guard isActive else { return .ignored }
        switch combo.problem {
        case .notAKey:
            // Escape alone leaves; a lone modifier arrives through `hold`.
            guard combo.modifiers.isEmpty else { return .ignored }
            cancel()
            return .cancelled
        case .needsModifier:
            state = .refused(combo, HotKeyKitStrings.needsModifier(combo.label))
            return .refused
        case nil:
            if let reason = register(combo) {
                state = .refused(combo, reason)
                return .refused
            }
            cancel()
            return .accepted(combo)
        }
    }
}

public extension HotKeyCombo.Modifiers {
    /// One symbol per key cap, in the order macOS writes them.
    var caps: [String] { HotKeyCombo.symbols(for: self).map(String.init) }
}

public extension HotKeyCombo {
    /// The combination key by key: ["⌃", "⌥", "Space"].
    @MainActor var caps: [String] {
        modifiers.caps + [String(label.dropFirst(modifiers.caps.count))]
    }
}
