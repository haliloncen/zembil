// The notch island with its mascot, alone. Accessory app: it never activates, takes no keyboard and no pointer.
//
// Offline:  mascot-demo --sheet out.png [--kind cat] [--unit 3] [--backing 2] [--columns 8] [--only 0-6] [--bare] [--light]
//           mascot-demo --strip out.png --kind cat --gesture stretch [--mood idle] [--from asleep] [--fps 15] [--unit 2]
// In its real place (--place below|beside, --wall dusk|light|dark|black):
//           mascot-demo --moods out.png --kind bat · --moments out.png --list idle,busy:work@0.6 · --film out.png --gesture joy --mood done
//           mascot-demo --cast out.png          everybody in every mood, enlarged and at real size
//           mascot-demo --cost                  what drawing one step costs
//           mascot-demo --ending out.png --kind zembil --end content|worn|sulk   ("enough" after a game with the pointer)
//           mascot-demo --lively out.png --kind cat [--energy normal] [--light]   eyes following, start, boop, perk, the jolts
//           mascot-demo --menu out.png [--light] [--hover stroll]   its right-click menu (-AppleLanguages '(tr)' for Turkish)
//           mascot-demo --gazecost [--kind cat] [--seconds 10]   the cost of the eyes following a pretended pointer, off screen
// Live:     mascot-demo [--kind bat] [--energy normal] [--seconds 60]      driven by `ctl mascot <cmd> [arg]`
//   kind cursor|cat|bat|drop|flame|zembil|none   energy calm|normal|playful   do <gesture>   hover on|off   click
//   state idle|busy|done|failed|waiting [pct] [tab=N] [name=…] [text=…]   clear [tab]   panel open|closed
//   pause|resume displaysAsleep|sessionAway|menuBarHidden|windowHidden   simulate sleep|wake|session-off|session-on
//   display auto|plain|N|plainN   minimum S   card S   details on|off   status on|off   capsule on|off
//   place below|beside   pointer DX DY|off (a pretended pointer, from the middle of the notch's edge)   windows X,Y,W,H …|off
//   perchcost   picker on|off [light]   edge on|off   info   scan   menubar   log on|off   quit
// The capsule (docs/v2/capsule.md): `--ctl name` listens to another target, so two demos do not hear each other.
//   show run|long|bar|many|wait|done|failed|told|none      a ready state; `state` takes what=… ago=<s> too (what=a_b for spaces)
//   stage bright|dark|busy|off [N]   a painted piece of wallpaper behind the island of display N, under the menu bar's level or over it
//   bar 24|30|37|0|own               the menu bar height of displays without a notch; looks contrast solid still | off
//   film out [n] [fps] [command …]   n pictures of that piece while the command happens; `slow 8` makes the capsule's movement eight times slower
// Offline:  mascot-demo --capsules out.png [--times 3600@3660,…] [--screen 1920] [--bar 30] [--backing 2] [--light]   the running time laid out, then stepped on
//           mascot-demo --capsule-film out.png --move grow|close|open [--frames 16] [--fps 60]   a movement frame by frame (close, open: Reduce Motion)
//   stroll <outing> [fast] | stroll list   strollinfo   (a walk along the menu bar by name; fast: three times the speed)
//   Offline: mascot-demo --stroll out.png --kind cat --outing tunnel [--fps 12] [--follow 90 | --view X,Y,W,H] [--hurry S]
//   tease wiggle|jabs|circles|scribble [seconds]   path "t:x,y t:x,y …"   (a pretended pointer around the creature, points, y down)
//   glide X Y R HZ SECONDS   (a pretended pointer circling X,Y around the creature without a timer: only the pointer watch's looks see it)
//   pointerinfo   (who listens to the pointer, which monitors are installed, wakes and looks so far)
//   boop | rightclick   (a click on the creature, the pretended pointer on it)   menu stroll|play   menuinfo
import AppKit
import ImageIO
import NotchKit
import UniformTypeIdentifiers

setvbuf(stdout, nil, _IOLBF, 0)
let args = Array(CommandLine.arguments.dropFirst())
func value(_ key: String) -> String? { args.firstIndex(of: key).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
func number(_ key: String, _ fallback: Double) -> CGFloat { CGFloat(value(key).flatMap(Double.init) ?? fallback) }

let target = value("--ctl") ?? "mascot"

func log(_ s: String) {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss.SSS"
    print("[\(f.string(from: Date()))] \(s)")
}

func write(_ image: CGImage?, to path: String) {
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        print("image: failed")
        exit(1)
    }
    CGImageDestinationAddImage(out, image, nil)
    print("image \(image.width)x\(image.height) written: \(CGImageDestinationFinalize(out))")
}

