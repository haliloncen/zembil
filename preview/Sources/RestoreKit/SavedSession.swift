// Restoring tabs (docs/v2/tabs.md, "Restoring tabs"): what Zembil writes about its tabs so that the next launch can bring
// them back. A versioned JSON file of our own; never the environment, never a command.

import Foundation

// l10n-scan: off (RestoreKit has no words: file names, escape sequences, a command line, errors for the log)

/// How the two halves of a split lie.
public enum SavedAxis: String, Codable, Sendable, CaseIterable {
    case sideBySide, stacked
}

/// A shell pane: where it was, whether Claude Code ran in it, and the file its output was saved to (an orderly quit only).
public struct SavedShell: Equatable, Sendable {
    public var folder: String
    /// Claude Code was running in it: the new shell gets `claude --continue` on its command line, not run.
    public var claude: Bool
    /// The name of its output file beside the session file; nil when none was saved.
    public var output: String?

    public init(folder: String, claude: Bool = false, output: String? = nil) {
        self.folder = folder
        self.claude = claude
        self.output = output
    }
}

/// One tab's arrangement, as `SplitTree` has it, with what each pane was.
public indirect enum SavedPane: Equatable, Sendable {
    case shell(SavedShell)
    /// The agents dashboard, as itself.
    case dashboard
    /// `ratio`: the part of the space that `first` (left or top) gets.
    case split(SavedAxis, ratio: Double, first: SavedPane, second: SavedPane)

    /// Left to right and top to bottom, as `SplitTree.panes`.
    public var leaves: [SavedPane] {
        switch self {
        case .shell, .dashboard: [self]
        case let .split(_, _, first, second): first.leaves + second.leaves
        }
    }

    public var count: Int {
        switch self {
        case .shell, .dashboard: 1
        case let .split(_, _, first, second): first.count + second.count
        }
    }

    public var shells: [SavedShell] {
        leaves.compactMap { if case let .shell(shell) = $0 { shell } else { nil } }
    }

    var hasDashboard: Bool { leaves.contains(.dashboard) }
}

public struct SavedTab: Equatable, Sendable {
    /// The name the user gave the tab; never an automatic title.
    public var name: String?
    public var layout: SavedPane
    /// The focused pane, as its place in `layout.leaves`.
    public var focus: Int

    public init(name: String? = nil, layout: SavedPane, focus: Int = 0) {
        self.name = name
        self.layout = layout
        self.focus = focus
    }
}

/// The tabs as they are (no time): what the debounced save compares with what it wrote last.
public struct SavedLayout: Equatable, Sendable {
    public var tabs: [SavedTab]
    /// The tab on screen.
    public var selected: Int

    public init(tabs: [SavedTab], selected: Int) {
        self.tabs = tabs
        self.selected = selected
    }
}

/// The file's content.
public struct SavedSession: Equatable, Sendable {
    /// Raised when the meaning of a field changes; a file of a newer version is not read.
    public static let currentVersion = 1

    public var version: Int
    /// When it was written; the restored panes' line says it.
    public var saved: Date
    public var layout: SavedLayout
    /// Written at an orderly quit (the panes' output files belong to it), not by the save that follows changes.
    public var atQuit: Bool

    public init(layout: SavedLayout, saved: Date, atQuit: Bool = false, version: Int = SavedSession.currentVersion) {
        self.version = version
        self.saved = saved
        self.layout = layout
        self.atQuit = atQuit
    }

    public var tabs: [SavedTab] { layout.tabs }
    public var selected: Int { layout.selected }
}

/// What an absurd or damaged file may hold at most. The app cannot make more: a pane is at least 20 columns by 4 rows.
public enum SessionLimits {
    public static let tabs = 30
    public static let panesPerTab = 16
    /// Nesting of splits; 16 panes need 15 at most.
    public static let depth = 16
    /// A folder's path, in UTF-8 bytes (PATH_MAX).
    public static let folderBytes = 1024
    /// A tab's name, in characters.
    public static let nameCharacters = 200
    /// The session file itself.
    public static let fileBytes = 1 << 20
}

// MARK: - Reading what a file says

