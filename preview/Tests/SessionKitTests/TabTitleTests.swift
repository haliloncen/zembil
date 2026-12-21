@testable import SessionKit
import SideChannel
import Testing

@Suite("Tab titles")
struct TabTitleTests {
    private let home = "/Users/h"
    /// Like `StatusText.sanitize` in the ways that matter here.
    private let clean: (String, Int) -> String = { text, limit in
        let words = String(text.unicodeScalars.filter { $0.value >= 32 && $0.value != 0x202E && $0.value != 0x200B || $0 == "\n" })
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return words.count > limit ? String(words.prefix(limit - 1)) + "…" : words
    }

    private func tab(_ folder: String?, _ command: String? = nil, sets title: String? = nil, name: String? = nil) -> TabFacts {
        TabFacts(home: home, folder: folder, isRunning: command != nil || title != nil, command: command, programTitle: title, name: name)
    }

    private func titles(_ style: TabTitleStyle, _ tabs: TabFacts...) -> [TabTitle] { TabTitles.make(tabs, style: style, clean: clean) }
    private func texts(_ style: TabTitleStyle, _ tab: TabFacts) -> [String] { titles(style, tab)[0].texts }
    private func first(_ style: TabTitleStyle, _ tabs: TabFacts...) -> [String] { TabTitles.make(tabs, style: style, clean: clean).map { $0.texts[0] } }

    @Test func automaticIsWhatItAlwaysWas() {
        #expect(texts(.automatic, tab("/Users/h/işler/katalog")) == ["katalog"])
        #expect(texts(.automatic, tab("/Users/h/işler/katalog", "pnpm test")) == ["pnpm test"])
        #expect(texts(.automatic, tab("/Users/h/x", "claude", sets: "✳ Claude Code")) == ["✳ Claude Code"])
        #expect(texts(.automatic, tab("/Users/h/x", String(repeating: "a", count: 40))) == [String(repeating: "a", count: 27) + "…"])
        // It runs, but the shell did not say what.
        #expect(texts(.automatic, TabFacts(home: home, folder: "/Users/h/x", isRunning: true)) == ["x"])
    }

    @Test func theFolderStaysWhileSomethingRuns() {
        #expect(texts(.folder, tab("/Users/h/işler/katalog", "pnpm test", sets: "vite")) == ["katalog"])
    }

    @Test func homeRootAndWhatLooksLikeThem() {
        for style in TabTitleStyle.allCases {
            #expect(texts(style, tab("/Users/h")) == ["~"])
            #expect(texts(style, tab(nil)) == ["~"])
            #expect(texts(style, tab("/Users/h/")) == ["~"])
            #expect(texts(style, tab("/")) == ["/"])
        }
        #expect(texts(.path, tab("/tmp")) == ["/tmp", "tmp"])
        #expect(texts(.path, tab("/Users/hasan/x"))[0] == "/Users/hasan/x") // not below /Users/h
        #expect(titles(.automatic, tab("/Users/h/a/b"))[0].path == "~/a/b")
        #expect(titles(.automatic, tab("/"))[0].path == "/")
    }

    @Test func aPathGetsShorterFromTheLeft() {
        #expect(texts(.path, tab("/Users/h/işler/mac-terminal/repos", "make")) == ["~/işler/mac-terminal/repos", "…/mac-terminal/repos", "…/repos", "repos"])
        let deep = texts(.path, tab("/" + (0 ..< 200).map { "klasör\($0)" }.joined(separator: "/")))
        #expect(deep.dropFirst().allSatisfy { $0.count <= 96 })
        #expect(deep.last == "klasör199")
        #expect(zip(deep, deep.dropFirst()).allSatisfy { $0.count > $1.count })
    }

    @Test func aProgramComesWithItsFolder() {
        #expect(texts(.program, tab("/Users/h/mac-terminal", "claude", sets: "✳ Claude Code")) == ["claude · mac-terminal", "claude"])
        #expect(texts(.program, tab("/Users/h/web", "pnpm dev")) == ["pnpm dev · web", "pnpm · web", "pnpm"])
        #expect(texts(.program, tab("/Users/h/web")) == ["web"])
        #expect(texts(.program, tab("/Users/h/web", sets: "vite")) == ["vite · web", "vite"]) // only the title is known
        #expect(texts(.program, tab("/Users/h/web", "make " + String(repeating: "x", count: 200))) == ["make · web", "make"])
    }

