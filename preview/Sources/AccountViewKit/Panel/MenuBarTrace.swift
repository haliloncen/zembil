import AppKit

/// What both menu bar panels did with each click, always on (fix/v2-menubar-real-clicks): the order the system hands a click
/// out in changed under the panels once (macOS 27's menu bar host) and only a log of the owner's own clicks showed it. The
/// last `capacity` decisions stay in memory; in the owner's run they are also written to `~/Library/Logs/Zembil/menubar.log`
/// (`fileURL`), which is turned over at `fileLimit` (the old one becomes `menubar.1.log`). Agent and test runs write
/// nowhere, or to their own scratch (`ZEMBIL_MENUBAR_LOG`, agent runs only). Writing never takes Zembil down: a write that
/// fails (a full disk) leaves the file alone for `retryDelay`.
///
/// A line holds only the event's kind, its window's class and number, its event number, where it was on the screen, its
/// time, whether the panel was open, where the pointer was, the own item's place for a global press, and what was decided:
/// no tab title, account, path or text.
@MainActor
public final class MenuBarTrace {
    public static let shared = MenuBarTrace()

    // A log's words, never shown in the app. l10n-scan: off
    public enum Panel: String, Sendable { case zembil, accounts }

    /// What reported: a monitor (global: another process's window; local: one of ours), the item's action, the panel
    /// losing the keyboard, the wait for a local press running out, Esc, the panel opening.
    public enum Source: String, Sendable { case global, local, action, resign, wait, esc, open }

    public enum Decision: String, Sendable {
        case closedAlready = "closed already: nothing"
        case inThePanel = "in the panel: nothing"
        case openingClick = "the opening click: nothing"
        case ownItemGlobal = "on its own item: the item's press decides"
        case ownItemLocal = "on its own item: the item's action decides"
        case waits = "on a menu bar: waits 100 ms for a local press"
        case waitedFor = "the local press of the waiting one: decides"
        case noLocalPress = "no local press came: closes"
        case elsewhere = "elsewhere: closes"
        case lostKey = "lost the keyboard: closes"
        case escape = "Esc: closes"
        case opens = "opens"
        case opensWithKey = "opens with the keyboard"
        case toggleCloses = "open: closes"
        case sameClick = "the press that closed it: stays closed"
        case lateAction = "closed from outside just before this press on the menu bar: stays closed"
        case toggleOpens = "closed: opens"
    }

    static let environmentKey = "ZEMBIL_MENUBAR_LOG"
    static let ownersFile = "Library/Logs/Zembil/menubar.log"
    static let wallFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    // l10n-scan: on

    public struct Entry: Equatable, Sendable {
        /// Seconds since the Mac started (the events' clock).
        public var time: TimeInterval
        public var wall: Date
        public var panel: Panel
        public var source: Source
        /// The event: kind, window class and number, event number, where on the screen, time; "-" without one.
        public var event: String
        public var wasOpen: Bool
        public var decision: Decision
        /// Where the pointer was on the screen when the decision was made (nil: not asked).
        public var pointer: NSPoint? = nil
        /// The panel's own item's button on the screen, for a global press's decision (nil: not known or not asked).
        public var item: NSRect? = nil
    }

    public var capacity = 400
    public private(set) var entries: [Entry] = []
    /// Where the lines go too (nil: memory only).
    public var fileURL: URL? {
        didSet {
            closeFile()
            retryAt = nil
        }
    }
    public var fileLimit = 64 * 1024
    /// After a write fails (a full disk, a file that cannot grow, a descriptor gone bad) the file is left alone this long,
    /// then tried again; the entries in memory go on.
    public var retryDelay: TimeInterval = 60
    /// The clock, for tests.
    public var now: () -> Date = { Date() }
    /// How often writing failed (tests, `ctl zpanel trace`).
    public private(set) var writeFailures = 0
    private var handle: FileHandle?
    /// The file the handle writes to, by its inode: another copy of Zembil may have turned the file over meanwhile.
    private var handleInode: UInt64?
    private var retryAt: Date?

    public init() {}

