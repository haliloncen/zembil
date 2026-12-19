import Foundation
@testable import ResourceKit
import LocaleKit
import Testing

/// A made-up machine: a table, totals and a clock that the test moves.
final class FakeSource: ResourceSource, @unchecked Sendable {
    struct Process { var entry: ProcessEntry; var cost: ProcessCost?; var name: String }
    var processes: [pid_t: Process] = [:]
    var gpu: [GPUClient]?
    var seconds = 1000.0

    func table() -> [ProcessEntry] { processes.values.map(\.entry) }
    func cost(of pid: pid_t) -> ProcessCost? { processes[pid]?.cost }
    func name(of pid: pid_t) -> String { processes[pid]?.name ?? "" }
    func gpuClients() -> [GPUClient]? { gpu }
    func uptime() -> UInt64 { UInt64(seconds * 1e9) }
    func wallTime() -> UInt64 { UInt64(seconds * 1e6) }

    func add(_ pid: pid_t, under parent: pid_t, _ name: String = "x", tty: Int32? = 7, group: pid_t? = nil, foreground: pid_t = 0, cpu: Double? = 0, memory: UInt64 = 1 << 20) {
        processes[pid] = Process(entry: ProcessEntry(pid: pid, parent: parent, started: wallTime(), terminal: tty, group: group ?? pid, foreground: foreground, isForeign: cpu == nil),
                                 cost: cpu.map { ProcessCost(cpu: UInt64($0 * 1e9), footprint: memory) }, name: name)
    }
    func burn(_ pid: pid_t, _ s: Double) { processes[pid]?.cost?.cpu += UInt64(s * 1e9) }
    /// Ends and is waited for by `parent`, which inherits its time even when we may not read it.
    func end(_ pid: pid_t, hidden: Double = 0) {
        guard let p = processes.removeValue(forKey: pid) else { return }
        processes[p.entry.parent]?.cost?.children += (p.cost.map { $0.cpu + $0.children } ?? 0) + UInt64(hidden * 1e9)
        for key in processes.keys where processes[key]?.entry.parent == pid { processes[key]?.entry.parent = 1 }
    }
    /// login(1) as root with a shell below it.
    func shell(_ root: pid_t, tty: Int32 = 7) {
        add(root, under: 50, "login", tty: tty, cpu: nil)
        add(root + 1, under: root, "zsh", tty: tty, memory: 6 << 20)
    }
}

@Suite struct ProcessTreeTests {
    let table = [
        ProcessEntry(pid: 1, parent: 0, started: 1), ProcessEntry(pid: 50, parent: 1, started: 2),
        ProcessEntry(pid: 100, parent: 50, started: 10, terminal: 7), ProcessEntry(pid: 101, parent: 100, started: 11, terminal: 7),
        ProcessEntry(pid: 102, parent: 101, started: 12, terminal: 7), ProcessEntry(pid: 103, parent: 102, started: 13), // its own session
        ProcessEntry(pid: 110, parent: 1, started: 14, terminal: 7), // its parent is gone
        ProcessEntry(pid: 111, parent: 110, started: 15),
        ProcessEntry(pid: 120, parent: 1, started: 16), // left parent and terminal
        ProcessEntry(pid: 200, parent: 50, started: 20, terminal: 8), ProcessEntry(pid: 201, parent: 200, started: 21, terminal: 8),
        ProcessEntry(pid: 300, parent: 1, started: 30, terminal: 9),
    ]
    let roots = [ProcessTree.Root(id: "a", pid: 100, terminal: 7), ProcessTree.Root(id: "b", pid: 200, terminal: 8)]

    @Test func byParentAndByTerminalEachOnce() {
        let owners = ProcessTree.owners(roots: roots, table: table, remembered: [:])
        #expect(Set(owners.filter { $0.value == "a" }.keys) == [100, 101, 102, 103, 110, 111])
        #expect(Set(owners.filter { $0.value == "b" }.keys) == [200, 201])
        #expect(owners[50] == nil && owners[120] == nil && owners[300] == nil)
    }

    @Test func whatLeftBothIsKnownOnlyBySight() {
        let owners = ProcessTree.owners(roots: roots, table: table, remembered: [ProcessKey(pid: 120, started: 16): "a", ProcessKey(pid: 300, started: 4): "a"])
        #expect(owners[120] == "a")
        #expect(owners[300] == nil) // the same number, another process
    }

