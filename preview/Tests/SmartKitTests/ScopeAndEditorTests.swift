import Foundation
import Testing
import TestWaits
@testable import SmartKit

@Suite("Where paths live")
struct ScopeTests {
    @Test(arguments: [
        ("zsh", SmartScope.Program.shell), ("-zsh", .shell), ("bash", .shell), ("fish", .shell), ("login", .shell),
        ("claude", .claude), ("node · claude-code", .claude),
        ("ssh", .remote("ssh")), ("mosh-client", .remote("mosh-client")), ("et", .remote("et")), ("kubectl", .remote("kubectl")),
        ("docker", .remote("docker")), ("podman", .remote("podman")), ("orb", .remote("orb")), ("limactl", .remote("limactl")),
        ("tmux", .tmux), ("psql", .other("psql")), ("vim", .other("vim")),
    ] as [(String, SmartScope.Program)])
    func classify(name: String, program: SmartScope.Program) {
        #expect(ProgramKind.classify(name) == program)
    }

    @Test func rules() {
        #expect(SmartScope(program: .remote("ssh")).linksOnly)
        #expect(SmartScope(program: .shell, remoteHost: true).linksOnly)
        #expect(SmartScope(program: .shell, remoteHost: true).remoteName == "ssh")
        #expect(!SmartScope(program: .claude).linksOnly)
        #expect(SmartScope(program: .tmux).absoluteOnly)
        #expect(SmartScope(program: .other("psql")).marksLocal)
        #expect(!SmartScope(program: .claude).marksLocal)
        #expect(!SmartScope(program: .shell).marksLocal)
    }

    @Test func remoteForgetsFolders() {
        let scope = ProgramKind.scope(terminal: nil, shellFolder: "/tmp", remoteHost: true)
        #expect(scope.folders.isEmpty)
        #expect(ProgramKind.scope(terminal: nil, shellFolder: "/tmp", remoteHost: false).folders == ["/tmp"])
    }

    @Test func ownFolder() {
        #expect(ProgramKind.folder(of: getpid()) == FileManager.default.currentDirectoryPath)
        #expect(ProgramKind.folder(of: 0) == nil)
    }

    @Test func localVolumes() {
        #expect(FileProbe.isLocal("/"))
        #expect(FileProbe.isLocal(NSTemporaryDirectory()))
        #expect(FileProbe.kind(NSTemporaryDirectory()) == .folder)
        #expect(FileProbe.kind("relative/path") == nil)
    }

    @Test func deadlineGivesUp() async {
        let deadline = Deadline()
        // A look that stands still until it is let go: a dead mount. Bounded, so that a deadline that does not work fails
        // here instead of hanging the run.
        let slow = DispatchSemaphore(value: 0)
        let none: Int? = deadline.run(within: 0.05) { _ = slow.wait(timeout: .now() + patience); return 1 }
        #expect(none == nil)
        // While it still runs, the next one gives up at once instead of piling up.
        let busy: Int? = deadline.run(within: patience) { 2 }
        #expect(busy == nil)
        slow.signal()
        // Once it is over, looks answer again.
        var answer: Int?
        await until {
            answer = deadline.run(within: patience) { 3 }
            return answer != nil
        }
        #expect(answer == 3)
    }
}

@Suite("Editors")
struct EditorTests {
    let file = URL(filePath: "/w/bosluklu klasor/a.swift")
    let code = EditorCatalog.editor("com.microsoft.VSCode")!
    let app = URL(filePath: "/Applications/Visual Studio Code.app")

    @Test func visualStudioCode() {
        let steps = EditorCatalog.plan(file, line: 12, column: 3, editor: code, app: app)
        #expect(steps == [
            .url(URL(string: "vscode://file/w/bosluklu%20klasor/a.swift:12:3")!),
            .run("/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code", ["-g", "/w/bosluklu klasor/a.swift:12:3"]),
            .openWith(bundleID: "com.microsoft.VSCode"),
        ])
    }

    @Test func withoutLine() {
        let steps = EditorCatalog.plan(file, line: nil, column: nil, editor: code, app: app)
        #expect(steps.first == .url(URL(string: "vscode://file/w/bosluklu%20klasor/a.swift")!))
        #expect(steps.dropFirst().first == .run("/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code", ["/w/bosluklu klasor/a.swift"]))
        let line = EditorCatalog.plan(file, line: 4, column: nil, editor: code, app: app)
        #expect(line.first == .url(URL(string: "vscode://file/w/bosluklu%20klasor/a.swift:4")!))
    }

    @Test func others() {
        let xcode = EditorCatalog.editor("com.apple.dt.Xcode")!
        #expect(EditorCatalog.plan(file, line: 9, column: 2, editor: xcode, app: nil).first == .run("/usr/bin/xed", ["--line", "9", "/w/bosluklu klasor/a.swift"]))
        let zed = EditorCatalog.editor("dev.zed.Zed")!
        #expect(EditorCatalog.plan(file, line: 9, column: 2, editor: zed, app: URL(filePath: "/Applications/Zed.app")).first
            == .run("/Applications/Zed.app/Contents/MacOS/cli", ["/w/bosluklu klasor/a.swift:9:2"]))
        // Not installed: only "open with" is left, which the opener refuses.
        #expect(EditorCatalog.plan(file, line: 9, column: 2, editor: zed, app: nil) == [.openWith(bundleID: "dev.zed.Zed")])
        let textEdit = EditorCatalog.editor("com.apple.TextEdit")!
        #expect(EditorCatalog.plan(file, line: 9, column: 2, editor: textEdit, app: nil) == [.openWith(bundleID: "com.apple.TextEdit")])
    }

    @Test @MainActor func installed() {
        let opener = RecordingOpener(apps: ["com.microsoft.VSCode": app, "dev.zed.Zed-Preview": URL(filePath: "/Applications/Zed Preview.app")])
        #expect(EditorCatalog.installed(opener).map(\.0.name) == ["Visual Studio Code", "Zed"])
    }
}

@Suite("Link rules")
struct LinkRuleTests {
    @Test func decisions() {
        #expect(LinkPolicy.decide("https://example.com/a") == .open(URL(string: "https://example.com/a")!))
        #expect(LinkPolicy.decide("mailto:a@example.com") == .open(URL(string: "mailto:a@example.com")!))
        if case .ask = LinkPolicy.decide("vscode://file/x") {} else { Issue.record("custom schemes ask") }
        if case .refuse = LinkPolicy.decide("javascript:alert(1)") {} else { Issue.record("javascript never opens") }
        if case .refuse = LinkPolicy.decide("smb://server/share") {} else { Issue.record("smb never opens") }
        if case .ask = LinkPolicy.decide("https://user:pass@example.com") {} else { Issue.record("credentials ask") }
        if case .ask = LinkPolicy.decide("https://xn--pple-43d.com") {} else { Issue.record("punycode asks") }
    }

    @Test func codeFiles() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "smartkit-links-\(getpid())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        for name in ["a.svg", "b.html", "c.htm", "d.command", "e.txt"] { try Data("x".utf8).write(to: folder.appending(path: name)) }
        #expect(LinkPolicy.runsCode(folder.appending(path: "a.svg")))
        #expect(LinkPolicy.runsCode(folder.appending(path: "b.html")))
        #expect(LinkPolicy.runsCode(folder.appending(path: "c.htm")))
        #expect(LinkPolicy.runsCode(folder.appending(path: "d.command")))
        #expect(!LinkPolicy.runsCode(folder.appending(path: "e.txt")))
    }
}
