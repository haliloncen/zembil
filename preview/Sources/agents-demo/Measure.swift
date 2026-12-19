import AgentKit
import Foundation

/// `agents-demo measure [INDEX]`: the first scan of this Mac's real files, then a second one from the index. Prints
/// counts and times only: no folder names, no model names, no text.
@MainActor
enum Measure {
    static func run(index: URL?) {
        let done = DispatchSemaphore(value: 0)
        let clock = ContinuousClock(), start = clock.now
        print("footprint at start: \(Footprint.mb) MB")
        let monitor = AgentMonitor(options: .init(indexURL: index))
        monitor.onLog = { print("[\(String(format: "%.2f", (clock.now - start) / .seconds(1))) s] \($0)") }
        var reported = 0
        monitor.onSnapshot = { snapshot in
            reported += 1
            if snapshot.progress.isFinished { done.signal() }
        }
        monitor.setActive(true)
        // The snapshots come on the main queue.
        while done.wait(timeout: .now()) == .timedOut { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        let finished = (clock.now - start) / .seconds(1)
        let wait = DispatchSemaphore(value: 0)
        monitor.current { snapshot in
            describe(snapshot)
            wait.signal()
        }
        wait.wait()
        print("first scan: \(String(format: "%.2f", finished)) s, \(reported) snapshots on the way")
        print("footprint after the first scan: \(Footprint.mb) MB")
        monitor.setActive(false)
        Thread.sleep(forTimeInterval: 0.5)
        print("footprint when hidden: \(Footprint.mb) MB, peak \(Footprint.peakMB) MB")
        if let pause = ProcessInfo.processInfo.environment["AGENTS_MEASURE_PAUSE"].flatMap(Double.init) {
            print("pausing \(pause) s, pid \(getpid())")
            fflush(stdout)
            Thread.sleep(forTimeInterval: pause)
        }
        if let index {
            let again = AgentMonitor(options: .init(indexURL: index))
            again.onLog = { print("[again] \($0)") }
            let second = clock.now
            let ready = DispatchSemaphore(value: 0)
            again.onSnapshot = { if $0.progress.isFinished { ready.signal() } }
            again.setActive(true)
            while ready.wait(timeout: .now()) == .timedOut { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
            print("from the index: \(String(format: "%.2f", (clock.now - second) / .seconds(1))) s")
            again.setActive(false)
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    nonisolated static func describe(_ s: AgentSnapshot) {
        print("agents: " + s.agents.map { "\($0.kind.rawValue) sessions=\($0.sessions) running=\($0.running)" }.joined(separator: ", "))
        print("sessions: total=\(s.sessionsTotal) today=\(s.sessionsToday) running=\(s.running.count)")
        print("tokens today: total=\(s.today.total) in=\(s.today.input) out=\(s.today.output) cacheRead=\(s.today.cacheRead) cacheWrite=\(s.today.cacheWrite) messages=\(s.today.messages)")
        print("tokens \(s.days.count) days: total=\(s.window.total) messages=\(s.window.messages) cache hit=\(s.window.cacheHitRatio.map { String(format: "%.3f", $0) } ?? "-")")
        print("tokens all time: total=\(s.allTime.total) sessions=\(s.sessionsTotal) active h=\(String(format: "%.1f", s.activeAllTime / 3600))")
        for (kind, tool) in s.tools.sorted(by: { $0.key < $1.key }) {
            let t = tool.allTime
            print("  \(kind.rawValue) all time: total=\(t.total) in=\(t.input) out=\(t.output) cacheRead=\(t.cacheRead) cacheWrite=\(t.cacheWrite) messages=\(t.messages) sessions=\(tool.sessionsTotal); \(tool.days.count) days: total=\(tool.window.total); today: total=\(tool.today.total)")
        }
        print("days with use: \(s.days.filter { $0.tokens.total > 0 }.count) of \(s.days.count); models: \(s.models.count) (priced \(s.models.filter { $0.cost != nil }.count)); projects: \(s.projects.count)")
        print(String(format: "estimate today $%.2f, %d days $%.2f, all time $%.2f, unpriced tokens %lld", s.costToday.dollars, s.days.count, s.costWindow.dollars, s.costAllTime.dollars, s.costAllTime.unpricedTokens))
        print("longest sessions (active h / span h): " + s.longest.map { String(format: "%.1f/%.1f", $0.activeSeconds / 3600, $0.seconds / 3600) }.joined(separator: ", "))
        print("progress: files \(s.progress.filesDone)/\(s.progress.filesTotal) bytes \(s.progress.bytesRead >> 20) MB in \(String(format: "%.2f", s.progress.seconds)) s")
    }
}

/// The process's physical footprint, as Activity Monitor shows it.
enum Footprint {
    static var mb: Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return result == KERN_SUCCESS ? Int(info.phys_footprint >> 20) : -1
    }

    static var peakMB: Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return result == KERN_SUCCESS ? Int(info.ledger_phys_footprint_peak >> 20) : -1
    }
}
