// The tools a developer runs in a terminal, and how Zembil knows them without asking them anything.
// Pure: no windows, no disk. Names of products stay as their makers write them.

/// Kinds of tools; a tool without a mark of its own wears its family's.
public enum ToolFamily: String, CaseIterable, Sendable {
    /// AI coding agents in the terminal.
    case agent
    /// Package managers, task runners, compilers, test runners.
    case build
    /// Containers, clusters and infrastructure.
    case container
    case git
    /// A shell on another machine.
    case remote
    /// Editors, pagers and system monitors.
    case editor

    public var mark: ToolMark {
        switch self {
        case .agent: .agent
        case .build: .package
        case .container: .container
        case .git: .branch
        case .remote: .remote
        case .editor: .page
        }
    }
}

/// Our own small glyphs (`ToolMarks` draws them). Not brand logos: each is a plain sign for what the tool does.
public enum ToolMark: String, CaseIterable, Sendable {
    // Family marks.
    case agent, package, container, branch, remote, page
    // Marks of single tools or of a kind of run.
    case claude, codex, gemini, opencode, cursor, tests, cluster, pencil, pulse

    public var isFamily: Bool { ToolFamily.allCases.contains { $0.mark == self } }
    /// Worn by coding agents only.
    public var isAgent: Bool {
        switch self {
        case .agent, .claude, .codex, .gemini, .opencode, .cursor: true
        case .package, .container, .branch, .remote, .page, .tests, .cluster, .pencil, .pulse: false
        }
    }
}

/// One tool and the clues that give it away.
public struct Tool: Sendable, Equatable, Identifiable {
    public let id: String
    /// As its makers write it; never translated.
    public let name: String
    public let family: ToolFamily
    /// Its own mark; nil wears the family's.
    public let ownMark: ToolMark?
    /// How many of `programs`, from the first, are this tool under its own names; the rest are `others`.
    let ownPrograms: UInt8
    /// What a command line or the process table calls it (the last part of the path), then `others`.
    let programs: [String]
    /// Pieces of the path of a script that runs it through an interpreter (`node …/@openai/codex/bin/codex.js`).
    let packages: [String]
    /// The `app` field of its OSC 7501 reports.
    let apps: [String]
    /// The beginning of a terminal title it sets, for agents that a command line does not name (an alias, a wrapper).
    let titlePrefixes: [String]

    init(_ id: String, _ name: String, _ family: ToolFamily, mark: ToolMark? = nil, programs: [String], others: [String] = [], packages: [String] = [],
         apps: [String] = [], titles: [String] = []) {
        self.id = id
        self.name = name
        self.family = family
        ownMark = mark
        ownPrograms = UInt8(programs.count)
        self.programs = programs + others
        self.packages = packages
        self.apps = apps
        titlePrefixes = titles
    }

    public var mark: ToolMark { ownMark ?? family.mark }
    public var isAgent: Bool { family == .agent }
    /// The tool whose name a run takes from its first word ("pnpm"), not from its product name ("Claude Code").
    var isCommand: Bool { family != .agent }

    /// Other programs of the same kind that wear its mark but keep their own name in a label (`man`, `btm`, `oc`, `tofu`).
    var others: ArraySlice<String> { programs[Int(ownPrograms)...] }

    /// Where `program` is in `programs` when it is one of `others`, for a label that names it.
    func other(_ program: String?) -> UInt8? {
        guard isCommand, let program, let i = others.firstIndex(of: program) else { return nil }
        return UInt8(i)
    }

    public static func == (a: Tool, b: Tool) -> Bool { a.id == b.id }
}