extension SavedSession {
    /// The session within the limits: tabs past 30, tabs with more than 16 panes or nesting past 16 and tabs without a
    /// shell are left out, a second dashboard leaves its place to its neighbour (there is one dashboard), ratios come
    /// inside 0.001 … 0.999,
    /// names and folders are cut to their limits, the chosen tab and each focus fall back to the first. nil when no tab is
    /// left.
    public func capped() -> SavedSession? {
        var dashboardSeen = false
        var tabs: [SavedTab] = []
        var selected = 0
        for (index, tab) in layout.tabs.prefix(SessionLimits.tabs).enumerated() {
            guard tab.layout.count <= SessionLimits.panesPerTab, Self.depth(of: tab.layout) <= SessionLimits.depth else { continue }
            // The dashboard alone is no tab.
            guard var pane = Self.cleaned(tab.layout), !pane.shells.isEmpty else { continue }
            if pane.hasDashboard {
                if dashboardSeen {
                    guard let without = Self.removingDashboard(pane) else { continue }
                    pane = without
                }
                dashboardSeen = true
            }
            let name = tab.name.map { String($0.prefix(SessionLimits.nameCharacters)) }.flatMap { $0.isEmpty ? nil : $0 }
            let focus = tab.layout.leaves.indices.contains(tab.focus) && pane.count == tab.layout.count ? tab.focus : 0
            if index == layout.selected { selected = tabs.count }
            tabs.append(SavedTab(name: name, layout: pane, focus: focus))
        }
        guard !tabs.isEmpty else { return nil }
        return SavedSession(layout: SavedLayout(tabs: tabs, selected: selected), saved: saved, atQuit: atQuit, version: version)
    }

    static func depth(of pane: SavedPane) -> Int {
        guard case let .split(_, _, first, second) = pane else { return 0 }
        return 1 + max(depth(of: first), depth(of: second))
    }

    /// Ratios inside the split's range, folders and output names that can be used; nil for a pane that cannot be.
    static func cleaned(_ pane: SavedPane) -> SavedPane? {
        switch pane {
        case .dashboard: return .dashboard
        case let .shell(shell):
            guard shell.folder.hasPrefix("/"), shell.folder.utf8.count <= SessionLimits.folderBytes, !shell.folder.contains("\0") else { return nil }
            return .shell(SavedShell(folder: shell.folder, claude: shell.claude, output: shell.output.flatMap(SessionStore.validOutputName)))
        case let .split(axis, ratio, first, second):
            let a = cleaned(first), b = cleaned(second)
            guard let a, let b else { return a ?? b }
            let kept = ratio.isFinite ? min(0.999, max(0.001, ratio)) : 0.5
            return .split(axis, ratio: kept, first: a, second: b)
        }
    }

    /// The tree without its dashboard: its sibling takes the split's place. nil when the dashboard was all there was.
    static func removingDashboard(_ pane: SavedPane) -> SavedPane? {
        switch pane {
        case .dashboard: return nil
        case .shell: return pane
        case let .split(axis, ratio, first, second):
            let a = removingDashboard(first), b = removingDashboard(second)
            guard let a, let b else { return a ?? b }
            return .split(axis, ratio: ratio, first: a, second: b)
        }
    }
}

// MARK: - JSON

extension SavedSession: Codable {
    private enum Keys: String, CodingKey { case format, version, saved, atQuit, tabs, selected }
    /// The file says what it is.
    public static let format = "zembil-session"

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        guard try c.decode(String.self, forKey: .format) == Self.format else {
            throw DecodingError.dataCorruptedError(forKey: .format, in: c, debugDescription: "not a session")
        }
        version = try c.decode(Int.self, forKey: .version)
        // A newer file may mean something else by the same names: it is not read.
        guard version >= 1, version <= Self.currentVersion else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription: "version \(version)")
        }
        saved = Date(timeIntervalSince1970: try c.decode(Double.self, forKey: .saved))
        atQuit = try c.decodeIfPresent(Bool.self, forKey: .atQuit) ?? false
        var list = try c.nestedUnkeyedContainer(forKey: .tabs)
        var tabs: [SavedTab] = []
        while !list.isAtEnd {
            // Past the limit nothing more is read.
            guard tabs.count < SessionLimits.tabs * 2 else { break }
            tabs.append(try list.decode(SavedTab.self))
        }
        layout = SavedLayout(tabs: tabs, selected: try c.decodeIfPresent(Int.self, forKey: .selected) ?? 0)
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(Self.format, forKey: .format)
        try c.encode(version, forKey: .version)
        try c.encode(saved.timeIntervalSince1970, forKey: .saved)
        try c.encode(atQuit, forKey: .atQuit)
        try c.encode(layout.tabs, forKey: .tabs)
        try c.encode(layout.selected, forKey: .selected)
    }
}

