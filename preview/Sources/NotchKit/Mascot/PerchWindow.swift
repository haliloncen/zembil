import AppKit

/// The click-through window a mascot hangs in. It lies under the island's own window, so the black shape covers whatever is
/// pulled up behind the edge, and it never takes a click, not even while a card is open.
@MainActor
final class PerchWindow {
    let panel = IslandPanel()
    private let host = FlippedView(frame: .zero)
    private var trim: Task<Void, Never>?

    /// Wide enough for the loop, deep enough for everything below the edge.
    nonisolated static let width: CGFloat = 100
    nonisolated static let below: CGFloat = 27

    init(_ mascot: MascotView, level: NSWindow.Level) {
        panel.ignoresMouseEvents = true
        panel.level = level
        panel.setAccessibilityElement(false)
        host.layer?.masksToBounds = true
        panel.contentView = host
        mascot.frame = CGRect(x: 0, y: 0, width: Self.width, height: IslandRootView.stageSize.height)
        mascot.autoresizingMask = []
        host.addSubview(mascot)
    }

    /// Makes room for an edge `edge` points below the top of the screen. Returns the x of `centerX` inside the window.
    /// The frame grows at once and shrinks after the island has settled, so nothing is cut while it moves.
    func place(centerX: CGFloat, screenTop: CGFloat, edge: CGFloat, over island: NSWindow) -> CGFloat {
        let x = floor(centerX - Self.width / 2), h = ceil(edge + Self.below)
        let frame = CGRect(x: x, y: screenTop - h, width: Self.width, height: h)
        trim?.cancel()
        if panel.frame.height > h, panel.isVisible, panel.frame.minX == x {
            trim = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(IslandSpring.settle))
                guard !Task.isCancelled else { return }
                self?.panel.setFrame(frame, display: false)
            }
        } else if panel.frame != frame {
            panel.setFrame(frame, display: false)
        }
        if !panel.isVisible { panel.order(.below, relativeTo: island.windowNumber) }
        return centerX - x
    }

    func close() {
        trim?.cancel()
        panel.orderOut(nil)
        panel.close()
    }
}