    @Test(arguments: [
        ("cd x && FOO=1 sudo /opt/bin/make all", "make", "make all"),
        ("'/Applications/My App/run me' -v", "run me", "run me -v"),
        ("./build.sh", "build.sh", "build.sh"),
        ("sudo -u root vim", "vim", "vim"),
        ("sudo -E make install", "make", "make install"),
        ("sudo -Eu root make", "make", "make"),
        ("sudo -uroot make", "make", "make"),
        ("sudo --user root make", "make", "make"),
        ("sudo -- make", "make", "make"),
        ("sudo -s", "sudo", "sudo -s"),
        ("caffeinate -i make", "make", "make"),
        ("caffeinate -t 3600 npm run dev", "npm", "npm run dev"),
        ("env -i PATH=/bin make all", "make", "make all"),
        ("env", "env", "env"),
        ("(cd a; ls)", "ls", "ls"),
        ("(cd a && make)", "make", "make"),
        ("( make -j8 )", "make", "make -j8"),
        ("{ make; }", "make", "make"),
        ("echo $(date)", "echo", "echo $(date)"),
        ("git commit -m 'a; b'", "git", "git commit -m 'a; b'"),
        ("cd yeni", "cd", "cd yeni"),
        ("top|head", "top", "top |head"),
    ])
    func programs(line: String, name: String, rest: String) {
        let program = Program(line)
        #expect(program?.name == name)
        #expect(program?.line == rest)
    }

