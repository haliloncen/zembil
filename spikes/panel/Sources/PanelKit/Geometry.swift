import AppKit

/// Position presets of design B (Konum menüsü).
public enum PanelPreset: String, CaseIterable, Sendable {
    case ust, orta, tam

    public var label: String {
        switch self {
        case .ust: "Üst"
        case .orta: "Orta"
        case .tam: "Tam"
        }
    }

    /// Width and height in percent of the usable area (design B `S.size`).
    public var sizePercent: (w: CGFloat, h: CGFloat) {
        switch self {
        case .ust: (100, 66.4)
        case .orta: (72, 70)
        case .tam: (100, 100)
        }
    }

    public var symbolName: String {
        switch self {
        case .ust: "rectangle.topthird.inset.filled"
        case .orta: "rectangle.center.inset.filled"
        case .tam: "rectangle.inset.filled"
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
    public static let toolsWidth: CGFloat = 114
    public static let plusDiameter: CGFloat = 36
    public static let tabMin: CGFloat = 128
    public static let tabMax: CGFloat = 212
    public static let gridTop: CGFloat = 52          // first full terminal row (8 + 36 + 8)
    public static let gridBottom: CGFloat = 12
    public static let sidePad: CGFloat = 18
    public static let cellHeight: CGFloat = 20       // Fira Code 14 pt, line height 1.4
    public static let positionMenuSize = CGSize(width: 272, height: 104)
}

/// Geometry of one display in global AppKit coordinates (origin bottom-left of the primary display).
public struct ScreenGeometry: Sendable, Equatable {
    public let index: Int
    public let name: String
    public let frame: CGRect
    public let menuBarHeight: CGFloat
    public let notchRect: CGRect?
    public let maxFPS: Int
    public let scale: CGFloat

    @MainActor
    public init(screen: NSScreen) {
        index = NSScreen.screens.firstIndex(of: screen) ?? 0
        name = screen.localizedName
        frame = screen.frame
        maxFPS = screen.maximumFramesPerSecond
        scale = screen.backingScaleFactor
        let mb = screen.frame.maxY - screen.visibleFrame.maxY
        menuBarHeight = max(mb, screen.safeAreaInsets.top > 0 ? screen.safeAreaInsets.top + 1 : 0)
        if let l = screen.auxiliaryTopLeftArea, let r = screen.auxiliaryTopRightArea, r.minX > l.maxX {
            let h = screen.safeAreaInsets.top > 0 ? screen.safeAreaInsets.top : l.height
            notchRect = CGRect(x: l.maxX, y: screen.frame.maxY - h, width: r.minX - l.maxX, height: h)
        } else {
            notchRect = nil
        }
    }

    public var hasNotch: Bool { notchRect != nil }

    /// Where the sheet is born and where it returns: the notch, or a small capsule at the top centre
    /// (design B on a display without a notch: 120 x 20 at y 2).
    public var dropOrigin: CGRect {
        if let n = notchRect { return n }
        return CGRect(x: frame.midX - 60, y: frame.maxY - 2 - 20, width: 120, height: 20)
    }

    /// Sheet frame for a preset (global coordinates). Mirrors design B `target()`:
    /// height snaps to whole rows, Üst and Tam hang under the menu bar, Orta is centred.
    public func sheetFrame(preset: PanelPreset, cellHeight: CGFloat = PanelMetrics.cellHeight) -> CGRect {
        let g = PanelMetrics.gap
        let usableW = frame.width - 2 * g
        let usableH = frame.height - menuBarHeight - 2 * g
        let p = preset.sizePercent
        let w = (usableW * p.w / 100 / 2).rounded() * 2
        let fixed = PanelMetrics.gridTop + PanelMetrics.gridBottom
        let snap: (CGFloat) -> CGFloat = { h in ((h - fixed) / cellHeight).rounded() * cellHeight + fixed }
        let h = (preset == .tam && p.h >= 99.5) ? usableH : min(usableH, snap(usableH * p.h / 100))
        let xTL = ((frame.width - w) / 2).rounded()
        let yTL = preset == .orta ? (menuBarHeight + g + (usableH - h) / 2).rounded() : menuBarHeight + g
        return CGRect(x: frame.minX + xTL, y: frame.maxY - yTL - h, width: w, height: h)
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
