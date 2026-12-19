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

@MainActor
public final class EngineTab {
    public let view: AppTerminalView
    public let session: InMemoryTerminalSession
    public let pty: PTYProcess
    public let launch: ShellLaunch
    /// OSC 7501 records of this tab, with the spec's lifetimes applied.
    public private(set) var statusStore = ProgramStatusStore()
    public private(set) var workingDirectory: String?
    public private(set) var lastExitCode: Int?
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
        backlogLowWater: Int = 1 << 20
    ) throws {
        self.launch = launch
        let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 80, rows: 24), label: "tab")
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
        view = AppTerminalView(frame: NSRect(x: 0, y: 0, width: 800, height: 480))

        let session = session
        let pump = pump
        // Backpressure: stop reading the PTY while the surface's parse queue is behind.
        session.setOutputBacklogHandler(highWater: backlogHighWater, lowWater: backlogLowWater) { backlogged in
            pty.setReadingSuspended(backlogged)
        }
        pty.onOutput = { [weak self] buffer in
            let events = pump.handle(buffer, pty: pty, session: session)
            guard !events.isEmpty else { return }
            DispatchQueue.main.async { self?.handle(events) }
        }
        pty.onExit = { [weak self] status, runtime in
            let milliseconds = UInt64(runtime.components.seconds) * 1000 + UInt64(runtime.components.attoseconds / 1_000_000_000_000_000)
            session.finish(exitCode: UInt32(bitPattern: PTYProcess.exitCode(from: status)), runtimeMilliseconds: milliseconds)
            DispatchQueue.main.async {
                guard let self else { return }
                self.statusStore.processExited()
                self.onExit?(PTYProcess.exitCode(from: status))
            }
        }

        delegateProxy.forward = { [weak self] text in self?.onEngineCallback?(text) }
        view.delegate = delegateProxy
        view.configuration = TerminalSurfaceOptions(backend: .inMemory(session))
        view.controller = controller
        pty.start()
    }

    /// Hidden tabs stay mounted with their grid and scrollback; only rendering stops.
    public var isSurfaceVisible = true {
        didSet { view.setSurfaceVisible(isSurfaceVisible) }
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

    private func handle(_ events: [SideChannelEvent]) {
        for event in events {
            switch event {
            case let .programStatus(report): statusStore.apply(report)
            case .semanticPrompt(.promptStart): statusStore.promptStarted()
            case let .semanticPrompt(.commandEnd(exitCode)): lastExitCode = exitCode
            case let .workingDirectory(_, path): workingDirectory = path
            case .fullReset: statusStore.fullReset()
            default: break
            }
            onEvent?(event)
        }
    }
}

/// Receives libghostty's delegate callbacks for one surface.
@MainActor
final class EngineDelegateProxy: TerminalSurfaceTitleDelegate, TerminalSurfaceBellDelegate,
    TerminalSurfacePwdDelegate, TerminalSurfaceProgressReportDelegate,
    TerminalSurfaceDesktopNotificationDelegate, TerminalSurfaceCommandFinishedDelegate,
    TerminalSurfaceCloseDelegate
{
    var forward: ((String) -> Void)?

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
}
