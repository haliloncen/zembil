// Command lines, processes and titles as the tools produce them. Written from their public documentation and sources;
// none of these tools was run for these samples.

import Foundation
import SideChannel
import Testing
@testable import ToolKit

@Suite("Which tool a command line starts")
struct CommandLineTests {
    /// (command line, tool id, label)
    static let samples: [(String, String, String)] = [
        // Agents.
        ("claude", "claude-code", "Claude Code"),
        ("claude --continue", "claude-code", "Claude Code"),
        ("claude -p 'fix the tests' --model opus", "claude-code", "Claude Code"),
        ("npx -y @anthropic-ai/claude-code", "claude-code", "Claude Code"),
        ("~/.local/bin/claude --resume", "claude-code", "Claude Code"),
        ("codex", "codex", "Codex"),
        ("codex exec 'add a test'", "codex", "Codex"),
        ("npx @openai/codex", "codex", "Codex"),
        ("opencode", "opencode", "OpenCode"),
        ("opencode run 'explain this'", "opencode", "OpenCode"),
        ("cursor-agent", "cursor-agent", "Cursor Agent"),
        ("cursor-agent -p 'refactor'", "cursor-agent", "Cursor Agent"),
        ("gemini", "gemini-cli", "Gemini CLI"),
        ("npx https://github.com/google-gemini/gemini-cli", "gemini-cli", "Gemini CLI"),
        ("npx @google/gemini-cli", "gemini-cli", "Gemini CLI"),
        ("aider --model sonnet", "aider", "Aider"),
        ("python -m aider", "aider", "Aider"),
        ("copilot", "copilot", "Copilot CLI"),
        ("gh copilot suggest 'list files'", "copilot", "Copilot CLI"),
        ("amp", "amp", "Amp"),
        ("crush", "crush", "Crush"),
        // Package managers and runners.
        ("npm test", "npm", "npm test"),
        ("npm t", "npm", "npm test"),
        ("npm run build", "npm", "npm build"),
        ("npm run test:unit -- --watch", "npm", "npm test:unit"),
        ("npm i", "npm", "npm install"),
        ("npm ci", "npm", "npm ci"),
        ("pnpm test", "pnpm", "pnpm test"),
        ("pnpm --filter web dev", "pnpm", "pnpm dev"),
        ("pnpm -r build", "pnpm", "pnpm build"),
        ("pnpm install --frozen-lockfile", "pnpm", "pnpm install"),
        ("yarn", "yarn", "yarn install"),
        ("yarn workspace api start", "yarn", "yarn workspace"),
        ("bun run dev", "bun", "bun dev"),
        ("bun test", "bun", "bun test"),
        ("deno task dev", "deno", "deno dev"),
        ("deno test -A", "deno", "deno test"),
        ("make", "make", "make"),
        ("make -j8 all", "make", "make all"),
        ("make -C build install PREFIX=/usr/local", "make", "make install"),
        ("cargo test", "cargo", "cargo test"),
        ("cargo +nightly t -p core", "cargo", "cargo test"),
        ("cargo build --release", "cargo", "cargo build"),
        ("go test ./...", "go", "go test"),
        ("go run ./cmd/server", "go", "go run"),
        ("swift build -c release", "swift", "swift build"),
        ("swift test --filter ToolKitTests", "swift", "swift test"),
        ("./gradlew assembleDebug", "gradle", "gradle assembleDebug"),
        ("./gradlew :app:testDebugUnitTest", "gradle", "gradle :app:testDebugUnitTest"),
        ("pytest -x tests/test_api.py", "pytest", "pytest"),
        ("python3 -m pytest -q", "pytest", "pytest"),
        ("uv run pytest", "pytest", "pytest"),
        ("npx vitest run", "vitest", "vitest"),
        ("pnpm exec vitest", "vitest", "vitest"),
        ("pnpm dlx jest --ci", "jest", "jest"),
        ("node node_modules/.bin/jest", "jest", "jest"),
        // Containers and clusters.
        ("docker ps", "docker", "docker ps"),
        ("docker run --rm -it ubuntu bash", "docker", "docker run"),
        ("docker --context colima build -t web .", "docker", "docker build"),
        ("docker compose up -d", "docker-compose", "docker compose up"),
        ("docker compose -f dev.yml logs -f api", "docker-compose", "docker compose logs"),
        ("docker-compose up", "docker-compose", "docker compose up"),
        ("podman run alpine", "podman", "podman run"),
        ("podman compose up", "podman", "podman compose up"),
        ("kubectl get pods -n web", "kubectl", "kubectl get"),
        ("kubectl --context prod-eu logs -f deploy/api", "kubectl", "kubectl logs · prod-eu"),
        ("kubectl --context=staging apply -f k8s/", "kubectl", "kubectl apply · staging"),
        ("helm upgrade --install web ./chart --kube-context prod", "helm", "helm upgrade · prod"),
        ("k9s", "k9s", "k9s"),
        ("k9s --context dev", "k9s", "k9s · dev"),
        ("terraform plan", "terraform", "terraform plan"),
        ("terraform -chdir=infra apply", "terraform", "terraform apply"),
        // Git, remote shells, editors.
        ("git status", "git", "git status"),
        ("git -C ~/src/web rebase -i main", "git", "git rebase"),
        ("git --no-pager log --oneline", "git", "git log"),
        ("lazygit", "lazygit", "lazygit"),
        ("ssh build-01", "ssh", "ssh · build-01"),
        ("ssh -p 2222 -i ~/.ssh/id_ed25519 deploy@app.example.com", "ssh", "ssh · app.example.com"),
        ("ssh -J bastion admin@10.0.0.4 uptime", "ssh", "ssh · 10.0.0.4"),
        ("ssh ssh://me@host.lan:2200", "ssh", "ssh · host.lan"),
        ("mosh --ssh='ssh -p 2222' me@devbox", "mosh", "mosh · devbox"),
        ("vim README.md", "vim", "vim · README.md"),
        ("nvim +42 Sources/ToolKit/Tool.swift", "nvim", "nvim · Tool.swift"),
        ("hx .", "helix", "helix · ."),
        ("nano /etc/hosts", "nano", "nano · hosts"),
        ("less +F /var/log/system.log", "less", "less · system.log"),
        ("man ssh_config", "less", "man ssh_config"),
        // Other programs of a kind keep their own name; the catalog gives only the mark.
        ("man git", "less", "man git"),
        ("man 5 ssh_config", "less", "man ssh_config"),
        ("bat Sources/x.swift", "less", "bat · x.swift"),
        ("more log.txt", "less", "more · log.txt"),
        ("vi README.md", "vim", "vi · README.md"),
        ("oc get pods", "kubectl", "oc get"),
        ("tofu plan", "terraform", "tofu plan"),
        ("autossh -M 0 build-01", "ssh", "autossh · build-01"),
        ("htop", "htop", "htop"),
        ("btop", "btop", "btop"),
        ("btm", "btop", "btm"),
        // What leads to the program does not count.
        ("cd web && pnpm test", "pnpm", "pnpm test"),
        ("FOO=1 BAR=2 pnpm build", "pnpm", "pnpm build"),
        ("sudo -u builder make install", "make", "make install"),
        ("env -i PATH=/usr/bin git status", "git", "git status"),
        ("time cargo build", "cargo", "cargo build"),
        ("caffeinate -dims claude", "claude-code", "Claude Code"),
        ("nohup docker compose up &", "docker-compose", "docker compose up"),
        ("(cd api; go test ./...)", "go", "go test"),
        ("pytest 2>&1 | tee test.log", "pytest", "pytest"),
    ]

