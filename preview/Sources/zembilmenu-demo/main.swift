import AccountKit
import AccountViewKit
import AppKit
import LocaleKit
import NotchKit
import ToolKit
import TourKit
import UpdateKit
import ZembilMenuKit

// Pictures of Zembil's menu bar panel without a screen, from made-up tabs and made-up accounts (an account service in
// memory: never the real keychain, never ~/.claude, never the network). Every language in one run (LanguageScope).
//
//   zembilmenu-demo panel <out.png> [--theme dark|light] [--lang en] [--tabs 3] [--accounts] [--account both|five|week|none]
//                         [--panes] [--shown] [--problem] [--contrast] [--transparency] [--chosen N] [--scale 2]
//                         [--update ready|available|none] [--version 1.0.1] [--current 1.0.0] [--sounds on|off]
//   zembilmenu-demo menu <out.png> [--theme dark|light] [--lang en] [--update …] [--sounds on|off] [--shown]
//                                   the right click's classic menu on a plate like the system's (its words from the app's
//                                   built catalogs, in the language asked)
//   zembilmenu-demo sheet <dir>     every theme × en tr de × 0, 3, 12 tabs × without and with the accounts row, one picture
//                                   each and a contact sheet per theme and language; then the accessibility looks, a split
//                                   with three active panes, accounts with one window or none
//   zembilmenu-demo describe [--lang tr] [--tabs 3] [--accounts]
//   zembilmenu-demo screen <dir> [--theme dark|light|both] [--fill 0.5]   ON THE SCREEN, under the shared screen lock: the real panel
//                                   window over a plain white and a plain dark backdrop, captured with the window
//                                   server's shadow (OnScreen.swift)

func log(_ s: String) { FileHandle.standardError.write(Data((s + "\n").utf8)) }

struct Options {
    var command = "describe", out: String?
    var theme = "dark", lang = "en"
    var tabs = 3
    var accounts = false, shown = false, problem = false, contrast = false, transparency = false, panes = false
    /// The active account's windows: both, five (5 hours only), week (weekly only), none (no saved account is active).
    var account = "both"
    var chosen: Int?
    var scale: CGFloat = 2
    /// A waiting update: ready (installs on quit), available (one to look at), none (the updater is on, nothing waits).
    var update: String?
    /// The waiting update's version, and this copy's own (the panel's header).
    var version = "1.0.1"
    var current = "1.0.0"
    /// The notch's sounds: on, off; nil, a copy without sounds.
    var sounds: String?
    /// `screen`: a grey layer over the panel's whole rectangle (OnScreen.swift).
    var fill: CGFloat?

    init(_ args: [String]) {
        var rest = args.makeIterator()
        var positional: [String] = []
        while let a = rest.next() {
            switch a {
            case "--theme": theme = rest.next() ?? theme
            case "--lang": lang = rest.next() ?? lang
            case "--tabs": tabs = Int(rest.next() ?? "") ?? tabs
            case "--accounts": accounts = true
            case "--account":
                accounts = true
                account = rest.next() ?? account
            case "--panes": panes = true
            case "--shown": shown = true
            case "--problem": problem = true
            case "--contrast": contrast = true
            case "--transparency": transparency = true
            case "--chosen": chosen = Int(rest.next() ?? "")
            case "--scale": scale = CGFloat(Double(rest.next() ?? "") ?? 2)
            case "--update": update = rest.next()
            case "--version": version = rest.next() ?? version
            case "--current": current = rest.next() ?? current
            case "--sounds": sounds = rest.next()
            case "--fill": fill = Double(rest.next() ?? "").map { CGFloat($0) }
            case "-AppleLanguages", "-AppleLocale": _ = rest.next()
            default: positional.append(a)
            }
        }
        if let c = positional.first { command = c }
        if positional.count > 1 { out = positional[1] }
    }
}

/// A fixed moment, so nothing in the pictures depends on when they were made.
let now = Date(timeIntervalSince1970: 1_800_000_000)

