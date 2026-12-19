// How our shell starts:
//   /usr/bin/login -flp "$USER" /bin/bash --noprofile --norc -c "exec -l zsh"
// login(1) -f: no password (same user), -l: keep our cwd and do not mark a login session
// (zsh gets the login dash from `exec -l` instead), -p: keep the environment we build here.

import Foundation

/// Our identity towards programs in the shell. Never another terminal's name.
public enum TerminalIdentity {
    public static let termProgram = "mac-terminal"
    public static let termProgramVersion = "0.0.0-m0"
    /// Plain xterm-256color so ssh hosts without our terminfo still work.
    public static let term = "xterm-256color"
}

public struct ShellLaunch: Sendable, Equatable {
    public var executable: String
    /// argv including argv[0].
    public var arguments: [String]
    public var environment: [String: String]
    public var workingDirectory: String

    public init(executable: String, arguments: [String], environment: [String: String], workingDirectory: String) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.workingDirectory = workingDirectory
    }

    /// The login zsh launch with our environment and the zsh integration.
    /// - Parameters:
    ///   - baseEnvironment: usually `ProcessInfo.processInfo.environment`.
    ///   - integrationDirectory: the ZDOTDIR holding our `.zshenv`; nil disables the integration.
    ///   - prefill: text the integration puts on the first command line, never run (a restored tab where Claude Code
    ///     ran); only with the integration, nothing for any other shell.
    public static func loginZsh(
        user: String? = nil,
        workingDirectory: String? = nil,
        baseEnvironment: [String: String] = ProcessInfo.processInfo.environment,
        integrationDirectory: String? = nil,
        lang: String = ShellEnvironment.lang(),
        prefill: String? = nil
    ) -> ShellLaunch {
        let userName = user ?? baseEnvironment["USER"] ?? NSUserName()
        let home = baseEnvironment["HOME"] ?? NSHomeDirectory()
        let cwd = workingDirectory ?? home
        var env = ShellEnvironment.scrubbed(baseEnvironment)
        // Environment variables, programs and their arguments: none of it is shown. l10n-scan: off
        env["TERM"] = TerminalIdentity.term
        env["COLORTERM"] = "truecolor"
        env["TERM_PROGRAM"] = TerminalIdentity.termProgram
        env["TERM_PROGRAM_VERSION"] = TerminalIdentity.termProgramVersion
        env["LANG"] = lang
        env["PWD"] = cwd
        env["USER"] = userName
        env["HOME"] = home
        if let integrationDirectory {
            // Our .zshenv restores the user's ZDOTDIR first thing.
            if let userZDOTDIR = baseEnvironment["ZDOTDIR"], !userZDOTDIR.isEmpty {
                env[ZshIntegration.savedZDOTDIRVariable] = userZDOTDIR
            }
            env["ZDOTDIR"] = integrationDirectory
            env[ZshIntegration.directoryVariable] = integrationDirectory
            if let prefill, !prefill.isEmpty { env[ZshIntegration.prefillVariable] = prefill }
        }
        return ShellLaunch(
            executable: "/usr/bin/login",
            arguments: ["/usr/bin/login", "-flp", userName, "/bin/bash", "--noprofile", "--norc", "-c", "exec -l zsh"],
            environment: env,
            workingDirectory: cwd
        // l10n-scan: on
        )
    }
}

public enum ShellEnvironment {
    /// Variables that describe some other terminal or a parent Claude Code session.
    // Environment variable names. l10n-scan: off
    static let scrubbedNames: Set<String> = [
        "CLAUDECODE", "TERM", "TERM_PROGRAM", "TERM_PROGRAM_VERSION", "TERM_SESSION_ID", "COLORTERM",
        "TERMINFO", "TERMINFO_DIRS", "TMUX", "TMUX_PANE", "STY", "WINDOWID", "LC_TERMINAL",
        "LC_TERMINAL_VERSION", "SHELL_SESSION_ID", "ZDOTDIR", "OLDPWD", "SHLVL", "_",
    ]
    static let scrubbedPrefixes = [
        "CLAUDE_CODE_", "GHOSTTY_", "ITERM_", "KITTY_", "ALACRITTY_", "WEZTERM_", "VSCODE_", "TABBY_",
        "MACTERM_",
    // l10n-scan: on
    ]

    public static func scrubbed(_ environment: [String: String]) -> [String: String] {
        environment.filter { name, _ in
            !scrubbedNames.contains(name) && !scrubbedPrefixes.contains(where: { name.hasPrefix($0) })
        }
    }

    /// `<lang>_<COUNTRY>.UTF-8` from the system locale when that locale exists, else en_US.UTF-8.
    public static func lang(
        locale: Locale = .current,
        localeExists: (String) -> Bool = { FileManager.default.fileExists(atPath: "/usr/share/locale/\($0)") }
    ) -> String {
        lang(languageCode: locale.language.languageCode?.identifier, regionCode: locale.region?.identifier, localeExists: localeExists)
    }

    public static func lang(languageCode: String?, regionCode: String?, localeExists: (String) -> Bool) -> String {
        // A locale name for LANG. l10n-scan: off
        let fallback = "en_US.UTF-8"
        // l10n-scan: on
        guard let languageCode, let regionCode,
              languageCode.count >= 2, languageCode.count <= 3, languageCode.allSatisfy({ $0.isASCII && $0.isLowercase }),
              regionCode.count == 2, regionCode.allSatisfy({ $0.isASCII && $0.isUppercase })
        else { return fallback }
        let candidate = "\(languageCode)_\(regionCode).UTF-8"
        return localeExists(candidate) ? candidate : fallback
    }
}