    @Test(arguments: samples)
    func knows(_ sample: (String, String, String)) {
        let match = ToolRecognizer.match(commandLine: sample.0)
        #expect(match?.tool.id == sample.1, "\(sample.0)")
        #expect(match?.label == sample.2, "\(sample.0)")
    }

    @Test func unknownCommandsAreNobody() {
        for line in ["ls -la", "cat x | grep y", "echo hi", "cd ~", "./script.sh", "python3 app.py", "node server.js", "", "   ", "FOO=1", "sudo"] {
            #expect(ToolRecognizer.match(commandLine: line) == nil, "\(line)")
        }
    }

    @Test func testRunsWearTheFlask() {
        for line in ["npm test", "pnpm test:unit", "cargo test", "go test ./...", "swift test", "pytest", "npx vitest", "yarn jest", "bun test", "make test", "./gradlew test"] {
            let match = ToolRecognizer.match(commandLine: line)
            #expect(match?.isTestRun == true, "\(line)")
            #expect(match?.mark == .tests, "\(line)")
        }
        for line in ["npm run build", "cargo build", "make", "go run .", "pnpm dev"] {
            #expect(ToolRecognizer.match(commandLine: line)?.isTestRun == false, "\(line)")
            #expect(ToolRecognizer.match(commandLine: line)?.mark == .package, "\(line)")
        }
    }