extension SavedTab: Codable {
    private enum Keys: String, CodingKey { case name, layout, focus }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        layout = try c.decode(SavedPane.self, forKey: .layout)
        focus = try c.decodeIfPresent(Int.self, forKey: .focus) ?? 0
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encode(layout, forKey: .layout)
        try c.encode(focus, forKey: .focus)
    }
}

extension SavedPane: Codable {
    private enum Keys: String, CodingKey { case kind, folder, claude, output, axis, ratio, first, second }
    private enum Kind: String, Codable { case shell, dashboard, split }

    public init(from decoder: any Decoder) throws {
        // Each level of splits adds a step to the path: a hostile file cannot nest without end.
        guard decoder.codingPath.count <= SessionLimits.depth + 8 else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "nested too deep"))
        }
        let c = try decoder.container(keyedBy: Keys.self)
        switch try c.decode(Kind.self, forKey: .kind) {
        case .shell:
            self = .shell(SavedShell(folder: try c.decode(String.self, forKey: .folder), claude: try c.decodeIfPresent(Bool.self, forKey: .claude) ?? false,
                                     output: try c.decodeIfPresent(String.self, forKey: .output)))
        case .dashboard:
            self = .dashboard
        case .split:
            self = .split(try c.decode(SavedAxis.self, forKey: .axis), ratio: try c.decode(Double.self, forKey: .ratio),
                          first: try c.decode(SavedPane.self, forKey: .first), second: try c.decode(SavedPane.self, forKey: .second))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        switch self {
        case let .shell(shell):
            try c.encode(Kind.shell, forKey: .kind)
            try c.encode(shell.folder, forKey: .folder)
            if shell.claude { try c.encode(true, forKey: .claude) }
            try c.encodeIfPresent(shell.output, forKey: .output)
        case .dashboard:
            try c.encode(Kind.dashboard, forKey: .kind)
        case let .split(axis, ratio, first, second):
            try c.encode(Kind.split, forKey: .kind)
            try c.encode(axis, forKey: .axis)
            try c.encode(ratio, forKey: .ratio)
            try c.encode(first, forKey: .first)
            try c.encode(second, forKey: .second)
        }
    }
}

// MARK: - Folders

public enum RestoredFolder {
    /// `path` when it is a folder; else its nearest parent that is one (not "/" unless "/" was the folder); else `home`.
    /// A check without an answer (nil: a network volume gone away can hold a stat for a minute) gives `home` at once.
    public static func nearest(_ path: String, home: String, isFolder: (String) -> Bool? = Checker().callAsFunction) -> String {
        var url = URL(fileURLWithPath: path).standardizedFileURL
        if url.path == "/" { return isFolder("/") == true ? "/" : home }
        while url.path != "/" {
            guard let found = isFolder(url.path) else { return home }
            if found { return url.path }
            url.deleteLastPathComponent()
        }
        return home
    }

    public static func isFolder(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// The checks of one launch: each asked off the calling thread and waited for `timeout` at most, so that a volume that
    /// does not answer cannot hold the launch; once a volume did not answer, nothing more on it is asked.
    public final class Checker {
        let timeout: TimeInterval
        let check: @Sendable (String) -> Bool
        /// The first two parts of the paths that got no answer ("/Volumes/NAS").
        private(set) var silent: Set<String> = []

        public init(timeout: TimeInterval = 0.5, check: @escaping @Sendable (String) -> Bool = RestoredFolder.isFolder) {
            self.timeout = timeout
            self.check = check
        }

        public func callAsFunction(_ path: String) -> Bool? {
            let volume = Self.volume(of: path)
            guard !silent.contains(volume) else { return nil }
            let answer = Answer()
            let done = DispatchSemaphore(value: 0)
            let check = check
            DispatchQueue.global(qos: .userInitiated).async {
                answer.value = check(path)
                done.signal()
            }
            guard done.wait(timeout: .now() + timeout) == .success else {
                silent.insert(volume)
                return nil
            }
            return answer.value
        }

        static func volume(of path: String) -> String {
            "/" + path.split(separator: "/", omittingEmptySubsequences: true).prefix(2).joined(separator: "/")
        }

        /// Written before the semaphore is signalled, read after it is waited for.
        private final class Answer: @unchecked Sendable {
            var value = false
        }
    }
}

// MARK: - The command line of a pane where Claude Code ran

public enum RestoredCommand {
    /// Put on the shell's command line, never run: Return resumes the last conversation in that folder.
    public static let claude = "claude --continue"

    /// What a restored shell finds on its command line.
    public static func prefill(for shell: SavedShell) -> String? { shell.claude ? claude : nil }
}
