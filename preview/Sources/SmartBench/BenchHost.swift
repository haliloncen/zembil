// The bench's terminal: Zembil's engine view in a window that is never ordered in, fed by a replay or a real program.
// Every byte the view sends to the program is kept; nothing reaches the pasteboard, the screen or another app.
import AppKit
import EngineKit
import Foundation
import GhosttyTerminalFixed
import PtyKit
import SideChannel

/// Bytes on their way to the program, from any thread.
public final class ByteLog: @unchecked Sendable {
    private let lock = NSLock()
    private var bytes: [UInt8] = []
    private var total = 0
    public init() {}
    func add(_ data: Data) { lock.withLock { bytes += data; total += data.count } }
    public func take() -> [UInt8] { lock.withLock { defer { bytes = [] }; return bytes } }
    public var count: Int { lock.withLock { total } }
}

/// What the engine reported through the delegate. Nothing is opened: the engine's "open" ends here.
@MainActor
public final class BenchDelegate: TerminalSurfaceHoverLinkDelegate, TerminalSurfaceMouseShapeDelegate,
    TerminalSurfaceOpenURLHandlingDelegate, TerminalSurfacePwdDelegate, TerminalSurfaceTitleDelegate
{
    public var opens: [String] = []
    public var hoverLink: String?
    public var shape: TerminalMouseShape = .default
    public var pwd = ""
    public var onHoverLink: ((String?) -> Void)?
    public var onShape: ((TerminalMouseShape) -> Void)?
    public var onOpen: ((String, TerminalOpenURLKind) -> Bool)?

    public func terminalDidUpdateHoverLink(_ url: String?) { hoverLink = url; onHoverLink?(url) }
    public func terminalDidChangeMouseShape(_ shape: TerminalMouseShape) { self.shape = shape; onShape?(shape) }
    public func terminalShouldHandleOpenURL(_ url: String, kind: TerminalOpenURLKind) -> Bool {
        if let onOpen, onOpen(url, kind) { return true }
        opens.append("engine \(kind) \(url)")
        return true
    }

    public func terminalDidChangeWorkingDirectory(_ path: String) { pwd = path }
    public func terminalDidChangeTitle(_: String) {}
}

/// A real program in the bench.
public struct BenchProgram: Sendable {
    public var executable: String
    public var arguments: [String]
    public var folder: String
    public var environment: [String: String]

    public init(executable: String, arguments: [String], folder: String, environment: [String: String] = [:]) {
        self.executable = executable
        self.arguments = arguments
        self.folder = folder
        self.environment = environment
    }

    /// A small, fixed environment: no personal shell files, no locale surprises, the terminal Zembil announces.
    public static func environment(home: String) -> [String: String] {
        [
            "PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
            "HOME": home, "TERM": TerminalIdentity.term, "COLORTERM": "truecolor", "LANG": "en_US.UTF-8",
            "TERM_PROGRAM": TerminalIdentity.termProgram, "LESSHISTFILE": "-", "VIMINIT": "", "EXINIT": "",
            "HTOPRC": home + "/htoprc",
        ]
    }
}

@MainActor
public final class BenchHost {
    public let window: NSPanel
    public let view: AppTerminalView
    public let session: InMemoryTerminalSession
    public let delegate = BenchDelegate()
    public let toProgram = ByteLog()
    public let fromProgram = ByteLog()
    public private(set) var pty: PTYProcess?

    /// One engine app for the whole process, configured never to touch the pasteboard.
    public static let controller: TerminalController = {
        let controller = EngineAppearance.makeController(theme: .wombat)
        controller.setTerminalConfiguration(EngineAppearance.isolatedOverrides())
        return controller
    }()

