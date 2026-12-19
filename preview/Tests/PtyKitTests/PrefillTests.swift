import Foundation
@testable import PtyKit
import SideChannel
import Testing

/// A restored pane where Claude Code ran (docs/v2/tabs.md, "Restoring tabs"): our zsh integration puts the text of
/// MACTERM_PREFILL on the first command line and never runs it; the variable is read once and gone from the shell and
/// from everything it starts. A real interactive zsh on our PTY, an empty home folder; the text is a harmless `print`
/// whose output would show if it ran. Claude is never run.
@Suite("Restored command line", .serialized)
struct PrefillTests {
    @Test func theLaunchCarriesTheTextOnlyWithOurIntegration() {
        let base = ["HOME": "/Users/h", "USER": "h", "MACTERM_PREFILL": "inherited"]
        let with = ShellLaunch.loginZsh(baseEnvironment: base, integrationDirectory: "/tmp/mt", lang: "en_US.UTF-8", prefill: "claude --continue")
        #expect(with.environment[ZshIntegration.prefillVariable] == "claude --continue")
        let none = ShellLaunch.loginZsh(baseEnvironment: base, integrationDirectory: "/tmp/mt", lang: "en_US.UTF-8")
        #expect(none.environment[ZshIntegration.prefillVariable] == nil)
        // Without our integration nothing would take it off the environment: it is not given at all.
        let bare = ShellLaunch.loginZsh(baseEnvironment: base, integrationDirectory: nil, lang: "en_US.UTF-8", prefill: "claude --continue")
        #expect(bare.environment[ZshIntegration.prefillVariable] == nil)
        #expect(ShellLaunch.loginZsh(baseEnvironment: base, integrationDirectory: "/tmp/mt", lang: "en_US.UTF-8", prefill: "").environment[ZshIntegration.prefillVariable] == nil)
    }

    /// A real zsh with our integration, the prefill set and `zshrc` as its .zshrc, started in an empty home; `typed` is
    /// written at once, before the first prompt can come (the .zshrc may sleep to make sure).
    final class Shell {
        let home: URL
        let pty: PTYProcess
        let recorder = ZshIntegrationTests.Recorder()

        init(zshrc: String, typed: String? = nil) throws {
            home = FileManager.default.temporaryDirectory.appendingPathComponent("mt-prefill-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
            try Data(zshrc.utf8).write(to: home.appendingPathComponent(".zshrc"))
            let directory = try ZshIntegration.install(in: home.appendingPathComponent("integration", isDirectory: true))
            let launch = ShellLaunch(
                executable: "/bin/zsh", arguments: ["zsh", "-i"],
                environment: ["HOME": home.path, "PATH": "/usr/bin:/bin", "TERM": "xterm-256color", "LANG": "en_US.UTF-8", "ZDOTDIR": directory,
                              ZshIntegration.prefillVariable: "print PREFILL-$((40+2))"],
                workingDirectory: home.path
            )
            pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 120, rows: 30))
            let recorder = recorder
            pty.onOutput = { recorder.add($0) }
            pty.start()
            if let typed { pty.write(Array(typed.utf8)) }
        }

        func wait(_ done: () -> Bool) async throws {
            for _ in 0 ..< 200 where !done() { try await Task.sleep(for: .milliseconds(50)) }
        }

        func prompts(atLeast count: Int) -> Bool {
            recorder.events.count { if case .semanticPrompt(.commandEnd) = $0 { true } else { false } } >= count
        }

        func close() {
            pty.hangUp()
            try? FileManager.default.removeItem(at: home)
        }
    }

    @Test func keysTypedBeforeTheFirstPromptDropTheText() async throws {
        // While the shell starts (a slow .zshrc) the user types a command, or only Return: what they typed runs as they
        // typed it, the text is never put after it nor run on its own.
        for typed in ["print -r -- TYPED-$((1+1))\r", "\r"] {
            let shell = try Shell(zshrc: "PROMPT='> '\nsleep 1\n", typed: typed)
            defer { shell.close() }
            try await shell.wait { shell.recorder.output.contains("> ") }
            try await Task.sleep(for: .milliseconds(600))
            shell.pty.write(Array("print -r -- after-$((2+3))\r".utf8))
            try await shell.wait { shell.recorder.output.contains("after-5") }
            let output = shell.recorder.output
            #expect(output.contains("after-5"))
            if typed.count > 1 { #expect(output.contains("TYPED-2"), "\(output)") }
            #expect(!output.contains("PREFILL"), "\(typed.debugDescription): \(output)")
        }
    }

    @Test func theUsersOwnLineInitRunsAndIsPutBack() async throws {
        // A .zshrc with a zle-line-init of its own (oh-my-zsh has one): it runs at the first prompt too, and is the
        // widget again afterwards; the text still comes.
        let zshrc = "PROMPT='> '\ntypeset -gi inits=0\nzle-line-init() { (( inits++ )) }\nzle -N zle-line-init\n"
        let shell = try Shell(zshrc: zshrc)
        defer { shell.close() }
        try await shell.wait { shell.recorder.output.contains("print PREFILL-$((40+2))") }
        #expect(shell.recorder.output.contains("print PREFILL-$((40+2))"))
        shell.pty.write(Array("\u{15}print -r -- first=$inits\r".utf8))
        try await shell.wait { shell.recorder.output.contains("first=1") && shell.prompts(atLeast: 1) }
        shell.pty.write(Array("print -r -- second=$inits widget=${widgets[zle-line-init]}\r".utf8))
        try await shell.wait { shell.recorder.output.contains("widget=") }
        let output = shell.recorder.output
        #expect(output.contains("first=1") && output.contains("second=2 widget=user:zle-line-init"), "\(output)")
        #expect(!output.contains("PREFILL-42"))
    }

    @Test func theTextWaitsOnTheFirstCommandLineAndIsNeverRun() async throws {
        let shell = try Shell(zshrc: "PROMPT='> '\n")
        defer { shell.close() }
        let pty = shell.pty, recorder = shell.recorder
        func wait(_ done: () -> Bool) async throws { try await shell.wait(done) }
        // The first prompt, and the text after it.
        try await wait { recorder.output.contains("print PREFILL-$((40+2))") }
        #expect(recorder.output.contains("print PREFILL-$((40+2))"))
        try await Task.sleep(for: .milliseconds(300))
        #expect(!recorder.output.contains("PREFILL-42"))
        #expect(!recorder.events.contains { if case .semanticPrompt(.commandStart) = $0 { true } else { false } })
        // ⌃U clears the line; the variable is gone from the shell and from what it starts, and nothing comes back later.
        pty.write(Array("\u{15}print -r -- \"env=${MACTERM_PREFILL-gone} var=[$_mt_prefill]\"; /usr/bin/env | /usr/bin/grep -c MACTERM_PREFILL\n".utf8))
        try await wait { recorder.output.contains("env=gone") && recorder.events.contains { if case .semanticPrompt(.commandEnd) = $0 { true } else { false } } }
        pty.write(Array("true\n".utf8))
        try await wait { recorder.events.count { if case .semanticPrompt(.commandEnd) = $0 { true } else { false } } >= 2 }
        let output = recorder.output
        #expect(output.contains("env=gone var=[]"))
        #expect(output.contains("\r\n0\r\n"))
        #expect(!output.contains("PREFILL-42"))
        // The second prompt's line is empty: the text came once.
        #expect(output.components(separatedBy: "print PREFILL-$((40+2))").count == 2)
    }
}