@MainActor
final class Demo: NSObject {
    let island: NotchIsland
    private var edge: NSPanel?
    private var picker: NSPanel?
    private var verbose = true
    private var stage: NSPanel?
    private var wall = "bright"

    override init() {
        island = NotchIsland()
        super.init()
        island.statusItemPolicy = .off
        island.onLog = { [weak self] in if self?.verbose ?? false { log($0) } }
        island.onEvent = { log("event: \($0.line)") }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"), object: target, suspensionBehavior: .deliverImmediately)
    }

    @objc private func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        log("ctl: \(cmd) \(arg)")
        handle(cmd, arg)
    }

    func handle(_ cmd: String, _ arg: String) {
        let words = arg.split(separator: " ").map(String.init), first = words.first ?? ""
        switch cmd {
        case "kind": island.mascot = MascotKind(rawValue: first)
        case "energy": island.mascotEnergy = MascotEnergy(rawValue: first) ?? .normal
        case "do": log("do \(first): \(island.performForTesting(first))")
        case "hover": island.setHoverForTesting(first != "off")
        case "click": island.clickForTesting()
        case "place": island.mascotPlace = MascotPerch(rawValue: first) ?? .below
        case "pointer":
            let n = words.compactMap(Double.init)
            let edge = island.presenterInfo.first { $0.geometry.kind == .notch }.map { CGPoint(x: $0.geometry.centerX, y: $0.shapeFrame.minY) }
            island.pointerForTesting(n.count == 2 ? edge.map { CGPoint(x: $0.x + n[0], y: $0.y - n[1]) } : nil)
        case "perchcost":
            let c = island.perchCostForTesting()
            log(String(format: "pointer movement %.1f us far, %.1f us near; look at the windows %.2f ms", c.far, c.close, c.look))
        case "windows":
            let rects = words.map { $0.split(separator: ",").compactMap { Double($0) } }.filter { $0.count == 4 }.map { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) }
            island.windowsForTesting(first == "off" || rects.isEmpty ? nil : rects)
        case "state": state(arg)
        case "show": ready(first)
        case "slow": NotchIsland.slowMotionForTesting = Double(first) ?? 1
        case "bar": island.menuBarForTesting = Double(first).map { CGFloat($0) }
        case "looks":
            func on(_ k: String) -> Bool? { words.contains(k) ? true : words.contains("no" + k) ? false : nil }
            island.displayOptionsForTesting(contrast: on("contrast"), transparency: on("solid"), motion: on("still"))
        case "stage": showStage(first, display: words.count > 1 ? Int(words[1]) : nil)
        case "film": film(to: first, count: words.count > 1 ? Int(words[1]) ?? 12 : 12, fps: words.count > 2 ? Double(words[2]) ?? 30 : 30, then: Array(words.dropFirst(3)))
        case "clear": if first.isEmpty { island.clearAll() } else { island.clear(tab: first) }
        case "panel": island.isPanelOpen = first == "open"
        case "pause", "resume": log("\(cmd) \(first): \(island.pauseForTesting(first, cmd == "pause"))")
        case "simulate":
            // Posted inside this process only: nobody else hears it.
            let names: [String: Notification.Name] = ["sleep": NSWorkspace.screensDidSleepNotification, "wake": NSWorkspace.screensDidWakeNotification,
                                                      "session-off": NSWorkspace.sessionDidResignActiveNotification, "session-on": NSWorkspace.sessionDidBecomeActiveNotification]
            if let name = names[first] { NSWorkspace.shared.notificationCenter.post(name: name, object: NSWorkspace.shared) }
        case "display":
            if first == "plain" { island.displayPolicy = .plainEverywhere }
            else if first.hasPrefix("plain"), let i = Int(first.dropFirst(5)) { island.displayPolicy = .screenPlain(i) }
            else if let i = Int(first) { island.displayPolicy = .screen(i) } else { island.displayPolicy = .auto }
        case "minimum": island.minimumSeconds = Double(first) ?? 0
        case "card": island.cardSeconds = Double(first) ?? 5
        case "details": island.hoverDetails = first != "off"
        case "status": island.showsStatus = first != "off"
        case "capsule": island.capsuleWithoutNotch = first != "off"
        case "picker": showPicker(first != "off", light: words.contains("light"))
        case "edge": showEdge(first != "off")
        case "info": info()
        case "tease": tease(first, Double(words.dropFirst().first ?? "") ?? 12)
        case "path":
            if let p = PlaySheet.Path(arg) { island.playPathForTesting(p.keys) } else { log("path: cannot read \(arg)") }
        case "play": log("play \(island.playStage)")
        case "stroll":
            // stroll <name> [fast] · stroll list
            if first == "list" { log("strolls \(island.mascot.map { NotchIsland.strollOutings($0) } ?? [])"); break }
            log("stroll \(first): \(island.strollForTesting(first, speed: words.contains("fast") ? 3 : 1))")
        case "strollinfo": log(island.strollInfo)
        case "pointerinfo": log(island.pointerInfo)
        case "boop": island.clickMascotForTesting(right: false)
        case "rightclick": island.clickMascotForTesting(right: true)
        case "menu": log("menu \(first): \(island.chooseMascotMenuForTesting(MascotMenuItem(rawValue: first) ?? .play))")
        case "menuinfo": log(island.mascotMenuInfo)
        case "glide":
            let n = arg.split(separator: " ").compactMap { Double($0) }
            if n.count == 5 { log("glide: \(island.glidePointerForTesting(around: CGPoint(x: n[0], y: n[1]), radius: n[2], hz: n[3], seconds: n[4]))") } else { log("glide X Y R HZ SECONDS") }
        case "scan": scan()
        case "barprobe": barProbe(seconds: Double(first) ?? 1, then: Array(words.dropFirst()))
        case "menubar": menuBar()
        case "log": verbose = first != "off"
        case "quit":
            island.invalidate()
            NSApp.terminate(nil)
        default: log("unknown command \(cmd)")
        }
    }

    private func state(_ arg: String) {
        let (head, text) = arg.range(of: "text=").map { (String(arg[..<$0.lowerBound]), String(arg[$0.upperBound...])) } ?? (arg, "")
        let words = head.split(separator: " ").map(String.init)
        guard let first = words.first, let state = NotchState(rawValue: first) else { log("state: ?"); return }
        func field(_ key: String) -> String? { words.first { $0.hasPrefix(key + "=") }.map { String($0.dropFirst(key.count + 1)) } }
        let samples: [NotchState: (String, String)] = [.busy: ("pnpm test", ""), .done: ("test", "pnpm test · 214 test · 1 dk 42 sn"),
                                                       .failed: ("test", "test/arama/dizin.test.ts:48"), .waiting: ("claude", "pnpm db:gecis --ortam test")]
        let percent = words.dropFirst().compactMap(Double.init).first
        island.show(state, tab: field("tab") ?? "1", name: field("name") ?? samples[state]?.0, text: text.isEmpty ? samples[state]?.1 : text, progress: percent.map { $0 / 100 },
                    what: field("what")?.replacingOccurrences(of: "_", with: " "), elapsed: field("ago").flatMap(Double.init))
    }

    /// What the app reports in everyday work.
    private func ready(_ name: String) {
        func claude(_ tab: String = "1", ago: Double) { island.show(.busy, tab: tab, name: "zembil", headline: "Claude Code çalışıyor", what: "Claude Code", elapsed: ago) }
        switch name {
        case "run": claude(ago: 42)
        case "hour": claude(ago: 3845)
        case "long": island.show(.busy, tab: "1", name: "mac-terminal", text: "/usr/local/bin/python3 scripts/egitim_verisi_hazirla.py --ortam test --hepsi", what: "/usr/local/bin/python3 scripts/egitim_verisi_hazirla.py --ortam test --hepsi", elapsed: 728)
        case "bar": island.show(.busy, tab: "1", name: "web", text: "pnpm build", progress: 0.66, what: "pnpm build", elapsed: 20)
        case "many":
            island.show(.busy, tab: "2", name: "web", text: "pnpm build", progress: 0.4, what: "pnpm build", elapsed: 64)
            island.show(.busy, tab: "3", name: "api", headline: "Codex çalışıyor", what: "Codex", elapsed: 511)
            claude(ago: 42)
        case "wait": island.show(.waiting, tab: "1", name: "zembil", text: "pnpm db:gecis --ortam test", headline: "Claude Code onay bekliyor", what: "Claude Code", elapsed: 60)
        case "done": island.show(.done, tab: "1", name: "zembil", text: "pnpm test · 214 test · 1 dk 42 sn", what: "pnpm test", elapsed: 102)
        case "failed": island.show(.failed, tab: "1", name: "zembil", text: "swift test · 21 sn · çıkış 1", what: "swift test", elapsed: 21)
        default: island.clearAll()
        }
    }

    /// A painted piece of wallpaper behind the island, so that a picture shows nothing of the owner's and any background can be tried.
    private func showStage(_ name: String, display: Int?) {
        stage?.orderOut(nil)
        stage = nil
        guard let wall = Backdrop.Wall(rawValue: name) else { return }
        let infos = island.presenterInfo
        guard let p = infos.first(where: { $0.screenIndex == display }) ?? infos.first(where: { $0.geometry.kind == .plain }) ?? infos.first else { return }
        let g = p.geometry, size = CGSize(width: 480, height: 200)
        let s = panel(CGRect(x: g.centerX - size.width / 2, y: g.screenTop - size.height, width: size.width, height: size.height), Backdrop(CGRect(origin: .zero, size: size), wall, menuBar: g.menuBarHeight))
        s.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 2)
        stage = s
        let top = (NSScreen.screens.first?.frame.maxY ?? 0) - g.screenTop
        log("stage -R \(Int(s.frame.minX)),\(Int(top)),\(Int(size.width)),\(Int(size.height))")
    }

    /// Takes pictures of the stage while something happens: `then` is a command that starts with the first one.
    private func film(to path: String, count: Int, fps: Double, then command: [String]) {
        guard let s = stage else { log("film: no stage"); return }
        let top = (NSScreen.screens.first?.frame.maxY ?? 0) - s.frame.maxY
        let area = "\(Int(s.frame.minX)),\(Int(top)),\(Int(s.frame.width)),\(Int(s.frame.height))"
        for i in 0..<count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) / fps) {
                let t = Process()
                t.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                t.arguments = ["-x", "-R", area, "\(path)-\(String(format: "%02d", i)).png"]
                try? t.run()
            }
        }
        if let cmd = command.first {
            let arg = command.dropFirst().joined(separator: " ")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { MainActor.assumeIsolated { self.handle(cmd, arg) } }
        }
    }

    // MARK: looking at it

    /// The alternative resting place: no ear, the character hangs below the notch's lower edge.
    private func showEdge(_ on: Bool) {
        edge?.orderOut(nil)
        edge = nil
        guard on, let kind = island.mascot, let p = island.presenterInfo.first(where: { $0.geometry.kind == .notch }), let notch = p.geometry.notchRect else { return }
        island.mascot = nil
        let size = CGSize(width: 26, height: 24)
        edge = panel(CGRect(x: notch.midX - 13, y: notch.minY - 24, width: 26, height: 24), NotchIsland.mascotPreview(kind, size: size))
    }

    /// The settings picker's use of `mascotPreview`, on the display the pointer is not on.
    private func showPicker(_ on: Bool, light: Bool) {
        picker?.orderOut(nil)
        picker = nil
        guard on else { return }
        let screen = NSScreen.screens.first { !$0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.screens[0]
        let width = 22 + 112 * CGFloat(MascotKind.allCases.count)
        let content = NSView(frame: CGRect(x: 0, y: 0, width: width, height: 190))
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(white: light ? 0.93 : 0.16, alpha: 1).cgColor
        content.layer?.cornerRadius = 20
        for (row, size) in [CGSize(width: 44, height: 40), CGSize(width: 86, height: 80)].enumerated() {
            for (i, kind) in MascotKind.allCases.enumerated() {
                let card = NSView(frame: CGRect(x: 16 + CGFloat(i) * 112, y: row == 0 ? 126 : 20, width: 100, height: row == 0 ? 50 : 92))
                card.wantsLayer = true
                card.layer?.backgroundColor = .black
                card.layer?.cornerRadius = 14
                card.layer?.cornerCurve = .continuous
                card.layer?.masksToBounds = true
                let state: NotchState = row == 0 ? .idle : [.busy, .waiting, .done, .failed][i % 4]
                let view = NotchIsland.mascotPreview(kind, size: size, state: state)
                view.setFrameOrigin(CGPoint(x: (100 - size.width) / 2, y: card.frame.height - size.height))
                card.addSubview(view)
                content.addSubview(card)
            }
        }
        picker = panel(CGRect(x: screen.frame.midX - width / 2, y: screen.frame.midY, width: width, height: 190), content)
        log("picker frame \(picker!.frame)")
    }

    private func panel(_ frame: CGRect, _ view: NSView) -> NSPanel {
        let p = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hidesOnDeactivate = false
        p.ignoresMouseEvents = true
        p.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        p.contentView = view
        p.orderFrontRegardless()
        return p
    }

    // MARK: play

    /// A hand that teases the creature, the way the tests do it, through the pretended pointer.
    private func tease(_ style: String, _ seconds: Double) {
        var keys: [(t: Double, p: CGPoint)] = [(0, CGPoint(x: -150, y: 90)), (0.6, CGPoint(x: -60, y: 30))]
        let y: CGFloat = island.mascot == .bat ? 12 : -8
        var t = 0.9, k = 0, dice = SystemRandomNumberGenerator()
        while t < seconds + 0.9 {
            switch style {
            case "jabs": keys.append((t, CGPoint(x: CGFloat(k % 3 - 1) * 6, y: k % 2 == 0 ? y : y + 60))); t += 0.24
            case "circles": let a = Double(k) * .pi / 8; keys.append((t, CGPoint(x: cos(a) * 32, y: y - 1 + sin(a) * 30))); t += 0.045
            case "scribble": keys.append((t, CGPoint(x: .random(in: -45...45, using: &dice), y: y + .random(in: -20...40, using: &dice)))); t += .random(in: 0.12...0.24, using: &dice)
            default: keys.append((t, CGPoint(x: k % 2 == 0 ? -34 : 34, y: y + CGFloat(k % 3) * 3))); t += 0.17
            }
            k += 1
        }
        // Then it rests close by: a pointer that stays is what the cat jumps at and the bat hangs from.
        keys.append((t + 0.3, CGPoint(x: -28, y: y + 46)))
        keys.append((t + 9, CGPoint(x: -28, y: y + 46)))
        island.playPathForTesting(keys)
    }

    // MARK: checks

    private func info() {
        for p in island.presenterInfo {
            log("screen \(p.screenIndex) \(p.geometry.kind.rawValue) view \(p.view.rawValue) on \(p.onScreen) shape \(p.shapeFrame) window \(p.windowFrame) clicks \(p.clickRects)")
        }
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        let cpu = Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1e6
        if let m = island.mascotInfo {
            log("mascot \(m.kind.rawValue) mood \(m.mood) moving \(m.isMoving) pending \(m.hasPendingWake) pauses \(m.pauses) steps \(m.steps) gestures \(m.gestures) wakes \(m.wakes) cpu \(String(format: "%.3f", cpu))")
            log("place \(island.mascotPlace.rawValue) tucked \(m.isTucked) \(m.tuckReason) spot \(m.spot) window \(m.window) clickThrough \(m.clickThrough) pointerEvents \(m.pointerEvents)")
            log("play \(island.playStage) outing steps \(island.playSteps) window \(island.playWindowForTesting)")
            log(island.strollInfo)
        } else { log("mascot none cpu \(String(format: "%.3f", cpu))") }
        let c = island.clockInfo
        log("clock pending \(c.pending) steps \(c.steps) reads \(c.spoken)")
        log("capsule marks \(island.capsuleMarkInfo)")
        for g in island.guestInfo { log("guest on \(g.display) moving \(g.moving) pending \(g.pending) steps \(g.steps) pauses \(g.pauses)") }
    }

    /// Who would get a click: every second point of the menu bar and of the strip below it, against the allowed areas.
    private func scan() {
        let me = Int(getpid())
        for p in island.presenterInfo {
            let g = p.geometry, top = g.screenTop
            var ours = 0, outside: [CGPoint] = [], total = 0
            let y0 = top - max(p.shapeFrame.height + 30, g.menuBarHeight + 30)
            for y in stride(from: top - 1, through: y0, by: -2) {
                for x in stride(from: g.centerX - 320, through: g.centerX + 320, by: 2) {
                    let point = CGPoint(x: x, y: y)
                    let number = NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0)
                    total += 1
                    guard NSApp.window(withWindowNumber: number) != nil else { continue }
                    ours += 1
                    if !p.clickRects.contains(where: { $0.insetBy(dx: -0.5, dy: -0.5).contains(point) }) { outside.append(point) }
                }
            }
            log("scan screen \(p.screenIndex) view \(p.view.rawValue): \(total) points, ours \(ours), ours outside the click areas \(outside.count) \(outside.prefix(4).map { "(\($0.x),\($0.y))" }.joined(separator: " ")) pid \(me)")
        }
    }

    /// Asks the window server again and again, while something moves, who would get a click in the menu bar beside the capsule.
    private var probe: (timer: Timer, start: Double, until: Double, checks: Int, hits: [String])?

    private func barProbe(seconds: Double, then command: [String]) {
        let t = Timer(timeInterval: 0.016, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.probeStep() } }
        probe = (t, CACurrentMediaTime(), seconds, 0, [])
        RunLoop.main.add(t, forMode: .common)
        if let cmd = command.first { handle(cmd, command.dropFirst().joined(separator: " ")) }
    }

    private func probeStep() {
        guard var p = probe, let info = island.presenterInfo.first(where: { $0.geometry.kind == .plain }) else { return }
        let g = info.geometry, y = g.screenTop - 5, now = CACurrentMediaTime() - p.start
        let xs = Array(stride(from: g.centerX - 225, through: g.centerX - 134, by: 4)) + Array(stride(from: g.centerX + 134, through: g.centerX + 225, by: 4))
        for x in xs where NSApp.window(withWindowNumber: NSWindow.windowNumber(at: CGPoint(x: x, y: y), belowWindowWithWindowNumber: 0)) != nil {
            p.hits.append(String(format: "%.0f@%.2fs", x - g.centerX, now))
        }
        p.checks += 1
        probe = p
        guard now > p.until else { return }
        p.timer.invalidate()
        probe = nil
        log("barprobe \(p.checks) rounds of \(xs.count) points, 5 pt below the top, beyond the widest capsule (±134…225 pt): \(p.hits.count) hits \(p.hits.prefix(12).joined(separator: " "))")
    }

    private func menuBar() {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        for w in list where w[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.mainMenuWindow)) { log("menu bar window \(w[kCGWindowBounds as String] ?? "-")") }
        log("presentation options \(NSApp.currentSystemPresentationOptions.rawValue) pauses \(island.mascotInfo?.pauses ?? [])")
    }
}