    @Test func kubeconfigIsNeverTheContext() {
        // Only a context named on the command line; a kubeconfig path is not read and not shown.
        let match = ToolRecognizer.match(commandLine: "kubectl --kubeconfig ~/.kube/prod.yaml get nodes")
        #expect(match?.task == "get")
        #expect(match?.target == nil)
    }

    @Test func marksFallBackToTheFamily() {
        for tool in ToolCatalog.all {
            #expect(tool.mark == (tool.ownMark ?? tool.family.mark))
        }
        #expect(ToolCatalog.tool(id: "aider")?.mark == .agent)
        #expect(ToolCatalog.tool(id: "docker")?.mark == .container)
        #expect(ToolCatalog.tool(id: "less")?.mark == .page)
        #expect(ToolCatalog.tool(id: "git")?.mark == .branch)
        #expect(ToolCatalog.tool(id: "ssh")?.mark == .remote)
        #expect(ToolCatalog.tool(id: "kubectl")?.mark == .cluster)
    }

    @Test func catalogIsConsistent() {
        #expect(Set(ToolCatalog.all.map(\.id)).count == ToolCatalog.all.count)
        let programs = ToolCatalog.all.flatMap(\.programs)
        #expect(Set(programs).count == programs.count, "a program name belongs to one tool")
        // Every family has at least one tool, every mark is used by a family or a tool.
        for family in ToolFamily.allCases { #expect(ToolCatalog.all.contains { $0.family == family }) }
        let used = Set(ToolCatalog.all.map(\.mark) + ToolFamily.allCases.map(\.mark) + [.tests])
        #expect(used == Set(ToolMark.allCases))
    }
}

@Suite("Which tool has the terminal")
struct ProcessTests {
    /// (kernel name, first arguments, tool id)
    static let samples: [(String, [String], String)] = [
        // Claude Code's program file is named after its version; its first argument says "claude".
        ("2.1.4", ["claude", "--continue"], "claude-code"),
        ("claude", ["/Users/me/.local/bin/claude"], "claude-code"),
        ("node", ["node", "/opt/homebrew/lib/node_modules/@anthropic-ai/claude-code/cli.js"], "claude-code"),
        ("node", ["node", "/opt/homebrew/lib/node_modules/@openai/codex/bin/codex.js"], "codex"),
        ("codex-aarch64-apple-darwin", ["codex-aarch64-apple-darwin"], "codex"),
        ("node", ["node", "/opt/homebrew/bin/gemini"], "gemini-cli"),
        ("node", ["node", "/Users/me/.local/share/cursor-agent/versions/2026.12.01/index.js"], "cursor-agent"),
        ("opencode", ["opencode"], "opencode"),
        ("Python", ["/opt/homebrew/opt/python@3.13/bin/python3.13", "/Users/me/.local/bin/aider"], "aider"),
        ("node", ["node", "/usr/local/bin/copilot"], "copilot"),
        ("node", ["node", "/Users/me/web/node_modules/.bin/vitest"], "vitest"),
        ("node", ["node", "/Users/me/web/node_modules/jest/bin/jest.js"], "jest"),
        ("nvim", ["nvim", "README.md"], "nvim"),
        ("htop", ["htop"], "htop"),
        ("ssh", ["ssh", "build-01"], "ssh"),
        ("kubectl", ["kubectl", "get"], "kubectl"),
    ]

