import AppKit
import NotchKit
import PanelKit
import ResourceKit
import SplitKit

/// What each tab costs: gauges on the tabs and a card per tab. Measured only while somebody can see it.
extension AppController {
    func setUpResources() {
        resourceSampler.onSample = { [weak self] uses in
            guard let self else { return }
            resourceUses = uses
            resourceLooks += 1
            strip.show(loads: uses.mapValues(TabLoad.init))
            chrome.resourcesChanged()
        }
        chrome.resources = { [weak self] in self?.resources(of: $0) }
        // Told before the glass opens, so the card's word counts, not the glass.
        chrome.onResourceCard = { [weak self] in self?.paceResources(card: $0 != nil) }
        // Around what the panel already does when it comes and goes.
        let willShow = panel.onWillShow, settled = panel.onSettled
        panel.onWillShow = { [weak self] in
            willShow?()
            self?.paceResources()
        }
        panel.onSettled = { [weak self] shown in
            settled?(shown)
            guard let self, !shown else { return }
            chrome.closeResources(animated: false)
            paceResources()
        }
        // The panel's occlusion state is no help: it never says "visible" (8192 here). A sleeping screen, the lock screen or
        // another user is. Each ends on its own: screens that wake behind the lock are still not seen.
        let unseen = UnseenBox()
        func observe(_ center: NotificationCenter, _ name: Notification.Name, _ reason: Unseen.Reason, _ on: Bool) {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    unseen.value.set(reason, on)
                    self?.resourcesAsleep = !unseen.value.isEmpty
                    self?.paceResources()
                }
            }
        }
        let workspace = NSWorkspace.shared.notificationCenter, distributed = DistributedNotificationCenter.default()
        observe(workspace, NSWorkspace.screensDidSleepNotification, .screensAsleep, true)
        observe(workspace, NSWorkspace.screensDidWakeNotification, .screensAsleep, false)
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification, .otherUser, true)
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification, .otherUser, false)
        observe(distributed, Notification.Name("com.apple.screenIsLocked"), .locked, true)
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked"), .locked, false)
        watchResources()
    }

    /// Which processes to look at: the panes of every tab, in their order.
    func watchResources() {
        resourceSampler.watch(tabs.map { tab in TabRoots(id: tab.id, panes: tab.ordered.map { PaneRoot(id: $0.id.raw, pid: $0.engine.pty.pid) }) })
    }

    /// Every five seconds for the gauges, every second for an open card, never while nobody sees the panel.
    func paceResources(card: Bool? = nil) {
        let pace: ResourceSampler.Pace = !isPanelOnScreen || resourcesAsleep ? .off : ((card ?? chrome.isResourceCardOpen) ? .card : .icons)
        if pace != resourcePace { Log.life("resources pace \(pace)") }
        resourcePace = pace
        resourceSampler.setPace(resourcePace)
    }

    func resources(of id: String) -> TabResources? {
        guard let tab = tabs.first(where: { $0.id == id }), let use = resourceUses[id] else { return nil }
        let title = strip.tabs.first { $0.id == id }?.title ?? ""
        let opened = tab.ordered.map(\.opened).min() ?? now
        var command: TabResources.Command?
        // Shells only: the agents dashboard beside a single shell is no split, and while it has the focus the card is still
        // about the shell it came from.
        let shells = tab.ordered
        if shells.count == 1, let pane = tab.shell {
            if let running = pane.activity.runningCommand, now - running.started >= 1 {
                command = .init(StatusText.sanitize(running.line ?? pane.activity.title(now: now), limit: 80), seconds: now - running.started)
            } else if let job = use.total.job {
                // A shell without our integration, or a program that took the terminal on its own.
                command = .init(StatusText.sanitize(job.name, limit: 80), seconds: Date().timeIntervalSince(job.started))
            }
        }
        let tiles = tab.tree.layout(in: CGRect(x: 0, y: 0, width: 1, height: 1)).tiles
        let panes = shells.count < 2 ? [] : shells.map {
            TabResources.Pane(StatusText.sanitize($0.activity.title(now: now), limit: 48), frame: tiles[$0.id] ?? .zero)
        }
        // The panes as they are now, by id: until the next look after a split the last look has other ones.
        var current = use
        current.panes = use.panes(for: shells.map(\.id.raw))
        current.paneIDs = shells.map(\.id.raw)
        var resources = TabResources(title: title, openSeconds: now - opened, command: command, panes: panes, use: current)
        if let reading = tab.shell?.shownTool(now: now) {
            resources.tool = reading.mark
            resources.toolWords = reading.stateWords.map { StatusText.sanitize($0, limit: 48) }
        }
        return resources
    }
}

/// Why nobody sees the panel, shared by the observers of the screens, the lock and the session.
@MainActor private final class UnseenBox {
    var value = Unseen()
}
