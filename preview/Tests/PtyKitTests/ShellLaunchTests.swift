import Foundation
@testable import PtyKit
import Testing

@Suite("Shell launch")
struct ShellLaunchTests {
    @Test func argvIsExactlyTheLoginBashExecZshForm() {
        let launch = ShellLaunch.loginZsh(user: "someone", workingDirectory: "/tmp", baseEnvironment: ["HOME": "/Users/someone"], lang: "tr_TR.UTF-8")
        #expect(launch.executable == "/usr/bin/login")
        #expect(launch.arguments == ["/usr/bin/login", "-flp", "someone", "/bin/bash", "--noprofile", "--norc", "-c", "exec -l zsh"])
        #expect(launch.workingDirectory == "/tmp")
    }

    @Test func environmentIdentifiesUsAndScrubsOthers() {
        let base = [
            "HOME": "/Users/h", "PATH": "/usr/bin:/bin", "USER": "h",
            "CLAUDECODE": "1", "CLAUDE_CODE_ENTRYPOINT": "cli", "TERM_PROGRAM": "Tabby", "TERM": "dumb",
            "GHOSTTY_RESOURCES_DIR": "/x", "ITERM_SESSION_ID": "y", "ZDOTDIR": "/Users/h/.config/zsh",
        ]
        let launch = ShellLaunch.loginZsh(baseEnvironment: base, integrationDirectory: "/tmp/mt", lang: "tr_TR.UTF-8")
        let env = launch.environment
        #expect(env["TERM"] == "xterm-256color")
        #expect(env["COLORTERM"] == "truecolor")
        #expect(env["TERM_PROGRAM"] == "mac-terminal")
        #expect(env["LANG"] == "tr_TR.UTF-8")
        #expect(env["PATH"] == "/usr/bin:/bin")
        #expect(env["CLAUDECODE"] == nil)
        #expect(env["CLAUDE_CODE_ENTRYPOINT"] == nil)
        #expect(env["GHOSTTY_RESOURCES_DIR"] == nil)
        #expect(env["ITERM_SESSION_ID"] == nil)
        #expect(env["ZDOTDIR"] == "/tmp/mt")
        #expect(env["MACTERM_USER_ZDOTDIR"] == "/Users/h/.config/zsh")
        #expect(launch.arguments[2] == "h")
    }

    @Test func noUserZDOTDIRMeansNoSavedValue() {
        let launch = ShellLaunch.loginZsh(baseEnvironment: ["HOME": "/Users/h", "USER": "h"], integrationDirectory: "/tmp/mt", lang: "en_US.UTF-8")
        #expect(launch.environment["MACTERM_USER_ZDOTDIR"] == nil)
    }

    @Test func langFromLocaleWithFallback() {
        let all: (String) -> Bool = { _ in true }
        let none: (String) -> Bool = { _ in false }
        #expect(ShellEnvironment.lang(languageCode: "tr", regionCode: "TR", localeExists: all) == "tr_TR.UTF-8")
        #expect(ShellEnvironment.lang(languageCode: "tr", regionCode: "TR", localeExists: none) == "en_US.UTF-8")
        #expect(ShellEnvironment.lang(languageCode: nil, regionCode: "TR", localeExists: all) == "en_US.UTF-8")
        #expect(ShellEnvironment.lang(languageCode: "en", regionCode: "001", localeExists: all) == "en_US.UTF-8")
        // en-TR exists as a macOS language/region pair but not as a POSIX locale.
        let real: (String) -> Bool = { FileManager.default.fileExists(atPath: "/usr/share/locale/\($0)") }
        #expect(ShellEnvironment.lang(languageCode: "en", regionCode: "TR", localeExists: real) == "en_US.UTF-8")
        #expect(ShellEnvironment.lang(languageCode: "tr", regionCode: "TR", localeExists: real) == "tr_TR.UTF-8")
    }

    @Test func integrationScriptIsOurs() {
        #expect(ZshIntegration.zshenv.contains("Written from scratch for mac-terminal"))
        #expect(ZshIntegration.zshenv.contains("133;D;"))
        #expect(!ZshIntegration.zshenv.localizedCaseInsensitiveContains("ghostty"))
        #expect(!ZshIntegration.zshenv.localizedCaseInsensitiveContains("kitty"))
    }
}
