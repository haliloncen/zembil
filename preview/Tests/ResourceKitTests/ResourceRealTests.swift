import Darwin
import Foundation
import Metal
import PtyKit
@testable import ResourceKit
import Testing

/// Against this Mac: shells of our own on our own terminals, and the numbers of other tools.
@Suite(.serialized) struct ResourceRealTests {
    /// A shell without the user's files that runs one script.
    private func shell(_ script: String) throws -> PTYProcess {
        let launch = ShellLaunch(executable: "/bin/zsh", arguments: ["/bin/zsh", "-fc", script], environment: ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin"], workingDirectory: "/tmp")
        let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 80, rows: 24))
        pty.start()
        return pty
    }

    private func tabs(_ pty: PTYProcess) -> [TabRoots] { [TabRoots(id: "t", panes: [PaneRoot(id: "p", pid: pty.pid)])] }

    @Test func theTableHasUsAndOurParent() throws {
        let source = SystemSource()
        let table = source.table(), me = try #require(table.first { $0.pid == getpid() })
        #expect(me.parent == getppid())
        #expect(abs(Double(me.started) - Double(source.wallTime())) < 3600e6)
        #expect(table.contains { $0.pid == 1 })
    }

    @Test func ourOwnTimeInNanoseconds() throws {
        let source = SystemSource()
        let before = try #require(source.cost(of: getpid())), start = source.uptime()
        var x = 0.0
        while source.uptime() - start < 200_000_000 { x += sin(x) + 1 }
        let after = try #require(source.cost(of: getpid())), spent = Double(after.cpu - before.cpu) / 1e6
        #expect(spent > 150 && spent < 2000, "\(spent) ms, \(x)") // other tests run beside this one
    }

    @Test func aBusyShellWithAJobThatLeftItsSession() async throws {
        // One full core, plus a child in a session and group of its own.
        let pty = try shell("perl -e 'use POSIX; POSIX::setsid(); sleep 20' & while :; do :; done")
        defer { pty.hangUp() }
        let tracker = ResourceTracker()
        try await Task.sleep(for: .milliseconds(400))
        _ = tracker.sample(tabs(pty))
        try await Task.sleep(for: .seconds(1))
        let use = try #require(tracker.sample(tabs(pty))["t"])
        let cpu = try #require(use.total.cpu)
        #expect(cpu > 0.5 && cpu < 1.1, "\(cpu)")
        #expect(use.total.processes == 2, "\(use.total.top)")
        #expect(use.total.top.first?.name == "zsh")
        #expect(use.total.top.contains { $0.name.hasPrefix("perl") })
        for process in use.total.top { kill(process.pid, SIGKILL) }
    }

    /// A shell that starts one short program after the other keeps one core busy, most of it in programs that live a few
    /// milliseconds and are never seen by a look. Their time arrives with the shell, which waited for them.
    @Test func shortLivedChildrenAreCounted() async throws {
        let pty = try shell("while :; do /bin/echo x > /dev/null; done")
        defer { pty.hangUp() }
        let tracker = ResourceTracker(), source = SystemSource()
        try await Task.sleep(for: .milliseconds(300))
        func spent() throws -> Double { let c = try #require(source.cost(of: pty.pid)); return Double(c.cpu + c.children) / 1e9 }
        let before = try spent(), start = source.uptime()
        _ = tracker.sample(tabs(pty))
        try await Task.sleep(for: .seconds(1.5))
        let use = try #require(tracker.sample(tabs(pty))["t"]), cpu = try #require(use.total.cpu)
        let reference = (try spent() - before) / (Double(source.uptime() - start) / 1e9)
        print("a shell of short programs: \(cpu) cores; the shell and what it waited for: \(reference)")
        #expect(cpu > 0.4 && abs(cpu - reference) < reference * 0.15, "\(cpu) \(reference)")
    }

    @Test func memoryIsTheFootprintOtherToolsShow() async throws {
        let pty = try shell("perl -e '$x = \"a\" x 200_000_000; sleep 20'")
        defer { pty.hangUp() }
        try await Task.sleep(for: .milliseconds(900))
        let use = try #require(ResourceTracker().sample(tabs(pty))["t"]), perl = try #require(use.total.top.first)
        let tool = Process(), pipe = Pipe()
        tool.executableURL = URL(fileURLWithPath: "/usr/bin/footprint")
        tool.arguments = ["-f", "bytes", String(perl.pid)]
        tool.standardOutput = pipe
        tool.standardError = FileHandle.nullDevice
        try tool.run()
        let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        tool.waitUntilExit()
        kill(perl.pid, SIGKILL)
        let shown = try #require(text.firstMatch(of: /Footprint: (\d+)/).flatMap { Double($0.1) })
        print("footprint(1): \(Int(shown)) bytes, ours: \(perl.memory) bytes")
        #expect(abs(shown - Double(perl.memory)) < shown * 0.01)
    }

    /// Needs the GPU for two seconds, so only on request: ZEMBIL_GPU_CHECK=1 swift test --filter gpuTime
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZEMBIL_GPU_CHECK"] != nil), arguments: [2000, 8000, 24000])
    func gpuTimeAgainstMetalsOwnClock(rounds: Int) throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        let library = try device.makeLibrary(source: """
        kernel void burn(device float *out [[buffer(0)]], uint i [[thread_position_in_grid]]) {
            float x = float(i);
            for (int n = 0; n < \(rounds); n++) x = metal::sin(x) + 1.0f;
            out[i] = x;
        }
        """, options: nil)
        let pipeline = try device.makeComputePipelineState(function: try #require(library.makeFunction(name: "burn")))
        let buffer = try #require(device.makeBuffer(length: 4 * 65536))
        var ledger = GPULedger()
        let source = SystemSource(), start = source.uptime()
        _ = ledger.advance(source.gpuClients())
        var own = 0.0
        while source.uptime() - start < 2_000_000_000 {
            let commands = try #require(queue.makeCommandBuffer()), encoder = try #require(commands.makeComputeCommandEncoder())
            encoder.setComputePipelineState(pipeline)
            encoder.setBuffer(buffer, offset: 0, index: 0)
            encoder.dispatchThreads(MTLSize(width: 65536, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 64, height: 1, depth: 1))
            encoder.endEncoding()
            commands.commit()
            commands.waitUntilCompleted()
            own += commands.gpuEndTime - commands.gpuStartTime
            usleep(8000)
        }
        let spent = try #require(ledger.advance(source.gpuClients())?[getpid()]), seconds = Double(source.uptime() - start) / 1e9
        let share = Double(spent) / 1e9 / seconds, expected = own / seconds
        print("rounds \(rounds): GPU share from the registry: \(share), from the command buffers: \(expected)")
        #expect(abs(share - expected) < 0.05)
    }
}
