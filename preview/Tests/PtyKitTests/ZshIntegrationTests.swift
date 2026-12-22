import Foundation
import os
@testable import PtyKit
import SideChannel
import Testing
import TestWaits

/// Runs a real interactive zsh on our PTY with the integration and an empty home folder.
@Suite("zsh integration", .serialized)
struct ZshIntegrationTests {
    final class Recorder: @unchecked Sendable {
        private let lock = OSAllocatedUnfairLock(initialState: (SideChannelScanner(), [SideChannelEvent](), [UInt8]()))

        func add(_ buffer: UnsafeRawBufferPointer) {
            let copy = Array(buffer)
            lock.withLock { $0.1 += $0.0.scan(copy).events; $0.2 += copy }
        }

        var events: [SideChannelEvent] { lock.withLock { $0.1 } }
        var output: String { lock.withLock { String(decoding: $0.2, as: UTF8.self) } }
    }

    /// The output, split where a prompt starts; the first part is what came before any.
    private static func prompts(_ recorder: Recorder) -> [String] { recorder.output.components(separatedBy: "\u{1B}]133;A\u{1B}\\") }

    private func run(_ input: String, home: URL, resizingTo columns: UInt16? = nil, until done: ([SideChannelEvent]) -> Bool) async throws -> Recorder {
        let integration = home.appendingPathComponent("integration", isDirectory: true)
        let directory = try ZshIntegration.install(in: integration)
        let launch = ShellLaunch(
            executable: "/bin/zsh", arguments: ["zsh", "-i"],
            environment: ["HOME": home.path, "PATH": "/usr/bin:/bin", "TERM": "xterm-256color", "LANG": "tr_TR.UTF-8", "ZDOTDIR": directory],
            workingDirectory: home.path
        )
        let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 120, rows: 30))
        let recorder = Recorder()
        pty.onOutput = { recorder.add($0) }
        pty.start()
        pty.write(Array(input.utf8))
        await until { done(recorder.events) }
        if let columns {
            // The prompt that waits is drawn again, whole.
            let prompts = Self.prompts(recorder).count
            pty.resize(PTYSize(columns: columns, rows: 30))
            await until {
                let drawn = Self.prompts(recorder)
                return drawn.count > prompts && drawn.last?.contains("> ") == true
            }
        }
        pty.hangUp()
        return recorder
    }

    @Test func marksFolderAndCommandLine() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mt-zsh-\(UUID().uuidString)", isDirectory: true)
        let folder = home.appendingPathComponent("boş luk-ğ", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("PROMPT='> '\n".utf8).write(to: home.appendingPathComponent(".zshrc"))
        defer { try? FileManager.default.removeItem(at: home) }

        let events = try await run("cd 'boş luk-ğ'\nprint ığüşöç; (exit 7)\n true\n", home: home) { events in
            events.count(where: { if case .semanticPrompt(.commandEnd) = $0 { true } else { false } }) >= 3
        }.events
        let commands = events.compactMap { event -> String?? in
            if case let .semanticPrompt(.commandStart(line)) = event { .some(line) } else { nil }
        }
        #expect(commands == ["cd 'boş luk-ğ'", "print ığüşöç; (exit 7)", nil])
        let exits = events.compactMap { event -> Int? in
            if case let .semanticPrompt(.commandEnd(code)) = event { code } else { nil }
        }
        #expect(exits == [0, 7, 0])
        let paths = events.compactMap { event -> String? in
            if case let .workingDirectory(_, path) = event { path } else { nil }
        }
        #expect(paths.last?.hasSuffix("/boş luk-ğ") == true)
    }

    /// Themes like oh-my-zsh's bureau print their first line in precmd. It must stay outside the prompt mark,
    /// on the first prompt too, or the terminal erases it on a resize and nobody draws it again.
    @Test func linesAThemePrintsStayOutsideThePromptMark() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mt-zsh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try Data("precmd() { print THEME }\nPROMPT='> '\n".utf8).write(to: home.appendingPathComponent(".zshrc"))
        defer { try? FileManager.default.removeItem(at: home) }

        let recorder = try await run("true\n", home: home) { events in
            events.count(where: { $0 == .semanticPrompt(.inputStart) }) >= 2
        }
        let parts = recorder.output.components(separatedBy: "\u{1B}]133;A")
        #expect(parts.count == 3)
        #expect(parts.dropLast().allSatisfy { $0.contains("THEME") }) // before each mark
        #expect(parts.last?.contains("THEME") == false)
    }

    /// bureau's line is as wide as the window. In PS1 it is drawn again at the new width, with the clock of the prompt.
    @Test func bureausFirstLineFollowsTheWidth() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mt-zsh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let theme = #"""
        get_space () {
          local STR=$1$2
          local zero='%([BSUbfksu]|([FB]|){*})'
          local LENGTH=${#${(S%%)STR//$~zero/}}
          local SPACES=$(( COLUMNS - LENGTH - ${ZLE_RPROMPT_INDENT:-1} ))
          (( SPACES > 0 )) || return
          printf ' %.0s' {1..$SPACES}
        }
        _1LEFT="%{"$'\e[1m'"%}left 50%%%{"$'\e[0m'"%}"
        _1RIGHT="[%*]"
        bureau_precmd () {
          _1SPACES=`get_space $_1LEFT $_1RIGHT`
          print
          print -rP "$_1LEFT$_1SPACES$_1RIGHT"
        }
        setopt prompt_subst
        PROMPT='> '
        precmd_functions+=(bureau_precmd)
        """#
        try Data(theme.utf8).write(to: home.appendingPathComponent(".zshrc"))
        defer { try? FileManager.default.removeItem(at: home) }

        let recorder = try await run("true\n", home: home, resizingTo: 60) { events in
            events.count(where: { $0 == .semanticPrompt(.inputStart) }) >= 2
        }
        // Every drawn prompt carries the line, and nothing prints it outside.
        let prompts = Self.prompts(recorder)
        #expect(prompts.count >= 4)
        #expect(prompts[0].contains("left") == false)
        let lines = prompts.dropFirst().compactMap { part -> String? in
            let line = part.components(separatedBy: "\r\n")[0].replacing(/\u{1B}\[[0-9;?]*[A-Za-z]/, with: "")
            #expect(part.contains("> "))
            return line.hasPrefix("left 50%") ? line : nil
        }
        #expect(lines.count == prompts.count - 1)
        #expect(lines.first?.count == 119 && lines.last?.count == 59)
        #expect(lines.allSatisfy { $0.hasSuffix("]") })
        #expect(lines.suffix(2).first?.suffix(10) == lines.last?.suffix(10)) // the clock did not move
    }
}