// l10n-scan: off (made-up tab titles and accounts for pictures)
/// Made-up tabs: an agent waiting, a dev server, tests, a build that failed, a rebase, a container, quiet shells.
func madeUpTabs(_ n: Int) -> [ZembilMenuTabSource] {
    let pool: [(String, ZembilMenuTabState, ToolMark?, String?)] = [
        ("claude · zembil", .waiting, .claude, nil),
        ("npm run dev", .busy(progress: nil), .package, nil),
        ("swift test", .done, .tests, nil),
        ("cargo build --release", .failed, .package, nil),
        ("~/src/site", .quiet, nil, nil),
        ("codex · api", .busy(progress: nil), .codex, nil),
        ("git rebase -i main", .quiet, .branch, nil),
        ("docker compose up", .busy(progress: 0.62), .container, nil),
        ("ssh build-box", .quiet, .remote, nil),
        ("~/notes", .quiet, nil, nil),
        ("gemini · docs", .done, .gemini, nil),
        ("kubectl get pods -w", .busy(progress: nil), .cluster, nil),
    ]
    return (0 ..< n).map { i in
        let (title, state, tool, words) = pool[i % pool.count]
        return ZembilMenuTabSource(id: "t\(i + 1)", title: title, panes: ["\(i + 1)"] + (i == 0 ? ["1b", "1c"] : []), state: state,
                                   statePane: state == .quiet ? nil : "\(i + 1)", unread: i == 4, tool: tool, words: words, isCurrent: i == 1)
    }
}

/// The island beside the first tab's agent: a build that failed and a dev server in the same split (`--panes`).
func madeUpIsland(_ panes: Bool) -> [NotchItem] {
    guard panes else { return [] }
    return [NotchItem(tab: "1", name: "claude", state: .waiting, text: "Allow Bash?", progress: nil, seq: 3, mark: .claude),
            NotchItem(tab: "1b", name: "swift build", state: .failed, text: "exit 1", progress: nil, seq: 2, mark: .package),
            NotchItem(tab: "1c", name: "vite", state: .busy, text: "", progress: nil, seq: 1, mark: .package, status: "hot reload")]
}

@MainActor
func madeUpAccounts(_ kind: String) -> ZembilMenuAccounts? {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("zembilmenu-demo-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: root, userName: "demo"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.demo", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: false), signInDirectory: root.appendingPathComponent("signin"), clock: { now })
    let service = AccountService(environment: env)
    var state = AccountsState()
    state.settings.enabled = true
    state.accounts = [Account(id: AccountID("demo-work"), name: "Work", identity: AccountIdentity(email: "someone@work.example"), plan: Plan(kind: .max20x))]
    service.setStateForTesting(state)
    guard kind != "none" else { return ZembilMenuAccounts.make(service, now: now) }
    service.setActiveForTesting(AccountID("demo-work"))
    let five = kind == "week" ? nil : UsageWindow(percent: 64, resetsAt: now.addingTimeInterval(9000))
    let week = kind == "five" ? nil : UsageWindow(percent: 41, resetsAt: now.addingTimeInterval(3 * 86400))
    service.setUsageForTesting(AccountID("demo-work"), UsageReading(fiveHour: five, weekly: week, fetchedAt: now))
    return ZembilMenuAccounts.make(service, now: now)
}
// l10n-scan: on

@MainActor
func makeState(_ o: Options) -> ZembilMenuState {
    // HotKeyKit's words for a key another app holds too, as the app gives them (HotKeyProblem.message); English here. The
    // key is then left out of the hint (`HotKeyStatus.shownLabel`), and the line offers Use F2 and Change Shortcut….
    // l10n-scan: off (a stand-in for the app's text)
    let problem = o.problem ? "F1 is in use by another app" : nil
    // l10n-scan: on
    return ZembilMenuState(version: o.current, hotKeyLabel: o.problem ? "" : "F1", hotKeyProblem: problem, hotKeyAlternative: o.problem ? "F2" : nil, panelShown: o.shown,
                           rows: ZembilMenuRow.rows(tabs: madeUpTabs(o.tabs), island: madeUpIsland(o.panes)), accounts: o.accounts ? madeUpAccounts(o.account) : nil,
                           update: madeUpUpdate(o), soundsOn: o.sounds.map { $0 != "off" })
}

