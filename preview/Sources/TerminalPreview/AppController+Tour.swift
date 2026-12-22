import AppKit
import NotchKit
import PanelKit
import SettingsKit
import SplitKit
import TourKit

/// The first-launch tour (TourKit): what it hears from the app, where its note sits, and its doors (menu, settings, ctl).
/// Most events come from wrapping callbacks the app already has; the rest are one-line `tourSaw` calls where they happen.
extension AppController {
    func setUpTour() {
        let director = TourDirector(store: TourStore(defaults: agentRun ? nil : .standard), clock: { [unowned self] in now },
                                    look: tourLook, mascot: tourMascot)
        tour = director
        director.context = { [unowned self] in tourContext }
        director.place = { [weak self] in self?.placeTourNote($0) }
        director.onLog = { Log.life($0) }
        panel.sheet.addSubview(director.note)
        listenForTour(director)
        if agentRun {
            Log.life("tour: waits for `ctl tour start` (agent run)")
        } else if director.launch(atLogin: launchedAtLogin) {
            // The first launch: the panel comes down once by itself, with the first note. Never at login
            // (feat/v2-open-at-login): then the welcome waits for the user's own first opening of the panel.
            panel.show()
        }
    }

    /// One event for the tour; nothing before it is set up (the first tab opens before).
    func tourSaw(_ event: TourEvent) { tour?.handle(event) }

    /// After a tab's arrangement changed: a split or a resize, whichever way it was made.
    func tourLayout(_ tab: Tab) {
        guard let tour else { return }
        let tiles = tab.tree.layout(in: CGRect(x: 0, y: 0, width: 1, height: 1)).tiles
        // The agents dashboard is a pane but no split: it is seen aside.
        let shells = tiles.filter { tab.panes[$0.key] != nil }, aside = tiles.filter { tab.panes[$0.key] == nil }
        tour.see(tab: tab.id, tiles: Dictionary(uniqueKeysWithValues: shells.map { ($0.key.raw, $0.value) }),
                 aside: Dictionary(uniqueKeysWithValues: aside.map { ($0.key.raw, $0.value) }))
    }

    /// A command started or ended, or another tab came on screen.
    func tourShell() {
        tour?.setBusy(current?.visible.contains { $0.activity.isRunning } ?? false)
    }

    /// The menu bar item and the settings window's sidebar: the panel comes, the note comes at once. The settings window
    /// stays where it is (it is a window of its own, beside the panel). The tour restarts first, so that the showing it
    /// causes is not taken for the user's own toggle.
    func restartTour() {
        guard let tour else { return }
        tour.restart()
        if !panel.wantShown { panel.show(makeKey: !agentRun) }
    }

    // MARK: what the tour needs to know

    var tourContext: TourContext {
        TourContext(keyLabel: settings.hotKeyStatus.shownLabel(for: settings.model.hotKey), tabCount: tabs.count, paneCount: current?.tree.count ?? 1, island: tourIsland)
    }

    private var tourIsland: TourIsland {
        if NSScreen.screens.contains(where: { $0.safeAreaInsets.top > 0 }) { return .notch }
        return settings.model.capsuleWithoutNotch ? .capsule : .none
    }

    var tourLook: TourLook {
        let theme = settings.model.theme
        return TourLook(isDark: theme.isDark, background: theme.background, foreground: theme.foreground, accent: theme.accent,
                        reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                        reduceTransparency: panel.sheet.reduceTransparency, increaseContrast: panel.sheet.increaseContrast)
    }

    private var tourMascot: MascotKind? { settings.model.mascotID.flatMap(MascotKind.init(rawValue:)) }

    private static let tourInset: CGFloat = 14

    /// Where the note goes and how wide it may be: bottom right over the terminal. The settings are a window of their own
    /// now; nothing in the panel covers the terminal for the note to go around.
    private var tourNoteSlot: (x: CGFloat, width: CGFloat) {
        let bounds = panel.sheet.bounds, inset = Self.tourInset
        let width = min(TourNoteView.Metrics.width, bounds.width - 2 * inset)
        return (bounds.width - width - inset, width)
    }

