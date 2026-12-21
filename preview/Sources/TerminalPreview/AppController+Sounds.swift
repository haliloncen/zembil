import AccountKit
import AppKit
import SessionKit
import SideChannel
import SoundKit
import SplitKit

/// The panes as the sounds see them: the side channel's rules run once more for each, never "seen", so that a result that
/// arrives while the user looks still counts (the router decides whether it plays: "Also when I'm looking"), and the
/// state each pane last showed.
struct SoundPanes {
    var rules: [PaneID: TabActivity] = [:]
    var signals = SoundSignals()
}

/// The notch's sounds (feat/v2-sounds, docs/v2/sounds.md): what the panes and the accounts tell becomes at most one short
/// sound per moment, by the rules of `SoundRouter`. The owner's run plays through the Mac (`NSSound`, by name); an agent run
/// records what would have played and never makes a sound.
extension AppController {
    /// A new pane is quiet for this long: its first prompt, or a session brought back, is not news.
    static let newPaneQuietSeconds: TimeInterval = 3

    func makeSounds() -> SoundConductor {
        let catalog = SoundCatalog.scan()
        // Agent runs (--no-hotkey, a ctl target) and tests: a recorder that only says what would have played.
        let system = recordsSounds ? nil : SystemSoundPlayer.make()
        let player: any SoundPlayer = system ?? RecordingSoundPlayer(exists: { catalog.contains($0) })
        // The app's own clock (`now`), on which the launch is 0: the first seconds are quiet.
        let conductor = SoundConductor(player: player, settings: settings.model.sounds, launchedAt: 0, clock: { [weak self] in self?.now ?? 0 })
        conductor.onLog = { Log.session("sound: \($0)") }
        conductor.onPlay = { cue, found in
            Log.life("sound: played \(cue.event.rawValue) \(cue.name) volume \(Int((cue.volume * 100).rounded()))% gathered \(cue.gathered) found \(found)")
        }
        Log.life("sounds: \(player is SystemSoundPlayer ? "system player" : "recording player"), \(catalog.system.count) system and \(catalog.user.count) own sounds")
        return conductor
    }

    func soundSettingsChanged() {
        sounds.settings = settings.model.sounds
        // The menu bar panel's speaker follows "Play sounds" at once while it is open.
        statusMenu.setNeedsUpdate()
    }

    /// The user is looking at this pane: the panel is on screen and has the keyboard (not the settings window), the pane is
    /// in the tab shown, and it shows its newest lines.
    func isLookedAt(_ pane: Pane) -> Bool {
        isPanelOnScreen && panel.wantShown && panel.panel.isKeyWindow
            && current?.visible.contains { $0 === pane } == true && !pane.engine.isScrolledBack
    }

    /// Every side-channel event of a pane, after the tool heard it (nil: the pane's tool learned something on its own, a
    /// test run's counts). A state the pane comes into is the event the island's card would show; a bell rings as itself.
    func listenForSound(_ event: SideChannelEvent?, in pane: Pane) {
        // In place: once for every event of the pane, a flood of bells included.
        soundPanes.rules[pane.id, default: TabActivity()].minimumCommandSeconds = pane.activity.minimumCommandSeconds
        if let event { soundPanes.rules[pane.id, default: TabActivity()].handle(event, now: now, visible: false) }
        let base = soundPanes.rules[pane.id, default: TabActivity()].display
        let source = pane.id.raw
        var heard: [SoundEvent] = []
        if let news = soundPanes.signals.update(source, soundShown(pane, base: base, cause: event)) { heard.append(news) }
        switch event {
        case .bell: heard.append(.bell)
        // A program's own notice (OSC 9/777) rings as a bell; an agent's says its state, which is heard above.
        case .notification where pane.tool.current?.tool.isAgent != true: heard.append(.bell)
        default: break
        }
        guard !heard.isEmpty else { return }
        let looking = isLookedAt(pane)
        for news in heard { sounds.receive(SoundOccurrence(news, source: source, looking: looking)) }
    }

    private func soundShown(_ pane: Pane, base: TabActivity.Display, cause: SideChannelEvent?) -> SoundSignals.Shown {
        switch pane.display(from: base) {
        case .quiet: return .quiet
        case .busy: return .busy
        case .waiting: return .waiting
        case .failed: return .failed
        case .done:
            // The shell saying a command ended is a command's news; a program's report or a tool's state is an agent's.
            if case .semanticPrompt(.commandEnd) = cause { return .done(agent: false) }
            return .done(agent: true)
        }
    }

    func paneOpenedForSound(_ id: PaneID) { sounds.hush(id.raw, for: Self.newPaneQuietSeconds) }

    func paneEndedForSound(_ id: PaneID) {
        soundPanes.rules[id] = nil
        soundPanes.signals.forget(id.raw)
        sounds.forget(id.raw)
    }

    /// Claude accounts switched by themselves (a limit, a priority): their own event, off by default. The user's own
    /// switch is no news.
    func accountsSound(_ event: AccountService.Event) {
        guard case let .switched(_, _, trigger, _) = event, trigger != .manual else { return }
        sounds.receive(SoundOccurrence(.accountSwitched, source: SoundOccurrence.accounts))
    }

    // MARK: ctl

    /// For `ctl sounds`: the settings, what the recorder heard and the router's last words.
    var soundsState: String {
        let s = sounds.settings
        let events = SoundEvent.allCases.map { "\($0.rawValue)=\(s[$0].isOn ? "on" : "off"):\(s[$0].name.isEmpty ? "-" : s[$0].name)" }.joined(separator: " ")
        let played = (sounds.player as? RecordingSoundPlayer)?.played.map { "\($0.name)@\(Int(($0.volume * 100).rounded()))" } ?? []
        return "enabled=\(s.enabled) volume=\(Int((s.volume * 100).rounded())) whenLooking=\(s.alsoWhenLooking) \(events)"
            + " player=\(sounds.player is SystemSoundPlayer ? "system" : "recording") played=[\(played.joined(separator: ","))]"
            + " log=[\(sounds.router.log.suffix(8).joined(separator: " | "))]"
    }

    /// `ctl sound <event> [looking] [source]`: a moment as a pane would report it (source: the shown pane).
    func soundCommand(_ words: [String]) -> Bool {
        guard let event = words.first.flatMap(SoundEvent.init(rawValue:)) else { return false }
        let looking = words.dropFirst().first == "looking"
        let source = words.dropFirst(looking ? 2 : 1).first ?? current?.shell?.id.raw ?? "?"
        sounds.receive(SoundOccurrence(event, source: source, looking: looking))
        return true
    }
}
