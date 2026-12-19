import AccountKit
import AccountViewKit
import AppKit

// The accounts panel on the real screen, for the window server's own shadow and glass, which no off-screen picture shows
// (fix/v2-menubar-real-clicks: grey square corners outside the rounded panel). Over a backdrop window of its own, plain
// white or plain dark; each panel window is captured with its shadow (`screencapture -l`, no `-o`) and the backdrop's
// rectangle with what lies on it (`screencapture -R`). Nothing takes the keyboard, nothing activates, every window lets
// the clicks through; the caller holds the shared screen lock while it runs (about 1.1 s per picture).
//
//   accounts-demo screen <dir> [--theme dark|light|both] [--fill 0.5] [--layers]
//
// `--fill A`: a grey layer of alpha A over the panel's whole rectangle, inside its content view: a stand-in for anything
// of the content that reaches the corners (the key look's glass is thought to draw there; making the panel key here would
// take the keyboard of whoever sits at the Mac, so that look is not captured). The window server cuts the shadow from the window's pixels, so such a layer
// turns the shadow and its rim square; the panel's rounded clip (HangingPanel.cornerRadius) keeps it inside.
// `--layers`: the panel window's layer tree in the log.

@MainActor
final class OnScreenShots {
    struct Shot {
        let name: String
        let dark: Bool
        let contrast: Bool
        let transparency: Bool
        let backdropDark: Bool
    }

    let dir: String
    let service: AccountService
    let fill: CGFloat?
    let layers: Bool
    private var shots: [Shot]
    private var backdrop: NSPanel?
    private var controller: AccountsPanelController?
    private var fillLayer: CALayer?

    init(dir: String, themes: [Bool], service: AccountService, fill: CGFloat?, layers: Bool) {
        self.dir = dir
        self.service = service
        self.fill = fill
        self.layers = layers
        var list: [Shot] = []
        for dark in themes {
            for (look, contrast, transparency) in [("normal", false, false), ("transparency", false, true), ("contrast", true, false)] {
                for backdropDark in [false, true] {
                    list.append(Shot(name: "accounts-\(dark ? "dark" : "light")-\(look)-on-\(backdropDark ? "dark" : "white")\(fill == nil ? "" : "-fill")", dark: dark,
                                     contrast: contrast, transparency: transparency, backdropDark: backdropDark))
                }
            }
        }
        shots = list
    }

    func start() {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        next()
    }

    private func next() {
        guard !shots.isEmpty else {
            log("done")
            exit(0)
        }
        let shot = shots.removeFirst()
        show(shot)
        // The fade (0.18 s), the glass and the shadow settle first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [self] in
            capture(shot)
            fillLayer?.removeFromSuperlayer()
            controller?.close(animated: false)
            backdrop?.orderOut(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [self] in next() }
        }
    }

    private func show(_ shot: Shot) {
        NSApp.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        guard let screen = NSScreen.screens.first else { return }
        let made = controller ?? {
            let view = AccountsPanelView(service: service, theme: shot.dark ? .dark : .light)
            view.now = { now }
            view.display = .standard
            return AccountsPanelController(view: view)
        }()
        controller = made
        made.view.setDisplayOptions(contrast: shot.contrast, transparency: shot.transparency, motion: true)
        made.view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 10)
        made.view.refresh(animated: false)
        let v = screen.visibleFrame
        let size = NSSize(width: AccountsPanelView.width + 160, height: min(made.view.preferredHeight() + 140, v.height - 80))
        let frame = NSRect(x: (v.midX - size.width / 2).rounded(), y: v.maxY - 40 - size.height, width: size.width, height: size.height)
        backdrop = backdrop ?? backdropPanel()
        backdrop?.backgroundColor = shot.backdropDark ? NSColor(srgbRed: 0.11, green: 0.11, blue: 0.12, alpha: 1) : .white
        backdrop?.setFrame(frame, display: true)
        backdrop?.orderFrontRegardless()
        made.open(at: NSRect(x: frame.midX - 1, y: frame.maxY - 40, width: 2, height: 0), screen: screen, takesKey: false)
        // The owner may click while it shows: the panel lets clicks through to what is under it.
        made.windowForTesting?.ignoresMouseEvents = true
        if let fill, let root = made.windowForTesting?.contentView?.layer {
            let l = CALayer()
            l.frame = root.bounds
            l.backgroundColor = NSColor(white: 0.5, alpha: fill).cgColor
            root.addSublayer(l)
            fillLayer = l
        }
    }

    private func capture(_ shot: Shot) {
        guard let panel = controller?.windowForTesting, let backdrop else { return }
        if layers, let root = panel.contentView?.superview?.layer { dumpLayers(root, depth: 0) }
        screenshots(window: panel, backdrop: backdrop, base: "\(dir)/\(shot.name)")
        log("\(shot.name): window \(panel.windowNumber) frame \(NSStringFromRect(panel.frame)) shadow \(panel.hasShadow) opaque \(panel.isOpaque)")
    }
}

/// The window with its shadow, and the backdrop's rectangle as it is on the screen.
@MainActor
func screenshots(window: NSWindow, backdrop: NSWindow, base: String) {
    screencapture(["-x", "-l", "\(window.windowNumber)", "\(base)-window.png"])
    guard let main = NSScreen.screens.first else { return }
    let r = backdrop.frame
    screencapture(["-x", "-R", "\(Int(r.minX)),\(Int(main.frame.maxY - r.maxY)),\(Int(r.width)),\(Int(r.height))", "\(base)-region.png"])
}

func screencapture(_ arguments: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    p.arguments = arguments
    do {
        try p.run()
        p.waitUntilExit()
    } catch {
        log("screencapture: \(error)")
    }
}

/// A plain backdrop under the panel's level, taking no clicks and never the keyboard.
@MainActor
func backdropPanel() -> NSPanel {
    let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.isReleasedWhenClosed = false
    p.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue - 1)
    p.isOpaque = true
    p.hasShadow = false
    p.ignoresMouseEvents = true
    p.hidesOnDeactivate = false
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    p.animationBehavior = .none
    return p
}

/// The layer tree: what could put pixels into the panel's corners.
@MainActor
func dumpLayers(_ layer: CALayer, depth: Int) {
    guard depth < 9 else { return }
    let bg = layer.backgroundColor.map { String(format: "%.2f", $0.alpha) } ?? "-"
    let marks = [layer.masksToBounds ? "clips" : nil, layer.cornerRadius > 0 ? "radius \(Int(layer.cornerRadius))" : nil,
                 layer.shadowOpacity > 0 ? "shadow \(layer.shadowOpacity)/\(Int(layer.shadowRadius))" : nil, layer.mask != nil ? "mask" : nil,
                 (layer.filters?.isEmpty == false) ? "filters" : nil, layer.isHidden ? "hidden" : nil, layer.opacity < 1 ? "opacity \(layer.opacity)" : nil]
        .compactMap { $0 }.joined(separator: " ")
    log(String(repeating: "  ", count: depth) + "\(type(of: layer)) \(NSStringFromRect(layer.frame)) bg \(bg) \(marks) · \(layer.delegate.map { "\(type(of: $0))" } ?? "-")")
    for sub in layer.sublayers ?? [] { dumpLayers(sub, depth: depth + 1) }
}
