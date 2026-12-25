import AppKit

/// How the panel stands: in one of the three arrangements of design B (Konum menüsü), or free, where the user left it.
public enum PanelPreset: String, CaseIterable, Sendable {
    case ust, orta, tam
    /// Pulled at an edge or carried by hand. Nothing to choose: a hand on the panel leads here, an arrangement leads out.
    case free

    /// What there is to choose.
    public static let arrangements: [PanelPreset] = [.ust, .orta, .tam]

    public var label: String {
        switch self {
        case .ust: PanelKitStrings.top
        case .orta: PanelKitStrings.center
        case .tam: PanelKitStrings.full
        case .free: PanelKitStrings.free
        }
    }
}

/// Fixed sizes of design B (tasarim-raporlari.json, key "b", metrics).
public enum PanelMetrics {
    public static let gap: CGFloat = 12              // margin to screen edges and under the menu bar
    public static let sheetRadius: CGFloat = 26
    public static let capsuleRadius: CGFloat = 18
    public static let lensRadius: CGFloat = 15
    public static let chromeInset: CGFloat = 8       // tab capsule / tools inset from the sheet edge
    public static let chromeHeight: CGFloat = 36
    public static let chromeGap: CGFloat = 8         // between glass groups
    public static let lensInset: CGFloat = 3
    public static let toolsWidth: CGFloat = 78       // two buttons: position, settings (split comes later)
    public static let plusDiameter: CGFloat = 36
    public static let tabMin: CGFloat = 52           // tabs shrink below design B's 128 until a scrolling strip exists
    public static let tabMax: CGFloat = 212
    public static let gridTop: CGFloat = 52          // first full terminal row (8 + 36 + 8)
    public static let gridBottom: CGFloat = 12
    public static let sidePad: CGFloat = 18
    public static let cellHeight: CGFloat = 20       // Fira Code 14 pt, line height 1.4
    public static let cellWidth: CGFloat = 8.5       // the same on a 2x display; the engine reports the real one
    public static let positionMenuSize = CGSize(width: 272, height: 104)
    public static let resizeBand: CGFloat = 11       // where an edge can be grabbed, inside the empty margins
    public static let resizeTop: CGFloat = 8         // the same at the top, above the tab capsule and the tools
    public static let resizeCorner: CGFloat = 34     // reach of a corner along both edges
    public static let cornerRadii: ClosedRange<CGFloat> = 14 ... 34

    /// The radius of a shape `inset` points inside a rounded shape, so both curves share their centre. Never past a capsule.
    public static func concentric(_ outer: CGFloat, inset: CGFloat, height: CGFloat) -> CGFloat {
        min(height / 2, max(4, outer - inset))
    }
}

/// Geometry of one display in global AppKit coordinates (origin bottom-left of the primary display).
public struct ScreenGeometry: Sendable, Equatable {
    public let index: Int
    public let name: String
    /// Two displays of one make share a name, never this. 0 when macOS tells none.
    public let id: CGDirectDisplayID
    public let frame: CGRect
    public let menuBarHeight: CGFloat
    public let dock: DockRoom
    public let notchRect: CGRect?
    public let maxFPS: Int
    public let scale: CGFloat

    @MainActor
    public init(screen: NSScreen) {
        index = NSScreen.screens.firstIndex(of: screen) ?? 0
        name = screen.localizedName
        id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
        frame = screen.frame
        maxFPS = screen.maximumFramesPerSecond
        scale = screen.backingScaleFactor
        let mb = screen.frame.maxY - screen.visibleFrame.maxY
        menuBarHeight = max(mb, screen.safeAreaInsets.top > 0 ? screen.safeAreaInsets.top + 1 : 0)
        dock = DockRoom(on: screen)
        if let l = screen.auxiliaryTopLeftArea, let r = screen.auxiliaryTopRightArea, r.minX > l.maxX {
            let h = screen.safeAreaInsets.top > 0 ? screen.safeAreaInsets.top : l.height
            notchRect = CGRect(x: l.maxX, y: screen.frame.maxY - h, width: r.minX - l.maxX, height: h)
        } else {
            notchRect = nil
        }
    }

    /// For tests.
    init(index: Int = 0, name: String = "test", id: CGDirectDisplayID = 0, frame: CGRect, menuBarHeight: CGFloat, dock: DockRoom = .none, notchRect: CGRect?, maxFPS: Int = 120, scale: CGFloat = 2) {
        self.index = index
        self.name = name
        self.id = id
        self.frame = frame
        self.menuBarHeight = menuBarHeight
        self.dock = dock
        self.notchRect = notchRect
        self.maxFPS = maxFPS
        self.scale = scale
    }

    public var hasNotch: Bool { notchRect != nil }

    public func area(cell: CGSize) -> PanelArea { PanelArea(screen: frame, menuBarHeight: menuBarHeight, dock: dock, cell: cell) }

    /// Where the sheet is born and where it returns: the notch, or a small capsule at the top centre
    /// (design B on a display without a notch: 120 x 20 at y 2).
    public var dropOrigin: CGRect {
        if let n = notchRect { return n }
        return CGRect(x: frame.midX - 60, y: frame.maxY - 2 - 20, width: 120, height: 20)
    }

    /// Sheet frame for a preset at its default size (global coordinates).
    public func sheetFrame(preset: PanelPreset, cellHeight: CGFloat = PanelMetrics.cellHeight) -> CGRect {
        area(cell: CGSize(width: PanelMetrics.cellWidth, height: cellHeight)).frame(preset.defaultSize, preset: preset)
    }
}

extension DockRoom {
    /// macOS keeps the Dock's room over a full-screen app too, where the Dock itself is away: there it takes nothing.
    @MainActor
    init(on screen: NSScreen) {
        self.init(screen: screen.frame, visible: screen.visibleFrame)
        guard self != .none, let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return }
        if !Self.isOut(on: GlobalCoords.topLeft(screen.frame), dock: dock.processIdentifier, windows) { self = .none }
    }

    /// While the Dock is out, it has a window at its own level on that display. `display`: y down, as in the window list.
    static func isOut(on display: CGRect, dock: pid_t, _ windows: [[String: Any]]) -> Bool {
        windows.contains { w in
            guard (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == dock,
                  (w[kCGWindowLayer as String] as? NSNumber)?.intValue == Int(CGWindowLevelForKey(.dockWindow)),
                  let bounds = (w[kCGWindowBounds as String] as? NSDictionary).flatMap({ CGRect(dictionaryRepresentation: $0) }) else { return false }
            return bounds.intersects(display.insetBy(dx: 1, dy: 1))
        }
    }
}

public enum GlobalCoords {
    /// Height of the primary display; converts AppKit global rects to the top-left space used by `screencapture -R`.
    @MainActor public static var primaryMaxY: CGFloat { NSScreen.screens.first?.frame.maxY ?? 0 }

    @MainActor public static func topLeft(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: primaryMaxY - r.maxY, width: r.width, height: r.height)
    }
}

@MainActor
public func screenForPointer() -> NSScreen? {
    let p = NSEvent.mouseLocation
    return NSScreen.screens.first { NSMouseInRect(p, $0.frame, false) } ?? NSScreen.main
}

@inline(__always) func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
@inline(__always) func clamp01(_ v: CGFloat) -> CGFloat { min(1, max(0, v)) }
