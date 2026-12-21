import AppKit
import EngineKit
import SessionKit
import SideChannel
import ToolKit

/// The tools in the panes (`ToolKit`): what each one is, what it is doing, and the numbers of a test run.
extension AppController {
    /// Every side-channel event of a pane goes through here as well.
    func senseTool(_ event: SideChannelEvent, in pane: Pane) {
        let before = pane.tool.current?.tool.id
        pane.tool.handle(event)
        // Before a tool seen at its end forgets it: the sounds hear about it either way, and decide on looking themselves.
        listenForSound(event, in: pane)
        if isSeen(pane) { pane.tool.seenWhileDone() }
        switch event {
        case .title: if pane.tool.current == nil { probeTool(pane) }
        case .semanticPrompt(.commandEnd): if pane.tool.wantsCounts { countTests(pane) }
        default: break
        }
        if pane.tool.current?.tool.id != before { Log.session("pane \(pane.id) tool: \(pane.tool.current?.tool.id ?? "-")") }
    }

    /// Who has the terminal, when the command line did not say: a few microseconds, at most three times per command.
    func probeTool(_ pane: Pane) {
        guard pane.tool.wantsProbe else { return }
        let before = pane.tool.current?.tool.id
        let process = ForegroundProbe.read(terminal: pane.engine.pty.masterFD)
        pane.tool.observe(process)
        // The program's name only; its arguments are not logged.
        Log.session("pane \(pane.id) probe: \(process?.name ?? "-") tool \(pane.tool.current?.tool.id ?? "-")\(pane.tool.current?.tool.id != before ? " (new)" : "")")
    }

    /// The numbers of a test run that just ended, from its output on the screen. Only the numbers are kept.
    private func countTests(_ pane: Pane) {
        Task { [weak self, weak pane] in
            // The surface parses on its own queue: the summary is on the screen a moment after the shell says the command ended.
            try? await Task.sleep(for: .milliseconds(60))
            guard let self, let pane, pane.tool.wantsCounts else { return }
            // Only the rows below the run's own command line: an earlier run's summary may still be on the screen.
            pane.tool.count(screen: pane.engine.session.readViewportText())
            let counts = pane.tool.finished?.counts
            Log.session("pane \(pane.id) test counts: passed \(counts?.passed.map(String.init) ?? "-") failed \(counts?.failed.map(String.init) ?? "-")")
            // A run that counted failures failed: the sound says so too (it waits for the moment's other news).
            listenForSound(nil, in: pane)
            announce(pane)
            refreshStrip()
        }
    }

    /// For `ctl tools`: what every pane's tool is and does. Ids and states only, no text of the tools.
    var toolsSummary: String {
        tabs.flatMap(\.ordered).map { pane in
            let r = pane.tool.current, f = pane.tool.finished
            return "\(pane.id.raw): \(r.map { "\($0.tool.id) \($0.activity.rawValue) mark=\($0.mark.rawValue)" } ?? "-")"
                + (f.map { " finished=\($0.tool.id) \($0.activity.rawValue) passed=\($0.counts?.passed.map(String.init) ?? "-") failed=\($0.counts?.failed.map(String.init) ?? "-")" } ?? "")
        }.joined(separator: " | ")
    }
}

extension Pane {
    /// What the pane is called where its tab's name is not meant (its chip, its row in the card, the notice before it
    /// closes): an agent by its topic, else by its name, without the sign that turns in its title; else what runs, or the folder.
    func title(now: TimeInterval) -> String {
        guard let reading = shownTool(now: now) else { return activity.title(now: now) }
        return reading.tool.isAgent ? reading.topic ?? reading.label : reading.still(activity.title(now: now))
    }

    /// The tool to show in the tab: once its command has run for a moment, as the title waits too.
    func shownTool(now: TimeInterval) -> ToolReading? {
        guard let reading = tool.current else { return nil }
        if let running = activity.runningCommand, now - running.started < TabActivity.titleDelay { return nil }
        return reading
    }

    /// What the pane has to say: the side channel's rules, and what the tool tells beyond them. An agent that asks by
    /// notification or works by its title is shown so; a test run that counted failures failed.
    var display: TabActivity.Display { display(from: activity.display) }

    /// The same for another account of the side channel's rules (the sounds keep one that never counts as seen).
    func display(from base: TabActivity.Display) -> TabActivity.Display {
        if let current = tool.current, current.tool.isAgent {
            switch (base, current.activity) {
            case (.quiet, .waiting), (.busy, .waiting): return .waiting(headline: current.sentence, text: current.question ?? "")
            case (.quiet, .working): return .busy(progress: nil, headline: current.sentence, text: "")
            // An agent known by its title or its notices ended its turn; one that reports itself says so through `activity`.
            case (.quiet, .done): return .done(headline: current.sentence, text: current.topic ?? "")
            case (.quiet, .failed): return .failed(headline: current.sentence, text: current.topic ?? "")
            default: break
            }
        }
        if case let .done(headline, text) = base, tool.finished?.activity == .failed { return .failed(headline: headline, text: text) }
        return base
    }

    /// The tool a state of the pane is about.
    func reading(for display: TabActivity.Display) -> ToolReading? {
        switch display {
        case .quiet: nil
        case .busy, .waiting: tool.current
        case .done, .failed: tool.current?.tool.isAgent == true ? tool.current : tool.finished
        }
    }
}

extension ToolReading {
    /// The same tool in the state the pane shows, so that the words and the colour say the same thing.
    func agreeing(with display: TabActivity.Display) -> ToolReading {
        var copy = self
        switch display {
        case .waiting: copy.activity = .waiting
        case .done where tool.isAgent: copy.activity = .done
        case .failed: copy.activity = .failed
        case .busy where tool.isAgent: copy.activity = .working
        default: break
        }
        return copy
    }

    /// The card's headline: the tool's sentence, except while a command simply runs (its line says it there).
    func headline(for display: TabActivity.Display) -> String? {
        if case .busy = display, !tool.isAgent { return nil }
        return agreeing(with: display).sentence
    }
}
