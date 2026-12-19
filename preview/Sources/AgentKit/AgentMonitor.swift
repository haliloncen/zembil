import CoreServices
import Foundation

/// Keeps the agents' numbers up to date, off the main thread: a first scan (newest files first, with progress), then
/// only appended bytes of files FSEvents names, and the running processes every few seconds. Works only while active:
/// hidden, it watches nothing and publishes nothing. The index of read offsets is kept on disk when a place is given.
public final class AgentMonitor: @unchecked Sendable {
    public struct Options: Sendable {
        public var places: AgentPlaces
        public var agents: Set<AgentKind>
        /// nil keeps everything in memory (agent runs, tests).
        public var indexURL: URL?
        public var watchProcesses: Bool
        public var calendar: Calendar
        /// Shortest time between two snapshots.
        public var interval: TimeInterval

        public init(places: AgentPlaces = AgentPlaces(), agents: Set<AgentKind> = Set(AgentKind.allCases), indexURL: URL? = nil,
                    watchProcesses: Bool = true, calendar: Calendar = .current, interval: TimeInterval = 1) {
            self.places = places
            self.agents = agents
            self.indexURL = indexURL
            self.watchProcesses = watchProcesses
            self.calendar = calendar
            self.interval = interval
        }

        /// `~/Library/Application Support/Zembil/agents-index.plist`
        public static var standardIndexURL: URL {
            // A file path. l10n-scan: off
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Zembil/agents-index.plist")
            // l10n-scan: on
        }
    }

    /// On the main thread, at most once per `interval`, only while active.
    public var onSnapshot: (@MainActor (AgentSnapshot) -> Void)?
    /// Sizes and times only.
    public var onLog: (@Sendable (String) -> Void)?

    private let options: Options
    // A queue label. l10n-scan: off
    private let queue = DispatchQueue(label: "works.halil.zembil.agents", qos: .utility)
    // l10n-scan: on
    private let index: AgentIndex
    // Below: only on `queue`.
    private var active = false
    private var loaded = false
    private var scanning = false
    private var rescan = false
    private var pending: [AgentIndex.Work] = []
    private var dirtyPaths = Set<String>()
    private var progress = ScanProgress()
    private var scanStarted = 0.0
    private var running: [RunningProcess] = []
    private var lastPublish = -Double.infinity
    private var publishScheduled = false
    private var lastDay: Date?
    private var unsaved = false
    private var saveScheduled = false
    private var stream: FSEventStreamRef?
    private var timer: DispatchSourceTimer?

    public init(options: Options = Options()) {
        self.options = options
        index = AgentIndex(readers: options.places.readers(options.agents))
    }

    deinit {
        if let stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
        timer?.cancel()
    }

    /// Shown: scan what changed, watch, publish. Hidden: stop watching; a first scan that is under way finishes quietly.
    public func setActive(_ on: Bool) {
        queue.async { [self] in
            guard on != active else { return }
            active = on
            if on {
                if !loaded, let url = options.indexURL {
                    let start = Self.now
                    let found = index.load(from: url)
                    // A log line. l10n-scan: off
                    log("index \(found ? "loaded" : "not found"): \(index.ledgers.count) files in \(Self.ms(since: start)) ms")
                    // l10n-scan: on
                }
                loaded = true
                startWatching()
                if options.watchProcesses { startTimer() }
                refreshProcesses()
                scanAll()
                publish(force: true)
            } else {
                stopWatching()
                timer?.cancel()
                timer = nil
                saveSoon(delay: 0)
            }
        }
    }

    /// Reads again what changed, now.
    public func refresh() { queue.async { [self] in scanAll() } }

    /// For the dashboard's own checks and the control channel.
    public func current(_ reply: @escaping @Sendable (AgentSnapshot) -> Void) {
        queue.async { [self] in reply(makeSnapshot()) }
    }

    // MARK: Scanning

    private static let batch = 48

    private func scanAll() {
        guard !scanning else { rescan = true; return }
        let start = Self.now
        let found = index.changes()
        for path in found.gone { index.remove(path) }
        if !found.gone.isEmpty { unsaved = true }
        log("look: \(found.total) files, \(found.work.count) to read, \(found.gone.count) gone, \(Self.ms(since: start)) ms")
        guard !found.work.isEmpty else { return }
        scanning = true
        scanStarted = Self.now
        pending = found.work
        progress = ScanProgress(filesDone: 0, filesTotal: found.work.count)
        step()
    }

    /// One batch, then the queue is free for a moment: events, the process timer and `setActive` get their turn.
    private func step() {
        let items = Array(pending.prefix(Self.batch))
        pending.removeFirst(items.count)
        var results = [(FileLedger, Int64)?](repeating: nil, count: items.count)
        results.withUnsafeMutableBufferPointer { out in
            nonisolated(unsafe) let base = out.baseAddress!
            DispatchQueue.concurrentPerform(iterations: items.count) { i in autoreleasepool { base[i] = index.read(items[i]) } }
        }
        for case let (ledger, bytes)? in results {
            index.store(ledger)
            progress.bytesRead += bytes
        }
        progress.filesDone += items.count
        progress.seconds = Self.now - scanStarted
        unsaved = true
        if pending.isEmpty {
            scanning = false
            progress.isFinished = true
            LineBuffers.shared.drain()
            log("read \(progress.filesDone) files, \(progress.bytesRead >> 20) MB in \(String(format: "%.2f", progress.seconds)) s")
            saveSoon(delay: 0)
            publish(force: true)
            if rescan || !dirtyPaths.isEmpty {
                rescan = false
                let paths = dirtyPaths
                dirtyPaths = []
                if paths.isEmpty { scanAll() } else { read(paths: paths) }
            }
        } else {
            publish()
            queue.async { [self] in step() }
        }
    }