    @Test func aRootThatIsGoneLeavesWhatItStarted() {
        let owners = ProcessTree.owners(roots: [.init(id: "a", pid: nil, terminal: 7)], table: table, remembered: [:])
        #expect(Set(owners.keys) == [100, 101, 102, 103, 110, 111])
    }

    @Test func aLoopInTheTableEnds() {
        let loop = [ProcessEntry(pid: 5, parent: 6, started: 1), ProcessEntry(pid: 6, parent: 5, started: 1), ProcessEntry(pid: 0, parent: 0, started: 0)]
        #expect(ProcessTree.owners(roots: [.init(id: "a", pid: 5, terminal: nil)], table: loop, remembered: [:]).count == 2)
    }
}

@Suite struct ResourceTrackerTests {
    let source = FakeSource()
    func tracker() -> ResourceTracker { ResourceTracker(source: source, ownPID: 50) }
    func tab(_ panes: (String, pid_t)...) -> [TabRoots] { [TabRoots(id: "t", panes: panes.map { PaneRoot(id: $0.0, pid: $0.1) })] }
    func close(_ a: Double?, _ b: Double, _ slack: Double = 0.001) -> Bool { a.map { abs($0 - b) < slack } ?? false }

    @Test func theFirstLookKnowsMemoryButNoRate() throws {
        source.shell(100)
        source.burn(101, 30)
        let use = try #require(tracker().sample(tab(("a", 100)))["t"])
        #expect(use.total.cpu == nil && use.history.isEmpty)
        #expect(use.total.memory == 6 << 20)
        #expect(use.total.processes == 1)
        #expect(use.total.unreadable == 0) // login belongs to root, and to the launch
        #expect(!use.isHeavy)
    }

