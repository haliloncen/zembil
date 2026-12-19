import Foundation

/// The moments Zembil can play a sound for, each with its own choice. The raw values are stable: they name the events in
/// a settings file (`soundNeedsYou` …) and in the app's stored defaults.
public enum SoundEvent: String, CaseIterable, Sendable, Codable {
    /// An agent asks for approval or input.
    case needsYou
    /// An agent ended its turn.
    case agentFinished
    /// A command that ran at least as long as the notch's minimum ended well.
    case commandFinished
    /// A command ended with an error, or an agent ran into one.
    case commandFailed
    /// A program rang the terminal bell (BEL) or posted a notice (OSC 9, OSC 777) that no agent's state explains.
    case bell
    /// Claude accounts switched to another account on their own (only while that feature is on).
    case accountSwitched
    /// A new version of Zembil is available or ready to install (the notch's update notice; owner, 2026-12-19).
    case updateReady

    /// What plays when several come at once: the lowest rank. "Needs you" wins over everything, a failure over a success,
    /// the bell loses to all (it is usually the echo of one of the others).
    public var rank: Int {
        switch self {
        case .needsYou: 0
        case .commandFailed: 1
        case .agentFinished: 2
        case .commandFinished: 3
        case .accountSwitched: 4
        case .updateReady: 5
        case .bell: 6
        }
    }

    /// macOS's own sounds, by name only (never copied): distinct, short and calm. The two that matter most are the
    /// easiest to tell apart without looking: Glass (a bright rising clink) asks for you, Hero (a short warm phrase) says
    /// an agent is done; a long command ends with Bottle (a soft hollow pop), a failure with Basso (a low thud, the Mac's
    /// own "no"), the bell is Tink (the shortest, 0.56 s), an account switch Purr, an update Submarine (a calm sonar).
    public var defaultSound: String {
        // Names of macOS system sounds. l10n-scan: off
        switch self {
        case .needsYou: "Glass"
        case .agentFinished: "Hero"
        case .commandFinished: "Bottle"
        case .commandFailed: "Basso"
        case .bell: "Tink"
        case .accountSwitched: "Purr"
        case .updateReady: "Submarine"
        }
        // l10n-scan: on
    }

    /// Everything but the account switch, which is news only to those who asked for it.
    public var isOnByDefault: Bool { self != .accountSwitched }

    public var defaultChoice: EventSound { EventSound(isOn: isOnByDefault, name: defaultSound) }
}

/// One event's choice: whether it plays, and which sound.
public struct EventSound: Equatable, Sendable, Codable {
    public var isOn: Bool
    /// A sound's name as `NSSound(named:)` finds it (file name without extension); empty: none.
    public var name: String

    public init(isOn: Bool, name: String) {
        self.isOn = isOn
        self.name = name
    }

    /// Something would be heard.
    public var plays: Bool { isOn && !name.isEmpty }

    /// The form the app keeps it in (UserDefaults), with the names a settings file uses: `{"on": true, "sound": "Glass"}`.
    public var stored: [String: Any] { ["on": isOn, "sound": name] }

    /// Back from `stored`; a missing or wrong part keeps `fallback`'s, a name longer than a file name can be is dropped.
    public init(stored: [String: Any]?, fallback: EventSound) {
        let name = (stored?["sound"] as? String).flatMap { $0.count <= SoundCatalog.longestName ? $0 : nil }
        self.init(isOn: (stored?["on"] as? Bool) ?? fallback.isOn, name: name ?? fallback.name)
    }
}

/// Everything the sounds depend on, as plain values (`SettingsModel` holds them; the router reads them).
public struct SoundSettings: Equatable, Sendable {
    /// "Play sounds", and what "Mute Sounds" in the menu turns off.
    public var enabled: Bool
    /// 0 … 1, relative to the Mac's own volume (never changed by Zembil).
    public var volume: Double
    /// Also for the tab the user is looking at; off by default.
    public var alsoWhenLooking: Bool
    public var events: [SoundEvent: EventSound]

    public static let defaultVolume = 0.6

    public init(enabled: Bool = true, volume: Double = Self.defaultVolume, alsoWhenLooking: Bool = false,
                events: [SoundEvent: EventSound] = Self.defaultEvents) {
        self.enabled = enabled
        self.volume = volume
        self.alsoWhenLooking = alsoWhenLooking
        self.events = events
    }

    public static var defaultEvents: [SoundEvent: EventSound] {
        Dictionary(uniqueKeysWithValues: SoundEvent.allCases.map { ($0, $0.defaultChoice) })
    }

    public subscript(event: SoundEvent) -> EventSound {
        get { events[event] ?? event.defaultChoice }
        set { events[event] = newValue }
    }
}
