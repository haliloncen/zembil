import AppKit
import ApplicationServices

/// Diagnostics for Q6: where the menu-bar items are and who would receive a click at a point.
/// Uses Accessibility, so keep it out of the shipped (sandboxed) app; only the spike uses it.
public enum MenuBarProbe {
    public struct Item: Sendable {
        public var owner: String
        public var title: String
        /// AppKit global coordinates (origin bottom-left of the main display).
        public var frame: CGRect
        public var kind: String  // "menu" (visible), "hidden-menu" (another running app's menus) or "extra" (status item)
    }

    static func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
        var v: AnyObject?
        return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil
    }

    /// AX position/size use top-left global coordinates; convert to AppKit global.
    static func axFrame(_ e: AXUIElement) -> CGRect? {
        guard let p = attr(e, kAXPositionAttribute), let s = attr(e, kAXSizeAttribute) else { return nil }
        var pt = CGPoint.zero, sz = CGSize.zero
        // swiftlint:disable:next force_cast
        guard AXValueGetValue(p as! AXValue, .cgPoint, &pt), AXValueGetValue(s as! AXValue, .cgSize, &sz) else { return nil }
        let mainH = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: pt.x, y: mainH - pt.y - sz.height, width: sz.width, height: sz.height)
    }

    /// The front app's menus plus every app's status items ("menu extras").
    @MainActor
    public static func items() -> [Item] {
        var out: [Item] = []
        for app in NSWorkspace.shared.runningApplications where app.processIdentifier != getpid() {
            let ax = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(ax, 0.3)
            if let bar = attr(ax, "AXExtrasMenuBar") {
                // swiftlint:disable:next force_cast
                for k in attr(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
                    guard let f = axFrame(k) else { continue }
                    let title = (attr(k, kAXTitleAttribute) as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (attr(k, kAXDescriptionAttribute) as? String) ?? ""
                    out.append(Item(owner: app.localizedName ?? "?", title: title, frame: f, kind: "extra"))
                }
            }
        }
        // The visible menus belong to menuBarOwningApplication; frontmostApplication can differ (accessory apps, panels).
        // Other regular apps are listed as "hidden-menu": their menus show at the same place once they own the bar.
        let owner = NSWorkspace.shared.menuBarOwningApplication
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular || app == owner {
            let ax = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(ax, 0.3)
            guard let bar = attr(ax, kAXMenuBarAttribute) else { continue }
            // swiftlint:disable:next force_cast
            for k in attr(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
                guard let f = axFrame(k), f.width > 0 else { continue }
                out.append(Item(owner: app.localizedName ?? "?", title: attr(k, kAXTitleAttribute) as? String ?? "", frame: f, kind: app == owner ? "menu" : "hidden-menu"))
            }
        }
        return out.sorted { $0.frame.minX < $1.frame.minX }
    }

    public struct WindowHit: Sendable {
        public var number: Int
        public var owner: String
        public var pid: Int
        public var layer: Int
        public var name: String
    }

    /// The window that a mouse-down at `point` (AppKit global) would hit, as WindowServer reports it.
    @MainActor
    public static func windowAt(_ point: CGPoint) -> WindowHit {
        let n = NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0)
        return describe(n)
    }

    public static func describe(_ n: Int) -> WindowHit {
        guard n > 0, let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(n)) as? [[String: Any]], let w = list.first else {
            return WindowHit(number: n, owner: "-", pid: 0, layer: 0, name: "")
        }
        return WindowHit(
            number: n,
            owner: w[kCGWindowOwnerName as String] as? String ?? "?",
            pid: w[kCGWindowOwnerPID as String] as? Int ?? 0,
            layer: w[kCGWindowLayer as String] as? Int ?? 0,
            name: w[kCGWindowName as String] as? String ?? ""
        )
    }

    /// On-screen windows at a given CG layer (25 = status level). On macOS 27.3 status items are not separate layer-25 windows.
    public static func windows(layer: Int) -> [(owner: String, bounds: CGRect)] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { w in
            guard (w[kCGWindowLayer as String] as? Int) == layer else { return nil }
            let b = w[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
            return (w[kCGWindowOwnerName as String] as? String ?? "?", CGRect(x: b["X"] ?? 0, y: b["Y"] ?? 0, width: b["Width"] ?? 0, height: b["Height"] ?? 0))
        }
    }

    /// CG layer of one of our windows.
    public static func layer(ofWindow n: Int) -> Int? {
        guard let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(n)) as? [[String: Any]], let w = list.first else { return nil }
        return w[kCGWindowLayer as String] as? Int
    }

    /// The system-wide focused app and element, for checking that a click did not move keyboard focus.
    @MainActor
    public static func focusSnapshot() -> (app: String, element: String) {
        var app = "-", element = "-"
        if let front = NSWorkspace.shared.frontmostApplication {
            let ae = AXUIElementCreateApplication(front.processIdentifier)
            AXUIElementSetMessagingTimeout(ae, 0.5)
            app = front.bundleIdentifier ?? "pid \(front.processIdentifier)"
            if let e = attr(ae, kAXFocusedUIElementAttribute) {
                // swiftlint:disable:next force_cast
                let ee = e as! AXUIElement
                let role = attr(ee, kAXRoleAttribute) as? String ?? "?"
                let f = axFrame(ee).map { "\(Int($0.minX)),\(Int($0.minY)) \(Int($0.width))x\(Int($0.height))" } ?? "?"
                element = "\(role) @ \(f) hash \(CFHash(ee))"
            }
        }
        return (app, element)
    }
}