    @Test func linesWithoutAProgram() {
        for line in ["", "   ", "&&", "'", "/", ")"] { #expect(Program(line)?.name != "") }
        // Only variables are set.
        #expect(Program("FOO=1") == nil && Program("FOO=1 BAR=2") == nil)
        #expect(Program("FOO=1 BAR=2 make")?.name == "make")
        #expect(texts(.program, tab("/Users/h/web", "&& x")) == ["&& x · web", "&& x"])
    }

    @Test func equalFoldersShowTheirParents() {
        for style in [TabTitleStyle.automatic, .folder] {
            #expect(first(style, tab("/Users/h/sunucu/api"), tab("/Users/h/istemci/api"), tab("/Users/h/web")) == ["api · sunucu", "api · istemci", "web"])
            // The parents are alike too: as far up as it takes.
            #expect(first(style, tab("/Users/h/a/src/api"), tab("/Users/h/b/src/api")) == ["api · a/src", "api · b/src"])
            #expect(first(style, tab("/Users/h/api"), tab("/api")) == ["api · ~", "api · /"])
            #expect(first(style, tab("/x/api"), tab("/y/x/api")) == ["api · /x", "api · y/x"])
            // The same folder twice: nothing would tell them apart.
            #expect(first(style, tab("/Users/h/a/api"), tab("/Users/h/a/api")) == ["api", "api"])
            #expect(first(style, tab("/Users/h/a/api"), tab("/Users/h/a/api"), tab("/Users/h/b/api")) == ["api · a", "api · a", "api · b"])
            #expect(first(style, tab("/Users/h"), tab("/Users/h")) == ["~", "~"])
        }
    }

    @Test func equalProgramsShowTheirFolders() {
        #expect(first(.automatic, tab("/Users/h/sunucu", "claude"), tab("/Users/h/istemci", "claude")) == ["claude · sunucu", "claude · istemci"])
        #expect(first(.automatic, tab("/Users/h/a/api", "claude"), tab("/Users/h/b/api", "claude")) == ["claude · a/api", "claude · b/api"])
        #expect(first(.automatic, tab("/Users/h", "claude"), tab("/", "claude")) == ["claude · ~", "claude · /"])
        #expect(first(.folder, tab("/Users/h/a", "claude"), tab("/Users/h/b", "claude")) == ["a", "b"])
    }

    /// Two tabs that run the same thing: in less room the folder is what stays, not the end of the program's title.
    @Test func whatTellsEqualProgramsApartStaysWhenTheyGetNarrow() {
        let vite = titles(.automatic, tab("/Users/h/panel", "pnpm dev", sets: "vite dev server"), tab("/Users/h/web", "pnpm dev", sets: "vite dev server"))
        #expect(vite.map(\.texts) == [["vite dev server · panel", "pnpm · panel", "panel"], ["vite dev server · web", "pnpm · web", "web"]])
        // The tip begins with what runs; the folder follows on its own line.
        #expect(vite.map(\.tipTitle) == ["vite dev server", "vite dev server"])
        // The program is all that is known about what runs: no form twice.
        #expect(titles(.automatic, tab("/Users/h/a/api", "claude"), tab("/Users/h/b/api", "claude")).map(\.texts) == [["claude · a/api", "a/api"], ["claude · b/api", "b/api"]])
        #expect(titles(.automatic, tab("/Users/h/a", sets: "vim"), tab("/Users/h/b", sets: "vim")).map(\.texts) == [["vim · a", "a"], ["vim · b", "b"]])
        // Nothing told apart, or told apart at a prompt: one text, the tip as before.
        #expect(titles(.automatic, tab("/Users/h/web", "pnpm dev", sets: "vite"))[0].texts == ["vite"])
        #expect(titles(.automatic, tab("/Users/h/web", "pnpm dev", sets: "vite"))[0].tipTitle == nil)
        #expect(titles(.automatic, tab("/Users/h/a/api"), tab("/Users/h/b/api")).map(\.texts) == [["api · a"], ["api · b"]])
        #expect(titles(.automatic, tab("/Users/h/a/api"), tab("/Users/h/b/api")).allSatisfy { $0.tipTitle == nil })
        // A name of its own needs neither.
        let named = titles(.automatic, tab("/Users/h/panel", "pnpm dev", sets: "vite", name: "Ön yüz"), tab("/Users/h/web", "pnpm dev", sets: "vite"))
        #expect(named[0].texts == ["Ön yüz"] && named[0].tipTitle == nil && named[1].texts == ["vite"])
    }

    @Test func theSameFactsAreNotWorkedOutAgain() {
        var cache = TabTitleCache(), calls = 0
        let counting: (String, Int) -> String = { calls += 1; return clean($0, $1) }
        var facts = [tab("/Users/h/web", "pnpm dev", sets: "vite"), tab("/Users/h/api")]
        let first = cache.titles(facts, style: .automatic, clean: counting)
        let once = calls
        #expect(once > 0 && first == TabTitles.make(facts, style: .automatic, clean: clean))
        #expect(cache.titles(facts, style: .automatic, clean: counting) == first && calls == once)
        #expect(cache.titles(facts, style: .folder, clean: counting) == TabTitles.make(facts, style: .folder, clean: clean) && calls > once)
        let twice = calls
        facts[1].name = "Sunucu"
        #expect(cache.titles(facts, style: .folder, clean: counting)[1].texts == ["Sunucu"] && calls > twice)
    }

    @Test func aNameWinsEverywhereAndLeavesTheOthersAlone() {
        for style in TabTitleStyle.allCases {
            let all = titles(style, tab("/Users/h/a/api", "make", name: "Sunucu"), tab("/Users/h/b/api"))
            #expect(all[0].texts == ["Sunucu"])
            #expect(all[0].automatic != nil && all[1].automatic == nil)
            #expect(all[0].path == "~/a/api")
            #expect(all[0].command == "make")
        }
        // The named tab no longer says "api", so the other one needs no parent.
        #expect(first(.automatic, tab("/Users/h/a/api", name: "api"), tab("/Users/h/b/api")) == ["api", "api"])
        #expect(titles(.automatic, tab("/Users/h/a", name: " \u{200B} "))[0] == titles(.automatic, tab("/Users/h/a"))[0])
    }

    @Test func oddCharactersAreCleanedBeforeTitlesAreCompared() {
        #expect(texts(.folder, tab("/Users/h/a\u{202E}b\nc")) == ["ab c"])
        #expect(texts(.folder, tab("/Users/h/\u{200B}")) == ["?"])
        #expect(first(.folder, tab("/Users/h/a/ap\u{200B}i"), tab("/Users/h/b/api")) == ["api · a", "api · b"])
        #expect(texts(.folder, tab("/Users/h/ğüşıöç 👩‍👩‍👧")) == ["ğüşıöç 👩‍👩‍👧"])
        #expect(titles(.automatic, tab("/x", "echo a\necho b"))[0].command == "echo a echo b")
        #expect(texts(.folder, tab("/" + String(repeating: "u", count: 250)))[0].count == 48)
        #expect(titles(.folder, tab("/" + String(repeating: "u", count: 250)))[0].path.count == 251)
    }

    /// The rules never look at the disk.
    @Test func aDeletedFolderKeepsItsName() {
        #expect(texts(.automatic, tab("/Users/h/yok/artık-yok")) == ["artık-yok"])
        #expect(texts(.path, tab("/Users/h/yok/artık-yok"))[0] == "~/yok/artık-yok")
    }

    @Test func factsFollowTheCommandAfterAMoment() {
        var a = TabActivity(home: home)
        a.handle(.workingDirectory(host: nil, path: "/Users/h/web"), now: 0, visible: true)
        a.handle(.semanticPrompt(.commandStart(commandLine: "pnpm dev")), now: 1, visible: true)
        #expect(a.facts(now: 1.1) == tab("/Users/h/web"))
        a.handle(.title("vite"), now: 1.2, visible: true)
        #expect(a.facts(now: 2, name: "Ön yüz") == tab("/Users/h/web", "pnpm dev", sets: "vite", name: "Ön yüz"))
        a.handle(.semanticPrompt(.promptStart), now: 3, visible: true)
        #expect(a.facts(now: 3) == tab("/Users/h/web"))
    }

    // MARK: the tool (ToolKit)

    private func tool(_ folder: String, _ command: String, _ titles: [String], sets title: String? = nil) -> TabFacts {
        var t = tab(folder, command, sets: title)
        t.toolTitles = titles
        return t
    }

    private func agent(_ folder: String, _ topic: String?, _ command: String? = "claude", sets title: String? = "✳ Claude Code", name: String? = nil) -> TabFacts {
        var t = tab(folder, command, sets: title, name: name)
        t.setAgent("Claude Code", topic: topic)
        return t
    }

    @Test func automaticNamesTheTool() {
        // An agent is called by what it works on; the tip and VoiceOver say who works.
        let one = titles(.automatic, agent("/Users/h/x", "Fix login"))[0]
        #expect(one.texts == ["Fix login"] && one.tipTitle == "Claude Code · Fix login" && one.agent == "Claude Code")
        let none = titles(.automatic, agent("/Users/h/x", nil))[0]
        #expect(none.texts == ["Claude Code"] && none.tipTitle == nil && none.agent == nil)
        #expect(texts(.automatic, tool("/Users/h/x", "pnpm test", ["pnpm test"])) == ["pnpm test"])
        // The other ways keep to their word.
        #expect(texts(.folder, tool("/Users/h/işler/katalog", "claude", ["Claude Code"])) == ["katalog"])
        let ways = [TabTitleStyle.folder, .path, .program].map { titles($0, agent("/Users/h/web", "Fix login"))[0] }
        #expect(ways.map(\.texts) == [["web"], ["~/web", "web"], ["claude · web", "claude"]] && ways.allSatisfy { $0.agent == nil && $0.tipTitle == nil })
        // Only its title is known: without the sign.
        #expect(texts(.program, agent("/Users/h/web", "Fix login", nil, sets: "⠋ Fix login")) == ["Fix login · web", "Fix login"])
    }

    /// The strip shows as much of a topic as fits, the tip all of it.
    @Test func aTopicIsWholeInTheTip() {
        let topic = "Move the whole settings page to SwiftUI.", long = String(repeating: "word ", count: 15) + "end"
        #expect(titles(.automatic, agent("/Users/h/x", topic))[0].texts == [topic])
        let title = titles(.automatic, agent("/Users/h/x", long))[0]
        #expect(title.texts.count == 1 && title.texts[0].count == 48 && title.tipTitle == "Claude Code · " + long)
    }

    /// The sign in front of the topic turns ten times a second: the titles are worked out once, and again for a new topic.
    @Test func aTurningSignIsNoNewTitle() {
        var cache = TabTitleCache(), calls = 0, activity = TabActivity(home: home)
        let counting: (String, Int) -> String = { calls += 1; return clean($0, $1) }
        activity.handle(.workingDirectory(host: nil, path: "/Users/h/web"), now: 0, visible: true)
        activity.handle(.semanticPrompt(.commandStart(commandLine: "claude")), now: 0, visible: true)
        func title(_ text: String, _ topic: String?) -> [String] {
            activity.handle(.title(text), now: 1, visible: true)
            var facts = activity.facts(now: 1)
            facts.setAgent("Claude Code", topic: topic)
            return cache.titles([facts], style: .automatic, clean: counting)[0].texts
        }
        #expect(title("⠋ Fix login", "Fix login") == ["Fix login"])
        let once = calls
        for i in 0 ..< 200 { #expect(title(["⠋ ", "⠙ ", "⠹ "][i % 3] + "Fix login", "Fix login") == ["Fix login"]) }
        #expect(calls == once)
        #expect(title("✳ Claude Code", nil) == ["Claude Code"] && calls > once)
    }

    @Test func twoToolsOfTheSameNameAreToldApartByTheirFolders() {
        let a = tool("/Users/h/web", "claude", ["Claude Code"]), b = tool("/Users/h/api", "claude", ["Claude Code"])
        let both = titles(.automatic, a, b).map(\.texts)
        #expect(both[0] != both[1])
        #expect(both[0].contains { $0.contains("web") } && both[1].contains { $0.contains("api") })
    }

    /// Titles lane × tools lane: two tabs with the same tool keep their folder in a narrow tab, shortened by the tool's own
    /// shorter title, not by the program's name; the tip begins with the tool.
    @Test func equalToolsKeepTheirFolderWhenTheyGetNarrow() {
        let both = titles(.automatic, agent("/Users/h/web", "Fix login"), agent("/Users/h/api", "Fix login"))
        #expect(both.map(\.texts) == [["Fix login · web", "web"], ["Fix login · api", "api"]])
        #expect(both.map(\.tipTitle) == ["Claude Code · Fix login", "Claude Code · Fix login"])
        // In one folder nothing would tell them apart; one with a name of its own leaves the other alone.
        #expect(titles(.automatic, agent("/Users/h/web", "Fix login"), agent("/Users/h/web", "Fix login")).map(\.texts) == [["Fix login"], ["Fix login"]])
        let named = titles(.automatic, agent("/Users/h/web", "Fix login", name: "Release"), agent("/Users/h/api", "Fix login"))
        #expect(named.map(\.texts) == [["Release"], ["Fix login"]] && named[0].automatic == "Fix login" && named[0].agent == nil && named[0].tipTitle == nil)
        // Before their first prompts.
        #expect(titles(.automatic, agent("/Users/h/web", nil), agent("/Users/h/api", nil)).map(\.texts) == [["Claude Code · web", "web"], ["Claude Code · api", "api"]])
        // A tool with a shorter title of its own: a remote shell.
        let ssh = titles(.automatic, tool("/Users/h/web", "ssh b", ["me@b: ~", "ssh · b"]), tool("/Users/h/api", "ssh b", ["me@b: ~", "ssh · b"]))
        #expect(ssh.map(\.texts) == [["me@b: ~ · web", "ssh · b · web", "web"], ["me@b: ~ · api", "ssh · b · api", "api"]])
        // A tool with one title: the folder alone is the shorter form.
        let tests = titles(.automatic, tool("/Users/h/web", "pnpm test", ["pnpm test"]), tool("/Users/h/api", "pnpm test", ["pnpm test"]))
        #expect(tests.map(\.texts) == [["pnpm test · web", "web"], ["pnpm test · api", "api"]])
        #expect(tests.map(\.tipTitle) == ["pnpm test", "pnpm test"])
        // Told apart already by their topics: nothing added.
        let apart = titles(.automatic, agent("/Users/h/web", "Fix login"), agent("/Users/h/api", "Tests"))
        #expect(apart.map(\.texts) == [["Fix login"], ["Tests"]] && apart.map(\.tipTitle) == ["Claude Code · Fix login", "Claude Code · Tests"])
    }

    @Test func toolTitlesAreCleaned() {
        let evil = titles(.automatic, agent("/Users/h/x", "\u{202E}evil"))[0]
        #expect(evil.texts == ["evil"] && evil.tipTitle == "Claude Code · evil")
        // Nothing to see in it: no topic.
        #expect(texts(.automatic, agent("/Users/h/x", "\u{202E}\u{200B}")) == ["Claude Code"])
    }
}