    @Test func shareOfACoreAndTheDearest() throws {
        source.shell(100)
        for (pid, name) in [(102, "node"), (103, "esbuild"), (104, "tsc"), (105, "cat")] { source.add(pid_t(pid), under: 101, name) }
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 5
        source.burn(102, 2.5); source.burn(103, 1); source.burn(104, 5)
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(use.total.cpu, 1.7))
        #expect(use.total.top.map(\.name) == ["tsc", "node", "esbuild"])
        #expect(close(use.total.top[0].cpu, 1))
        #expect(use.history.count == 1 && close(use.history[0].cpu, 1.7))
    }

    @Test func aProcessThatEndedInBetweenIsCountedOnce() throws {
        source.shell(100)
        source.add(102, under: 101, "make")
        source.add(103, under: 102, "cc", cpu: 20)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 2
        source.burn(103, 1)
        source.end(103) // into make
        source.end(102) // into the shell
        source.add(104, under: 101, "quick", cpu: 0.5) // came and went between two looks
        source.end(104)
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(use.total.cpu, 0.75)) // 1.5 s in 2 s, and not the 20 s from before
    }

    @Test func rootsProcessesAreNamedButDoNotJumpWhenTheyEnd() throws {
        source.shell(100)
        source.add(102, under: 101, "sudo", cpu: nil)
        let t = tracker()
        let first = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(first.total.unreadable == 1 && first.total.processes == 1)
        source.seconds += 1
        source.burn(101, 0.25)
        source.end(102, hidden: 600)
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(use.total.cpu, 0.25))
    }

    @Test func oneOfOursThatCouldNotBeReadInPassingDoesNotHideTheRest() throws {
        source.shell(100)
        source.add(102, under: 101, "echo")
        source.processes[102]?.cost = nil // read while it was ending
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 1
        source.burn(101, 0.2)
        source.end(102, hidden: 0.01)
        source.add(103, under: 101, "echo", cpu: 0.5)
        source.end(103)
        #expect(close(try #require(t.sample(tab(("a", 100)))["t"]).total.cpu, 0.71))
    }

    @Test func aNumberThatIsUsedAgainStartsFromZero() throws {
        source.shell(100)
        source.add(102, under: 101, "old", cpu: 100)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 1
        source.processes[102] = nil // launchd took it: nobody here inherits
        source.seconds += 1
        source.add(102, under: 101, "new", cpu: 0.2)
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(use.total.cpu, 0.1))
        #expect(use.total.top.map(\.name).contains("new"))
    }

    @Test func theShellsNumberMayGoToSomebodyElse() throws {
        source.shell(100)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.processes = [:]
        source.seconds += 5
        source.add(100, under: 1, "stranger", tty: nil, cpu: 5, memory: 9 << 30)
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(use.total.memory == 0 && use.total.processes == 0)
    }

    @Test func anOldProcessThatIsNewToUsOnlySetsTheMark() throws {
        source.add(120, under: 1, "old", tty: nil, cpu: 500)
        source.seconds += 10
        source.shell(100)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 1
        source.processes[120]?.entry.terminal = 7
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(use.total.cpu, 0))
        #expect(use.total.processes == 2)
    }

    @Test func aDaemonStaysWithTheTabThatStartedIt() throws {
        source.shell(100)
        source.add(102, under: 101, "gradle", memory: 2 << 30)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 1
        source.processes[102]?.entry.parent = 1
        source.processes[102]?.entry.terminal = nil
        #expect(try #require(t.sample(tab(("a", 100)))["t"]).total.memory == 2 << 30 + 6 << 20)
    }

    @Test func panesAddUpAndKeepTheirOwnLines() throws {
        source.shell(100)
        source.shell(200, tty: 8)
        let t = tracker(), both = tab(("a", 100), ("b", 200))
        _ = t.sample(both)
        source.seconds += 5
        source.burn(101, 1); source.burn(201, 4)
        let use = try #require(t.sample(both)["t"])
        #expect(close(use.total.cpu, 1) && close(use.panes[0].cpu, 0.2) && close(use.panes[1].cpu, 0.8))
        #expect(use.history.count == 1 && close(use.history[0].cpu, 1))
        #expect(use.total.processes == 2)
        // The second pane moves into a tab of its own and takes its line along.
        source.seconds += 5
        source.burn(201, 5)
        let apart = t.sample([TabRoots(id: "t", panes: [PaneRoot(id: "a", pid: 100)]), TabRoots(id: "u", panes: [PaneRoot(id: "b", pid: 200)])])
        #expect(apart["u"]?.history.map { ($0.cpu * 10).rounded() / 10 } == [0.8, 1])
    }

    @Test func heavyOnlyAfterAWhileAndNotForAPeak() throws {
        source.shell(100)
        let t = tracker()
        func step(_ share: Double, _ s: Double = 5) -> Bool {
            source.seconds += s
            source.burn(101, share * s)
            return t.sample(tab(("a", 100)))["t"]?.isHeavy ?? false
        }
        _ = t.sample(tab(("a", 100)))
        #expect(!step(3))
        #expect(!step(0.2))
        #expect(!step(1.5))
        #expect(step(1.5)) // ten seconds over a full core
        #expect(step(0.9)) // near the limit it stays
        #expect(step(0.1, 1))
        #expect(!step(0.1))
    }

    /// A program stuck in a loop on one thread measures 0.99–1.00 of a core, and it must not be left to that noise.
    @Test func aLoopOnOneCoreIsHeavyAndStaysSoThroughItsNoise() throws {
        source.shell(100)
        let t = tracker()
        func step(_ share: Double, _ s: Double = 5) -> Bool {
            source.seconds += s
            source.burn(101, share * s)
            return t.sample(tab(("a", 100)))["t"]?.isHeavy ?? false
        }
        _ = t.sample(tab(("a", 100)))
        #expect(!step(0.99))
        #expect(step(0.995)) // ten seconds of a full core
        for share in [1.0, 0.97, 0.99, 0.92, 0.75] { #expect(step(share)) }
        #expect(step(0.6, 4))
        #expect(!step(0.6, 1)) // five seconds well below it
    }

    @Test func lessThanACoreIsNotHeavyHoweverLong() {
        source.shell(100)
        source.processes[101]?.cost?.footprint = 3 << 30 + 800 << 20 // 3.8 GB, below the limit too
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        for _ in 0 ..< 12 {
            source.seconds += 5
            source.burn(101, 0.85 * 5)
            #expect(t.sample(tab(("a", 100)))["t"]?.isHeavy == false)
        }
    }

    /// exec keeps the pid and the start time but runs another program: `zsh -c "perl …"`, shims of rbenv or asdf, `env`.
    @Test func aProcessThatRunsAnotherProgramIsCalledByItsNewName() throws {
        source.shell(100)
        for pid in [100, 101] as [pid_t] { source.processes[pid]?.entry.foreground = 102 }
        source.add(102, under: 101, "zsh", group: 102, foreground: 102)
        let t = tracker()
        let before = try #require(t.sample(tab(("a", 100)))["t"]?.total)
        #expect(before.job?.name == "zsh" && before.top.map(\.name).contains("zsh"))
        source.seconds += 1
        source.processes[102]?.name = "perl"
        source.burn(102, 1)
        let after = try #require(t.sample(tab(("a", 100)))["t"]?.total)
        #expect(after.job?.name == "perl")
        #expect(after.top.first?.name == "perl" && after.top.first?.pid == 102)
    }

    /// Until the next look after a split or a move the card has other panes than the last look: numbers go by pane, not by place.
    @Test func panesAreKnownByTheirIDs() throws {
        source.shell(100)
        source.shell(200, tty: 8)
        let t = tracker(), both = tab(("a", 100), ("b", 200))
        _ = t.sample(both)
        source.seconds += 5
        source.burn(101, 1); source.burn(201, 4)
        let use = try #require(t.sample(both)["t"])
        #expect(use.paneIDs == ["a", "b"])
        let now = use.panes(for: ["b", "c", "a"])
        #expect(close(now[0].cpu, 0.8) && now[1] == ResourceUse() && close(now[2].cpu, 0.2))
        #expect(use.panes(for: []).isEmpty)
    }

    @Test func theTimeNobodyLookedCountsOnceItIsConfirmed() throws {
        source.shell(100)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 600
        source.burn(101, 1200)
        let back = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(back.total.cpu == nil && !back.isHeavy) // the mean of ten minutes is not "now"
        #expect(back.history.count == 1 && close(back.history[0].cpu, 2))
        source.seconds += 0.8
        source.burn(101, 1.6)
        let now = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(close(now.total.cpu, 2) && now.isHeavy)
    }

    @Test func muchMemoryIsHeavyToo() {
        source.shell(100)
        source.processes[101]?.cost?.footprint = 5 << 30
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        source.seconds += 5
        #expect(t.sample(tab(("a", 100)))["t"]?.isHeavy == false)
        source.seconds += 5
        #expect(t.sample(tab(("a", 100)))["t"]?.isHeavy == true)
    }

    @Test func theLineHoldsOneMinute() throws {
        source.shell(100)
        let t = tracker()
        for _ in 0 ..< 90 { source.seconds += 1; _ = t.sample(tab(("a", 100))) }
        let line = try #require(t.sample(tab(("a", 100)))["t"]).history
        #expect((61 ... 63).contains(line.count))
        #expect(line.allSatisfy { $0.time > source.seconds - 62 })
    }

    @Test func gpuIsAShareOfTimeAndQuietWithoutKeys() throws {
        source.shell(100)
        source.add(102, under: 101, "blender")
        source.gpu = [GPUClient(id: 1, pid: 102, time: 5_000_000_000), GPUClient(id: 2, pid: 9, time: 1)]
        let t = tracker()
        #expect(t.sample(tab(("a", 100)))["t"]?.total.gpu == nil)
        source.seconds += 2
        source.gpu = [GPUClient(id: 1, pid: 102, time: 5_500_000_000), GPUClient(id: 3, pid: 102, time: 100_000_000), GPUClient(id: 2, pid: 9, time: 900_000_000)]
        #expect(close(t.sample(tab(("a", 100)))["t"]?.total.gpu, 0.3))
        source.seconds += 2
        source.gpu = nil
        let use = try #require(t.sample(tab(("a", 100)))["t"])
        #expect(use.total.gpu == nil && use.total.cpu != nil)
    }

    @Test func theJobIsWhatHasTheTerminalAndNotTheShell() throws {
        source.shell(100)
        for pid in [100, 101] as [pid_t] { source.processes[pid]?.entry.foreground = 101 }
        let t = tracker()
        #expect(t.sample(tab(("a", 100)))["t"]?.total.job == nil)
        source.seconds += 60
        source.add(102, under: 101, "git", group: 102, foreground: 102)
        source.add(103, under: 101, "less", group: 102, foreground: 102)
        for pid in [100, 101] as [pid_t] { source.processes[pid]?.entry.foreground = 102 }
        let job = try #require(t.sample(tab(("a", 100)))["t"]?.total.job)
        #expect(job.name == "git" && job.started.timeIntervalSince1970 == 1060)
        source.processes[102] = nil // the leader of a pipe may end first
        #expect(t.sample(tab(("a", 100)))["t"]?.total.job?.name == "less")
    }

    @Test func aClosedTabIsForgotten() {
        source.shell(100)
        let t = tracker()
        _ = t.sample(tab(("a", 100)))
        #expect(t.sample([]).isEmpty)
    }
}

