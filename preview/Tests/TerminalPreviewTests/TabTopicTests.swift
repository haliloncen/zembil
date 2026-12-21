import AppKit
import NotchKit
import SettingsKit
import SideChannel
import SplitKit
import Testing
@testable import PanelKit
@testable import TerminalPreview

/// A tab with an agent is named after its session (docs/v2/tabs.md, "What a tab says"): what the shell and the agent print,
/// through the app's own rules, into the real strip. The app is made, not launched; its shells are /bin/sleep in panels
/// never ordered in, and the strip lives in a window that is never shown.
@MainActor @Suite(.serialized) struct TabTopicTests {
    @MainActor final class Rig {
        let app = AppController(agentRun: true, ctlTarget: "tab-topic-test", recordsSounds: false)
        let shells = RestoreWiringTests.Shells()
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        var strip: TabStripView { chrome.tabStrip }

        /// One tab for every folder. Blank tabs fill the strip up to `count`: eight are 128 points wide, four 212.
        init(_ folders: [String], fillTo count: Int = 8) throws {
            window.isReleasedWhenClosed = false
            window.contentView = chrome
            chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
            chrome.layoutSubtreeIfNeeded()
            for (i, folder) in folders.enumerated() {
                let pane = try shells.pane("\(i + 1)", in: "/")
                pane.activity.handle(.workingDirectory(host: nil, path: folder), now: 0, visible: true)
                pane.tool.handle(.workingDirectory(host: nil, path: folder))
                app.tabs.append(Tab(id: "t\(i + 1)", pane: pane))
            }
            fill = count
            show()
        }

        private var fill = 8

        func pane(_ tab: Int) -> Pane { app.tabs[tab].ordered[0] }

        /// As `AppController.handle` passes a pane's events on, a second ago: the title waits for nothing.
        func say(_ events: SideChannelEvent..., in tab: Int = 0) {
            for event in events {
                pane(tab).activity.handle(event, now: app.now - 1, visible: true)
                pane(tab).tool.handle(event)
            }
        }

        func start(_ line: String, _ title: String? = nil, in tab: Int = 0) {
            say(.semanticPrompt(.commandStart(commandLine: line)), in: tab)
            if let title { say(.title(title), in: tab) }
        }

        func show() {
            let blanks = (app.tabs.count ..< max(fill, app.tabs.count)).map { TabItem("\($0)", id: "blank\($0)") }
            strip.update(app.tabItems + blanks, selected: 0, animated: false)
            chrome.layoutSubtreeIfNeeded()
        }

        /// The words on the tab, after the app's titles went to the strip.
        func shown(_ tab: Int = 0) -> String {
            show()
            return (strip.debugState["shown"] as? [String] ?? [])[tab]
        }

        var width: Double { strip.debugState["tabWidth"] as? Double ?? 0 }
        func tip(_ tab: Int = 0) -> (title: String, more: [String]) { show(); return strip.tabs[tab].tip }

        func spoken(_ tab: Int = 0) -> String {
            show()
            return (strip.accessibilityChildren()?.compactMap { $0 as? TabCell }[tab].accessibilityLabel()) ?? ""
        }

        func close() { shells.close() }
    }

    private static let web = NSHomeDirectory() + "/web", api = NSHomeDirectory() + "/api"

    @Test(arguments: [(8, 128.0), (4, 212.0)])
    func theTopicAloneNamesTheTab(count: Int, width: Double) throws {
        let r = try Rig([Self.web], fillTo: count)
        defer { r.close() }
        r.start("claude", "✳ Fix login")
        #expect(r.shown() == "Fix login")
        #expect(r.width == width)
        #expect(r.tip().title == "Claude Code · Fix login" && r.tip().more == ["~/web", "claude"])
        #expect(r.spoken() == "Claude Code · Fix login")
    }

    @Test(arguments: [8, 4])
    func aLongTopicIsCutAtItsEndAndTheTipHasAllOfIt(count: Int) throws {
        let r = try Rig([Self.web], fillTo: count)
        defer { r.close() }
        let topic = "Move the whole settings page to SwiftUI."
        #expect(topic.count == 40)
        r.start("claude", "✳ " + topic)
        let shown = r.shown()
        #expect(shown.hasSuffix("…") && shown.count > 6 && topic.hasPrefix(shown.dropLast()), "\(shown)")
        #expect(r.tip().title == "Claude Code · " + topic)
        #expect(r.spoken() == "Claude Code · " + topic)
    }