    @Test(arguments: samples)
    func knows(_ sample: (String, [String], String)) {
        let match = ToolRecognizer.match(process: ForegroundProcess(name: sample.0, arguments: sample.1))
        #expect(match?.tool.id == sample.2, "\(sample)")
    }

    @Test func otherProgramsKeepTheirNames() {
        #expect(ToolRecognizer.match(process: ForegroundProcess(name: "btm", arguments: ["btm"]))?.label == "btm")
        #expect(ToolRecognizer.match(process: ForegroundProcess(name: "btop", arguments: ["btop"]))?.label == "btop")
        #expect(ToolRecognizer.match(process: ForegroundProcess(name: "node", arguments: ["node", "/w/node_modules/.bin/vitest"]))?.label == "vitest")
    }

    @Test func onlyTwoArgumentsAreKept() {
        #expect(ForegroundProcess(name: "node", arguments: ["node", "a.js", "--token", "secret"]).arguments == ["node", "a.js"])
    }

    @Test func shellsAreNobody() {
        for name in ["zsh", "-zsh", "bash", "login", "fish"] { #expect(ForegroundProcess(name: name).isShell) }
        #expect(ToolRecognizer.match(process: ForegroundProcess(name: "node", arguments: ["node", "server.js"])) == nil)
        #expect(ToolRecognizer.match(process: ForegroundProcess(name: "python3", arguments: ["python3", "app.py"])) == nil)
    }

    @Test func probeReadsOurOwnProcess() {
        // The probe on a real pid: this test process is not a shell and has a name.
        let me = ForegroundProbe.read(pid: getpid())
        #expect(me?.name.isEmpty == false)
        #expect((me?.arguments.count ?? 0) <= 2)
        #expect(ForegroundProbe.read(terminal: -1) == nil)
        // The kernel's short name is there for every process, also one of another user (pid 1 is launchd, root's).
        #expect(ForegroundProbe.command(of: getpid()).map { me?.name.hasPrefix($0) == true || $0.hasPrefix(me?.name ?? "-") } == true)
        #expect(ForegroundProbe.command(of: 1) == "launchd")
        #expect(ForegroundProbe.read(pid: 1)?.name == "launchd")
    }
}

@Suite("Agents by their titles")
struct TitleTests {
    /// (title an agent sets, tool id or nil, topic or nil, sign)
    static let samples: [(String, String?, String?, ToolSense.Sign?)] = [
        ("✳ Claude Code", "claude-code", nil, .ready),
        ("✳ Fix the login form", "claude-code", "Fix the login form", .ready),
        ("✶ Fix the login form", nil, "Fix the login form", .working),
        ("⠋ Fix the login form", nil, "Fix the login form", .working),
        ("Gemini - web", "gemini-cli", nil, nil),
        ("✋  Action Required (web)", nil, "Action Required (web)", .waiting),
        ("◇  Ready (web)", nil, "Ready (web)", .ready),
        ("OC | Refactor the parser", "opencode", "Refactor the parser", nil),
        ("opencode: web", "opencode", "web", nil),
        // A word that only begins like an agent's name is somebody else's title.
        ("opencode-site: ~/src", nil, "opencode-site: ~/src", nil),
        ("aider-notes", nil, "aider-notes", nil),
        ("Codex.app", nil, "Codex.app", nil),
        ("vim README.md", nil, "vim README.md", nil),
        ("user@host: ~", nil, "user@host: ~", nil),
    ]

    @Test(arguments: samples)
    func reads(_ sample: (String, String?, String?, ToolSense.Sign?)) {
        #expect(ToolRecognizer.agent(title: sample.0)?.id == sample.1, "\(sample.0)")
        let tool = ToolCatalog.tool(id: sample.1 ?? "claude-code")!
        #expect(ToolSense.topic(of: sample.0, tool: tool) == sample.2, "\(sample.0)")
        #expect(ToolSense.sign(sample.0) == sample.3, "\(sample.0)")
    }
}
