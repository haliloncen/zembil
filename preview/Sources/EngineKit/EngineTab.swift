// One terminal tab: a libghostty surface on the host-managed I/O backend, fed by our own PTY
// through the side-channel scanner. The scanner only reads; every byte reaches the surface
// unchanged and in order, and query replies go back to the PTY in stream order.

import AppKit
import Foundation
import GhosttyTerminalFixed
import PtyKit
import SideChannel

/// Queue-confined part of a tab: runs on the PTY's serial queue only.
final class OutputPump: @unchecked Sendable {
    var scanner: SideChannelScanner
    var bytesForwarded: UInt64 = 0
    /// Set from the main queue: somebody wants to hear about output (a smart mark is on screen).
    let notice = OutputNotice()
    private var events: [SideChannelEvent] = []
    private var replies: [UInt8] = []

    init(minimalStatusReply: Bool) {
        scanner = SideChannelScanner(minimalStatusReply: minimalStatusReply)
    }

    /// Scans, answers queries, forwards the chunk unchanged. Returns the events found.
    func handle(_ buffer: UnsafeRawBufferPointer, pty: PTYProcess, session: InMemoryTerminalSession) -> [SideChannelEvent] {
        events.removeAll(keepingCapacity: true)
        replies.removeAll(keepingCapacity: true)
        scanner.scan(buffer, events: &events, replies: &replies)
        if !replies.isEmpty { pty.writeOnQueue(replies) }
        session.receive(Data(buffer))
        bytesForwarded &+= UInt64(buffer.count)
        return events
    }
}

/// One flag pair shared between the main queue and the PTY queue: wanted, and a notice already on its way.
final class OutputNotice: @unchecked Sendable {
    private let lock = NSLock()
    private var wanted = false
    private var pending = false

    func want(_ value: Bool) { lock.withLock { wanted = value } }

    /// True once per main-queue turn while wanted.
    func claim() -> Bool {
        lock.withLock {
            guard wanted, !pending else { return false }
            pending = true
            return true
        }
    }

    func delivered() { lock.withLock { pending = false } }
}

/// A pane's screen and scrollback as read at the quit (`EngineTab.takeScreen`).
public struct EngineScreen: Sendable, Equatable {
    public var bytes: Data
    /// With the engine's colours and styles (VT); false: plain text.
    public var styled: Bool

    public init(bytes: Data, styled: Bool) {
        self.bytes = bytes
        self.styled = styled
    }
}

@MainActor
public final class EngineTab {
    public let view: AppTerminalView
    public let session: InMemoryTerminalSession
    public let pty: PTYProcess
    public let launch: ShellLaunch
    /// The shell's folder on this Mac (OSC 7). Folders reported by another host (ssh) are ignored.
    public private(set) var workingDirectory: String?
    /// The last OSC 7 came from another host: what the pane shows lives there.
    public private(set) var workingDirectoryIsRemote = false
    /// The engine's hover link (nil when it ends) and pointer shape (OSC 22 or its own), on the main queue.
    public var onHoverLink: ((String?) -> Void)? {
        get { delegateProxy.onHoverLink }
        set { delegateProxy.onHoverLink = newValue }
    }

    public var onMouseShape: ((TerminalMouseShape) -> Void)? {
        get { delegateProxy.onMouseShape }
        set { delegateProxy.onMouseShape = newValue }
    }

    /// Decides what the engine's own link opening does (OSC 8 under ⌘-click). Return true when handled; nil keeps
    /// today's rule (web and mail to the default app).
    public var openURL: ((String, TerminalOpenURLKind) -> Bool)? {
        get { delegateProxy.openURL }
        set { delegateProxy.openURL = newValue }
    }

    /// A program in the tab wants to put a text on the clipboard. The answer goes to the request; without a listener, or when
    /// the request is dropped, it is no.
    public var onProgramCopy: ((TerminalClipboardConfirmationRequest) -> Void)? {
        get { delegateProxy.onProgramCopy }
        set { delegateProxy.onProgramCopy = newValue }
    }