    @Test func fromTheFirstPromptToTheEndOfTheAgent() throws {
        let r = try Rig([Self.web])
        defer { r.close() }
        #expect(r.shown() == "web")
        r.start("claude", "✳ Claude Code")
        #expect(r.shown() == "Claude Code")
        r.say(.title("⠋ Fix login"))
        #expect(r.shown() == "Fix login")
        // /rename, then /clear.
        r.say(.title("✳ Release"))
        #expect(r.shown() == "Release")
        r.say(.title("✳ Claude Code"))
        #expect(r.shown() == "Claude Code")
        r.say(.title("✳ Tests"), .semanticPrompt(.commandEnd(exitCode: 0)))
        #expect(r.shown() == "web")
        r.say(.semanticPrompt(.promptStart))
        #expect(r.shown() == "web" && r.spoken() == "web")
    }

    @Test(arguments: ["2.1.132", "web", "~/web", "claude", "✳ ", "✳ web"])
    func aTitleThatSaysNothingLeavesTheAgentsName(title: String) throws {
        let r = try Rig([Self.web])
        defer { r.close() }
        r.start("claude", title)
        #expect(r.shown() == "Claude Code")
    }

    /// /rename with the project's name, in a folder of the project; a name with a bar in it.
    @Test(arguments: ["web", "work", "api | web"])
    func aNameGivenInTheSessionIsWhole(name: String) throws {
        let r = try Rig([NSHomeDirectory() + "/work/web/app"], fillTo: 4)
        defer { r.close() }
        r.start("claude", "✳ " + name)
        #expect(r.shown() == name && r.tip().title == "Claude Code · " + name)
    }

    @Test func equalTopicsAreToldApartByTheirFolders() throws {
        let r = try Rig([Self.web, Self.api, Self.api], fillTo: 4)
        defer { r.close() }
        for tab in 0 ..< 3 { r.start("claude", "✳ Fix login", in: tab) }
        #expect((0 ..< 3).map { r.shown($0) } == ["Fix login · web", "Fix login · api", "Fix login · api"])
        #expect(r.tip().title == "Claude Code · Fix login")
        #expect(r.spoken() == "Claude Code · Fix login · web")
        for tab in 0 ..< 3 { r.say(.title("✳ Fix the login form of the page"), in: tab) }
        #expect((0 ..< 3).map { r.shown($0) } == ["web", "api", "api"])
        // No topic yet: told apart as before.
        for tab in 0 ..< 3 { r.say(.title("✳ Claude Code"), in: tab) }
        #expect((0 ..< 3).map { r.shown($0) } == ["Claude Code · web", "Claude Code · api", "Claude Code · api"])
    }

    @Test func aNameTheUserGaveWins() throws {
        let r = try Rig([Self.web])
        defer { r.close() }
        r.start("claude", "✳ Fix login")
        r.app.tabs[0].name = "Release"
        #expect(r.shown() == "Release" && r.spoken() == "Release" && r.tip().title == "Release")
        #expect(r.app.tabTitles[0].automatic == "Fix login")
        #expect(r.app.ownName(of: r.pane(0)) == "Release" && r.app.menuTabs[0].title == "Release" && r.app.menuTabs[0].agent == nil)
        // The topic is news under a name that does not say it.
        #expect(r.app.islandText("Fix login", of: r.pane(0)) == "Fix login")
    }

    @Test(arguments: [("codex", "⠋ web", "Codex"), ("codex", "web", "Codex"), ("codex", "⠋ Fix login | web", "Fix login"), ("gemini", "✦  Working… (web)", "Gemini CLI"),
                      ("opencode", "OC | Parser", "Parser"), ("aider", "aider", "Aider"), ("crush", "crush ~/web", "Crush")])
    func otherAgentsByTheirOwnTitles(line: String, title: String, name: String) throws {
        let r = try Rig([Self.web])
        defer { r.close() }
        r.start(line, title)
        #expect(r.shown() == name)
        #expect(r.app.tabItems[0].tool != nil && r.app.tabItems[0].agent == (name == "Fix login" ? "Codex" : name == "Parser" ? "OpenCode" : nil))
    }

    /// While the agent works its title turns a sign many times a second. Nothing of the strip is laid out or drawn for it.
    @Test func turningSignsLeaveTheStripUntouched() throws {
        let r = try Rig([Self.web, Self.api])
        defer { r.close() }
        r.start("claude", "⠋ Fix login")
        r.show()
        var updates = 0
        let shown = r.strip.onContent
        r.strip.onContent = { updates += 1; shown?() }
        let items = r.app.tabItems
        for i in 0 ..< 200 {
            r.say(.title(["⠋", "⠙", "⠹", "⠸"][i % 4] + " Fix login"))
            r.show()
        }
        #expect(updates == 0 && r.app.tabItems == items)
        r.say(.title("⠋ Release"))
        r.show()
        #expect(updates == 1 && r.strip.tabs[0].title == "Release")
    }