    private func read(paths: Set<String>) {
        guard !scanning else { dirtyPaths.formUnion(paths); return }
        let found = index.changes(at: paths)
        for path in found.gone { index.remove(path) }
        guard !found.work.isEmpty || !found.gone.isEmpty else { return }
        for item in found.work {
            let (ledger, _) = autoreleasepool { index.read(item) }
            index.store(ledger)
        }
        LineBuffers.shared.drain()
        unsaved = true
        saveSoon(delay: 30)
        publish()
    }

    // MARK: Watching

    private func startWatching() {
        guard stream == nil else { return }
        let roots = index.readers.flatMap(\.roots).filter { FileManager.default.fileExists(atPath: $0) }
        guard !roots.isEmpty else { return }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
            guard let info else { return }
            let monitor = Unmanaged<AgentMonitor>.fromOpaque(info).takeUnretainedValue()
            let list = unsafeBitCast(paths, to: NSArray.self) as? [String] ?? []
            var all = false
            for i in 0 ..< count where flags[i] & UInt32(kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagRootChanged) != 0 { all = true }
            monitor.changed(Set(list.prefix(count)), everything: all)
        }
        let flags = UInt32(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot)
        guard let new = FSEventStreamCreate(nil, callback, &context, roots as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 1.0, flags) else { return }
        FSEventStreamSetDispatchQueue(new, queue)
        FSEventStreamStart(new)
        stream = new
    }

    private func stopWatching() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    /// On `queue` (the stream is scheduled there).
    private func changed(_ paths: Set<String>, everything: Bool) {
        guard active else { return }
        if everything { scanAll() } else { read(paths: paths) }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let new = DispatchSource.makeTimerSource(queue: queue)
        new.schedule(deadline: .now() + 3, repeating: 3, leeway: .milliseconds(500))
        new.setEventHandler { [weak self] in self?.tick() }
        new.resume()
        timer = new
    }

    private func tick() {
        guard active else { return }
        let before = running
        refreshProcesses()
        let day = options.calendar.startOfDay(for: Date())
        if Self.wantsSnapshot(runningChanged: running != before, dayChanged: day != lastDay, running: !running.isEmpty, sinceLast: Self.now - lastPublish) { publish() }
    }

    /// A new snapshot from the process timer: something started or ended, a day began, or once a minute while something
    /// runs, so "started 5 min ago" moves on.
    static func wantsSnapshot(runningChanged: Bool, dayChanged: Bool, running: Bool, sinceLast: TimeInterval) -> Bool {
        runningChanged || dayChanged || running && sinceLast >= 60
    }

    private func refreshProcesses() {
        guard options.watchProcesses else { return }
        running = RunningAgents.scan()
    }

    // MARK: Publishing

    private func makeSnapshot() -> AgentSnapshot {
        AgentSummarizer.snapshot(index.all, running: running, now: Date(), calendar: options.calendar, progress: progress.filesTotal == 0 ? ScanProgress(isFinished: !scanning) : progress)
    }

    private func publish(force: Bool = false) {
        guard active else { return }
        let wait = options.interval - (Self.now - lastPublish)
        if wait > 0, !force {
            guard !publishScheduled else { return }
            publishScheduled = true
            queue.asyncAfter(deadline: .now() + wait) { [self] in
                publishScheduled = false
                publish(force: true)
            }
            return
        }
        lastPublish = Self.now
        let snapshot = makeSnapshot()
        lastDay = options.calendar.startOfDay(for: snapshot.date)
        guard let deliver = onSnapshot else { return }
        DispatchQueue.main.async { MainActor.assumeIsolated { deliver(snapshot) } }
    }

    private func saveSoon(delay: TimeInterval) {
        guard unsaved, let url = options.indexURL else { return }
        if delay > 0 {
            guard !saveScheduled else { return }
            saveScheduled = true
            queue.asyncAfter(deadline: .now() + delay) { [self] in
                saveScheduled = false
                saveSoon(delay: 0)
            }
            return
        }
        let start = Self.now
        do {
            try index.save(to: url)
            unsaved = false
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
            log("index saved: \(index.ledgers.count) files, \(size / 1024) KB in \(Self.ms(since: start)) ms")
        } catch {
            log("index not saved: \(error.localizedDescription)")
        }
    }

    private func log(_ line: String) { onLog?(line) }

    private static var now: Double { ProcessInfo.processInfo.systemUptime }
    private static func ms(since start: Double) -> Int { Int(((now - start) * 1000).rounded()) }
}
