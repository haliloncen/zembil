import AppKit
import EngineKit
import GhosttyTerminalFixed
import PtyKit

/// What the shell hears of size changes: the first at once, then at most one per interval, and always the last one.
final class PTYSizeGate: @unchecked Sendable {
    private let lock = NSLock()
    private let pty: PTYProcess
    private var waiting: PTYSize?
    private var isOpen = true
    var interval: TimeInterval
    private(set) var sent = 0
    private(set) var asked = 0

    init(pty: PTYProcess, interval: TimeInterval) {
        self.pty = pty
        self.interval = interval
    }

    func resize(_ size: PTYSize) {
        lock.withLock {
            asked += 1
            guard interval > 0 else { send(size); return }
            if isOpen { send(size); close() } else { waiting = size }
        }
    }

    private func send(_ size: PTYSize) {
        sent += 1
        pty.resize(size)
    }

    private func close() {
        isOpen = false
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + interval) { [self] in
            lock.withLock {
                guard let size = waiting else { isOpen = true; return }
                waiting = nil
                send(size)
                close()
            }
        }
    }

    func reset() { lock.withLock { sent = 0; asked = 0 } }
}

private final class CellBox: @unchecked Sendable {
    private let lock = NSLock()
    private var last = CGSize.zero
    /// Set before the shell starts, then only read.
    var changed: (@MainActor (CGSize) -> Void)?

    func report(_ size: CGSize) {
        let isNew = lock.withLock { defer { last = size }; return size != last && size.width > 0 }
        if isNew { DispatchQueue.main.async { self.changed?(size) } }
    }
}

/// A terminal like EngineTab, with the size gate in between.
@MainActor
final class DemoPane {
    let view: AppTerminalView
    let pty: PTYProcess
    let gate: PTYSizeGate
    private let session: InMemoryTerminalSession
    /// Size of one character in pixels, whenever the grid changes.
    var onCell: (@MainActor (CGSize) -> Void)?

    init(controller: EngineKitController, launch: ShellLaunch, ptyInterval: TimeInterval) throws {
        let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 80, rows: 24), label: "pane")
        let gate = PTYSizeGate(pty: pty, interval: ptyInterval)
        let cell = CellBox()
        let session = InMemoryTerminalSession(
            write: { pty.write($0) },
            resize: { cell.report(CGSize(width: Int($0.cellWidthPixels), height: Int($0.cellHeightPixels))); gate.resize(PTYSize(columns: $0.columns, rows: $0.rows, widthPixels: UInt16(clamping: $0.widthPixels), heightPixels: UInt16(clamping: $0.heightPixels))) })
        self.pty = pty
        self.gate = gate
        self.session = session
        view = AppTerminalView(frame: CGRect(x: 0, y: 0, width: 800, height: 480))
        session.setOutputBacklogHandler(highWater: 4 << 20, lowWater: 1 << 20) { pty.setReadingSuspended($0) }
        pty.onOutput = { session.receive(Data($0)) }
        pty.onExit = { status, _ in session.finish(exitCode: UInt32(bitPattern: PTYProcess.exitCode(from: status)), runtimeMilliseconds: 0) }
        view.configuration = TerminalSurfaceOptions(backend: .inMemory(session))
        view.controller = controller
        cell.changed = { [weak self] in self?.onCell?($0) }
        pty.start()
    }

    func type(_ text: String) { pty.write(Array(text.utf8)) }
    var screenText: String { session.readViewportText() ?? "" }

    func close() {
        pty.hangUp()
        view.removeFromSuperview()
    }
}
