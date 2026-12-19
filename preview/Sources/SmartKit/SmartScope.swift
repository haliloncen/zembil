// Where the paths on one pane's screen can live, and how far to trust them: the shell's folder (OSC 7), the folder of
// the program in front (tcgetpgrp + proc_pidinfo), and what that program is.
import Darwin
import Foundation
import ResourceKit

public struct SmartScope: Equatable, Sendable {
    public enum Program: Equatable, Sendable {
        /// The local shell: paths are its own.
        case shell
        /// Claude Code runs here, on this Mac.
        case claude
        /// ssh, mosh, a container or VM shell: what it prints lives elsewhere. Only web links.
        case remote(String)
        /// The pane's folder is not known inside tmux: absolute paths only.
        case tmux
        /// Any other local program: its paths are this Mac's, shown as "local:".
        case other(String)
    }

    public var program: Program
    /// Tried in this order.
    public var folders: [String]
    /// The shell reported a folder on another host (OSC 7).
    public var remoteHost: Bool

    public init(program: Program = .shell, folders: [String] = [], remoteHost: Bool = false) {
        self.program = program
        self.folders = folders
        self.remoteHost = remoteHost
    }

    public var linksOnly: Bool {
        if remoteHost { return true }
        if case .remote = program { return true }
        return false
    }

    public var absoluteOnly: Bool { program == .tmux }

    /// Paths found while another local program is in front are shown with "local:" before them.
    public var marksLocal: Bool {
        if case .other = program { return true }
        return false
    }

    /// The remote client's name, for the chip.
    public var remoteName: String? {
        if case let .remote(name) = program { return name }
        return remoteHost ? "ssh" : nil
    }
}

public enum ProgramKind {
    static let shells: Set<String> = ["zsh", "bash", "sh", "fish", "dash", "ksh", "tcsh", "csh", "nu", "elvish", "xonsh", "pwsh", "login"]
    /// Clients whose output describes another machine (the owner's list: ssh and container shells).
    static let remote: Set<String> = ["ssh", "mosh", "mosh-client", "et", "kubectl", "docker", "podman", "orb", "orbctl", "limactl"]

    /// From the name ResourceKit gives a process ("claude" for Claude Code's versioned binary, "node · claude-code").
    public static func classify(_ name: String) -> SmartScope.Program {
        let plain = name.split(separator: " ").first.map(String.init)?.lowercased() ?? ""
        let base = plain.hasPrefix("-") ? String(plain.dropFirst()) : plain
        if name.lowercased().contains("claude") { return .claude }
        if shells.contains(base) || base.isEmpty { return .shell }
        if remote.contains(base) { return .remote(base) }
        if base == "tmux" { return .tmux }
        return .other(name)
    }

    /// The process group in front of a terminal, its folder and its name. 0.8 µs measured for the folder.
    public static func foreground(of terminal: Int32) -> (pid: pid_t, folder: String?, name: String)? {
        let group = tcgetpgrp(terminal)
        guard group > 0 else { return nil }
        return (group, folder(of: group), SystemSource().name(of: group))
    }

    public static func folder(of pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard pid > 0, proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return path.isEmpty ? nil : path
    }

    /// The scope of a pane from what is known about it.
    public static func scope(terminal: Int32?, shellFolder: String?, remoteHost: Bool) -> SmartScope {
        var folders: [String] = []
        var program = SmartScope.Program.shell
        if let terminal, let front = foreground(of: terminal) {
            program = classify(front.name)
            if let folder = front.folder { folders.append(folder) }
        }
        if let shellFolder, !folders.contains(shellFolder) { folders.append(shellFolder) }
        if remoteHost || program.isRemote { folders = [] }
        return SmartScope(program: program, folders: folders, remoteHost: remoteHost)
    }
}

extension SmartScope.Program {
    var isRemote: Bool {
        if case .remote = self { return true }
        return false
    }
}