    /// Makes the engine view; the bench compares today's `AppTerminalView` with others built the same way. `scale` draws
    /// as on a display of that scale (1 for a 1x display) instead of the main screen's.
    public init(columns: Int, rows: Int, program: BenchProgram? = nil, makeView: (NSRect) -> AppTerminalView = { AppTerminalView(frame: $0) },
                controller: TerminalController? = nil, scale: Double? = nil) throws {
        _ = NSApplication.shared
        let frame = NSRect(x: 0, y: 0, width: 900, height: 600)
        window = scale.map { ScaledPanel(scale: $0, contentRect: frame) }
            ?? NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.acceptsMouseMovedEvents = true
        window.hidesOnDeactivate = false
        view = makeView(frame)
        let log = toProgram, output = fromProgram
        if let program {
            let launch = ShellLaunch(executable: program.executable, arguments: [(program.executable as NSString).lastPathComponent] + program.arguments, environment: program.environment, workingDirectory: program.folder)
            let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: UInt16(columns), rows: UInt16(rows)), label: "bench")
            self.pty = pty
            session = InMemoryTerminalSession(
                write: { data in log.add(data); pty.write(data) },
                resize: { pty.resize(PTYSize(columns: $0.columns, rows: $0.rows, widthPixels: UInt16(clamping: $0.widthPixels), heightPixels: UInt16(clamping: $0.heightPixels))) }
            )
            let session = session
            let replies = ReplyScanner()
            pty.onOutput = { buffer in
                output.add(Data(buffer))
                let answer = replies.scan(buffer)
                if !answer.isEmpty { pty.writeOnQueue(answer) }
                session.receive(Data(buffer))
            }
        } else {
            session = InMemoryTerminalSession(write: { log.add($0) }, resize: { _ in })
        }
        view.delegate = delegate
        view.configuration = TerminalSurfaceOptions(backend: .inMemory(session))
        view.controller = controller ?? Self.controller
        window.contentView = view
        window.makeFirstResponder(view)
        pump(0.15)
        guard let metrics = view.gridMetrics else { throw BenchError.noSurface }
        // Whole cells: the grid is exactly columns × rows.
        let scale = view.gridScale
        let size = NSSize(width: Double(columns) * Double(metrics.cellWidthPixels) / scale + 0.5, height: Double(rows) * Double(metrics.cellHeightPixels) / scale + 0.5)
        window.setContentSize(size)
        view.frame = NSRect(origin: .zero, size: size)
        pump(0.15)
        pty?.start()
    }

    public enum BenchError: Error { case noSurface, programDidNotSettle }

    public var grid: (columns: Int, rows: Int) { view.gridMetrics.map { (Int($0.columns), Int($0.rows)) } ?? (0, 0) }

    /// Runs the run loop: engine ticks and delegate callbacks arrive here. What is due within `seconds` has run at the end,
    /// however slow the machine is: the wait ends with a timer of its own, and the run loop fires timers in the order they are
    /// due. By the clock the wait could be over with a timer due and never fired (a turn of the loop may serve something
    /// else first). Twice more for what those timers have just started.
    public func pump(_ seconds: Double) {
        for wait in [seconds, 0, 0] {
            let end = PumpEnd()
            RunLoop.main.add(Timer(timeInterval: wait, repeats: false) { _ in MainActor.assumeIsolated { end.isDue = true } }, forMode: .common)
            while !end.isDue { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.002)) }
        }
    }

    @MainActor private final class PumpEnd { var isDue = false }

    public func feed(_ data: Data) {
        session.receive(data)
        _ = session.waitForPendingOutput()
        pump(0.05)
    }

    /// Waits until the program has been quiet for `quiet` seconds, at most `limit`.
    public func settle(quiet: Double = 0.12, limit: Double = 4) {
        let end = Date(timeIntervalSinceNow: limit)
        var last = fromProgram.count, since = Date()
        while Date() < end {
            pump(0.02)
            _ = session.waitForPendingOutput()
            let now = fromProgram.count
            if now != last { last = now; since = Date() } else if Date().timeIntervalSince(since) >= quiet { return }
        }
    }

    public func row(_ row: Int) -> String {
        view.readVisibleText(from: TerminalCell(column: 0, row: row), to: TerminalCell(column: grid.columns - 1, row: row)) ?? ""
    }

    public func screen() -> [String] { (0 ..< grid.rows).map(row) }

    /// First cell of `needle` on screen (cells before it single width), moved right by `offset`.
    public func find(_ needle: String, offset: Int = 0) -> TerminalCell? {
        for r in 0 ..< grid.rows {
            let line = row(r)
            if let range = line.range(of: needle) {
                return TerminalCell(column: line.distance(from: line.startIndex, to: range.lowerBound) + offset, row: r)
            }
        }
        return nil
    }

    public func center(_ cell: TerminalCell) -> NSPoint {
        view.frame(of: cell).map { NSPoint(x: $0.midX, y: $0.midY) } ?? .zero
    }

    public func close() {
        pty?.hangUp()
        pump(0.1)
        window.contentView = nil
        window.close()
    }
}

/// A bench window that reports a fixed backing scale: the engine draws as on a 1x (or 3x) display of that scale.
final class ScaledPanel: NSPanel {
    private let scale: CGFloat

    init(scale: Double, contentRect: NSRect) {
        self.scale = CGFloat(scale)
        super.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    }

    override var backingScaleFactor: CGFloat { scale }
}

/// The app's own query answers (the side-channel scanner), so programs see what they see in Zembil.
final class ReplyScanner: @unchecked Sendable {
    private var scanner = SideChannelScanner(minimalStatusReply: false)
    private var events: [SideChannelEvent] = []
    private var replies: [UInt8] = []
    func scan(_ buffer: UnsafeRawBufferPointer) -> [UInt8] {
        events.removeAll(keepingCapacity: true)
        replies.removeAll(keepingCapacity: true)
        scanner.scan(buffer, events: &events, replies: &replies)
        return replies
    }
}
