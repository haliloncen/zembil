// The settings window's prototype (feat/v2-settings-window, docs/v2/settingswindow.md), beside the surface:
//
//   settings-demo --window-pictures DIR   draws the pictures of the design into DIR (PNG at 2x, off screen) and quits
//   ctl settings window offshow | hide | section NAME | size W H | snap PATH | ax | state
//
// The window is never made key and the app is never activated here: `offshow` puts it far off every display, `snap` draws
// its content without the window server.
import AboutKit
import AccountKit
import AppKit
import LocaleKit
import NotchKit
import PanelKit
import SettingsKit
import SwiftUI

@MainActor
enum WindowPictures {
    /// What the app would give, with nothing that reaches outside: the app's own characters (Yarasa, Tekir, Alev, Zembil,
    /// drawn by NotchKit as the app draws them), no sound, no panels, no editors (off screen the editor tiles' glass leaves
    /// the page above them undrawn, whatever the tiles show: measured in review round 2 with made-up editors and symbols),
    /// About from AboutKit, and Claude accounts from a service in memory with made-up accounts (no keychain, no file, no
    /// network).
    static func context(for model: SettingsModel, lang: String = "en", accounts scene: AccountScene = .three, dock: DockRoom = .none) -> SettingsContext {
        var context = SettingsContext(
            mascots: MascotKind.offered.map { MascotChoice(id: $0.rawValue, name: $0.title, canHang: $0.canHangBelow) },
            mascotView: { id, size in MascotKind(rawValue: id).map { NotchIsland.mascotPreview($0, size: size) } ?? NSView() },
            mascotStageView: { id, state, size in
                guard let kind = MascotKind(rawValue: id) else { return NSView() }
                return NotchIsland.mascotPreview(kind, size: size, state: NotchState(rawValue: state.rawValue) ?? .idle)
            })
        context.screen = { SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32), dock: dock) }
        context.accountService = accountService(scene)
        // The cards' doors, which the app gives: here they only say so.
        context.signInAccount = { _ in log("callback signInAccount") }
        context.openAccountsPanel = { rect in log("callback openAccountsPanel \(rect)") }
        // The app's twelve shortcuts in the language shown (the demo cannot link the app; its words are read from the
        // app's catalog in the sources).
        context.shortcuts = AppShortcutList.list(lang)
        // "System · English" in an English picture: the Mac's languages as the picture's, in memory.
        context.language = LanguagePreference(store: MemoryLanguageStore(system: [lang]), running: lang)
        context.previewSound = { log("callback previewSound \($0)") }
        context.chooseExportFile = { _, done in done(nil) }
        context.chooseImportFile = { done in done(nil) }
        context.showTour = { log("callback tour") }
        context.smartEditors = []
        var page: AboutView?
        context.aboutPage = { width, colors in
            // In the window's colours (the system's appearance), as the app gives it.
            let theme = AboutTheme(isDark: colors.isDark, background: colors.background, foreground: colors.foreground, accent: colors.accent, accent2: colors.accent2)
            // Still: every picture shows all four characters (the intro plays once per launch, the first picture would
            // catch it half way).
            let view = page ?? AboutView(theme: theme)
            view.opening = .still
            view.hostedInPage = true
            view.theme = theme
            page = view
            return (view, view.preferredSize(width: width).height)
        }
        return context
    }

    /// One window, never shown: the content laid out at `size`, drawn with its title bar's buttons into a bitmap of twice
    /// the points.
    /// `dark`: the system's appearance the window follows (feat/v2-sw-wire); nil: the Mac's own.
    static func render(lang: String, themeID: String, section: SettingsWindowSection, size: CGSize, accounts: Bool = true, dark: Bool? = nil,
                       scene: AccountScene = .three, dock: DockRoom = .none, configure: (SettingsModel) -> Void = { _ in }) -> NSBitmapImageRep? {
        LanguageScope.$code.withValue(lang) {
            let model = SettingsModel()
            model.themeID = themeID
            model.mascotID = MascotKind.standard.rawValue
            model.claudeAccounts = accounts
            configure(model)
            let view = SettingsWindowView(model: model, context: context(for: model, lang: lang, accounts: scene, dock: dock))
            view.reduceMotionOverride = true
            view.section = section
            let controller = SettingsWindowController(view: view)
            if let dark { controller.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua) }
            controller.window.setContentSize(size)
            let frame = controller.window.contentView?.superview ?? view
            for _ in 0 ..< 6 {
                frame.layoutSubtreeIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            }
            defer { controller.window.close() }
            return bitmap(of: frame)
        }
    }

    static func bitmap(of view: NSView) -> NSBitmapImageRep? {
        let size = view.bounds.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = size
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep
    }

    /// The window on a made-up desktop, with the rounded corners and the shadow the window server would give it. The
    /// desktop does not show through the glass here: off screen the window's blur draws nothing.
    static func onDesktop(_ window: NSBitmapImageRep, dark: Bool) -> NSBitmapImageRep? {
        let margin: CGFloat = 36, size = CGSize(width: window.size.width + 2 * margin, height: window.size.height + 2 * margin)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        // Points before the context is made: its scale comes from the size.
        rep.size = size
        guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let colors = dark ? [NSColor(red: 0.10, green: 0.18, blue: 0.32, alpha: 1), NSColor(red: 0.36, green: 0.22, blue: 0.36, alpha: 1), NSColor(red: 0.62, green: 0.40, blue: 0.34, alpha: 1)]
            : [NSColor(red: 0.74, green: 0.84, blue: 0.95, alpha: 1), NSColor(red: 0.93, green: 0.86, blue: 0.90, alpha: 1), NSColor(red: 0.98, green: 0.90, blue: 0.80, alpha: 1)]
        NSGradient(colors: colors)?.draw(in: CGRect(origin: .zero, size: size), angle: -35)
        let frame = CGRect(x: margin, y: margin, width: window.size.width, height: window.size.height)
        let shape = NSBezierPath(roundedRect: frame, xRadius: 16, yRadius: 16)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = .black.withAlphaComponent(dark ? 0.55 : 0.3)
        shadow.shadowBlurRadius = 24
        shadow.shadowOffset = CGSize(width: 0, height: -10)
        shadow.set()
        NSColor.black.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        window.draw(in: frame)
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.withAlphaComponent(dark ? 0.16 : 0.5).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }

    static func write(_ rep: NSBitmapImageRep, to path: String) -> Bool {
        (try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))) != nil
    }

    /// The accounts the pictures show. `three`: Work active with room, Personal near the line of its 5 hours and with a login that
    /// ends in two days, Spare signed out (accounts-demo's made-up accounts); `empty`: the feature on, no account yet.
    enum AccountScene: Sendable { case three, empty }

    /// Made-up accounts in memory (`AccountScene`); auto-switch on. Nothing is read or written outside this process.
    static func accountService(_ scene: AccountScene = .three) -> AccountService {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("settings-demo-accounts")
        let now = Date()
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "demo"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.demo.settings", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"), clock: { now })
        let service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        // Made-up names and addresses for the pictures. l10n-scan: off
        // Their logins: weeks left, the last days (it can be renewed from its card), over.
        let loginDays = ["Work": 24.0, "Personal": 2, "Spare": -1]
        state.accounts = [("Work", "work@company.example", Plan.Kind.max20x), ("Personal", "me@personal.example", .pro), ("Spare", "spare@personal.example", .max5x)].map {
            Account(id: AccountID("demo-" + $0.0.lowercased()), name: $0.0, identity: AccountIdentity(email: $0.1), plan: Plan(kind: $0.2), needsSignIn: $0.0 == "Spare",
                    loginEndsAt: loginDays[$0.0].map { now.addingTimeInterval($0 * 86400 + 60) })
        }
        // l10n-scan: on
        if scene == .empty { state.accounts = [] }
        service.setStateForTesting(state)
        guard scene == .three else { return service }
        let ids = state.accounts.map(\.id)
        service.setActiveForTesting(ids[0])
        // Work 34 % of its 5 hours, Personal 86 % (near the line auto-switch leaves at), Spare's last reading before it
        // signed out.
        for (id, (five, week, ago)) in zip(ids, [(34.0, 22.0, 120.0), (86, 47, 4 * 60), (12, 30, 3 * 3600)]) {
            service.setUsageForTesting(id, UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: now.addingTimeInterval(2 * 3600 + 50 * 60)),
                                                        weekly: UsageWindow(percent: week, resetsAt: now.addingTimeInterval(3 * 86400)), fetchedAt: now.addingTimeInterval(-ago)))
        }
        return service
    }

    /// The pictures the design asks for (docs/v2/settingswindow.md, "Pictures").
    /// `only`: the names to draw; empty: all of them.
    static func run(_ folder: String, only: Set<String> = []) {
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let normal = SettingsWindowMetrics.defaultSize, least = SettingsWindowMetrics.minimumSize
        typealias Job = (name: String, lang: String, theme: String, section: SettingsWindowSection, size: CGSize, dark: Bool?, scene: AccountScene, dock: DockRoom,
                         configure: (SettingsModel) -> Void)
        var jobs: [Job] = []
        // "dark" and "light" in a name are the system's appearance, which the window follows; the theme is Wombat for
        // dark and Gün for light unless the name says otherwise.
        func add(_ name: String, _ lang: String, _ theme: String, _ section: SettingsWindowSection, _ size: CGSize, dark: Bool? = nil,
                 scene: AccountScene = .three, dock: DockRoom = .none, _ configure: @escaping (SettingsModel) -> Void = { _ in }) {
            jobs.append((name, lang, theme, section, size, dark ?? ThemeCatalog.palette(theme).isDark, scene, dock, configure))
        }
        // Every section in every language Zembil ships, dark and light (the site gives each language its own pictures);
        // Appearance and Panel in English at the minimum size. Names use the app's codes (`pt-BR-dark-1-appearance`).
        // The theme is Wombat (the default) throughout: the window's light or dark is the system's, the theme gives only
        // the accent and the miniatures.
        for lang in AppLanguages.codes {
            for section in SettingsWindowSection.allCases {
                let name = "\(section.number)-\(section.rawValue)"
                add("\(lang)-dark-\(name)", lang, "wombat", section, normal, dark: true)
                add("\(lang)-light-\(name)", lang, "wombat", section, normal, dark: false)
            }
        }
        add("en-dark-minimum-1-appearance", "en", "wombat", .appearance, least, dark: true)
        add("en-dark-minimum-2-panel", "en", "wombat", .panel, least, dark: true)
        // Beside a Dock that is always visible, and a free panel (#11, #12).
        add("en-dark-dock-left-2-panel", "en", "wombat", .panel, normal, dark: true, dock: DockRoom(left: 76))
        add("en-light-dock-bottom-2-panel", "en", "wombat", .panel, normal, dark: false, dock: DockRoom(bottom: 84)) { $0.position = .tam }
        add("en-dark-dock-right-2-panel", "en", "wombat", .panel, normal, dark: true, dock: DockRoom(right: 76)) {
            $0.position = .free
            $0.size = SettingsSize(width: 48, height: 60, place: 0, drop: 80)
        }
        // Claude accounts' cards (feat/acct-settings): one column at the minimum size, the empty state, the widest window.
        let accounts = "\(SettingsWindowSection.accounts.number)-\(SettingsWindowSection.accounts.rawValue)"
        for lang in ["en", "tr"] {
            for dark in [true, false] {
                let look = dark ? "dark" : "light"
                add("\(lang)-\(look)-minimum-\(accounts)", lang, "wombat", .accounts, least, dark: dark)
                add("\(lang)-\(look)-empty-\(accounts)", lang, "wombat", .accounts, normal, dark: dark, scene: .empty)
            }
        }
        add("en-dark-widest-\(accounts)", "en", "wombat", .accounts, CGSize(width: SettingsWindowMetrics.maximumSize.width, height: 760), dark: true)
        add("en-dark-off-\(accounts)", "en", "wombat", .accounts, normal, dark: true) { $0.claudeAccounts = false }
        for job in jobs where only.isEmpty || only.contains(job.name) {
            guard let window = render(lang: job.lang, themeID: job.theme, section: job.section, size: job.size, dark: job.dark, scene: job.scene, dock: job.dock,
                                      configure: job.configure),
                  let picture = onDesktop(window, dark: job.dark ?? ThemeCatalog.palette(job.theme).isDark) else {
                log("picture failed \(job.name)")
                continue
            }
            let path = folder + "/" + job.name + ".png"
            log("picture \(write(picture, to: path) ? path : "failed " + path) \(picture.pixelsWide)x\(picture.pixelsHigh)")
        }
    }
}

