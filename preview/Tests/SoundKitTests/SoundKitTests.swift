import Foundation
import Testing
@testable import SoundKit

/// The catalogue from made-up folders, the conductor on made-up time with the recording player, the pane signals, and
/// the guarantee that a test process can never make a sound.
@MainActor @Suite struct SoundKitTests {
    // MARK: catalogue

    /// A folder per test, removed afterwards.
    private func folder(_ files: [String], _ name: String = UUID().uuidString) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-sounds-\(getpid())-\(name)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        for file in files { try Data().write(to: url.appendingPathComponent(file)) }
        return url
    }

    @Test func theCatalogueListsSoundsByNameInTwoGroups() throws {
        let system = try folder(["Glass.aiff", "Basso.aiff", "Tink.aiff", "notes.txt", ".hidden.aiff"])
        let user = try folder(["Chime.wav", "Glass.caf", "zap.MP3", "Read me.rtf"])
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-sounds-none-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: system); try? FileManager.default.removeItem(at: user) }
        let catalog = SoundCatalog.scan(system: [system], user: [user, missing])
        #expect(catalog.system == ["Basso", "Tink"])
        // The user's Glass is the one NSSound plays, so it is listed there only.
        #expect(catalog.user == ["Chime", "Glass", "zap"])
        #expect(catalog.group(of: "Glass") == .user && catalog.group(of: "Basso") == .system && catalog.group(of: "Nope") == nil)
        #expect(catalog.contains("zap") && !catalog.contains("notes"))
    }

    /// Only what can play is listed: a folder named like a sound and a link to nothing are not; a link to a sound, a
    /// capital extension and one name in two kinds of file are, once.
    @Test func onlyFilesThatCanPlayAreListed() throws {
        let target = try folder(["Real.aiff"])
        let user = try folder(["UP.AIFF", "Twice.aiff", "Twice.wav", ".aiff", "note.txt"])
        defer { try? FileManager.default.removeItem(at: target); try? FileManager.default.removeItem(at: user) }
        let manager = FileManager.default
        try manager.createDirectory(at: user.appendingPathComponent("Folder.aiff"), withIntermediateDirectories: true)
        try manager.createSymbolicLink(at: user.appendingPathComponent("Broken.wav"), withDestinationURL: target.appendingPathComponent("missing.wav"))
        try manager.createSymbolicLink(at: user.appendingPathComponent("Linked.aiff"), withDestinationURL: target.appendingPathComponent("Real.aiff"))
        let catalog = SoundCatalog.scan(system: [], user: [user])
        #expect(catalog.user == ["Linked", "Twice", "UP"])
    }

    @Test func noFoldersNoSounds() {
        let gone = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-sounds-gone-\(UUID().uuidString)")
        #expect(SoundCatalog.scan(system: [gone], user: [gone]) == .empty)
    }

    /// The defaults are macOS's own sounds, referred to by name: they exist on this Mac (the folder's listing only, no
    /// file is opened).
    @Test func theDefaultSoundsAreTheMacsOwn() {
        let catalog = SoundCatalog.scan(user: [])
        for event in SoundEvent.allCases { #expect(catalog.system.contains(event.defaultSound), "\(event)") }
    }

    // MARK: never a sound in a test

    @Test func theSystemPlayerRefusesToExistInATest() {
        #expect(SoundSafety.isTestProcess)
        #expect(SystemSoundPlayer.make() == nil)
    }

    /// An agent's copy records its sounds: `--no-hotkey`, and also `--ctl-target` on its own. Only the owner's plain
    /// launch plays.
    @Test func everyAgentRunRecordsItsSounds() {
        let app = "/Applications/Zembil.app/Contents/MacOS/Zembil"
        #expect(SoundSafety.recordsSounds(arguments: [app, "--no-hotkey"]))
        #expect(SoundSafety.recordsSounds(arguments: [app, "--ctl-target", "sounds-check"]))
        #expect(SoundSafety.recordsSounds(arguments: [app, "--ctl-target", "x", "--no-hotkey"]))
        #expect(!SoundSafety.recordsSounds(arguments: [app]))
        #expect(!SoundSafety.recordsSounds(arguments: [app, "-AppleLanguages", "(tr)"]))
    }

    // MARK: conductor

    private final class Clock {
        var now: TimeInterval = 100
        var waits: [(at: TimeInterval, action: @MainActor () -> Void)] = []
    }

    private func conductor(_ settings: SoundSettings = SoundSettings()) -> (SoundConductor, RecordingSoundPlayer, Clock) {
        let clock = Clock()
        let player = RecordingSoundPlayer()
        let conductor = SoundConductor(player: player, settings: settings, launchedAt: 0, clock: { clock.now },
                                       wait: { delay, action in clock.waits.append((clock.now + delay, action)) })
        return (conductor, player, clock)
    }

    /// Moves the clock on, running each wait whose time has come.
    private func advance(_ clock: Clock, to time: TimeInterval) {
        while let index = clock.waits.indices.min(by: { clock.waits[$0].at < clock.waits[$1].at }), clock.waits[index].at <= time {
            let wait = clock.waits.remove(at: index)
            clock.now = max(clock.now, wait.at)
            wait.action()
        }
        clock.now = time
    }

    @Test func theConductorPlaysOnceTheGatheringIsOver() {
        let (conductor, player, clock) = conductor()
        var lines: [String] = []
        conductor.onLog = { lines.append($0) }
        conductor.receive(SoundOccurrence(.needsYou, source: "p1"))
        conductor.receive(SoundOccurrence(.bell, source: "p1"))
        #expect(player.played.isEmpty)
        advance(clock, to: 100.4)
        #expect(player.played.isEmpty)
        advance(clock, to: 101)
        #expect(player.names == ["Glass"])
        #expect(player.played.first?.volume == SoundSettings.defaultVolume)
        #expect(lines.contains { $0.hasPrefix("play needsYou Glass") } && lines.contains("drop echo bell p1"))
    }

    @Test func theConductorWaitsForTheGapAndPlaysTheNext() {
        let (conductor, player, clock) = conductor()
        conductor.receive(SoundOccurrence(.agentFinished, source: "p1"))
        advance(clock, to: 101)
        conductor.receive(SoundOccurrence(.commandFailed, source: "p2"))
        advance(clock, to: 101.6)
        #expect(player.names == ["Hero"])
        advance(clock, to: 103)
        #expect(player.names == ["Hero", "Basso"])
    }

    /// The router keeps only its last lines; the conductor still passes on every new one, also long after that.
    @Test func everyDecisionReachesTheLogAlsoAfterTheFirstSixtyFour() {
        let (conductor, _, _) = conductor()
        var lines: [String] = []
        conductor.onLog = { lines.append($0) }
        for index in 0 ..< 100 { conductor.receive(SoundOccurrence(.commandFinished, source: "p\(index)", looking: true)) }
        #expect(lines.count == 100)
        #expect(lines.last == "drop looking commandFinished p99")
        // A flood of the same line is said once, with its count, when another comes.
        for _ in 0 ..< 500 { conductor.receive(SoundOccurrence(.bell, source: "q0", looking: true)) }
        conductor.receive(SoundOccurrence(.bell, source: "q1", looking: true))
        #expect(lines.count == 100 + 4)
        #expect(lines.suffix(4) == ["drop looking bell q0", "drop repeated bell q0", "(498× more)", "drop looking bell q1"])
    }

    /// A chosen sound that is gone from this Mac: the event's own default plays instead, and the log says so.
    @Test func aMissingChosenSoundFallsBackToTheEventsOwn() {
        let clock = Clock()
        let player = RecordingSoundPlayer(exists: { $0 != "Gone" })
        var settings = SoundSettings()
        settings[.agentFinished].name = "Gone"
        let conductor = SoundConductor(player: player, settings: settings, launchedAt: 0, clock: { clock.now },
                                       wait: { delay, action in clock.waits.append((clock.now + delay, action)) })
        var lines: [String] = [], found: [Bool] = []
        conductor.onLog = { lines.append($0) }
        conductor.onPlay = { cue, ok in found.append(ok); lines.append("played \(cue.name)") }
        conductor.receive(SoundOccurrence(.agentFinished, source: "p1"))
        advance(clock, to: 101)
        #expect(player.names == ["Hero"])
        #expect(found == [true])
        #expect(lines.contains("missing Gone, Hero instead") && lines.last == "played Hero")
    }

    @Test func thePreviewPlaysOnceAtTheChosenVolume() {
        let (conductor, player, _) = conductor(SoundSettings(volume: 0.3))
        #expect(conductor.preview("Ping"))
        #expect(!conductor.preview(""))
        #expect(player.played.map(\.name) == ["Ping"] && player.played.first?.volume == 0.3)
    }

    @Test func turningSoundsOffStopsWhatPlays() {
        let (conductor, player, _) = conductor()
        conductor.settings.enabled = false
        #expect(player.stops == 1)
    }

    // MARK: pane signals

    @Test func aStateThatStaysIsToldOnce() {
        var signals = SoundSignals()
        #expect(signals.update("p1", .busy) == nil)
        #expect(signals.update("p1", .waiting) == .needsYou)
        #expect(signals.update("p1", .waiting) == nil)
        #expect(signals.update("p1", .busy) == nil)
        #expect(signals.update("p1", .done(agent: true)) == .agentFinished)
        // The same card learning more (whose it was) is not a second event.
        #expect(signals.update("p1", .done(agent: false)) == nil)
        // A test run that counted failures: the card turns red, and that is news.
        #expect(signals.update("p1", .failed) == .commandFailed)
        #expect(signals.update("p1", .quiet) == nil)
        #expect(signals.update("p1", .done(agent: false)) == .commandFinished)
        #expect(signals.shown("p1") == .done(agent: false))
        signals.forget("p1")
        #expect(signals.shown("p1") == .quiet)
        #expect(signals.update("p1", .waiting) == .needsYou)
        // Every pane on its own.
        #expect(signals.update("p2", .waiting) == .needsYou)
    }
}

