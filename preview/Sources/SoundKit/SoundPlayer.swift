import AppKit
import Foundation

/// Plays one sound by its name. The app's own runs use `SystemSoundPlayer`; tests, demos and agent runs (`--no-hotkey`,
/// a ctl target: `SoundSafety.recordsSounds`) use `RecordingSoundPlayer`, which only notes what would have played.
@MainActor
public protocol SoundPlayer: AnyObject {
    /// Once, at `volume` (0 … 1, relative to the Mac's volume). False when there is no sound of that name.
    @discardableResult func play(_ name: String, volume: Double) -> Bool
    /// Silences whatever this player is playing.
    func stop()
}

/// `NSSound(named:)`: the app's bundle, ~/Library/Sounds, /Library/Sounds, /System/Library/Sounds, in that order. A new
/// sound stops the one before, so two never overlap. Never changes the Mac's volume or sound settings.
@MainActor
public final class SystemSoundPlayer: NSObject, SoundPlayer, NSSoundDelegate {
    private var playing: NSSound?

    override private init() { super.init() }

    /// nil inside a test process: a test never makes a sound, whatever it is handed.
    public static func make() -> SystemSoundPlayer? {
        SoundSafety.isTestProcess ? nil : SystemSoundPlayer()
    }

    @discardableResult
    public func play(_ name: String, volume: Double) -> Bool {
        guard !SoundSafety.isTestProcess, !name.isEmpty, let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return false }
        playing?.stop()
        sound.volume = Float(min(1, max(0, volume)))
        sound.delegate = self
        playing = sound
        return sound.play()
    }

    public func stop() {
        playing?.stop()
        playing = nil
    }

    nonisolated public func sound(_ sound: NSSound, didFinishPlaying _: Bool) {
        let id = ObjectIdentifier(sound)
        Task { @MainActor [weak self] in
            if let playing = self?.playing, ObjectIdentifier(playing) == id { self?.playing = nil }
        }
    }
}

/// Notes what would have played, with the time; plays nothing. `exists` says which names count as sounds (all by default).
@MainActor
public final class RecordingSoundPlayer: SoundPlayer {
    public struct Played: Equatable, Sendable {
        public var name: String
        public var volume: Double
        public var at: Date
    }

    public private(set) var played: [Played] = []
    public private(set) var stops = 0
    public var exists: (String) -> Bool
    /// Told after each play, for logs (ctl, demos).
    public var onPlay: ((Played) -> Void)?

    public init(exists: @escaping (String) -> Bool = { !$0.isEmpty }) {
        self.exists = exists
    }

    @discardableResult
    public func play(_ name: String, volume: Double) -> Bool {
        guard exists(name) else { return false }
        let entry = Played(name: name, volume: volume, at: Date())
        played.append(entry)
        onPlay?(entry)
        return true
    }

    public func stop() { stops += 1 }

    public var names: [String] { played.map(\.name) }
}

public enum SoundSafety {
    // The app's own flags. l10n-scan: off
    /// The flags of a run that an agent starts: `--no-hotkey` (an agent run) or `--ctl-target` (a copy that ctl commands
    /// reach). Such a run only records what would have played.
    public static let recordingFlags = ["--no-hotkey", "--ctl-target"]
    // l10n-scan: on

    /// A run started with these arguments must record its sounds, never play them.
    public static func recordsSounds(arguments: [String]) -> Bool {
        arguments.contains { recordingFlags.contains($0) }
    }

    /// A test runner (`xctest`, swift-testing's host): nothing audible may happen there.
    public static var isTestProcess: Bool {
        let info = ProcessInfo.processInfo
        if info.environment["XCTestConfigurationFilePath"] != nil || info.environment["XCTestSessionIdentifier"] != nil { return true }
        if info.processName.lowercased().contains("xctest") { return true }
        return info.arguments.contains { $0.hasSuffix(".xctest") || $0.contains(".xctest/") }
            || Bundle.allBundles.contains { $0.bundlePath.hasSuffix(".xctest") }
    }
}