    /// The file for this run: the owner's in `~/Library/Logs/Zembil`; an agent run's only where `ZEMBIL_MENUBAR_LOG` says.
    public static func fileURL(agentRun: Bool, environment: [String: String] = ProcessInfo.processInfo.environment,
                               home: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL? {
        if agentRun {
            guard let path = environment[environmentKey], !path.isEmpty else { return nil }
            return URL(fileURLWithPath: path)
        }
        return home.appendingPathComponent(ownersFile)
    }

    /// One decision. `at`: where the pointer was; `item`: the own item's button on the screen (a global press's place).
    public func note(_ panel: Panel, _ source: Source, _ event: NSEvent?, open: Bool, _ decision: Decision, at pointer: NSPoint? = nil,
                     item: NSRect? = nil) {
        let entry = Entry(time: event?.timestamp ?? ProcessInfo.processInfo.systemUptime, wall: now(), panel: panel, source: source,
                          event: Self.describe(event), wasOpen: open, decision: decision, pointer: pointer, item: item)
        entries.append(entry)
        if entries.count > capacity { entries.removeFirst(entries.count - capacity) }
        write(Self.line(entry))
    }

    /// The entries as the file holds them, oldest first.
    public func text() -> String { entries.map(Self.line).joined() }

    public func clear() { entries = [] }

    /// An event as the trace shows it: "lDown win=16603(other) ev=3665 p=1215,1105 t=39.064" (`p`: where on the screen; a
    /// global event's own coordinates).
    public static func describe(_ event: NSEvent?) -> String {
        guard let event else { return "-" }
        let kinds: [NSEvent.EventType: String] = [
            .leftMouseDown: "lDown", .leftMouseUp: "lUp", .rightMouseDown: "rDown", .rightMouseUp: "rUp",
            .otherMouseDown: "oDown", .otherMouseUp: "oUp", .keyDown: "keyDown", .keyUp: "keyUp",
        ]
        let kind = kinds[event.type] ?? "type\(event.type.rawValue)"
        let window = event.window.map { String(describing: type(of: $0)) } ?? (event.windowNumber == 0 ? "none" : "other")
        let mouse = MenuBarClicks.isMouse(event)
        let number = mouse ? " ev=\(event.eventNumber)" : ""
        let place = mouse ? " p=\(point(MenuBarClicks.screenPoint(of: event)))" : ""
        return "\(kind) win=\(event.windowNumber)(\(window))\(number)\(place) t=\(String(format: "%.3f", event.timestamp))"
    }

    /// A screen point in whole points: "1215,1105".
    static func point(_ p: NSPoint) -> String { "\(Int(p.x.rounded())),\(Int(p.y.rounded()))" }

    private static let wallClock: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = wallFormat
        return f
    }()

    static func line(_ e: Entry) -> String {
        let at = e.pointer.map { " at=\(point($0))" } ?? ""
        let item = e.item.map { " item=\(point($0.origin)),\(Int($0.width.rounded()))x\(Int($0.height.rounded()))" } ?? ""
        return "\(wallClock.string(from: e.wall)) \(e.panel.rawValue) \(e.source.rawValue) \(e.event) open=\(e.wasOpen ? 1 : 0)\(at)\(item) -> \(e.decision.rawValue)\n"
    }

    // MARK: the file

    /// Appends a line. Only calls that report failure as an error: the old FileHandle calls (`seekToEndOfFile`, `write(_:)`,
    /// `offsetInFile`) raise an Objective-C exception on a full disk or a bad descriptor, which Swift cannot catch, and the
    /// owner's Zembil would go down with its shells on the next click (fix/v2-menubar-real-clicks' checker). A failure closes
    /// the file and leaves it for `retryDelay`. The size and the file are the path's own, not this handle's: another copy
    /// of Zembil writing the same log may have turned it over.
    private func write(_ line: String) {
        guard let url = fileURL, let data = line.data(using: .utf8) else { return }
        if let retryAt {
            guard now() >= retryAt else { return }
            self.retryAt = nil
        }
        do {
            var onDisk = Self.status(of: url.path)
            if handle == nil || onDisk == nil || onDisk?.inode != handleInode {
                try openFile(url)
                onDisk = Self.status(of: url.path)
            }
            if let size = onDisk?.size, size > 0, size + data.count > fileLimit {
                closeFile()
                let old = url.deletingPathExtension().appendingPathExtension("1.log")
                try? FileManager.default.removeItem(at: old)
                try? FileManager.default.moveItem(at: url, to: old)
                try openFile(url)
            }
            guard let handle else { throw POSIXError(.EBADF) }
            try handle.write(contentsOf: data)
        } catch {
            writeFailures += 1
            closeFile()
            retryAt = now().addingTimeInterval(retryDelay)
        }
    }

    /// Opens the file to append (created if missing, with its folder).
    private func openFile(_ url: URL) throws {
        closeFile()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let fd = open(url.path, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        var st = stat()
        handleInode = fstat(fd, &st) == 0 ? UInt64(st.st_ino) : nil
        handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    private func closeFile() {
        try? handle?.close()
        handle = nil
        handleInode = nil
    }

    /// The file at `path` now: its size and inode (nil: none there).
    private static func status(of path: String) -> (size: Int, inode: UInt64)? {
        var st = stat()
        guard stat(path, &st) == 0 else { return nil }
        return (Int(st.st_size), UInt64(st.st_ino))
    }

    /// The descriptor being written to, for a test that spoils it.
    var fileDescriptorForTesting: Int32? { handle?.fileDescriptor }
}
