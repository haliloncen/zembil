import Darwin
import Foundation
import Metal
import PtyKit
@testable import ResourceKit
import Testing
import TestWaits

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

    /// Mach ticks turned into ns: against the process's own clock, read before and after, so that nothing else on the Mac
    /// and no other test beside this one matters.
    @Test func ourOwnTimeInNanoseconds() throws {
        func used() -> Double { Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)) / 1e6 }
        let source = SystemSource()
        let c0 = used(), before = try #require(source.cost(of: getpid())), c1 = used()
        var x = 0.0
        while used() - c1 < 200 { x += sin(x) + 1 }
        let c2 = used(), after = try #require(source.cost(of: getpid())), c3 = used()
        let spent = Double(after.cpu - before.cpu) / 1e6
        #expect(spent >= c2 - c1 - 10 && spent <= c3 - c0 + 10, "\(spent) ms, \(c2 - c1) to \(c3 - c0), \(x)")
    }

    /// The share the tracker shows for `pty`'s tab over about `seconds`, and the least and the most the kernel's own numbers
    /// allow: they are read right before and after each look, so a slow machine only widens the bounds.
    private func share(of pty: PTYProcess, over seconds: Double) async throws -> (use: ResourceUse, cpu: Double, least: Double, most: Double, own: Double, children: Double) {
        let tracker = ResourceTracker(), source = SystemSource()
        func read() throws -> (cost: ProcessCost, spent: Double, time: Double) {
            let time = Double(source.uptime()) / 1e9, cost = try #require(source.cost(of: pty.pid))
            return (cost, Double(cost.cpu + cost.children) / 1e9, time)
        }
        let a = try read()
        _ = tracker.sample(tabs(pty))
        let b = try read(), started = Double(source.uptime()) / 1e9
        try await Task.sleep(for: .seconds(seconds))
        let c = try read()
        let use = try #require(tracker.sample(tabs(pty))["t"]).total, ended = Double(source.uptime()) / 1e9
        let d = try read()
        // Twelve seconds or more between two looks (`ResourceTracker.freshSeconds`) are a time nobody looked, without a share.
        if use.cpu == nil, ended - a.time > ResourceTracker.freshSeconds { return try await share(of: pty, over: seconds) }
        return (use, try #require(use.cpu), (c.spent - b.spent) / (ended - a.time), (d.spent - a.spent) / (c.time - started),
                Double(d.cost.cpu - a.cost.cpu), Double(d.cost.children - a.cost.children))
    }

    @Test func aBusyShellWithAJobThatLeftItsSession() async throws {
        // A loop, plus a child in a session and group of its own.
        let pty = try shell("perl -e 'use POSIX; POSIX::setsid(); sleep 60' & while :; do :; done")
        defer { pty.hangUp() }
        let source = SystemSource()
        var child: pid_t?
        await until {
            child = source.table().first { $0.parent == pty.pid && getsid($0.pid) == $0.pid }?.pid
            return child != nil
        }
        let perl = try #require(child, "perl never left the session")
        defer { kill(perl, SIGKILL) }
        let seen = try await share(of: pty, over: 1)
        #expect(seen.cpu >= seen.least - 0.02 && seen.cpu <= seen.most + 0.02, "\(seen)")
        #expect(seen.use.processes == 2, "\(seen.use.top)")
        #expect(seen.use.top.first?.name == "zsh")
        #expect(seen.use.top.contains { $0.pid == perl && $0.name.hasPrefix("perl") })
    }

    /// A shell that starts one short program after the other: most of its time goes into programs that live a few
    /// milliseconds and are never seen by a look. Their time arrives with the shell, which waited for them.
    @Test func shortLivedChildrenAreCounted() async throws {
        let pty = try shell("while :; do /bin/echo x > /dev/null; done")
        defer { pty.hangUp() }
        let source = SystemSource()
        await until { (source.cost(of: pty.pid)?.children ?? 0) > 0 }
        let seen = try await share(of: pty, over: 1.5)
        #expect(seen.children > seen.own, "\(seen)") // else the next line would hold without them
        // The program that runs during a look is counted a moment before or after the shell has its time.
        #expect(seen.cpu >= seen.least - 0.05 && seen.cpu <= seen.most + 0.05, "\(seen)")
    }

    @Test func memoryIsTheFootprintOtherToolsShow() async throws {
        let pty = try shell("exec perl -e '$x = \"a\" x 200_000_000; sleep 60'")
        defer {
            kill(pty.pid, SIGKILL)
            pty.hangUp()
        }
        func ours() -> UInt64 { ResourceTracker().sample(tabs(pty))["t"]?.total.memory ?? 0 }
        func theirs() -> Double {
            let tool = Process(), pipe = Pipe()
            tool.executableURL = URL(fileURLWithPath: "/usr/bin/footprint")
            tool.arguments = ["-f", "bytes", String(pty.pid)]
            tool.standardOutput = pipe
            tool.standardError = FileHandle.nullDevice
            guard (try? tool.run()) != nil else { return 0 }
            let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            tool.waitUntilExit()
            return text.firstMatch(of: /Footprint: (\d+)/).flatMap { Double($0.1) } ?? 0
        }
        // The same before and after the other tool looked: perl has filled its memory and both saw the same.
        var before: UInt64 = 0, after: UInt64 = 0, shown = 0.0
        await until {
            before = ours()
            guard before > 200_000_000 else { return false }
            shown = theirs()
            after = ours()
            return before == after
        }
        #expect(before > 200_000_000 && before == after, "\(before) \(after)")
        #expect(abs(shown - Double(after)) < shown * 0.01, "footprint(1): \(shown), ours: \(after)")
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