    /// Bottom right over the terminal.
    func placeTourNote(_ note: TourNoteView) {
        let inset = Self.tourInset
        let slot = tourNoteSlot
        let size = note.preferredSize(width: slot.width)
        let frame = CGRect(x: slot.x, y: inset, width: size.width, height: size.height).integral
        note.autoresizingMask = [.minXMargin, .maxYMargin]
        guard frame != note.frame else { return }
        if note.isPresent, !note.isHidden, note.frame.width > 0, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.28
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.25, 1)
                note.animator().frame = frame
            }
        } else {
            note.frame = frame
        }
    }

    // MARK: listening

    /// Wraps the callbacks the app already set, so that the shared files keep their own code.
    private func listenForTour(_ director: TourDirector) {
        let willHide = panel.onWillHide
        panel.onWillHide = { [weak self] in
            willHide?()
            self?.tourSaw(.panelHidden)
        }
        let settled = panel.onSettled
        panel.onSettled = { [weak self] shown in
            settled?(shown)
            if shown { self?.tourSaw(.panelShown) }
        }
        let sizeChange = panel.onSizeChange
        panel.onSizeChange = { [weak self] preset, size, finished in
            sizeChange?(preset, size, finished)
            guard let self, let tour else { return }
            if finished, !panel.isCarried { tourSaw(.resized) }
            if tour.note.isPresent { placeTourNote(tour.note) }
        }
        let resourceCard = chrome.onResourceCard
        chrome.onResourceCard = { [weak self] id in
            resourceCard?(id)
            if id != nil { self?.tourSaw(.resourcesPeeked) }
        }
        let move = strip.onMove
        strip.onMove = { [weak self] from, to in
            move?(from, to)
            if from != to { self?.tourSaw(.tabMoved) }
        }
        let rename = strip.onRename
        strip.onRename = { [weak self] id, name in
            rename?(id, name)
            if name?.trimmingCharacters(in: .whitespaces).isEmpty == false { self?.tourSaw(.tabRenamed) }
        }
        let dragOut = strip.onDragOut
        strip.onDragOut = { [weak self] drag in
            dragOut?(drag)
            // The dragged tab may be headed for the corner the note sits in.
            self?.tour?.note.isDimmed = drag.phase == .began || drag.phase == .moved
        }
        let islandEvent = island.onEvent
        island.onEvent = { [weak self] event in
            islandEvent?(event)
            if case .open = event { self?.tourSaw(.islandClicked) }
        }
        let settingChange = settings.model.onChange
        settings.model.onChange = { [weak self] change in
            settingChange?(change)
            guard let self, let tour else { return }
            switch change.setting {
            case .theme:
                tour.setLook(tourLook)
                if !change.isDragging { tourSaw(.themeChanged) }
            case .mascot:
                tour.setMascot(tourMascot)
                tourSaw(.mascotChanged)
            case .mascotEnergy, .mascotPlace:
                if !change.isDragging { tourSaw(.mascotChanged) }
            case .hotKey, .capsuleWithoutNotch: tour.refresh() // the note's words: the key, the island
            default: break
            }
        }
        // The panel's size changed (a pull, a settings slider, another position): the note keeps its corner.
        chrome.postsFrameChangedNotifications = true
        let resized = NotificationCenter.default.addObserver(forName: NSView.frameDidChangeNotification, object: chrome, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let tour = self.tour, tour.note.isPresent else { return }
                self.placeTourNote(tour.note)
            }
        }
        director.hostTokens.append(resized)
        // Keys that reach a shell: the user is working, the note steps aside at once. Shortcuts (⌘, ⌃) do not count.
        // Once the tour is over, muted or not started, keys are not looked at.
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, self.tour?.wantsKeys == true, event.window === self.panel.panel,
                      event.modifierFlags.intersection([.command, .control]).isEmpty else { return }
                let responder = self.panel.panel.firstResponder as? NSView
                if let responder, self.tabs.contains(where: { tab in tab.ordered.contains { responder === $0.engine.view || responder.isDescendant(of: $0.engine.view) } }) {
                    self.tourSaw(.typed)
                }
            }
            return event
        }
        if let keys { director.hostTokens.append(keys) }
        let access = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.tour?.setLook(self.tourLook)
            }
        }
        director.hostTokens.append(access)
        // The panel's occlusion state never says visible, so the note's mascot is told when nobody can see the screen.
        let center = NSWorkspace.shared.notificationCenter
        for (name, absence, on) in [(NSWorkspace.screensDidSleepNotification, TourDirector.Absence.screensAsleep, true),
                                    (NSWorkspace.screensDidWakeNotification, .screensAsleep, false),
                                    (NSWorkspace.sessionDidResignActiveNotification, .sessionAway, true),
                                    (NSWorkspace.sessionDidBecomeActiveNotification, .sessionAway, false)] {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.tour?.set(absence, on) }
            }
            director.hostTokens.append(token)
        }
    }

    // MARK: ctl

    /// `ctl preview tour state | start | welcome | restart | later | never | close | event NAME | press later|never|close | render OUT.png`
    func tourCommand(_ arg: String) {
        guard let tour else { return }
        let words = arg.split(separator: " ", maxSplits: 1).map(String.init)
        switch words.first ?? "state" {
        case "start": tour.start()
        case "welcome": tour.welcome()
        case "restart": restartTour()
        case "later": tour.later()
        case "never": tour.never()
        case "close": tour.close()
        case "event":
            guard words.count == 2, let event = TourEvent(name: words[1]) else { return Log.life("tour: unknown event \(words.dropFirst().joined()); one of \(TourEvent.all.map(\.name))") }
            tour.handle(event)
        case "render":
            guard words.count == 2 else { return }
            renderTourNote(to: words[1])
        case "press":
            Log.life("tour press \(words.dropFirst().joined()): hit=\(tour.note.pressForTesting(words.dropFirst().joined()))")
        default: break
        }
        Log.life("tour \(tour.describe)")
    }

    /// The note as it is now, drawn without a screen (real glass draws only on screen: a still stand-in for this picture).
    private func renderTourNote(to path: String) {
        guard let note = tour?.note, note.isPresent, note.bounds.width > 0, let image = note.picture(),
              let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)
        else { return Log.life("tour render: no note on screen") }
        CGImageDestinationAddImage(out, image, nil)
        Log.life("tour render \(CGImageDestinationFinalize(out) ? path : "failed") \(Int(note.bounds.width))x\(Int(note.bounds.height))")
    }
}
