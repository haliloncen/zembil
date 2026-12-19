import AppKit
import EngineKit
import LocaleKit
import PtyKit
import RestoreKit
import SettingsKit
import SplitKit
import Testing
@testable import TerminalPreview

/// Restoring tabs, the app's side (docs/v2/tabs.md, "Restoring tabs"): where the session lives, what the app keeps of its
/// tabs, the quit's save with each shell's text, the quit alert's box that is the setting, and the command line of a pane
/// where Claude Code ran. The app is made, not launched; its shells are /bin/sleep in panels never ordered in; the session
/// goes to a temporary folder. Nothing is shown, nothing activated, no login shell started.
@MainActor @Suite(.serialized) struct RestoreWiringTests {
    static func temporaryFolder() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("restore-wiring-\(UUID().uuidString)", isDirectory: true)
    }

    @Test func theSessionLivesBesideTheAppsStateAndAnAgentRunKeepsNoneOfItsOwn() throws {
        #expect(AppController.sessionFolder(agentRun: true, environment: [:]) == nil)
        #expect(AppController.sessionFolder(agentRun: true, environment: ["ZEMBIL_SESSION_DIR": "relative/path"]) == nil)
        #expect(AppController.sessionFolder(agentRun: true, environment: ["ZEMBIL_SESSION_DIR": "/tmp/x"])?.path == "/tmp/x")
        let owner = try #require(AppController.sessionFolder(agentRun: false, environment: ["ZEMBIL_SESSION_DIR": "/tmp/x"]))
        #expect(owner.path.hasSuffix("/Library/Application Support/Zembil/Session"))
    }

    // MARK: - The tabs and the quit

    final class Shells {
        var panels: [NSPanel] = []
        let controller: EngineKitController

        @MainActor init() {
            _ = NSApplication.shared
            controller = EngineAppearance.makeController(theme: .wombat)
            controller.setTerminalConfiguration(EngineAppearance.isolatedOverrides())
        }

        @MainActor func pane(_ id: String, in folder: String, running arguments: [String] = ["sleep", "30"], executable: String = "/bin/sleep") throws -> Pane {
            let launch = ShellLaunch(executable: executable, arguments: arguments, environment: [:], workingDirectory: folder)
            let engine = try EngineTab(controller: controller, launch: launch)
            let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 520, height: 260), styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.isReleasedWhenClosed = false
            panel.contentView = engine.view
            panels.append(panel)
            return Pane(id: PaneID(id), engine: engine, opened: 0)
        }

        @MainActor func pump(_ seconds: Double) {
            let end = Date(timeIntervalSinceNow: seconds)
            while Date() < end { RunLoop.main.run(mode: .default, before: min(end, Date(timeIntervalSinceNow: 0.002))) }
        }

        @MainActor func close() {
            panels.forEach {
                $0.contentView = nil
                $0.close()
            }
        }
    }

    @Test func theAppKeepsItsTabsAndTheQuitWritesWhatTheShellsShow() async throws {
        let folder = Self.temporaryFolder()
        let work = Self.temporaryFolder()
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: folder)
            try? FileManager.default.removeItem(at: work)
        }
        let app = AppController(agentRun: true, ctlTarget: "restore-wiring-test", recordsSounds: false)
        app.restore = SessionKeeper(store: SessionStore(folder: folder), isOn: true, delay: .milliseconds(30))
        #expect(app.restore.launch() == nil)
        let shells = Shells()
        defer { shells.close() }
        let one = try shells.pane("1", in: work.path), two = try shells.pane("2", in: "/tmp"), three = try shells.pane("3", in: "/")
        let first = Tab(id: "t1", pane: one)
        first.add([two])
        first.tree = try #require(SplitTree(restoring: .split(.sideBySide, ratio: 0.35, first: .pane(one.id), second: .pane(two.id)), focused: two.id))
        first.name = "build"
        let second = Tab(id: "t2", pane: three)
        second.extras[AgentPane.id] = NSView()
        second.tree = try #require(SplitTree(restoring: .split(.stacked, ratio: 0.6, first: .pane(three.id), second: .pane(AgentPane.id)), focused: three.id))
        app.tabs = [first, second]
        app.selected = 1
        shells.pump(0.3)

        let expected = SavedLayout(tabs: [
            SavedTab(name: "build", layout: .split(.sideBySide, ratio: 0.35, first: .shell(SavedShell(folder: work.path)), second: .shell(SavedShell(folder: "/tmp"))),
                     focus: 1),
            SavedTab(layout: .split(.stacked, ratio: 0.6, first: .shell(SavedShell(folder: "/")), second: .dashboard)),
        ], selected: 1)
        #expect(app.savedLayout == expected)

        // A change is written a moment later (waited for up to 5 s: other suites may hold the main actor meanwhile).
        app.sessionMayHaveChanged()
        #expect(app.restore.writes == 0)
        for _ in 0..<100 where app.restore.writes == 0 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(app.restore.writes == 1)

        // What the shells show, as a program would have printed it; the third shows nothing.
        one.engine.session.receive(Data("first \u{1B}[32mgreen marker\u{1B}[0m\r\n".utf8))
        two.engine.session.receive(Data("second plain marker\r\n\u{1B}[?1049h\u{1B}[Hfull screen".utf8))
        _ = one.engine.session.waitForPendingOutput()
        _ = two.engine.session.waitForPendingOutput()
        shells.pump(0.1)

        app.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
        #expect(app.restore.hasQuit)
        let store = SessionStore(folder: folder)
        guard case let .session(saved) = store.load() else {
            Issue.record("no session at the quit")
            return
        }
        #expect(saved.atQuit && saved.selected == 1 && saved.tabs[0].name == "build" && saved.tabs[0].focus == 1)
        let outputs = saved.tabs.flatMap(\.layout.shells).map(\.output)
        #expect(outputs[0] != nil && outputs[1] != nil && outputs[2] == nil, "\(outputs)")
        let greenName = try #require(outputs[0]), plainName = try #require(outputs[1])
        let green = String(decoding: try #require(store.takeOutput(greenName)), as: UTF8.self)
        #expect(green.contains("green marker") && green.contains("\u{1B}[") && green.contains("first"))
        let plain = String(decoding: try #require(store.takeOutput(plainName)), as: UTF8.self)
        #expect(plain.contains("second plain marker") && !plain.contains("full screen"))
    }

    // MARK: - The quit alert

    @Test func theQuitAlertsBoxIsTheSettingAndCountsOnlyForTheQuit() throws {
        let app = AppController(agentRun: true, ctlTarget: "restore-alert-test", recordsSounds: false)
        for restart in [false, true] {
            for on in [true, false] {
                app.settings.model.restoreTabs = on
                let alert = app.stoppingCommandsAlert(2, restart: restart)
                #expect(alert.buttons.count == 2 && alert.buttons[1].hasDestructiveAction)
                let box = try #require(alert.suppressionButton)
                // In the setting's own words: it is the setting, not a choice for this quit.
                #expect(alert.showsSuppressionButton && box.title == SettingsKitStrings.restoreTabs)
                #expect(box.state == (on ? .on : .off))
                box.state = on ? .off : .on
                // Cancel: Zembil stays open, the setting (and the session it keeps) as it was.
                #expect(!app.answer(.alertFirstButtonReturn, to: alert))
                #expect(app.settings.model.restoreTabs == on, "restart \(restart)")
                // Quit (or Restart): the box as it was left.
                #expect(app.answer(.alertSecondButtonReturn, to: alert))
                #expect(app.settings.model.restoreTabs == !on, "restart \(restart)")
            }
        }
    }

    // MARK: - What comes back

    @Test func savedTextIsCleanedAgainAsItIsRead() throws {
        // A damaged or hand-edited file: modes, the alternate screen, the mouse, a hidden cursor, a title, the clipboard.
        let e = "\u{1B}"
        let file = "\(e)[?1049h\(e)[?1000h\(e)[?25l\(e)]0;title\u{07}\(e)]52;c;aGVsbG8=\u{07}\(e)[32mkept line\(e)[0m\r\nsecond\n\(e)[2J"
        let history = String(decoding: try #require(AppController.restoredHistory(Data(file.utf8), banner: "Restored from 14:02")), as: UTF8.self)
        #expect(history.contains("\(e)[32mkept line\(e)[0m\r\nsecond") && history.contains("— Restored from 14:02 —"))
        for bad in ["\(e)[?", "\(e)]", "\(e)[2J", "\u{07}"] { #expect(!history.contains(bad), "\(bad.debugDescription)") }
        // Nothing visible, no line: the pane opens as a fresh one.
        #expect(AppController.restoredHistory(Data("\(e)[?1049h\r\n  \r\n".utf8), banner: "x") == nil)
        #expect(AppController.restoredHistory(nil, banner: "x") == nil)
    }

    @Test func theFolderIsWhereTheProgramInFrontIs() throws {
        // The rule: the program in front wins; the shell's spelling stays when it is the same folder.
        let resolve: (String) -> String? = { ["/tmp": "/private/tmp", "/Users/me/link": "/Users/me/real"][$0] ?? $0 }
        #expect(AppController.folder(reported: "/Users/me/a", started: "/Users/me", front: "/Users/me/b", resolve: resolve) == "/Users/me/b")
        #expect(AppController.folder(reported: "/Users/me/link", started: "/", front: "/Users/me/real", resolve: resolve) == "/Users/me/link")
        #expect(AppController.folder(reported: "/tmp", started: "/Users/me", front: "/private/tmp", resolve: resolve) == "/tmp")
        #expect(AppController.folder(reported: "/Users/me/a", started: "/", front: nil, resolve: resolve) == "/Users/me/a")
        #expect(AppController.folder(reported: nil, started: "/Users/me", front: nil, resolve: resolve) == "/Users/me")
        // Before its first prompt the shell is still reading its files: what runs in front then is not the user's.
        #expect(AppController.folder(reported: nil, started: "/Users/me/w", front: "/Users/me/.oh-my-zsh", resolve: resolve) == "/Users/me/w")
    }

    @Test func aCommandThatChangedFolderBeforeTheQuitComesBackThere() async throws {
        // `cd X && cmd`: the shell said where it was at its prompt (OSC 7), then no prompt came after the cd, so it never
        // said X; the program in front is there.
        let start = Self.temporaryFolder(), there = Self.temporaryFolder()
        try FileManager.default.createDirectory(at: start, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: there, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: start)
            try? FileManager.default.removeItem(at: there)
        }
        let shells = Shells()
        defer { shells.close() }
        let script = "printf '\\033]7;file://localhost%s\\007' \"$PWD\"; cd '\(there.path)' && exec /bin/sleep 30"
        let pane = try shells.pane("cd", in: start.path, running: ["sh", "-c", script], executable: "/bin/sh")
        let engine = pane.engine
        defer { engine.close() }
        let tab = Tab(id: "t1", pane: pane)
        var folder = ""
        // The scanner's events come on the main queue: the test lets go of the main actor while it waits.
        for _ in 0 ..< 60 {
            try await Task.sleep(for: .milliseconds(50))
            guard case let .shell(shell) = AppController.saved(tab).layout else { break }
            folder = shell.folder
            if engine.workingDirectory != nil, folder != engine.workingDirectory { break }
        }
        #expect(engine.workingDirectory.map(AppController.realPath) == AppController.realPath(start.path))
        #expect(AppController.realPath(folder) == AppController.realPath(there.path), "\(folder)")
    }

    // MARK: - Words and the command line

    @Test func theRestoredLineSaysWhenInTheAppsLanguage() throws {
        #expect(LanguageScope.$code.withValue("tr") { TerminalPreviewStrings.restoredFrom("14:02") } == "14:02 oturumundan geri getirildi")
        #expect(LanguageScope.$code.withValue("en") { TerminalPreviewStrings.restoredFrom("14:02") } == "Restored from 14:02")
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 16)))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 14, minute: 2)))
        let earlier = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 14, minute: 2)))
        let lastYear = try #require(calendar.date(from: DateComponents(year: 2025, month: 12, day: 18, hour: 14, minute: 2)))
        LanguageScope.$code.withValue("en") {
            let a = TerminalPreviewStrings.restoredTime(today, now: now, calendar: calendar)
            let b = TerminalPreviewStrings.restoredTime(earlier, now: now, calendar: calendar)
            let c = TerminalPreviewStrings.restoredTime(lastYear, now: now, calendar: calendar)
            #expect(!a.contains("18") && !a.contains("Dec") && a.contains("02"), "\(a)")
            #expect(b.contains("18") && b.contains("Dec") && !b.contains("2026"), "\(b)")
            #expect(c.contains("2025"), "\(c)")
        }
    }

    @Test func onlyAPaneWhereClaudeCodeRanFindsItsCommandLineAndNothingRuns() {
        let claude = AppController.shellLaunch(folder: "/tmp", prefill: RestoredCommand.prefill(for: SavedShell(folder: "/tmp", claude: true)), integration: "/tmp/mt")
        #expect(claude.environment[ZshIntegration.prefillVariable] == "claude --continue")
        #expect(!claude.arguments.joined(separator: " ").contains("claude"))
        let shell = AppController.shellLaunch(folder: "/tmp", prefill: RestoredCommand.prefill(for: SavedShell(folder: "/tmp")), integration: "/tmp/mt")
        #expect(shell.environment[ZshIntegration.prefillVariable] == nil)
        #expect(AppController.shellLaunch(folder: nil, prefill: nil, integration: "/tmp/mt").environment[ZshIntegration.prefillVariable] == nil)
    }
}