/// Asserts the Turkish words and numbers, so it runs in Turkish; `ResourceWordsEnglishTests` checks the English ones.
/// Foundation puts a narrow no-break space (U+202F) between a number and its unit in a Turkish duration.
@Suite(.language("tr")) struct ResourceWordsTests {
    private let nb = "\u{202F}"

    @Test func percent() {
        func p(_ v: Double?) -> String? { ResourceWords.percent(v)?.text }
        #expect(p(0.424) == "%42")
        #expect(p(0.006) == "%1")
        #expect(p(0.004) == nil && p(nil) == nil && p(.nan) == nil)
        #expect(p(0.996) == "%100")
        #expect(p(4.123) == "%410")
        #expect(p(15.96) == "%1.600")
        #expect(ResourceWords.percent(0.424)?.number == "42" && ResourceWords.percent(0.424)?.sign.before == "%" && ResourceWords.percent(0.424)?.sign.after == "")
    }

    @Test func memory() {
        func m(_ mb: Double) -> String { ResourceWords.memory(UInt64(mb * 1_048_576)).text }
        #expect(m(0.2) == "1 MB")
        #expect(m(6.4) == "6 MB")
        #expect(m(99.7) == "100 MB")
        #expect(m(412) == "410 MB")
        #expect(m(994) == "990 MB")
        #expect(m(996) == "1 GB")
        #expect(m(1843) == "1,8 GB")
        #expect(m(12.4 * 1024) == "12,4 GB")
        #expect(m(120 * 1024) == "120 GB")
        let figure = ResourceWords.memory(UInt64(1843 * 1_048_576))
        #expect(figure.number == "1,8" && figure.sign.before == "" && figure.sign.after == " GB")
    }

    @Test func durations() {
        #expect(ResourceWords.duration(12.9) == "12\(nb)sn.")
        #expect(ResourceWords.duration(252) == "4\(nb)dk. 12\(nb)sn.")
        #expect(ResourceWords.duration(11520) == "3\(nb)sa. 12\(nb)dk.")
        #expect(ResourceWords.duration(7200) == "2\(nb)sa.")
        #expect(ResourceWords.duration(187_200) == "2\(nb)gün 4\(nb)sa.")
        #expect(ResourceWords.duration(-3) == "0\(nb)sn.")
        #expect(ResourceWords.opened(40) == "Az önce açıldı")
        #expect(ResourceWords.opened(750) == "12\(nb)dk. önce açıldı")
        #expect(ResourceWords.opened(11520) == "3\(nb)sa. 12\(nb)dk. önce açıldı")
    }

    @Test func spoken() {
        let gb = UInt64(1.8 * 1_073_741_824)
        #expect(ResourceWords.spoken(ResourceUse(cpu: 0.42, memory: gb)) == "CPU %42, bellek 1,8 GB")
        #expect(ResourceWords.spoken(ResourceUse(cpu: 0, gpu: 0.03, memory: 9 << 20)) == "CPU boşta, bellek 9 MB, GPU %3")
        #expect(ResourceWords.spoken(ResourceUse(memory: 9 << 20)) == "bellek 9 MB")
    }
}

