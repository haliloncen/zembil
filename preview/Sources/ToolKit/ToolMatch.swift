// Which tool a command line, a process or a title belongs to, and the one word that says what it does now:
// the script, the target, the subcommand, the host, the file.

/// A tool and what it was asked to do.
public struct ToolMatch: Equatable, Sendable {
    public var tool: Tool
    /// What it does: `test` for `pnpm test`, `up` for `docker compose up`, `rebase` for `git rebase`. Untrusted text.
    public var task: String?
    /// What it works on: the host of `ssh`, the file of `nvim`, the cluster context of `kubectl`. Untrusted text.
    public var target: String?
    /// The run is a test run: its result can be counted.
    public var isTestRun = false
    /// Which of the tool's other programs ran (an index into `Tool.programs`; one byte, a pane keeps two matches).
    private var other: UInt8?

    /// - Parameter program: as the command line or the process table named it; another program of the tool's kind
    ///   (`man` for less, `btm` for btop) keeps its name in the label.
    public init(tool: Tool, task: String? = nil, target: String? = nil, isTestRun: Bool = false, program: String? = nil) {
        self.tool = tool
        self.task = task
        self.target = target
        self.isTestRun = isTestRun
        other = tool.other(program)
    }

    /// The program that ran, when it is another program than the tool itself: `man`, `btm`, `oc`.
    public var program: String? { other.map { tool.programs[Int($0)] } }

    public var mark: ToolMark { isTestRun && tool.ownMark == nil ? .tests : tool.mark }

    /// How a tab or the island names it: `pnpm test`, `Claude Code`, `kubectl get · prod`, `ssh · build-01`, `man git`.
    public var label: String {
        var text = program ?? tool.name
        if let task { text += " " + task }
        if let target { text += " · " + target }
        return text
    }
}

public enum ToolRecognizer {
    // MARK: command lines

    /// The tool a command line starts, if we know it.
    public static func match(commandLine line: String) -> ToolMatch? {
        Invocation(line).flatMap(match)
    }

    /// Runners that start another program by its name.
    private static let launchers: [String: Set<String>] = [
        "npx": ["-p", "--package", "-c", "--call"], "pnpx": [], "bunx": ["-p", "--package"], "uvx": ["--from", "--with", "-p", "--python"],
    ]