/// `ctl settings window …`: the window beside the surface, never key.
@MainActor
final class WindowDemo {
    private let controller: SettingsWindowController

    init(controller: SettingsWindowController) { self.controller = controller }

    func handle(_ words: [String]) {
        switch words.first ?? "" {
        case "offshow":
            controller.window.setFrameOrigin(CGPoint(x: -30000, y: -30000))
            controller.window.orderFrontRegardless()
            log("window offshow \(controller.window.frame)")
        case "hide": controller.window.orderOut(nil)
        case "section":
            if let name = words.dropFirst().first, let section = SettingsWindowSection(rawValue: name) ?? Int(name).flatMap(SettingsWindowSection.init(number:)) {
                controller.view.show(section)
            }
            log("window section \(controller.view.section.rawValue)")
        case "size" where words.count == 3:
            if let w = Double(words[1]), let h = Double(words[2]) { controller.window.setContentSize(CGSize(width: w, height: h)) }
            log("window size \(controller.window.frame.size) min \(controller.window.contentMinSize)")
        case "snap" where words.count == 2:
            let frame = controller.window.contentView?.superview ?? controller.view
            frame.layoutSubtreeIfNeeded()
            let written = WindowPictures.bitmap(of: frame).map { WindowPictures.write($0, to: words[1]) } ?? false
            log("window snap \(written ? words[1] : "failed")")
        case "ax": log(controller.view.describeForTesting())
        case "state": log("window visible=\(controller.window.isVisible) level=\(controller.window.level.rawValue) frame=\(controller.window.frame) section=\(controller.view.section.rawValue)")
        default: log("window: offshow | hide | section NAME | size W H | snap PATH | ax | state")
        }
    }
}