/// The form the app keeps a choice in (UserDefaults), with a settings file's names.
@Suite struct StoredChoiceTests {
    @Test func aChoiceComesBackAsItWasKept() {
        let choice = EventSound(isOn: false, name: "Ping")
        #expect(EventSound(stored: choice.stored, fallback: SoundEvent.needsYou.defaultChoice) == choice)
        #expect(choice.stored["on"] as? Bool == false && choice.stored["sound"] as? String == "Ping")
        // A part missing or of the wrong kind keeps the default's.
        #expect(EventSound(stored: ["on": false], fallback: SoundEvent.bell.defaultChoice) == EventSound(isOn: false, name: "Tink"))
        #expect(EventSound(stored: ["sound": 3, "on": "yes"], fallback: SoundEvent.bell.defaultChoice) == SoundEvent.bell.defaultChoice)
        #expect(EventSound(stored: nil, fallback: SoundEvent.bell.defaultChoice) == SoundEvent.bell.defaultChoice)
        #expect(EventSound(stored: ["sound": String(repeating: "a", count: 101)], fallback: SoundEvent.bell.defaultChoice).name == "Tink")
        // "None" is kept as none.
        #expect(EventSound(stored: ["sound": ""], fallback: SoundEvent.bell.defaultChoice).name == "")
    }
}