    public static func match(_ call: Invocation) -> ToolMatch? {
        let program = call.program
        // Launchers and interpreters: the program they start is the tool.
        if let valued = launchers[program], let inner = call.shifted(valued: valued) {
            if let found = match(inner) { return found }
            // `npx -y @anthropic-ai/claude-code@latest`: the package names the tool.
            return call.operands(valued: valued).first.flatMap(ToolCatalog.tool(script:)).map { ToolMatch(tool: $0, isTestRun: $0.ownMark == .tests) }
        }
        if ["pnpm", "yarn", "npm"].contains(program), let verb = call.operands(valued: packageValued).first, ["dlx", "exec", "x"].contains(verb),
           let inner = Invocation(program: verb, arguments: Array(call.arguments.drop { $0 != verb }.dropFirst())).shifted() {
            return match(inner)
        }
        if program == "bun", call.operands().first == "x", let inner = Invocation(program: "x", arguments: Array(call.arguments.drop { $0 != "x" }.dropFirst())).shifted() {
            return match(inner)
        }
        if program.hasPrefix("python") || program == "uv" || program == "poetry" || program == "pipx" {
            if let module = call.value(of: ["-m"]), let tool = ToolCatalog.tool(program: module) { return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests) }
            if ["uv", "poetry", "pipx"].contains(program), call.operands().first == "run", let inner = Invocation(program: "run", arguments: Array(call.arguments.drop { $0 != "run" }.dropFirst())).shifted() {
                return match(inner)
            }
            if let script = call.operands().first, let tool = ToolCatalog.tool(program: Invocation.lastPart(script)) ?? ToolCatalog.tool(script: script) {
                return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests)
            }
            return nil
        }
        if program == "node" || program == "deno" && call.operands().first == "run" {
            if let script = call.operands().first(where: { $0 != "run" }), let tool = ToolCatalog.tool(script: script) ?? ToolCatalog.tool(program: scriptName(script)) {
                return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests)
            }
            if program == "node" { return nil }
        }
        if program == "gh", call.operands().first == "copilot", let tool = ToolCatalog.tool(id: "copilot") {
            return ToolMatch(tool: tool)
        }
        if program == "docker" || program == "podman", call.operands(valued: dockerValued).first == "compose",
           let tool = ToolCatalog.tool(id: program == "docker" ? "docker-compose" : "podman") {
            let rest = Invocation(program: "compose", arguments: Array(call.arguments.drop { $0 != "compose" }.dropFirst()))
            return ToolMatch(tool: tool, task: rest.operands(valued: composeValued).first.map { program == "podman" ? "compose " + $0 : $0 } ?? (program == "podman" ? "compose" : nil))
        }
        guard let tool = ToolCatalog.tool(program: program) else { return nil }
        return details(of: tool, call)
    }

    private static let packageValued: Set<String> = ["--filter", "-F", "-C", "--dir", "--prefix", "-w", "--workspace", "--cwd", "--config"]
    private static let dockerValued: Set<String> = ["--context", "-c", "-H", "--host", "--config", "-l", "--log-level"]
    private static let composeValued: Set<String> = ["-f", "--file", "-p", "--project-name", "--profile", "--env-file", "--project-directory", "--ansi", "--progress"]

    /// Scripts named after their tool: `.../bin/vitest.mjs` is vitest.
    private static func scriptName(_ path: String) -> String {
        var name = Invocation.lastPart(path)
        for suffix in [".js", ".mjs", ".cjs", ".ts", ".py"] where name.hasSuffix(suffix) { name.removeLast(suffix.count) }
        return name
    }

    // MARK: what each one is doing

    private static func details(of tool: Tool, _ call: Invocation) -> ToolMatch {
        var match = ToolMatch(tool: tool, program: call.program)
        switch tool.id {
        case "npm", "pnpm", "yarn", "bun", "deno":
            let words = call.operands(valued: packageValued)
            var task: String?
            switch words.first {
            case nil: task = tool.id == "yarn" ? "install" : nil
            case "run", "run-script", "task", "rum", "urn": task = words.dropFirst().first
            case "t", "tst": task = "test"
            case "i", "isntall": task = "install"
            case let word?: task = word
            }
            // `npx` and `pnpx` are only ways to start something else; without it they say nothing.
            if call.program == "npx" || call.program == "pnpx" || call.program == "bunx" { task = nil }
            match.task = task
            match.isTestRun = task.map(isTestWord) ?? false
        case "make":
            match.task = call.operands(valued: ["-C", "-f", "--file", "--makefile", "-j", "--jobs", "-l", "-I", "-o", "-W"]).first { !Invocation.isAssignment($0) }
            match.isTestRun = match.task.map(isTestWord) ?? false
        case "cargo":
            let word = call.operands(valued: ["-p", "--package", "--manifest-path", "--target", "-j", "--jobs", "--features", "-F", "--color", "-Z", "--config"])
                .first { !$0.hasPrefix("+") }
            let short = ["t": "test", "b": "build", "r": "run", "c": "check", "d": "doc"]
            match.task = word.map { short[$0] ?? $0 }
            match.isTestRun = match.task.map { $0 == "test" || $0 == "nextest" } ?? false
        case "go", "swift":
            match.task = call.operands(valued: ["-C", "--package-path", "-c", "--configuration"]).first
            if tool.id == "swift", let task = match.task, !["build", "test", "run", "package", "format"].contains(task) { match.task = nil }
            match.isTestRun = match.task == "test"
        case "gradle":
            match.task = call.operands(valued: ["-p", "--project-dir", "-x", "--exclude-task", "-b", "--build-file", "-c", "-D", "-P", "-I", "--init-script"]).first
            match.isTestRun = match.task.map { isTestWord(Invocation.lastPart($0.replacingOccurrences(of: ":", with: "/"))) } ?? false
        case "pytest", "vitest", "jest":
            match.isTestRun = true
        case "docker", "podman", "terraform", "helm":
            match.task = call.operands(valued: tool.id == "helm" ? ["-n", "--namespace", "--kube-context", "--kubeconfig", "-f", "--values", "--set", "--version", "-o", "--output"] : dockerValued).first
            if tool.id == "helm" { match.target = call.value(of: ["--kube-context"]) }
        case "docker-compose":
            match.task = call.operands(valued: composeValued).first
        case "kubectl":
            match.task = call.operands(valued: kubectlValued).first
            // The context only as the command line names it: kubeconfig files are never read.
            match.target = call.value(of: ["--context"])
        case "k9s":
            match.target = call.value(of: ["--context"])
        case "git":
            match.task = call.operands(valued: ["-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path", "--config-env"]).first
        case "ssh":
            match.target = sshHost(call, monitor: call.program == "autossh")
        case "mosh":
            match.target = call.operands(valued: ["-p", "--port", "--ssh", "--predict", "--family", "--bind-server", "--server", "--client"]).first.map(host)
        case "vim", "nvim", "helix", "nano", "emacs", "less":
            match.target = call.operands(valued: ["-c", "-u", "-S", "--cmd", "-t", "-q", "-w", "-W", "-T", "--listen", "--server", "-p", "-o", "-O"])
                .first { !$0.hasPrefix("+") }.map(Invocation.lastPart).flatMap { $0.isEmpty ? nil : $0 }
            // `man 5 ssh_config`: the page is what man does, as in "man git".
            if tool.id == "less", call.program == "man" {
                match.target = nil
                match.task = call.operands(valued: ["-M", "-P", "-S", "-m", "-p", "-C"]).last.map { String($0.prefix(64)) }
            }
        default:
            break
        }
        return match
    }

    private static let kubectlValued: Set<String> = [
        "-n", "--namespace", "--context", "--cluster", "--user", "-s", "--server", "--kubeconfig", "-l", "--selector", "-o", "--output",
        "-f", "--filename", "-c", "--container", "--field-selector", "--sort-by", "--token", "--as", "--as-group", "--request-timeout", "-L", "--label-columns",
    ]

    private static func isTestWord(_ word: String) -> Bool {
        let lower = word.lowercased()
        return lower == "test" || lower == "tests" || lower.hasPrefix("test:") || lower.hasPrefix("test-") || lower.hasSuffix(":test")
            || lower == "vitest" || lower == "jest" || lower == "e2e" || lower == "spec" || lower == "unit" || lower == "nextest"
    }

    /// `ssh -p 22 -i key user@host cmd` is host; `ssh://user@host:22` too.
    /// `monitor`: autossh, whose `-M` takes a port.
    private static func sshHost(_ call: Invocation, monitor: Bool = false) -> String? {
        let valued: Set<String> = ["-b", "-c", "-D", "-E", "-e", "-F", "-I", "-i", "-J", "-L", "-l", "-m", "-O", "-o", "-p", "-Q", "-R", "-S", "-W", "-w", "-B", "-P"]
        return call.operands(valued: monitor ? valued.union(["-M"]) : valued).first.map(host)
    }

    /// The host of `user@host`, `ssh://user@host:port`, `host:path`.
    private static func host(_ destination: String) -> String {
        var text = Substring(destination)
        if let scheme = text.range(of: "://") { text = text[scheme.upperBound...] }
        if let at = text.lastIndex(of: "@") { text = text[text.index(after: at)...] }
        if text.first != "[", let colon = text.firstIndex(of: ":") { text = text[..<colon] }
        if let slash = text.firstIndex(of: "/") { text = text[..<slash] }
        return String(text.prefix(64))
    }

    // MARK: processes and titles

    /// The tool of a process in the terminal's foreground: its name, else the program and script in its arguments.
    public static func match(process: ForegroundProcess) -> ToolMatch? {
        if let tool = ToolCatalog.tool(program: process.name), !interpreters.contains(process.name) {
            return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests, program: process.name)
        }
        if let first = process.arguments.first {
            let program = Invocation.lastPart(first)
            if let tool = ToolCatalog.tool(program: program), !interpreters.contains(program) { return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests, program: program) }
        }
        if let script = process.arguments.dropFirst().first, let tool = ToolCatalog.tool(script: script) ?? ToolCatalog.tool(program: scriptName(script)) {
            return ToolMatch(tool: tool, isTestRun: tool.ownMark == .tests)
        }
        return nil
    }

    private static let interpreters: Set<String> = ["node", "bun", "deno", "python", "python3", "ruby", "perl", "php", "java"]

    /// An agent known by the title it sets.
    public static func agent(title: String) -> Tool? {
        for tool in ToolCatalog.all where tool.isAgent {
            if tool.titlePrefixes.contains(where: { starts(title, with: $0) }) { return tool }
        }
        return nil
    }

    /// `prefix` as a whole word at the start: "opencode" in "opencode: web" but not in "opencode-site".
    static func starts(_ title: String, with prefix: String) -> Bool {
        guard title.hasPrefix(prefix) else { return false }
        guard let last = prefix.last, last.isLetter || last.isNumber, let next = title.dropFirst(prefix.count).first else { return true }
        return !(next.isLetter || next.isNumber || "-_./@".contains(next))
    }
}