/// The app's own shortcut list (`AppController.shortcuts`, twelve lines whose words are in the app's catalog), for the
/// pictures: settings-demo cannot link the app, so the words are read from the catalogs in the sources.
enum AppShortcutList {
    // The English keys of the app's catalog and the keys of each line, as AppController has them. l10n-scan: off
    static let lines: [(String, [[String]])] = [
        ("Open a new tab", [["⌘", "T"]]),
        ("Close pane, then tab", [["⌘", "W"]]),
        ("Go to tab", [["⌘", "1 – 9"]]),
        ("Next, previous tab", [["⌃", "⇥"], ["⌃", "⇧", "⇥"]]),
        ("Split right, split down", [["⌘", "D"], ["⇧", "⌘", "D"]]),
        ("Next, previous pane", [["⌘", "]"], ["⌘", "["]]),
        ("Go to the pane beside", [["⌥", "⌘", "← ↑ ↓ →"]]),
        ("Resize pane", [["⌃", "⌘", "← ↑ ↓ →"]]),
        ("Zoom pane, restore", [["⇧", "⌘", "↩"]]),
        ("Equalize panes", [["⌃", "⌘", "="]]),
        ("Agents", [["⇧", "⌘", "A"]]),
        ("Open settings", [["⌘", ","]]),
    ]
    // l10n-scan: on

    @MainActor private static var catalogs: [[String: Any]]?

    @MainActor private static func strings() -> [[String: Any]] {
        if let catalogs { return catalogs }
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let found = ["TerminalPreview", "AgentPanelKit"].compactMap { module -> [String: Any]? in
            let url = sources.appendingPathComponent(module).appendingPathComponent("Resources/Localizable.xcstrings")
            guard let data = try? Data(contentsOf: url), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
            return json["strings"] as? [String: Any]
        }
        catalogs = found
        return found
    }

    @MainActor static func word(_ english: String, _ code: String) -> String {
        for catalog in strings() {
            guard let entry = catalog[english] as? [String: Any] else { continue }
            let unit = ((entry["localizations"] as? [String: Any])?[code] as? [String: Any])?["stringUnit"] as? [String: Any]
            return unit?["value"] as? String ?? english
        }
        return english
    }

    @MainActor static func list(_ code: String) -> [ShortcutInfo] { lines.map { ShortcutInfo(word($0.0, code), $0.1) } }
}