public enum ToolCatalog {
    // Product and program names, packages and window titles: names, never translated. l10n-scan: off
    public static let all: [Tool] = [
        // Agents. Programs and titles from their public documentation and source; not seen live here.
        Tool("claude-code", "Claude Code", .agent, mark: .claude, programs: ["claude"], packages: ["@anthropic-ai/claude-code", "/claude/versions/"],
             apps: ["claude-code", "claude"], titles: ["✳ ", "Claude Code"]),
        Tool("codex", "Codex", .agent, mark: .codex, programs: ["codex", "codex-aarch64-apple-darwin", "codex-x86_64-apple-darwin"], packages: ["@openai/codex"],
             apps: ["codex", "codex-cli"], titles: ["Codex"]),
        Tool("opencode", "OpenCode", .agent, mark: .opencode, programs: ["opencode"], packages: ["opencode-ai", "/opencode/"], apps: ["opencode"],
             titles: ["opencode", "OpenCode", "OC | "]),
        Tool("cursor-agent", "Cursor Agent", .agent, mark: .cursor, programs: ["cursor-agent"], packages: ["/cursor-agent/"], apps: ["cursor", "cursor-agent"],
             titles: ["Cursor Agent"]),
        Tool("gemini-cli", "Gemini CLI", .agent, mark: .gemini, programs: ["gemini"], packages: ["@google/gemini-cli", "google-gemini/gemini-cli"], apps: ["gemini", "gemini-cli"],
             titles: ["Gemini - ", "Gemini CLI"]),
        Tool("aider", "Aider", .agent, programs: ["aider"], packages: ["aider-chat", "/aider/"], apps: ["aider"], titles: ["aider"]),
        Tool("copilot", "Copilot CLI", .agent, programs: ["copilot", "github-copilot-cli"], packages: ["@github/copilot", "@githubnext/github-copilot-cli"],
             apps: ["copilot", "github-copilot"], titles: ["GitHub Copilot"]),
        Tool("amp", "Amp", .agent, programs: ["amp"], packages: ["@sourcegraph/amp"], apps: ["amp"]),
        Tool("crush", "Crush", .agent, programs: ["crush"], apps: ["crush"]),

        // Package managers and runners.
        Tool("npm", "npm", .build, programs: ["npm"], others: ["npx"]),
        Tool("pnpm", "pnpm", .build, programs: ["pnpm"], others: ["pnpx"]),
        Tool("yarn", "yarn", .build, programs: ["yarn", "yarnpkg"]),
        Tool("bun", "bun", .build, programs: ["bun"], others: ["bunx"]),
        Tool("deno", "deno", .build, programs: ["deno"]),
        Tool("make", "make", .build, programs: ["make", "gmake"]),
        Tool("cargo", "cargo", .build, programs: ["cargo"]),
        Tool("go", "go", .build, programs: ["go"]),
        Tool("swift", "swift", .build, programs: ["swift"]),
        Tool("gradle", "gradle", .build, programs: ["gradle", "gradlew"]),
        Tool("pytest", "pytest", .build, mark: .tests, programs: ["pytest", "py.test"]),
        Tool("vitest", "vitest", .build, mark: .tests, programs: ["vitest"], packages: ["/vitest/"]),
        Tool("jest", "jest", .build, mark: .tests, programs: ["jest"], packages: ["/jest/bin/", "/jest-cli/"]),

        // Containers, clusters, infrastructure.
        Tool("docker", "docker", .container, programs: ["docker"]),
        Tool("docker-compose", "docker compose", .container, programs: ["docker-compose"]),
        Tool("podman", "podman", .container, programs: ["podman"], others: ["podman-compose"]),
        Tool("kubectl", "kubectl", .container, mark: .cluster, programs: ["kubectl", "kubectl.exe"], others: ["oc"]),
        Tool("helm", "helm", .container, mark: .cluster, programs: ["helm"]),
        Tool("k9s", "k9s", .container, mark: .cluster, programs: ["k9s"]),
        Tool("terraform", "terraform", .container, programs: ["terraform"], others: ["tofu"]),

        Tool("git", "git", .git, programs: ["git"]),
        Tool("lazygit", "lazygit", .git, programs: ["lazygit"]),
        Tool("tig", "tig", .git, programs: ["tig"]),

        Tool("ssh", "ssh", .remote, programs: ["ssh"], others: ["autossh"]),
        Tool("mosh", "mosh", .remote, programs: ["mosh", "mosh-client"]),

        Tool("vim", "vim", .editor, mark: .pencil, programs: ["vim"], others: ["vi", "view"]),
        Tool("nvim", "nvim", .editor, mark: .pencil, programs: ["nvim"]),
        Tool("helix", "helix", .editor, mark: .pencil, programs: ["hx", "helix"]),
        Tool("nano", "nano", .editor, mark: .pencil, programs: ["nano"], others: ["pico"]),
        Tool("emacs", "emacs", .editor, mark: .pencil, programs: ["emacs"], others: ["emacsclient"]),
        Tool("less", "less", .editor, programs: ["less"], others: ["more", "most", "man", "bat"]),
        Tool("htop", "htop", .editor, mark: .pulse, programs: ["htop"]),
        Tool("btop", "btop", .editor, mark: .pulse, programs: ["btop"], others: ["btm"]),
        Tool("top", "top", .editor, mark: .pulse, programs: ["top"]),
    ]
    // l10n-scan: on

    public static func tool(id: String) -> Tool? { byID[id] }

    /// By the name a command line or the process table uses.
    static func tool(program: String) -> Tool? { byProgram[program] ?? byProgram[program.lowercased()] }

    /// By the `app` of an OSC 7501 report.
    static func tool(app: String) -> Tool? { byApp[app.lowercased()] }

    /// By a script path an interpreter runs.
    static func tool(script path: String) -> Tool? {
        for tool in all where tool.packages.contains(where: { path.contains($0) }) { return tool }
        return nil
    }

    private static let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    private static let byProgram = Dictionary(all.flatMap { tool in tool.programs.map { ($0, tool) } }, uniquingKeysWith: { a, _ in a })
    private static let byApp = Dictionary(all.flatMap { tool in tool.apps.map { ($0, tool) } }, uniquingKeysWith: { a, _ in a })
}