    /// Called on the main queue after output was handed to the surface, at most once per main-queue turn, and only
    /// while `wantsOutputNotice` is on. Costs nothing while off.
    public var onOutput: (() -> Void)?
    public var wantsOutputNotice = false {
        didSet { pump.notice.want(wantsOutputNotice) }
    }
    /// Our scanner's events, on the main queue.
    public var onEvent: ((SideChannelEvent) -> Void)?
    /// libghostty's own delegate callbacks, described as text (for comparison and logs).
    public var onEngineCallback: ((String) -> Void)?
    public var onExit: ((Int32) -> Void)?

    private let pump: OutputPump
    private let delegateProxy = EngineDelegateProxy()

    /// Spawns the shell and builds the surface. The surface itself is created by libghostty
    /// when `view` is in a window with a non-zero size.
    public init(
        controller: TerminalController,
        launch: ShellLaunch,
        minimalStatusReply: Bool = false,
        backlogHighWater: Int = 4 << 20,
        backlogLowWater: Int = 1 << 20,
        makeView: @MainActor (NSRect) -> AppTerminalView = { AppTerminalView(frame: $0) },
        history: Data? = nil
    ) throws {
        self.launch = launch
        // The pty's queue label, for the debugger. l10n-scan: off
        let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 80, rows: 24), label: "tab")
        // l10n-scan: on
        self.pty = pty
        session = InMemoryTerminalSession(
            write: { data in pty.write(data) }, // keys, paste, and libghostty's own query replies
            resize: { viewport in
                pty.resize(PTYSize(
                    columns: viewport.columns,
                    rows: viewport.rows,
                    widthPixels: UInt16(clamping: viewport.widthPixels),
                    heightPixels: UInt16(clamping: viewport.heightPixels)
                ))
            }
        )
        pump = OutputPump(minimalStatusReply: minimalStatusReply)
        view = makeView(NSRect(x: 0, y: 0, width: 800, height: 480))

        let session = session
        let pump = pump
        // Backpressure: stop reading the PTY while the surface's parse queue is behind.
        session.setOutputBacklogHandler(highWater: backlogHighWater, lowWater: backlogLowWater) { backlogged in
            pty.setReadingSuspended(backlogged)
        }
        pty.onOutput = { [weak self] buffer in
            let events = pump.handle(buffer, pty: pty, session: session)
            if pump.notice.claim() {
                DispatchQueue.main.async {
                    pump.notice.delivered()
                    MainActor.assumeIsolated { self?.onOutput?() }
                }
            }
            guard !events.isEmpty else { return }
            DispatchQueue.main.async { self?.handle(events) }
        }
        pty.onExit = { [weak self] status, runtime in
            let milliseconds = UInt64(runtime.components.seconds) * 1000 + UInt64(runtime.components.attoseconds / 1_000_000_000_000_000)
            session.finish(exitCode: UInt32(bitPattern: PTYProcess.exitCode(from: status)), runtimeMilliseconds: milliseconds)
            DispatchQueue.main.async {
                self?.onExit?(PTYProcess.exitCode(from: status))
            }
        }

        delegateProxy.forward = { [weak self] text in self?.onEngineCallback?(text) }
        view.delegate = delegateProxy
        view.configuration = TerminalSurfaceOptions(backend: .inMemory(session))
        view.controller = controller
        // A restored tab's output (docs/v2/tabs.md, "Restoring tabs"): queued before the shell can print, so it lies in the
        // scrollback above the new prompt. Replayed history goes to the surface alone, past the side-channel scanner: no
        // events, no bell, no notice, no tool and no state come of it, and the engine answers none of its queries.
        if let history, !history.isEmpty { session.receiveReplay(history) }
        pty.start()
    }

    /// The user scrolled up into the scrollback, away from the newest lines (the notch's sounds count the pane as not looked
    /// at then).
    public var isScrolledBack: Bool { view.isScrolledBack }

    /// Hidden tabs stay mounted with their grid and scrollback; only rendering stops.
    public var isSurfaceVisible = true {
        didSet { view.setSurfaceVisible(isSurfaceVisible) }
    }

    /// Columns and rows as the engine has them now; nil until the surface exists.
    public var grid: (columns: Int, rows: Int)? {
        view.gridMetrics.map { (Int($0.columns), Int($0.rows)) }
    }

    /// One cell in points on the display the tab is on; nil until the surface exists.
    public var cellSize: CGSize? {
        view.gridMetrics.map { CGSize(width: Double($0.cellWidthPixels) / view.gridScale, height: Double($0.cellHeightPixels) / view.gridScale) }
    }

    /// The cell size changed: another font, size or line height, or a display with another scale.
    public var onCellSizeChange: (() -> Void)? {
        get { view.onCellSizeChange }
        set { view.onCellSizeChange = newValue }
    }

    /// Keys that answer a prompt from outside the terminal view (the notch's Evet/Hayır).
    /// They go through libghostty's key encoder, so a program that switched on the kitty
    /// keyboard protocol (Claude Code asks for it) gets Escape as `CSI 27 u`, not a bare ESC.
    public enum PromptKey: Sendable { case enter, escape, up, down, digit(Int) }

    @discardableResult
    public func press(_ key: PromptKey) -> Bool {
        switch key {
        case .enter: view.sendKey(TerminalKeyPress(.enter))
        case .escape: view.sendKey(TerminalKeyPress(.escape))
        case .up: view.sendKey(TerminalKeyPress(.arrowUp))
        case .down: view.sendKey(TerminalKeyPress(.arrowDown))
        case let .digit(value): TerminalKeyPress(typing: Character("\(max(0, min(9, value)))")).map { view.sendKey($0) } ?? false
        }
    }

    /// Raw bytes to the shell, bypassing key encoding (used by agents and tests).
    public func sendRaw(_ bytes: [UInt8]) { pty.write(bytes) }

    /// Bytes handed to the surface so far (queue-side counter, read racy but monotonic).
    public var bytesForwarded: UInt64 { pump.bytesForwarded }

    public func close() {
        pty.hangUp()
        view.removeFromSuperview()
    }

    // MARK: - The screen, for restored tabs

    /// What the pane shows, for its tab at the next launch: the normal screen and all of its scrollback as the engine holds
    /// them, with colours and styles (the engine's own `write_screen_file` in its VT form), else as plain text; nil without
    /// a surface. Only for the quit: it stops reading the shell and leaves the alternate screen first, so that what a
    /// full-screen program (vim, less, a full-screen agent) covers is read, not the program's own screen. The pane is not
    /// to be used afterwards.
    public func takeScreen() -> EngineScreen? {
        session.setOutputBacklogHandler(highWater: 2, lowWater: 1, nil)
        pty.setReadingSuspended(true)
        session.receiveReplay(Data(Self.leaveAlternateScreen.utf8))
        _ = session.waitForPendingOutput()
        if let styled = writeScreenFile() { return EngineScreen(bytes: styled, styled: true) }
        return view.readScreenText().map { EngineScreen(bytes: Data($0.utf8), styled: false) }
    }

    /// The screen and the scrollback as plain text, as they are now (checks and `ctl`).
    public func screenText() -> String? { view.readScreenText() }

    // l10n-scan: off (an escape sequence and the engine's action)
    /// DECRST 1049: back on the normal screen (also after 47 or 1047). On the normal screen it only restores the cursor.
    static let leaveAlternateScreen = "\u{1B}[?1049l"
    /// The engine's own action: the screen with its scrollback, as VT, into a temporary file it hands over as a link.
    static let writeScreenAction = "write_screen_file:open,vt"
    // l10n-scan: on

    /// The engine writes the screen into a file of its own and hands over the path as a link to open; the link is taken here
    /// and never opened (not by the engine, not by the smart links). The file and its folder go at once. The file is mapped,
    /// not read: of a full scrollback (several MB) only the newest part kept is touched.
    private func writeScreenFile() -> Data? {
        var path: String?
        delegateProxy.captureOpenURL = { path = $0 }
        defer { delegateProxy.captureOpenURL = nil }
        guard view.performEngineAction(Self.writeScreenAction), let path else { return nil }
        let file = path.hasPrefix("file://") ? URL(string: path) : URL(fileURLWithPath: path)
        guard let file, file.isFileURL else { return nil }
        lastScreenFile = file
        defer { Self.removeEngineFile(file) }
        return try? Data(contentsOf: file, options: .alwaysMapped)
    }

    /// The engine's file of the last `takeScreen`, gone by now (tests).
    private(set) var lastScreenFile: URL?

    /// The file, and the folder the engine made for it when that is empty now. Only inside the temporary folders.
    static func removeEngineFile(_ file: URL) {
        let resolved = file.resolvingSymlinksInPath()
        let temporary = [FileManager.default.temporaryDirectory, URL(fileURLWithPath: "/tmp")].map { $0.resolvingSymlinksInPath().path + "/" }
        guard temporary.contains(where: { resolved.path.hasPrefix($0) }) else { return }
        try? FileManager.default.removeItem(at: resolved)
        let folder = resolved.deletingLastPathComponent()
        if !temporary.contains(folder.path + "/") { rmdir(folder.path) } // only when empty
    }

    private func handle(_ events: [SideChannelEvent]) {
        for event in events {
            if case let .workingDirectory(host, path) = event {
                workingDirectoryIsRemote = !Self.isLocal(host: host)
                guard !workingDirectoryIsRemote else { continue }
                workingDirectory = path
            }
            onEvent?(event)
        }
    }

    private static let hostName: String = {
        var buffer = [CChar](repeating: 0, count: 256)
        guard gethostname(&buffer, buffer.count - 1) == 0 else { return "" }
        return String(decoding: buffer.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
    }()

    static func isLocal(host: String?) -> Bool {
        guard let host, !host.isEmpty, host != "localhost" else { return true }
        return host.caseInsensitiveCompare(hostName) == .orderedSame
    }
}