/// The updater's row and "Check for Updates…" with UpdateKit's words, as `AppController.menuUpdate` builds them.
@MainActor
func madeUpUpdate(_ o: Options) -> ZembilMenuUpdate? {
    guard let kind = o.update else { return nil }
    let name = o.version
    let notice: ZembilMenuUpdate.Notice? = switch kind {
    case "ready": ZembilMenuUpdate.Notice(kind: .ready, headline: UpdateKitStrings.ready(name), detail: UpdateKitStrings.installsOnQuit,
                                          button: UpdateKitStrings.restartNow, menuTitle: UpdateKitStrings.restartToInstall(name))
    case "available": ZembilMenuUpdate.Notice(kind: .available, headline: UpdateKitStrings.available(name), detail: UpdateKitStrings.installWhenYouLike,
                                              button: UpdateKitStrings.viewUpdate, menuTitle: UpdateKitStrings.available(name))
    default: nil
    }
    // A downloaded update that waits for the quit holds Sparkle's session open, so no check starts then.
    return ZembilMenuUpdate(check: UpdateKitStrings.checkForUpdates, canCheck: kind != "ready", notice: notice)
}

/// A word of the app's own catalog (TerminalPreview, AgentPanelKit: they read `.module`, which a demo cannot reach) in
/// `lang`, from the resource bundle `swift build` puts beside this program; the English key when there is none.
func appWord(_ key: String, in target: String, lang: String) -> String {
    let dir = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath().deletingLastPathComponent()
    guard let bundle = Bundle(url: dir.appendingPathComponent("preview_\(target).bundle")),
          let path = bundle.path(forResource: lang, ofType: "lproj"), let localized = Bundle(path: path) else { return key }
    return localized.localizedString(forKey: key, value: key, table: nil)
}

/// The classic menu's words as `StatusMenu.words` gives them.
@MainActor
func classicWords(_ lang: String) -> ZembilClassicMenu.Words {
    func app(_ key: String) -> String { appWord(key, in: "TerminalPreview", lang: lang) }
    return ZembilClassicMenu.Words(showPanel: app("Show Panel"), hidePanel: app("Hide Panel"), settings: app("Settings…"),
                                   agents: appWord("Show Agents", in: "AgentPanelKit", lang: lang), tour: TourStrings.tourName,
                                   about: app("About Zembil"), quit: app("Quit Zembil"), muteSounds: app("Mute Sounds"), unmuteSounds: app("Unmute Sounds"))
}

@MainActor
func makeView(_ o: Options) -> ZembilMenuView {
    let theme: AccountTheme = o.theme == "light" ? .light : .dark
    let view = ZembilMenuView(state: makeState(o), look: PanelLook(theme: theme, contrast: o.contrast, transparency: o.transparency, motion: true))
    view.stillGlass = true
    view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
    if let n = o.chosen {
        // The keys took it there: ↓ n times.
        for _ in 0 ..< n {
            view.handleKey(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: "",
                                            charactersIgnoringModifiers: "", isARepeat: false, keyCode: 125)!)
        }
    }
    return view
}

/// Behind the panel a piece of made-up wallpaper, so the glass has something to sit on.
final class Stage: NSView {
    var dark = true
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let colours: [UInt32] = dark ? [0x2B4A66, 0x1C2B3A, 0x6B4A48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]
        NSGradient(colors: colours.map { NSColor(srgbRed: CGFloat(($0 >> 16) & 0xFF) / 255, green: CGFloat(($0 >> 8) & 0xFF) / 255, blue: CGFloat($0 & 0xFF) / 255, alpha: 1) })?
            .draw(in: bounds, angle: -35)
    }
}