    /// The same agent on another machine: we only have its title, and the sign turns in it all the same.
    @Test(arguments: [8, 4])
    func signsFromAnotherMachineLeaveTheStripUntouched(count: Int) throws {
        let r = try Rig([Self.web, Self.api], fillTo: count)
        defer { r.close() }
        r.start("ssh build-01", "⠂ Fix the form")
        r.show()
        var updates = 0
        let shown = r.strip.onContent
        r.strip.onContent = { updates += 1; shown?() }
        for i in 0 ..< 200 {
            r.say(.title(["⠂", "⠐", "✳"][i % 3] + " Fix the form"))
            r.show()
        }
        #expect(updates == 0, "\(updates) updates")
        #expect(r.strip.tabs[0].title == "Fix the form" && r.pane(0).title(now: r.app.now) == "Fix the form")
        // A sign that asks stays, and so does a title without a sign.
        r.say(.title("✋ Action Required"))
        #expect(r.app.tabItems[0].title == "✋ Action Required")
        r.say(.title("me@build-01: ~/src"))
        #expect(r.app.tabItems[0].title == "me@build-01: ~/src")
    }

    /// Claude ended its turn in a tab nobody looked at. Naming the tab, or another way to name tabs, does not tell it again.
    @Test func aNewNameDoesNotTellTheResultAgain() throws {
        let r = try Rig([Self.web, Self.api])
        defer { r.close() }
        r.start("claude", "⠋ Fix login")
        var model = NotchModel()
        func tell() -> Bool {
            model.apply(state: .done, tab: "1", name: r.app.ownName(of: r.pane(0)) ?? r.pane(0).activity.folderName, text: r.app.islandText("Fix login", of: r.pane(0)), progress: nil)
        }
        #expect(tell())
        r.app.tabs[0].name = "Release"
        #expect(!tell() && model.focus?.name == "Release" && model.focus?.text == "Fix login")
        r.app.tabs[0].name = nil
        #expect(!tell() && model.focus?.name == "Fix login" && model.focus?.text == "")
        r.app.settings.model.tabTitle = .folder
        #expect(!tell() && model.focus?.name == "web")
        r.app.settings.model.tabTitle = .automatic
        // Another tab with the same topic adds the folder to the name.
        r.start("claude", "✳ Fix login", in: 1)
        #expect(!tell() && model.focus?.name == "Fix login · web")
    }

    /// The island and Zembil's menu say what the strip says, and a pane's own name has no turning sign.
    @Test func theSameNameEverywhere() throws {
        let r = try Rig([Self.web, Self.api])
        defer { r.close() }
        #expect(r.app.ownName(of: r.pane(0)) == nil) // the island says the folder
        r.start("claude", "⠋ Fix login")
        #expect(r.app.ownName(of: r.pane(0)) == "Fix login" && r.app.menuTabs[0].title == "Fix login" && r.app.menuTabs[0].agent == "Claude Code")
        #expect(r.app.islandText("Fix login", of: r.pane(0)) == "" && r.app.islandText("Allow?", of: r.pane(0)) == "Allow?")
        #expect(r.pane(0).title(now: r.app.now) == "Fix login")
        // The sentences name the agent.
        guard case let .busy(_, headline?, _) = r.pane(0).display else { return #expect(Bool(false), "\(r.pane(0).display)") }
        #expect(headline.contains("Claude Code"))
        r.start("claude", "✳ Fix login", in: 1)
        #expect(r.app.ownName(of: r.pane(0)) == "Fix login · web" && r.app.ownName(of: r.pane(1)) == "Fix login · api")
        r.say(.title("⠋ Claude Code"))
        #expect(r.app.ownName(of: r.pane(0)) == nil && r.pane(0).title(now: r.app.now) == "Claude Code")
        // The other choices of the setting name neither.
        r.say(.title("⠋ Fix login"))
        for (choice, name) in [(SettingsTabTitle.folder, "web"), (.path, "~/web"), (.program, "claude · web")] {
            r.app.settings.model.tabTitle = choice
            #expect(r.app.tabItems[0].title == name && r.app.tabItems[0].agent == nil && r.app.ownName(of: r.pane(0)) == nil)
        }
    }

    /// Control and direction characters in a title change nothing but themselves.
    @Test func aTopicIsPlainText() throws {
        let r = try Rig([Self.web], fillTo: 4)
        defer { r.close() }
        r.start("claude", "✳ Fix\u{202E} the\u{07} lo\u{200B}gin")
        #expect(r.shown() == "Fix the login" && r.tip().title == "Claude Code · Fix the login")
        r.say(.title("✳ \u{200B}\u{2066}"))
        #expect(r.shown() == "Claude Code")
    }
}