/// Receives libghostty's delegate callbacks for one surface.
@MainActor
final class EngineDelegateProxy: TerminalSurfaceTitleDelegate, TerminalSurfaceBellDelegate,
    TerminalSurfacePwdDelegate, TerminalSurfaceProgressReportDelegate,
    TerminalSurfaceDesktopNotificationDelegate, TerminalSurfaceCommandFinishedDelegate,
    TerminalSurfaceCloseDelegate, TerminalSurfaceOpenURLHandlingDelegate, TerminalSurfaceHoverLinkDelegate,
    TerminalSurfaceMouseShapeDelegate, TerminalSurfaceClipboardConfirmationDelegate
{
    var forward: ((String) -> Void)?
    /// Set for a moment while the screen is written to a file (`takeScreen`): the engine's link to that file comes here.
    var captureOpenURL: ((String) -> Void)?
    var onHoverLink: ((String?) -> Void)?
    var onMouseShape: ((TerminalMouseShape) -> Void)?
    var openURL: ((String, TerminalOpenURLKind) -> Bool)?
    var onProgramCopy: ((TerminalClipboardConfirmationRequest) -> Void)?

    func terminalDidRequestClipboardConfirmation(_ request: TerminalClipboardConfirmationRequest) {
        guard request.kind == .osc52Write, let onProgramCopy else { return request.respond(allow: false) }
        onProgramCopy(request)
    }

    func terminalDidUpdateHoverLink(_ url: String?) { onHoverLink?(url) }
    func terminalDidChangeMouseShape(_ shape: TerminalMouseShape) { onMouseShape?(shape) }

    func terminalDidChangeTitle(_ title: String) { forward?("title \(title)") }
    func terminalDidRingBell() { forward?("bell") }
    func terminalDidChangeWorkingDirectory(_ path: String) { forward?("pwd \(path)") }
    func terminalDidReportProgress(state: TerminalProgressState, percent: Int?) {
        forward?("progress \(state) \(percent.map(String.init) ?? "-")")
    }

    func terminalDidRequestDesktopNotification(title: String, body: String) {
        forward?("notification title=\(title) body=\(body)")
    }

    func terminalDidFinishCommand(exitCode: Int?, durationNanos: UInt64) {
        forward?("commandFinished exit=\(exitCode.map(String.init) ?? "-") durationMs=\(durationNanos / 1_000_000)")
    }

    func terminalDidClose(processAlive: Bool) { forward?("close processAlive=\(processAlive)") }

    /// Cmd-click on a link. Web and mail links go to the default app; everything else is ignored for now
    /// (returning false would let libghostty open it itself).
    func terminalShouldHandleOpenURL(_ url: String, kind: TerminalOpenURLKind) -> Bool {
        if let captureOpenURL {
            captureOpenURL(url)
            return true
        }
        if let openURL { return openURL(url, kind) }
        if let parsed = URL(string: url), ["http", "https", "mailto"].contains(parsed.scheme?.lowercased() ?? "") {
            NSWorkspace.shared.open(parsed)
        }
        return true
    }
}
