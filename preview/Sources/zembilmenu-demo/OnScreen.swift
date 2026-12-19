import AccountViewKit
import AppKit
import ZembilMenuKit

// Zembil's panel on the real screen, for the window server's own shadow and glass, which no off-screen picture shows
// (fix/v2-menubar-real-clicks: grey square corners outside the rounded panel). Over a backdrop window of its own, plain
// white or plain dark; each panel window is captured with its shadow (`screencapture -l`, no `-o`) and the backdrop's
// rectangle with what lies on it (`screencapture -R`). Nothing takes the keyboard, nothing activates, every window lets
// the clicks through; the caller holds the shared screen lock while it runs (about 1.1 s per picture).
//
//   zembilmenu-demo screen <dir> [--theme dark|light|both] [--tabs 3] [--accounts] [--fill 0.5]
//
// `--fill A`: a grey layer of alpha A over the panel's whole rectangle, inside its content view, as accounts-demo's: a
// stand-in for anything of the content that reaches the corners (the key look's glass is thought to; that look is not
// captured), which turns the window server's shadow and rim square unless the panel clips its content round
// (HangingPanel.cornerRadius).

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
    let options: Options
    private var shots: [Shot]
    private var backdrop: NSPanel?
    private var controller: ZembilMenuController?
    private var current: Shot?
    private var fillLayer: CALayer?

    init(dir: String, themes: [Bool], options: Options) {
        self.dir = dir
        self.options = options
        var list: [Shot] = []
        for dark in themes {
            for (look, contrast, transparency) in [("normal", false, false), ("transparency", false, true), ("contrast", true, false)] {
                for backdropDark in [false, true] {
                    list.append(Shot(name: "zembil-\(dark ? "dark" : "light")-\(look)-on-\(backdropDark ? "dark" : "white")\(options.fill == nil ? "" : "-fill")",
                                     dark: dark, contrast: contrast, transparency: transparency, backdropDark: backdropDark))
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [self] in
            capture(shot)
            fillLayer?.removeFromSuperlayer()
            controller?.close(animated: false)
            backdrop?.orderOut(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [self] in next() }
        }
    }

    private func show(_ shot: Shot) {
        current = shot
        NSApp.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        guard let screen = NSScreen.screens.first else { return }
        let state = makeState(options)
        let made = controller ?? ZembilMenuController(state: { state })
        controller = made
        made.lookFor = { [unowned self] _ in
            let s = current ?? shot
            return PanelLook(theme: s.dark ? .dark : .light, contrast: s.contrast, transparency: s.transparency, motion: true)
        }
        let v = screen.visibleFrame
        let size = NSSize(width: ZembilMenuView.width + 160, height: min(made.view.preferredHeight() + 140, v.height - 80))
        let frame = NSRect(x: (v.midX - size.width / 2).rounded(), y: v.maxY - 40 - size.height, width: size.width, height: size.height)
        backdrop = backdrop ?? backdropPanel()
        backdrop?.backgroundColor = shot.backdropDark ? NSColor(srgbRed: 0.11, green: 0.11, blue: 0.12, alpha: 1) : .white
        backdrop?.setFrame(frame, display: true)
        backdrop?.orderFrontRegardless()
        made.open(below: NSRect(x: frame.midX - 1, y: frame.maxY - 40, width: 2, height: 0), screen: screen, takeKey: false)
        made.windowForTesting?.ignoresMouseEvents = true
        if let fill = options.fill, let root = made.windowForTesting?.contentView?.layer {
            let l = CALayer()
            l.frame = root.bounds
            l.backgroundColor = NSColor(white: 0.5, alpha: fill).cgColor
            root.addSublayer(l)
            fillLayer = l
        }
    }

    private func capture(_ shot: Shot) {
        guard let panel = controller?.windowForTesting, let backdrop, let main = NSScreen.screens.first else { return }
        let base = "\(dir)/\(shot.name)"
        screencapture(["-x", "-l", "\(panel.windowNumber)", "\(base)-window.png"])
        let r = backdrop.frame
        screencapture(["-x", "-R", "\(Int(r.minX)),\(Int(main.frame.maxY - r.maxY)),\(Int(r.width)),\(Int(r.height))", "\(base)-region.png"])
        log("\(shot.name): window \(panel.windowNumber) frame \(NSStringFromRect(panel.frame)) shadow \(panel.hasShadow) opaque \(panel.isOpaque)")
    }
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
