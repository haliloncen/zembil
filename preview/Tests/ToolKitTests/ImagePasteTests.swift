// Which program reading the terminal gets Ctrl+V for ⌘V of a picture (docs/v2/paste.md), and who reads it. Processes as
// the kernel names them; none of these programs was run for these samples.

import Darwin
import Testing
@testable import ToolKit

@Suite("⌘V of a picture: who gets Ctrl+V")
struct ImagePasteDecisionTests {
    @Test("Claude Code reading the terminal, however it was installed")
    func claudeReads() {
        // The native build: the file is named after its version, argv[0] is `claude`.
        #expect(ImagePaste.pressesControlV(reader: ForegroundProcess(name: "2.1.353", arguments: ["claude"])))
        #expect(ImagePaste.pressesControlV(reader: ForegroundProcess(name: "claude", arguments: ["claude", "--continue"])))
        // npm: node running the package's script.
        #expect(ImagePaste.pressesControlV(reader: ForegroundProcess(name: "node", arguments: [
            "node", "/opt/homebrew/lib/node_modules/@anthropic-ai/claude-code/cli.js",
        ])))
    }

    @Test("A shell at its prompt, or nothing readable: never")
    func shellReads() {
        #expect(!ImagePaste.pressesControlV(reader: nil))
    }

    @Test("Any other program reading the terminal: never, known to the catalogue or not")
    func otherProgramReads() {
        // Editors Claude Code may open on Ctrl+G ($EDITOR, $VISUAL): Ctrl+V is theirs (visual block in vim, paste in
        // micro, the next key literally in kak). The catalogue knows some of them; it need not know any.
        let editors = [
            ForegroundProcess(name: "nvim", arguments: ["nvim", "/tmp/claude-prompt.md"]),
            ForegroundProcess(name: "vim", arguments: ["vim"]),
            ForegroundProcess(name: "micro", arguments: ["micro", "/tmp/claude-prompt.md"]),
            ForegroundProcess(name: "kak", arguments: ["kak"]),
            ForegroundProcess(name: "joe", arguments: ["joe"]),
            ForegroundProcess(name: "ne", arguments: ["ne"]),
            ForegroundProcess(name: "mcedit", arguments: ["mcedit"]),
            // `code --wait`, `subl -w`, `zed --wait`: their command-line helpers wait on the terminal.
            ForegroundProcess(name: "Electron", arguments: ["/Applications/Visual Studio Code.app/Contents/MacOS/Electron", "/Applications/Visual Studio Code.app/Contents/Resources/app/out/cli.js"]),
            ForegroundProcess(name: "subl", arguments: ["subl", "-w"]),
            ForegroundProcess(name: "cli", arguments: ["/Applications/Zed.app/Contents/MacOS/cli", "--wait"]),
        ]
        for editor in editors {
            #expect(!ImagePaste.pressesControlV(reader: editor), "\(editor.name)")
        }
        #expect(!ImagePaste.pressesControlV(reader: ForegroundProcess(name: "codex", arguments: ["codex"])))
        #expect(!ImagePaste.pressesControlV(reader: ForegroundProcess(name: "less", arguments: ["less"])))
        #expect(!ImagePaste.pressesControlV(reader: ForegroundProcess(name: "ssh", arguments: ["ssh", "host"])))
        #expect(!ImagePaste.pressesControlV(reader: ForegroundProcess(name: "ccwrap", arguments: ["ccwrap"])))
    }
}

@Suite("Who reads the terminal")
struct TerminalReaderTests {
    typealias Member = ForegroundProbe.Member

    @Test("Alone in its group: the leader reads it")
    func leaderAlone() {
        #expect(ForegroundProbe.reader(among: [Member(pid: 100, parent: 1, started: 1, readsTerminal: true)]) == 100)
    }

    @Test("Claude Code's editor in Claude Code's own group: the editor reads it")
    func editorBelowClaude() {
        let members = [
            Member(pid: 100, parent: 1, started: 1, readsTerminal: true), // claude
            Member(pid: 200, parent: 100, started: 5, readsTerminal: true), // its editor
        ]
        #expect(ForegroundProbe.reader(among: members) == 200)
        // Started through `sh -c "$EDITOR …"`: still the editor, two down.
        #expect(ForegroundProbe.reader(among: members + [Member(pid: 300, parent: 200, started: 6, readsTerminal: true)]) == 300)
    }

    @Test("A helper whose input is a pipe or /dev/null does not count, however deep or new")
    func helpersDoNotCount() {
        let members = [
            Member(pid: 100, parent: 1, started: 1, readsTerminal: true), // claude
            Member(pid: 210, parent: 100, started: 7, readsTerminal: false), // a language server on a pipe
            Member(pid: 220, parent: 210, started: 8, readsTerminal: false),
        ]
        #expect(ForegroundProbe.reader(among: members) == 100)
    }

    @Test("A wrapper starts Claude Code: Claude Code, below it, reads it")
    func wrapperAboveClaude() {
        let members = [
            Member(pid: 100, parent: 1, started: 1, readsTerminal: true), // the wrapper
            Member(pid: 150, parent: 100, started: 2, readsTerminal: true), // claude
            Member(pid: 160, parent: 150, started: 3, readsTerminal: false), // its helper
        ]
        #expect(ForegroundProbe.reader(among: members) == 150)
    }

    @Test("Two readers equally deep: the one started last")
    func newestOfEqualDepth() {
        let members = [
            Member(pid: 100, parent: 1, started: 1, readsTerminal: true),
            Member(pid: 300, parent: 100, started: 9, readsTerminal: true),
            Member(pid: 200, parent: 100, started: 4, readsTerminal: true),
        ]
        #expect(ForegroundProbe.reader(among: members) == 300)
    }

    @Test("Nobody reads it, or a loop in the family: no answer, and no hang")
    func edgeCases() {
        #expect(ForegroundProbe.reader(among: []) == nil)
        #expect(ForegroundProbe.reader(among: [Member(pid: 100, parent: 1, started: 1, readsTerminal: false)]) == nil)
        let loop = [Member(pid: 100, parent: 200, started: 1, readsTerminal: true), Member(pid: 200, parent: 100, started: 2, readsTerminal: true)]
        #expect(ForegroundProbe.reader(among: loop) != nil)
    }

    @Test("Not a terminal: nothing")
    func notATerminal() {
        #expect(ForegroundProbe.reader(terminal: -1) == nil)
        var fds: [Int32] = [0, 0]
        #expect(pipe(&fds) == 0)
        defer { close(fds[0]); close(fds[1]) }
        #expect(ForegroundProbe.reader(terminal: fds[0]) == nil)
    }
}