/// Painted wallpapers: one bright, one dark and one with everything in it.
final class Backdrop: NSView {
    enum Wall: String { case bright, dark, busy }
    private let wall: Wall
    private let menuBar: CGFloat

    init(_ frame: CGRect, _ wall: Wall, menuBar: CGFloat) {
        self.wall = wall
        self.menuBar = menuBar
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirty: NSRect) {
        func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
        let colors: [NSColor] = switch wall {
        case .bright: [rgb(0.98, 0.95, 0.88), rgb(0.80, 0.90, 0.98)]
        case .dark: [rgb(0.05, 0.06, 0.10), rgb(0.10, 0.09, 0.16)]
        case .busy: [rgb(0.13, 0.42, 0.75), rgb(0.95, 0.55, 0.25)]
        }
        NSGradient(colors: colors)?.draw(in: bounds, angle: -60)
        if wall == .busy {
            var seed: UInt64 = 42
            func roll() -> CGFloat { seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407; return CGFloat(seed >> 33) / CGFloat(1 << 31) }
            for _ in 0..<150 {
                let q = 8 + roll() * 44
                NSColor(hue: roll(), saturation: 0.75, brightness: 0.35 + 0.65 * roll(), alpha: 0.85).setFill()
                let r = CGRect(x: roll() * bounds.width - q / 2, y: roll() * bounds.height - q / 2, width: q, height: q * (0.4 + roll()))
                if roll() > 0.5 { NSBezierPath(ovalIn: r).fill() } else { r.fill() }
            }
        }
        // Where the menu bar ends and an app's window may begin.
        guard menuBar > 0 else { return }
        NSColor(white: wall == .bright ? 0.97 : 0.14, alpha: 1).setFill()
        CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height - menuBar).fill()
        let ink = NSColor(white: wall == .bright ? 0 : 1, alpha: 0.85)
        let menus = NSAttributedString(string: "Pencere    Yardım", attributes: [.font: NSFont.menuBarFont(ofSize: 0), .foregroundColor: ink])
        menus.draw(at: CGPoint(x: 8, y: bounds.height - menuBar / 2 - menus.size().height / 2))
    }
}