@Suite(.language("en")) struct ResourceWordsEnglishTests {
    @Test func wordsAndNumbers() {
        #expect(ResourceWords.percent(0.424)?.text == "42%" && ResourceWords.percent(0.424)?.sign.after == "%")
        #expect(ResourceWords.percent(15.96)?.text == "1,600%")
        #expect(ResourceWords.memory(UInt64(1843 * 1_048_576)).text == "1.8 GB")
        #expect(ResourceWords.duration(252) == "4 min 12 sec")
        #expect(ResourceWords.opened(40) == "Opened just now")
        #expect(ResourceWords.opened(11520) == "Opened 3 hr 12 min ago")
        #expect(ResourceWords.spoken(ResourceUse(cpu: 0, gpu: 0.03, memory: 9 << 20)) == "CPU idle, memory 9 MB, GPU 3%")
    }

    @Test func germanPutsASpaceBeforeThePercentSign() {
        LanguageScope.$code.withValue("de") {
            let figure = ResourceWords.percent(0.42)
            #expect(figure?.number == "42" && figure?.sign.after.hasSuffix("%") == true)
        }
    }
}

@Suite struct ResourceLoadTests {
    @Test func gaugeIsHalfFullAtTheLimit() {
        #expect(ResourceLoad.level(cpu: 0, memory: 0) == 0)
        #expect(ResourceLoad.level(cpu: 1, memory: 0) == 0.5)
        #expect(ResourceLoad.level(cpu: 0, memory: 4 << 30) == 0.5)
        #expect(ResourceLoad.level(cpu: 16, memory: 0) < 1)
    }