@MainActor
func picture(_ view: NSView, dark: Bool, scale: CGFloat) -> CGImage? {
    let margin: CGFloat = 24
    let full = NSRect(x: 0, y: 0, width: view.frame.width + 2 * margin, height: view.frame.height + 2 * margin)
    let window = NSWindow(contentRect: full.offsetBy(dx: -30000, dy: 0), styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let stage = Stage(frame: full)
    stage.dark = dark
    stage.wantsLayer = true
    window.contentView = stage
    view.setFrameOrigin(NSPoint(x: margin, y: margin))
    stage.addSubview(view)
    stage.layoutSubtreeIfNeeded()
    stage.display()
    guard let layer = stage.layer, let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                                       space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.translateBy(x: 0, y: full.height * scale)
    ctx.scaleBy(x: scale, y: -scale)
    CATransaction.flush()
    layer.render(in: ctx)
    let image = ctx.makeImage()
    view.removeFromSuperview()
    window.contentView = nil
    return image
}

func write(_ image: CGImage, to path: String) {
    guard let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(out, image, nil)
    log("wrote \(path): \(CGImageDestinationFinalize(out))")
}

/// Pictures side by side, tops aligned.
func sheet(_ images: [CGImage], gap: Int = 0) -> CGImage? {
    let w = images.reduce(0) { $0 + $1.width } + gap * max(0, images.count - 1), h = images.map(\.height).max() ?? 0
    guard w > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    var x = 0
    for image in images {
        ctx.draw(image, in: CGRect(x: x, y: h - image.height, width: image.width, height: image.height))
        x += image.width + gap
    }
    return ctx.makeImage()
}

@MainActor
func run(_ o: Options) {
    switch o.command {
    case "panel":
        LanguageScope.$code.withValue(o.lang) {
            let view = makeView(o)
            log(view.describe())
            if let out = o.out, let image = picture(view, dark: o.theme != "light", scale: o.scale) { write(image, to: out) }
        }
    case "sheet":
        let dir = o.out ?? "."
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for theme in ["dark", "light"] {
            for lang in ["en", "tr", "de"] {
                var row: [CGImage] = []
                for tabs in [0, 3, 12] {
                    for accounts in [false, true] {
                        var p = o
                        p.theme = theme
                        p.lang = lang
                        p.tabs = tabs
                        p.accounts = accounts
                        p.shown = tabs == 12
                        LanguageScope.$code.withValue(lang) {
                            let view = makeView(p)
                            if let image = picture(view, dark: theme == "dark", scale: o.scale) {
                                write(image, to: "\(dir)/panel-\(theme)-\(lang)-\(tabs)tabs\(accounts ? "-accounts" : "").png")
                                row.append(image)
                            }
                        }
                    }
                }
                if let s = sheet(row) { write(s, to: "\(dir)/sheet-\(theme)-\(lang).png") }
            }
        }
        // The looks: Increase Contrast, Reduce Transparency, a key problem, chosen by the keys.
        var looks: [CGImage] = []
        for (name, lang, change) in [("contrast", "en", { (p: inout Options) in p.contrast = true }), ("transparency", "en", { (p: inout Options) in p.transparency = true }),
                                     ("problem", "en", { (p: inout Options) in p.problem = true }), ("keys", "en", { (p: inout Options) in p.chosen = 4 }),
                                     ("panes", "en", { (p: inout Options) in p.panes = true }), ("weekonly", "en", { (p: inout Options) in p.account = "week" }),
                                     ("noaccount", "en", { (p: inout Options) in p.account = "none" }), ("noaccount-ru", "ru", { (p: inout Options) in p.account = "none" })]
            as [(String, String, (inout Options) -> Void)] {
            for theme in ["dark", "light"] {
                var p = o
                p.theme = theme
                p.lang = lang
                p.tabs = 3
                p.accounts = true
                change(&p)
                LanguageScope.$code.withValue(lang) {
                    let view = makeView(p)
                    if let image = picture(view, dark: theme == "dark", scale: o.scale) {
                        write(image, to: "\(dir)/look-\(name)-\(theme).png")
                        looks.append(image)
                    }
                }
            }
        }
        if let s = sheet(looks) { write(s, to: "\(dir)/sheet-looks.png") }
    case "menu":
        LanguageScope.$code.withValue(o.lang) {
            let menu = ZembilClassicMenu.make(items: madeUpIsland(o.panes), panelShown: o.shown, hotKeyLabel: "F1", hotKeyProblem: nil, update: madeUpUpdate(o),
                                              soundsOn: o.sounds.map { $0 != "off" }, words: classicWords(o.lang)) { _ in }
            log(menu.items.map { $0.isSeparatorItem ? "—" : $0.title + ($0.isEnabled ? "" : " (disabled)") }.joined(separator: "\n"))
            if let out = o.out, let rep = ZembilClassicMenu.picture(of: menu.items, dark: o.theme != "light"), let data = rep.representation(using: .png, properties: [:]) {
                log("wrote \(out): \((try? data.write(to: URL(fileURLWithPath: out))) != nil)")
            }
        }
    case "screen":
        // The only command that shows a window: accessory (no Dock icon), never activated.
        NSApp.setActivationPolicy(.accessory)
        let themes: [Bool] = o.theme == "both" ? [true, false] : [o.theme != "light"]
        let shots = OnScreenShots(dir: o.out ?? ".", themes: themes, options: o)
        DispatchQueue.main.async { shots.start() }
        NSApp.run()
    default:
        LanguageScope.$code.withValue(o.lang) { print(makeView(o).describe()) }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
MainActor.assumeIsolated { run(Options(Array(CommandLine.arguments.dropFirst()))) }