let app = NSApplication.shared
if let path = value("--sheet") {
    let range = value("--only")?.split(separator: "-").compactMap { Int($0) }
    let kinds = value("--kind").flatMap(MascotKind.init(rawValue:)).map { [$0] } ?? MascotKind.allCases
    write(MascotSheet.render(kinds, unit: number("--unit", 3), backing: number("--backing", 2), columns: Int(number("--columns", 8)), labels: !args.contains("--bare"),
                             light: args.contains("--light"), only: range.flatMap { $0.count == 2 ? $0[0]...$0[1] : nil }), to: path)
    exit(0)
}
if let path = value("--strip") {
    write(MascotSheet.strip(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .cursor, gesture: value("--gesture") ?? "blink", mood: value("--mood") ?? "idle", from: value("--from"),
                            fps: Double(number("--fps", 15)), unit: number("--unit", 2), backing: number("--backing", 2), columns: Int(number("--columns", 12))), to: path)
    exit(0)
}
let perch = value("--place").flatMap(MascotPerch.init(rawValue:)) ?? .below
let wall = value("--wall").flatMap(MascotSheet.Wall.init(rawValue:)) ?? .dusk
let drawn = value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .standard
if let path = value("--cast") {
    write(MascotSheet.cast(wall: wall, unit: number("--unit", 5), backing: number("--backing", 2)), to: path)
    exit(0)
}
if let path = value("--moods") {
    write(MascotSheet.moods(drawn, perch: perch, wall: wall, backing: number("--backing", 2), units: value("--units")?.split(separator: ",").compactMap { Double($0).map { CGFloat($0) } } ?? [8, 2, 1]), to: path)
    exit(0)
}
if let path = value("--moments") {
    write(MascotSheet.moments(drawn, (value("--list") ?? "idle").split(separator: ",").map(String.init), perch: perch, wall: wall, unit: number("--unit", 8), backing: number("--backing", 1),
                              columns: Int(number("--columns", 5)), half: number("--half", 22)), to: path)
    exit(0)
}
if let path = value("--film") {
    write(MascotSheet.film(drawn, gesture: value("--gesture") ?? "blink", mood: value("--mood") ?? "idle", perch: perch, wall: wall, fps: Double(number("--fps", 15)),
                           unit: number("--unit", 4), backing: number("--backing", 1), columns: Int(number("--columns", 6)), half: number("--half", 40)), to: path)
    exit(0)
}
if let path = value("--capsules") {
    // Pairs laid@shown in seconds of work; without a window on screen.
    let rows = (value("--times") ?? "3540@3599,3599@3600,3600@3660,32400@35940,36000@36060").split(separator: ",").compactMap { pair -> (laid: Double, shown: Double)? in
        let p = pair.split(separator: "@").compactMap { Double($0) }
        return p.count == 2 ? (p[0], p[1]) : nil
    }
    write(CapsuleSheet.times(rows, screen: number("--screen", 1920), menuBar: number("--bar", 30), backing: number("--backing", 2), light: args.contains("--light")), to: path)
    exit(0)
}
if let path = value("--capsule-film") {
    // grow | close | open, stepped by hand; without a window on screen.
    write(CapsuleSheet.film(value("--move") ?? "grow", frames: Int(number("--frames", 16)), fps: Double(number("--fps", 60)), screen: number("--screen", 1920),
                            menuBar: number("--bar", 30), backing: number("--backing", 2)), to: path)
    exit(0)
}
if let path = value("--play") {
    // mascot-demo --play out.png --move pounce --path "0:-40,30 1.5:-20,60" [--from 0] [--to 3] [--fps 15] [--view X,Y,W,H] [--light]
    let v = (value("--view") ?? "-70,-32,130,110").split(separator: ",").compactMap { Double($0) }
    let way = PlaySheet.Path(value("--path") ?? "0:-30,40") ?? PlaySheet.Path([(0, CGPoint(x: -30, y: 40))])
    write(PlaySheet.move(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .cat, value("--move") ?? "swat", way, fps: Double(number("--fps", 15)), from: Double(number("--from", 0)), to: Double(number("--to", 10)), seed: UInt64(number("--seed", 1)),
                        view: CGRect(x: v[0], y: v[1], width: v[2], height: v[3]), unit: number("--unit", 3), backing: number("--backing", 1), columns: Int(number("--columns", 8)), light: args.contains("--light"),
                        handover: Int(number("--handover", 0))), to: path)
    exit(0)
}
if let path = value("--ending") {
    // mascot-demo --ending out.png --kind flame --end content|worn|sulk [--side -1] [--fps 15] [--unit 2]
    write(PlaySheet.ending(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .flame, value("--end") ?? "content", side: Double(number("--side", -1)), fps: Double(number("--fps", 15)),
                           unit: number("--unit", 2), backing: number("--backing", 2), columns: Int(number("--columns", 12))), to: path)
    exit(0)
}
if let path = value("--stroll") {
    // mascot-demo --stroll out.png --kind cat --outing tunnel [--fps 12] [--from 0] [--to 30] [--unit 3] [--follow 90 | --view X,Y,W,H] [--hurry S] [--light]
    let v = value("--view")?.split(separator: ",").compactMap { Double($0) }
    write(StrollSheet.film(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .cat, outing: value("--outing") ?? "tunnel", seed: UInt64(number("--seed", 1)),
                           fps: Double(number("--fps", 12)), from: Double(number("--from", 0)), to: Double(number("--to", 30)), unit: number("--unit", 3),
                           backing: number("--backing", 1), columns: Int(number("--columns", 8)), follow: v == nil ? number("--follow", 90) : nil,
                           view: v.map { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) }, light: args.contains("--light"),
                           hurry: value("--hurry").flatMap(Double.init), labels: !args.contains("--bare")), to: path)
    exit(0)
}
if let path = value("--stages") {
    // mascot-demo --stages out.png --kind cat --points "x,y x,y …": calm, bothered, away hidden, away peeping (the bat: again, pulled up)
    let v = (value("--view") ?? "-60,-36,110,70").split(separator: ",").compactMap { Double($0) }
    let points = (value("--points") ?? "-30,12 -30,12 -30,12 -30,12").split(separator: " ").map { $0.split(separator: ",").compactMap { Double($0) } }.map { CGPoint(x: $0[0], y: $0[1]) }
    write(PlaySheet.stages(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .cat, pointer: points, view: CGRect(x: v[0], y: v[1], width: v[2], height: v[3]),
                           unit: number("--unit", 3), backing: number("--backing", 1), columns: Int(number("--columns", 4)), light: args.contains("--light")), to: path)
    exit(0)
}
if let path = value("--lively") {
    // mascot-demo --lively out.png --kind cat [--energy normal] [--light]: eyes following, a start, a click, the perk, the jolts
    write(LivelySheet.reactions(value("--kind").flatMap(MascotKind.init(rawValue:)) ?? .cat, energy: value("--energy").flatMap(MascotEnergy.init(rawValue:)) ?? .normal,
                                columns: Int(number("--columns", 8)), unit: number("--unit", 3), backing: number("--backing", 1), light: args.contains("--light")), to: path)
    exit(0)
}
if let path = value("--menu") {
    // mascot-demo --menu out.png [--light] [--hover stroll|play] [--items stroll,play]   (-AppleLanguages '(tr)' for another language)
    let items = (value("--items") ?? "stroll,play").split(separator: ",").compactMap { MascotMenuItem(rawValue: String($0)) }
    write(NotchIsland.mascotMenuPicture(items, dark: !args.contains("--light"), hover: value("--hover").flatMap(MascotMenuItem.init(rawValue:)), scale: number("--backing", 2)), to: path)
    exit(0)
}
if args.contains("--gazecost") {
    // What following the pointer costs: a creature at home in a window far off the screen, a pretended pointer going round it.
    app.setActivationPolicy(.accessory)
    let kinds = value("--kind").flatMap(MascotKind.init(rawValue:)).map { [$0] } ?? [.cat, .bat, .flame, .zembil]
    for kind in kinds {
        for (name, lp) in [("", false), (" low power", true)] {
            let r = LivelyCost.measure(kind: kind, energy: value("--energy").flatMap(MascotEnergy.init(rawValue:)) ?? .normal, seconds: Double(number("--seconds", 10)), lowPower: lp)
            print("gaze cost \(kind.rawValue)\(name): \(r.line)")
        }
    }
    exit(0)
}
if args.contains("--cost") {
    for kind in MascotKind.allCases {
        print("cost \(kind.rawValue): " + ["blink", "stretch", "work", "joy"].map { "\($0) \(String(format: "%.3f", MascotSheet.cost(kind, gesture: $0) ?? 0)) ms" }.joined(separator: ", "))
    }
    exit(0)
}
app.setActivationPolicy(.accessory)
log("mascot-demo pid \(getpid()): no global key, no pointer, no activation")
let demo = Demo()
if let e = value("--energy") { demo.handle("energy", e) }
if let d = value("--display") { demo.handle("display", d) }
if let c = value("--card") { demo.handle("card", c) }
demo.island.mascotPlace = perch
if let k = value("--kind") { demo.handle("kind", k) }
// Commands at times, without the ctl channel (other demos may listen there): --script "2:tease wiggle 7|12:info|20:quit"
for step in (value("--script") ?? "").split(separator: "|") {
    let parts = step.split(separator: ":", maxSplits: 1)
    guard parts.count == 2, let at = Double(parts[0]) else { continue }
    let words = parts[1].split(separator: " ", maxSplits: 1).map(String.init)
    DispatchQueue.main.asyncAfter(deadline: .now() + at) { MainActor.assumeIsolated { log("script: \(parts[1])"); demo.handle(words[0], words.count > 1 ? words[1] : "") } }
}
if args.contains("--noplay") { demo.island.playEnabledForTesting = false }
if let s = value("--seconds").flatMap(Double.init) {
    // A forgotten demo must not stay on the owner's screen.
    DispatchQueue.main.asyncAfter(deadline: .now() + s) { MainActor.assumeIsolated { demo.handle("quit", "") } }
}
signal(SIGTERM) { _ in exit(0) }
app.run()