    @Test func names() {
        func n(_ kernel: String, _ arguments: [String] = []) -> String { ProcessName.shown(kernel: kernel, arguments: { arguments }) }
        #expect(n("esbuild") == "esbuild")
        #expect(n("2.1.159", ["/Users/x/.local/bin/claude", "--resume"]) == "claude")
        #expect(n("2.1.159") == "2.1.159")
        #expect(n("node", ["node", "/x/node_modules/vite/bin/vite.js"]) == "node · vite.js")
        #expect(n("node", ["node", "/x/node_modules/webpack/dist/index.js"]) == "node · webpack")
        #expect(n("Python", ["python3", "olcum.py"]) == "Python · olcum.py")
        #expect(n("python3.12", ["python3.12", "-c", "gizli"]) == "python3.12")
        #expect(n("node") == "node")
        #expect(n("", ["-zsh"]) == "zsh")
    }

    @Test func gpuCreator() {
        #expect(GPUClient.pid(in: "pid 412, WindowServer") == 412)
        #expect(GPUClient.pid(in: "WindowServer") == nil)
    }
}

@Suite struct UnseenTests {
    @Test func screensThatWakeBehindTheLockAreStillUnseen() {
        var unseen = Unseen()
        #expect(unseen.isEmpty)
        unseen.set(.locked, true)
        unseen.set(.screensAsleep, true)
        unseen.set(.screensAsleep, false) // woken by a key, the lock is still there
        #expect(!unseen.isEmpty)
        unseen.set(.locked, false)
        #expect(unseen.isEmpty)
        unseen.set(.otherUser, true)
        unseen.set(.otherUser, true)
        unseen.set(.otherUser, false)
        #expect(unseen.isEmpty)
    }
}

@Suite struct ResourceSamplerTests {
    final class Counting: ResourceSource, @unchecked Sendable {
        private let lock = NSLock()
        private var looks = 0
        var count: Int { lock.withLock { looks } }
        func table() -> [ProcessEntry] { lock.withLock { looks += 1 }; return [] }
        func cost(of pid: pid_t) -> ProcessCost? { nil }
        func name(of pid: pid_t) -> String { "" }
        func gpuClients() -> [GPUClient]? { nil }
        func uptime() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
        func wallTime() -> UInt64 { UInt64(Date().timeIntervalSince1970 * 1e6) }
    }

    @Test func looksOnlyWhileSomebodyWatches() async throws {
        let source = Counting(), sampler = ResourceSampler(source: source)
        sampler.watch([TabRoots(id: "t", panes: [PaneRoot(id: "p", pid: 1)])])
        try await Task.sleep(for: .milliseconds(600))
        #expect(source.count == 0) // nothing before a pace is set
        sampler.setPace(.card)
        try await Task.sleep(for: .milliseconds(2300))
        let open = source.count
        #expect((3 ... 4).contains(open), "\(open)") // at once, 0.8 s later for the first numbers, then every second
        sampler.setPace(.off)
        try await Task.sleep(for: .milliseconds(1500))
        #expect(source.count == open)
        sampler.setPace(.icons)
        try await Task.sleep(for: .milliseconds(1200))
        #expect(source.count == open + 2, "\(open) \(source.count)") // the gauges want numbers at once too, then every five seconds
    }
}
