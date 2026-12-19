// Numbers for the gauges and the card: made up, or measured from processes this demo starts.
//
//   scene N idle|busy|heavy|split|gpu|sudo|many|off   what tab N uses (made up, moving once a second)
//   hold on|off                                       stops the made-up numbers
//   real N [SHELL COMMAND]                            measures a shell that runs the command, for tab N; `real off` ends it
//   card N|off                                        opens the card of tab N as the menu does
import AppKit
import PanelKit
import ResourceKit

@MainActor
final class DemoLoad {
    struct Scene {
        var opened: Double
        var command: (String, Double)?
        var panes: [TabResources.Pane] = []
        var cpu: (Double) -> Double
        var memory: Double // MB
        var gpu: Double?
        var processes: [(String, Double, Double)] // name, share of the tab's CPU, MB
        var count: Int
        var unreadable = 0
        var isHeavy = false
    }

    unowned let chrome: ChromeView
    var title: (String) -> String
    var scenes: [String: Scene] = [:]
    var holds = false
    private var clock = 1000.0
    private var timer: Timer?
    private let sampler = ResourceSampler()
    private var real: [String: (Process, Date, String)] = [:]
    private var measured: [String: TabUse] = [:]

    init(chrome: ChromeView, title: @escaping (String) -> String) {
        self.chrome = chrome
        self.title = title
        chrome.resources = { [weak self] in self?.numbers($0) }
        chrome.onResourceCard = { [weak self] id in
            log("onResourceCard \(id ?? "-")")
            guard let self, !self.real.isEmpty else { return }
            self.sampler.setPace(id == nil ? .icons : .card)
        }
        sampler.onSample = { [weak self] uses in
            guard let self else { return }
            self.measured = uses
            for (id, use) in uses {
                log("real \(id): cpu \(use.total.cpu.map { String(format: "%.2f", $0) } ?? "-") memory \(use.total.memory >> 20) MB gpu \(use.total.gpu.map { String(format: "%.2f", $0) } ?? "-") processes \(use.total.processes) top \(use.total.top.map(\.name))")
            }
            self.push()
        }
    }

    static func make(_ name: String) -> Scene? {
        func wave(_ a: Double, _ b: Double, _ t: Double) -> Double { max(0, a + b * (sin(t / 4.1) * 0.6 + sin(t / 1.7) * 0.4)) }
        switch name {
        case "idle": return Scene(opened: 760, cpu: { _ in 0.0004 }, memory: 9, processes: [("zsh", 1, 9)], count: 1)
        case "busy": return Scene(opened: 11_540, command: ("pnpm test --watch", 252), cpu: { wave(0.42, 0.24, $0) }, memory: 1843,
                                  processes: [("node · vitest", 0.71, 1120), ("esbuild", 0.19, 96), ("node · tsc", 0.08, 412)], count: 14)
        case "heavy": return Scene(opened: 3_900, command: ("cargo build --release", 96), cpu: { wave(5.2, 1.6, $0) }, memory: 6310,
                                   processes: [("rustc", 0.52, 2210), ("rustc", 0.31, 1480), ("ld", 0.12, 890)], count: 23, isHeavy: true)
        case "gpu": return Scene(opened: 1_500, command: ("./olcum --metal", 41), cpu: { wave(0.31, 0.1, $0) }, memory: 640, gpu: 0.38,
                                 processes: [("olcum", 0.97, 610), ("zsh", 0.01, 8)], count: 2)
        case "sudo": return Scene(opened: 420, command: ("sudo make install", 12), cpu: { _ in 0.02 }, memory: 14, processes: [("zsh", 1, 9), ("make", 0, 5)], count: 2, unreadable: 1)
        case "split", "many":
            let half: [TabResources.Pane] = [.init("pnpm dev", frame: CGRect(x: 0, y: 0, width: 0.5, height: 1)), .init("ajan · para-birimi", frame: CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)),
                                             .init("katalog", frame: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5))]
            let many = (0 ..< 8).map { TabResources.Pane("bölme \($0 + 1)", frame: CGRect(x: Double($0 % 4) / 4, y: $0 < 4 ? 0 : 0.5, width: 0.25, height: 0.5)) }
            return Scene(opened: 15_200, panes: name == "split" ? half : many, cpu: { wave(0.62, 0.2, $0) }, memory: 2370,
                         processes: [("node · vite", 0.55, 910), ("claude", 0.36, 690), ("esbuild", 0.06, 88)], count: 19)
        default: return nil
        }
    }

    func set(_ id: String, _ name: String) {
        scenes[id] = Self.make(name)
        clock += 1
        push()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.holds else { return }
                self.clock += 1
                self.push()
            }
        }
    }

    private func push() {
        var loads = scenes.keys.reduce(into: [String: TabLoad]()) { $0[$1] = numbers($1).map { TabLoad($0.use) } }
        for (id, use) in measured where real[id] != nil { loads[id] = TabLoad(use) }
        chrome.tabStrip.show(loads: loads)
        chrome.resourcesChanged()
    }

    private func numbers(_ id: String) -> TabResources? {
        if let (_, since, command) = real[id] {
            guard let use = measured[id] else { return nil }
            let open = Date().timeIntervalSince(since)
            return TabResources(title: title(id), openSeconds: open, command: .init(command, seconds: open), use: use)
        }
        guard let s = scenes[id] else { return nil }
        let t = clock
        func bytes(_ mb: Double) -> UInt64 { UInt64(max(0, mb) * 1_048_576) }
        func use(_ cpu: Double, _ memory: Double) -> ResourceUse {
            ResourceUse(cpu: cpu, gpu: s.gpu.map { $0 + 0.04 * sin(t / 3) } ?? 0, memory: bytes(memory + min(14, memory * 0.02) * sin(t / 9)), processes: s.count, unreadable: s.unreadable,
                        top: s.processes.enumerated().map { ProcessUse(pid: pid_t($0.offset + 1), name: $0.element.0, cpu: cpu * $0.element.1, memory: bytes($0.element.2)) })
        }
        let shares = s.panes.indices.map { [0.55, 0.36, 0.0, 0.03, 0.02, 0.02, 0.01, 0.01][$0] }
        let history = (0 ... 62).map { i in LoadPoint(time: t - Double(62 - i), seconds: 1, cpu: s.cpu(t - Double(62 - i))) }
        return TabResources(title: title(id), openSeconds: s.opened + t - 1000, command: s.command.map { .init($0.0, seconds: $0.1 + t - 1000) }, panes: s.panes,
                            use: TabUse(total: use(s.cpu(t), s.memory), panes: shares.map { use(s.cpu(t) * $0, 18 + s.memory * $0) }, history: history, time: t, isHeavy: s.isHeavy))
    }

    func measure(_ id: String, _ command: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = ["-fc", command]
        do { try p.run() } catch { return log("real: \(error)") }
        real[id] = (p, Date(), command)
        log("real \(id): pid \(p.processIdentifier)")
        sampler.watch(real.map { TabRoots(id: $0.key, panes: [PaneRoot(id: $0.key, pid: $0.value.0.processIdentifier)]) })
        sampler.setPace(chrome.isResourceCardOpen ? .card : .icons)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        sampler.setPace(.off)
        for (process, _, _) in real.values where process.isRunning {
            let children = SystemSource().table().filter { $0.parent == process.processIdentifier }.map(\.pid)
            for pid in children + [process.processIdentifier] { kill(pid, SIGTERM) }
        }
        real = [:]
    }
}
