import AccountKit
import AccountViewKit
import NotchKit
import AppKit

// Pictures of the accounts views without a screen, with made-up accounts on a made-up home folder and keychain in
// memory: never the real ~/.claude, never the real keychain, never the network.
//
//   accounts-demo cards <out.png> [--theme dark|light] [--width 680] [--scale 2] [--fresh]
//       [--scene normal|claudeSwap|off|empty|limit|signedOut|noLogin|remove|rollback|longName]
//       (noLogin: the person signed out of the account in use in Claude Code, whose config still names it)
//   (--fresh: the section as the app makes it, without fixed accessibility options)
//   accounts-demo menu <out.png> [--theme dark|light]
//   accounts-demo island <out.png> [--theme dark|light]
//   accounts-demo island-list <out.png> [--plain]   the line under the island's hover list, as the app hangs it (pack6)
//   accounts-demo menubar <out.png> [--theme dark|light]   the accounts' own menu bar item: a row per display; columns calm,
//       at the line, a full week, 5-hour only, weekly only, no limit, not read yet, without an account, with its login ended;
//       light or dark bar
//   accounts-demo menubar-names <out.png> [--theme dark|light]   the item with "Show account name": a row per name (short,
//       long, Cyrillic, Japanese, Arabic), a column per display (fix/v2-accounts-menubar)
//   accounts-demo panel <out.png> [--theme dark|light] [--scene …] [--contrast] [--transparency]
//       the item's panel hanging from it; scenes as above plus priority|nearLimit|allFull (three accounts) and windows (an
//       active account with no 5-hour limit, one without a weekly limit, one without any). The rules are edited in the
//       settings window's Claude accounts section (feat/v2-sw-sections-b); the panel's "Rules ›" opens it
//       skipped|refused|noneUsable: the notices after auto-switch passed over an account (fix/accounts-next-account): switched
//       to Spare as Personal has to sign in again; the login of Work was refused; nobody else could be used
//   accounts-demo panel <out.png> --scene list --accounts 2|4|6 [--expand N] [--long]   the priority list as one-line cards
//       (feat/v2-compact-cards): Work (active, both windows), Personal (near its weekly line), Spare (5-hour only), Side
//       (weekly only), Lab (at its limit), Old laptop (needs sign-in, read 3 h ago: dimmed); --expand N opens the card at
//       priority N; --long names Personal "Company work account (shared)" (cut on its line, whole in its open card) and
//       gives Spare a long plan name from the server (cut at the plan column's cap)
//   accounts-demo cards|panel|menu|island|island-list <out.png> --scene logins [--active 1…5] [--expand N] [--settings]   how long
//       each login lasts still (feat/login-end): Work 24 days, Personal 2 days, Spare 5 hours, Side ended, Lab not known;
//       --active N makes the Nth the account in use; --settings draws the cards as the settings window has them
//   accounts-demo notices <out.png> [--plain]   the island's words about a login: ends soon, ended (auto-switch off, nobody
//       else, switched away), signed in as somebody else; the notch's card, or (--plain) the capsule's
//   accounts-demo heights   the accounts page's height with 2, 4 and 6 accounts (all collapsed, and one open)
//   accounts-demo history <out.png> [--theme dark|light] [--scene night|skipped|empty|confirm|many|door] [--contrast] [--transparency]
//       the panel's history page (feat/acct-history) over a made-up night of Work, Personal and Spare: a switch by hand at
//       23:40 (the target read hours before), a /login to Personal and back outside Zembil, auto-switch at 95 % of 5 h, a
//       return that the server refused, back to priority, a failed switch that needs a sign-in, every account at its
//       limit, the way back; the days before with an account added, one refused and removed. skipped: the owner's night
//       (2026-12-21) as it goes now: the login of the next account was refused, the one after it is used; later the login in
//       use is refused itself and left. confirm: the foot asks before
//       it clears; many: 140 entries, the first 100 shown and "Show older"; empty: nothing happened yet; door: no account
//       saved, the history opened from the header's clock
//   accounts-demo describe [--scene …]
//   accounts-demo screen <dir> [--theme dark|light|both] [--fill 0.5] [--layers]   ON THE SCREEN, under the shared screen lock: the real panel
//       window over a plain white and a plain dark backdrop, captured with the window server's shadow (OnScreen.swift)
//   accounts-demo motion <dir> [--accounts 2…6] [--transparency] [--pictures]   ON THE SCREEN, under the shared screen lock: how the panel's
//       bottom edge moves with its cards and pages, frame by frame (Motion.swift)
// Language: add `-AppleLanguages '(tr)'` for Turkish.

func log(_ s: String) { FileHandle.standardError.write(Data((s + "\n").utf8)) }

struct Options {
    var command = "describe", out: String?
    var theme = "dark", scene = "normal"
    var width: CGFloat = 680
    var scale: CGFloat = 2
    var contrast = false, transparency = false, fresh = false, plain = false
    /// The list scene's number of accounts (2…6) and the card to open (its priority, 1-based; 0: none).
    var accounts = 6, expand = 0
    /// The list scene with a long name and a long plan name from the server.
    var long = false
    /// The logins scene's account in use (1-based), and the cards as the settings window has them.
    var active = 1, settings = false
    /// `screen`: a grey layer over the panel's whole rectangle (OnScreen.swift), and the layer tree in the log.
    var fill: CGFloat?
    var layers = false
    /// `motion`: keeps the frames as pictures.
    var pictures = false

    init(_ args: [String]) {
        var rest = args.makeIterator()
        var positional: [String] = []
        while let a = rest.next() {
            switch a {
            case "--theme": theme = rest.next() ?? theme
            case "--scene": scene = rest.next() ?? scene
            case "--width": width = CGFloat(Double(rest.next() ?? "") ?? Double(width))
            case "--scale": scale = CGFloat(Double(rest.next() ?? "") ?? Double(scale))
            case "--fresh": fresh = true
            case "--plain": plain = true
            case "--contrast": contrast = true
            case "--transparency": transparency = true
            case "--accounts": accounts = Int(rest.next() ?? "") ?? accounts
            case "--expand": expand = Int(rest.next() ?? "") ?? expand
            case "--long": long = true
            case "--active": active = Int(rest.next() ?? "") ?? active
            case "--settings": settings = true
            case "--fill": fill = Double(rest.next() ?? "").map { CGFloat($0) }
            case "--layers": layers = true
            case "--pictures": pictures = true
            case "-AppleLanguages", "-AppleLocale": _ = rest.next()
            default: positional.append(a)
            }
        }
        if let c = positional.first { command = c }
        if positional.count > 1 { out = positional[1] }
    }
}

/// A fixed moment, so the times in the pictures do not depend on when they were made: today at 11:40.
let now: Date = {
    var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
    c.hour = 11
    c.minute = 40
    return Calendar.current.date(from: c) ?? Date()
}()

@MainActor
func makeService(scene: String, accounts count: Int = 6, long: Bool = false) -> AccountService {
    if scene == "list" { return listService(count, long: long) }
    if scene == "logins" { return loginService(active: options.active) }
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-demo-\(UUID().uuidString)")
    let home = ClaudeHome(home: root, userName: "demo")
    let env = AccountEnvironment(home: home, claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(), vaultService: "works.halil.zembil.demo",
                                 transport: FakeTransport(), stateFile: AccountStateFile(url: nil), swapTool: FixedSwapTool(running: scene == "claudeSwap"),
                                 signInDirectory: root.appendingPathComponent("signin"), clock: { now })
    let service = AccountService(environment: env)
    var state = AccountsState()
    state.settings.enabled = scene != "off"
    state.settings.autoSwitch = true
    let long = scene == "longName"
    let work = Account(id: AccountID("demo-work"), name: long ? "Company work account (shared)" : "Work",
                       identity: AccountIdentity(email: long ? "someone.with.a.long.address@company-domain.example" : "work@company.example", organizationName: "Work"),
                       plan: Plan(kind: .max20x), usage: nil, inRotation: true)
    var personal = Account(id: AccountID("demo-personal"), name: "Personal", identity: AccountIdentity(email: "me@personal.example"),
                           plan: Plan(kind: .pro), usage: nil, inRotation: true)
    personal.needsSignIn = scene == "signedOut" || long
    if scene != "empty" { state.accounts = [work, personal] }
    // accounts2's panel: a third account and the states the priority list shows.
    let skipped = ["skipped", "refused", "noneUsable"].contains(scene)
    personal.needsSignIn = personal.needsSignIn || skipped && scene != "refused"
    if skipped { state.accounts[1] = personal }
    let three = skipped || ["priority", "nearLimit", "allFull", "windows"].contains(scene)
    if three {
        var spare = Account(id: AccountID("demo-spare"), name: "Spare", identity: AccountIdentity(email: "spare@personal.example"), plan: Plan(kind: .max5x),
                            usage: nil, inRotation: scene != "priority")
        if scene == "priority" { spare.fetch.lastError = .rateLimited }
        state.accounts.append(spare)
    }
    service.setStateForTesting(state)
    guard scene != "empty" else { return service }
    let limit = scene == "limit"
    service.setUsageForTesting(work.id, UsageReading(fiveHour: UsageWindow(percent: limit ? 100 : 64, resetsAt: now.addingTimeInterval(2 * 3600 + 50 * 60)),
                                                     weekly: UsageWindow(percent: 41, resetsAt: now.addingTimeInterval(3 * 86400 + 5 * 3600)),
                                                     fetchedAt: now.addingTimeInterval(-90)))
    service.setUsageForTesting(personal.id, UsageReading(fiveHour: UsageWindow(percent: 12, resetsAt: now.addingTimeInterval(4 * 3600 + 10 * 60)),
                                                         weekly: UsageWindow(percent: 83, resetsAt: now.addingTimeInterval(1 * 86400 + 20 * 3600)),
                                                         fetchedAt: now.addingTimeInterval(long ? -40 * 60 : -6 * 60)))
    service.setActiveForTesting(work.id)
    if three {
        let spare = AccountID("demo-spare")
        func reading(_ five: Double, _ week: Double, ago: TimeInterval = 120) -> UsageReading {
            UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: now.addingTimeInterval(five >= 100 ? 70 * 60 : 2 * 3600 + 50 * 60)),
                         weekly: UsageWindow(percent: week, resetsAt: now.addingTimeInterval(3 * 86400 + 5 * 3600)), fetchedAt: now.addingTimeInterval(-ago))
        }
        switch scene {
        case "windows":
            // Accounts differ (fix/v2-accounts-menubar): the active one has no 5-hour limit, Personal no weekly one, Spare none.
            service.setUsageForTesting(work.id, UsageReading(fiveHour: nil, weekly: UsageWindow(percent: 63, resetsAt: now.addingTimeInterval(2 * 86400 + 4 * 3600)),
                                                             fetchedAt: now.addingTimeInterval(-120)))
            service.setUsageForTesting(personal.id, UsageReading(fiveHour: UsageWindow(percent: 37, resetsAt: now.addingTimeInterval(3 * 3600 + 5 * 60)), weekly: nil,
                                                                 fetchedAt: now.addingTimeInterval(-4 * 60)))
            service.setUsageForTesting(spare, UsageReading(fiveHour: nil, weekly: nil, fetchedAt: now.addingTimeInterval(-9 * 60)))
        case "priority":
            service.setUsageForTesting(work.id, reading(86, 41))
            service.setUsageForTesting(personal.id, reading(12, 83, ago: 6 * 60))
            service.setUsageForTesting(spare, reading(30, 20, ago: 55 * 60))
        case "nearLimit":
            service.setUsageForTesting(work.id, reading(92, 58))
            service.setUsageForTesting(personal.id, reading(97, 40))
            service.setUsageForTesting(spare, reading(18, 22))
        case "skipped", "refused", "noneUsable":
            service.setUsageForTesting(work.id, reading(93, 41))
            service.setUsageForTesting(personal.id, reading(12, 30, ago: 12 * 60))
            service.setUsageForTesting(spare, reading(18, 22))
            if scene == "noneUsable" { service.setAsideForTesting([spare]) } else { service.setActiveForTesting(spare) }
            service.setNoticeForTesting(scene == "skipped" ? .switched(from: work.id, to: spare, trigger: .fiveHour, signedOut: [personal.id])
                : scene == "refused" ? .switched(from: work.id, to: spare, trigger: .loginRefused) : .noneUsable(signedOut: [personal.id]))
        default:
            service.setUsageForTesting(work.id, reading(100, 71))
            service.setUsageForTesting(personal.id, reading(100, 90))
            var late = reading(100, 99)
            late.fiveHour = UsageWindow(percent: 100, resetsAt: now.addingTimeInterval(3 * 3600 + 20 * 60))
            service.setUsageForTesting(spare, late)
        }
    }
    if scene == "noLogin" {
        var state = service.state
        state.accounts[0].fetch.lastError = .noToken
        state.accounts[0].usage?.fetchedAt = now.addingTimeInterval(-50 * 60)
        state.accounts[1].loginEndsAt = now.addingTimeInterval(12 * 86400 + 60)
        service.setStateForTesting(state)
    }
    if scene == "claudeSwap" { service.setSwapToolForTesting(true) }
    if scene == "rollback" { service.setNoticeForTesting(.switchFailed(personal.id, .switchFailed(.rollbackFailed))) }
    return service
}

/// The priority list of feat/v2-compact-cards: up to six made-up accounts, each showing one case of the one-line card.
@MainActor
func listService(_ count: Int, long: Bool = false) -> AccountService {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-demo-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: root, userName: "demo"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.demo", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: false), signInDirectory: root.appendingPathComponent("signin"),
                                 clock: { now })
    let service = AccountService(environment: env)
    func window(_ percent: Double?, resets: TimeInterval) -> UsageWindow? { percent.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(resets)) } }
    // name, e-mail, plan, 5 hours, week, read how long ago, signed out
    let all: [(String, String, Plan.Kind, Double?, Double?, TimeInterval, Bool)] = [
        ("Work", "work@company.example", .max20x, 64, 41, 90, false),
        ("Personal", "me@personal.example", .pro, 12, 83, 6 * 60, false),
        ("Spare", "spare@personal.example", .max5x, 37, nil, 4 * 60, false),
        ("Side", "side@studio.example", .team, nil, 63, 9 * 60, false),
        ("Lab", "lab@studio.example", .pro, 100, 71, 3 * 60, false),
        ("Old laptop", "old@personal.example", .max5x, 20, 30, 3 * 3600, true),
    ]
    var state = AccountsState()
    state.settings.enabled = true
    state.settings.autoSwitch = true
    // Days their logins still last; a minute more, as a login's time is rounded down.
    let left = ["Work": 24.0, "Personal": 11, "Spare": 19, "Side": 6, "Lab": 27]
    state.accounts = all.prefix(max(1, min(6, count))).map { a in
        // l10n-scan: off (made-up account and plan names)
        let name = long && a.0 == "Personal" ? "Company work account (shared)" : a.0
        let plan = long && a.0 == "Spare" ? Plan(kind: .other, serverName: "Claude Max 20x (annual)") : Plan(kind: a.2)
        // l10n-scan: on
        return Account(id: AccountID("demo-" + a.0.lowercased().replacingOccurrences(of: " ", with: "-")), name: name, identity: AccountIdentity(email: a.1),
                       plan: plan, inRotation: a.0 != "Old laptop", needsSignIn: a.6, loginEndsAt: left[a.0].map { now.addingTimeInterval($0 * 86400 + 60) })
    }
    service.setStateForTesting(state)
    for (account, a) in zip(state.accounts, all) {
        service.setUsageForTesting(account.id, UsageReading(fiveHour: window(a.3, resets: (a.3 ?? 0) >= 100 ? 70 * 60 : 2 * 3600 + 50 * 60),
                                                            weekly: window(a.4, resets: 3 * 86400 + 5 * 3600), fetchedAt: now.addingTimeInterval(-a.5)))
    }
    service.setActiveForTesting(state.accounts[0].id)
    return service
}

/// The same five accounts, their logins at every stage (feat/login-end).
@MainActor
func loginService(active: Int) -> AccountService {
    let service = listService(5)
    let hour = 3600.0
    // A minute more than the words say, as a login's time is rounded down.
    let left: [Double?] = [24 * 24 * hour + 60, 2 * 24 * hour + 60, 5 * hour + 60, -3 * hour, nil]
    var state = service.state
    for i in state.accounts.indices {
        state.accounts[i].loginEndsAt = left[i].map { now.addingTimeInterval($0) }
        state.accounts[i].needsSignIn = (left[i] ?? 1) < 0
    }
    service.setStateForTesting(state)
    service.setActiveForTesting(state.accounts[min(max(active, 1), 5) - 1].id)
    return service
}

/// A made-up night for the history page (feat/acct-history), as the service would have written it: the times are the
/// demo's own days (today at 11:40 is `now`), the accounts those of `listService` (Work, Personal, Spare) and one removed.
@MainActor
func fillNight(_ service: AccountService, many: Bool = false, skipped: Bool = false) {
    let cal = Calendar.current
    func at(_ daysAgo: Int, _ hour: Int, _ minute: Int) -> Date {
        let day = cal.date(byAdding: .day, value: -daysAgo, to: cal.startOfDay(for: now)) ?? now
        return cal.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
    // l10n-scan: off (made-up account names)
    let work = AccountRef(id: AccountID("demo-work"), label: "Work")
    let personal = AccountRef(id: AccountID("demo-personal"), label: "Personal")
    let spare = AccountRef(id: AccountID("demo-spare"), label: "Spare")
    let old = AccountRef(id: AccountID("demo-old-laptop"), label: "Old laptop")
    // l10n-scan: on
    func use(_ five: Double?, _ week: Double?, _ at: Date) -> UsageSnapshot { UsageSnapshot(fiveHour: five, weekly: week, readAt: at.addingTimeInterval(-70)) }
    if many {
        // Older days full of switches, so that the page shows its first hundred and "Show older".
        for i in 0 ..< 120 {
            let t = at(3 + i / 8, 8 + (i % 8), (i * 7) % 60)
            let (a, b) = i % 2 == 0 ? (work, spare) : (spare, work)
            service.recordForTesting(.switched(from: .account(a), to: b, trigger: i % 3 == 0 ? .manual : .fiveHour, fromUsage: use(91, 40, t), toUsage: use(20, 30, t)), at: t)
        }
    }
    if skipped {
        let night: [(Date, AccountHistoryEntry.Event)] = [
            (at(1, 23, 40), .switched(from: .account(spare), to: work, trigger: .manual, fromUsage: use(41, 62, at(1, 23, 40)), toUsage: use(8, 12, at(1, 23, 40)))),
            (at(0, 2, 13), .switchFailed(from: .account(work), to: personal, trigger: .fiveHour, reason: .needsSignIn)),
            (at(0, 2, 13), .switched(from: .account(work), to: spare, trigger: .fiveHour, fromUsage: use(93, 21, at(0, 2, 13)), toUsage: use(12, 64, at(0, 2, 13)))),
            (at(0, 5, 47), .switched(from: .account(spare), to: work, trigger: .loginRefused, fromUsage: use(38, 69, at(0, 5, 47)), toUsage: use(0, 22, at(0, 5, 47)))),
            (at(0, 5, 47), .signInNeeded(spare)),
        ]
        for (t, event) in night { service.recordForTesting(event, at: t) }
        return
    }
    let night: [(Date, AccountHistoryEntry.Event)] = [
        (at(2, 14, 5), .added(spare)),
        (at(2, 14, 20), .signInNeeded(old)),
        (at(2, 14, 22), .removed(old)),
        (at(1, 16, 45), .switched(from: .account(work), to: personal, trigger: .weekly, fromUsage: use(37, 96, at(1, 16, 45)), toUsage: use(22, 40, at(1, 16, 45)))),
        (at(1, 23, 40), .switched(from: .account(personal), to: work, trigger: .manual, fromUsage: use(41, 62, at(1, 23, 40)),
                                  toUsage: UsageSnapshot(fiveHour: 8, weekly: 2, readAt: at(1, 19, 5)))),
        (at(0, 1, 32), .loginChanged(from: .account(work), to: .account(personal))),
        (at(0, 1, 50), .loginChanged(from: .account(personal), to: .account(work))),
        (at(0, 2, 13), .switched(from: .account(work), to: spare, trigger: .fiveHour, fromUsage: use(95, 11, at(0, 2, 13)), toUsage: use(12, 30, at(0, 2, 13)))),
        (at(0, 3, 30), .switchFailed(from: .account(spare), to: work, trigger: .priority, reason: .server)),
        (at(0, 4, 58), .switched(from: .account(spare), to: work, trigger: .priority, fromUsage: use(48, 37, at(0, 4, 58)), toUsage: use(3, 12, at(0, 4, 58)))),
        (at(0, 6, 20), .switchFailed(from: .account(work), to: personal, trigger: .exhausted, reason: .needsSignIn)),
        (at(0, 6, 20), .switched(from: .account(work), to: spare, trigger: .exhausted, fromUsage: use(100, 19, at(0, 6, 20)), toUsage: use(47, 35, at(0, 6, 20)))),
        (at(0, 7, 52), .allExhausted(until: at(0, 9, 10))),
        (at(0, 9, 10), .switched(from: .account(spare), to: work, trigger: .exhausted, fromUsage: use(100, 52, at(0, 9, 10)), toUsage: use(0, 21, at(0, 9, 10)))),
    ]
    for (t, event) in night { service.recordForTesting(event, at: t) }
}

/// Stand-in for the panel's glass in pictures made without a screen (the system draws real glass only on screen).
final class Stage: NSView {
    var dark = true
    var background: UInt32 = 0x171717
    /// Only the wallpaper: the content brings its own plate (the accounts panel's glass).
    var plain = false
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let wall = NSGradient(colors: (dark ? [0x2B4A66, 0x1C2B3A, 0x6B4A48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]).map { hex($0) })
        wall?.draw(in: bounds, angle: -35)
        guard !plain else { return }
        hex(background, 0.92).setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 12, dy: 12), xRadius: 24, yRadius: 24).fill()
    }
}

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: a)
}

@MainActor
func picture(of view: NSView, scale: CGFloat) -> CGImage? {
    let full = view.bounds
    guard let layer = view.layer, let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.translateBy(x: 0, y: full.height * scale)
    ctx.scaleBy(x: scale, y: -scale)
    CATransaction.flush()
    layer.render(in: ctx)
    return ctx.makeImage()
}

func write(_ image: CGImage, to path: String) {
    guard let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(out, image, nil)
    log("wrote \(path): \(CGImageDestinationFinalize(out))")
}

/// Puts `content` on a stage in a window that is never shown, and draws it.
@MainActor
func render(_ content: NSView, size: NSSize, dark: Bool, background: UInt32, scale: CGFloat = 2, to path: String, plainStage: Bool = false) {
    let margin: CGFloat = 32
    let full = NSRect(x: 0, y: 0, width: size.width + 2 * margin, height: size.height + 2 * margin)
    let window = NSWindow(contentRect: full, styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let stage = Stage(frame: full)
    stage.dark = dark
    stage.background = background
    stage.plain = plainStage
    stage.wantsLayer = true
    window.contentView = stage
    content.frame = NSRect(x: margin, y: margin, width: size.width, height: size.height)
    stage.addSubview(content)
    stage.layoutSubtreeIfNeeded()
    stage.display()
    if let image = picture(of: stage, scale: scale) { write(image, to: path) }
    window.contentView = nil
}

/// The submenu drawn the way the system draws a menu, for a picture without a screen (a real menu only draws on
/// screen while open): the same items, titles and images, on a menu-like plate.
final class MenuPicture: NSView {
    let shown: NSMenu
    let dark: Bool
    init(menu: NSMenu, dark: Bool, width: CGFloat) {
        self.shown = menu
        self.dark = dark
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: MenuPicture.height(menu)))
        wantsLayer = true
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    static func rowHeight(_ item: NSMenuItem) -> CGFloat {
        if item.isSeparatorItem { return 11 }
        return item.attributedTitle?.string.contains("\n") == true ? 38 : 22
    }

    static func height(_ menu: NSMenu) -> CGFloat { menu.items.reduce(10) { $0 + rowHeight($1) } }

    override func draw(_ dirtyRect: NSRect) {
        let plate = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 12, yRadius: 12)
        (dark ? NSColor(white: 0.17, alpha: 0.97) : NSColor(white: 0.97, alpha: 0.97)).setFill()
        plate.fill()
        NSColor(white: dark ? 1 : 0, alpha: dark ? 0.16 : 0.12).setStroke()
        plate.lineWidth = 1
        plate.stroke()
        let text = NSColor(white: dark ? 1 : 0, alpha: 0.88), quiet = NSColor(white: dark ? 1 : 0, alpha: 0.35)
        var y: CGFloat = 5
        for item in shown.items {
            let h = Self.rowHeight(item)
            defer { y += h }
            if item.isSeparatorItem {
                NSColor(white: dark ? 1 : 0, alpha: 0.12).setFill()
                NSRect(x: 12, y: y + 5, width: bounds.width - 24, height: 1).fill()
                continue
            }
            let color = item.isEnabled || item.state == .on ? text : quiet
            if item.state == .on {
                let check = NSAttributedString(string: "✓", attributes: [.font: NSFont.menuFont(ofSize: 13), .foregroundColor: color])
                check.draw(at: NSPoint(x: 10, y: y + (h - 17) / 2))
            }
            var x: CGFloat = 26
            if let image = item.image {
                image.draw(in: NSRect(x: x, y: y + (h - image.size.height) / 2, width: image.size.width, height: image.size.height))
                x += image.size.width + 8
            }
            if let title = item.attributedTitle {
                let m = NSMutableAttributedString(attributedString: title)
                let first = (title.string as NSString).range(of: "\n")
                let nameRange = NSRange(location: 0, length: first.location == NSNotFound ? m.length : first.location)
                m.addAttribute(.foregroundColor, value: color, range: nameRange)
                if first.location != NSNotFound {
                    m.addAttribute(.foregroundColor, value: NSColor(white: dark ? 1 : 0, alpha: 0.5), range: NSRange(location: first.location, length: m.length - first.location))
                }
                m.draw(in: NSRect(x: x, y: y + 3, width: bounds.width - x - 10, height: h - 4))
            } else {
                NSAttributedString(string: item.title, attributes: [.font: NSFont.menuFont(ofSize: 0), .foregroundColor: color])
                    .draw(at: NSPoint(x: x, y: y + (h - 17) / 2))
            }
        }
    }
}

/// The menu bar item's pictures on one sheet: a row per display, a column per case, with a gap between.
enum MenuBarSheet {
    static func compose(_ rows: [[CGImage]], dark: Bool) -> CGImage? {
        let gap = 16
        let colWidth = rows.flatMap { $0 }.map(\.width).max() ?? 0
        let rowHeight = rows.flatMap { $0 }.map(\.height).max() ?? 0
        let cols = rows.map(\.count).max() ?? 0
        let w = cols * colWidth + (cols + 1) * gap, h = rows.count * rowHeight + (rows.count + 1) * gap
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(dark ? CGColor(srgbRed: 0.07, green: 0.07, blue: 0.08, alpha: 1) : CGColor(srgbRed: 0.82, green: 0.84, blue: 0.87, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        for (r, row) in rows.enumerated() {
            for (c, image) in row.enumerated() {
                let x = gap + c * (colWidth + gap), y = h - (gap + r * (rowHeight + gap)) - image.height
                ctx.draw(image, in: CGRect(x: x, y: y, width: image.width, height: image.height))
            }
        }
        return ctx.makeImage()
    }
}

let options = Options(Array(CommandLine.arguments.dropFirst()))
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let dark = options.theme != "light"
let theme = dark ? AccountTheme.dark : AccountTheme.light

MainActor.assumeIsolated {
    let service = makeService(scene: options.scene, accounts: options.accounts, long: options.long)
    switch options.command {
    case "cards":
        var look = theme
        if options.settings { look.surface = .settingsWindow }
        let section = AccountsSectionView(service: service, theme: look, presentation: options.settings ? .settingsWindow : .standalone)
        if options.settings { section.twoColumnsFrom = 550 }
        section.now = { now }
        if !options.fresh { section.setDisplayOptions(contrast: options.contrast, transparency: options.transparency, motion: true) }
        section.frame = NSRect(x: 0, y: 0, width: options.width, height: 10)
        section.refresh(animated: false)
        if options.scene == "remove" { section.card(AccountID("demo-personal"))?.askRemoveForTesting() }
        let h = section.preferredHeight(width: options.width)
        log(section.describe())
        if let out = options.out { render(section, size: NSSize(width: options.width, height: h), dark: dark, background: theme.background, scale: options.scale, to: out) }
    case "menu":
        let menu = AccountMenu.make(service, actions: .init(showAccounts: {}, openSettings: {}, showRules: {}), appearance: NSAppearance(named: dark ? .darkAqua : .aqua),
                                    now: now)
        for item in menu.items { log(item.isSeparatorItem ? "—" : "\(item.state == .on ? "✓" : " ") \(item.attributedTitle?.string.replacingOccurrences(of: "\n", with: " | ") ?? item.title)\(item.isEnabled ? "" : " (off)")") }
        // As wide as its widest item, as the system's is.
        let widest = menu.items.map { ($0.attributedTitle?.size().width ?? 0) + ($0.image?.size.width ?? 0) }.max() ?? 0
        let view = MenuPicture(menu: menu, dark: dark, width: max(270, ceil(widest) + 26 + 8 + 12))
        if let out = options.out { render(view, size: view.frame.size, dark: dark, background: theme.background, to: out) }
    case "island-list":
        // Two tabs at work and the active account under them, in the notch's card or (--plain) the capsule's.
        let link = AccountsLink(service: service, mayRun: false)
        link.now = { now }
        link.updateIslandForPicture()
        log(link.islandLine?.text ?? "(nothing)")
        var model = NotchModel()
        model.apply(state: .busy, tab: "1", name: "web", text: "claude", progress: nil, what: "Claude Code", started: 0, mark: nil, now: 0)
        model.apply(state: .busy, tab: "2", name: "api", text: "pnpm test", progress: 0.42, what: "pnpm test", started: 0, mark: nil, now: 0)
        if let out = options.out, let image = IslandPicture.render(model, look: .list, plain: options.plain, size: CGSize(width: 560, height: 200), foot: link.islandView) {
            write(image, to: out)
        }
    case "notices":
        // One card under the other: each word as the app hands it to the island.
        let link = AccountsLink(service: loginService(active: 1), mayRun: false)
        link.now = { now }
        let ids = link.service.accounts.map(\.id)
        link.service.setNoticeForTesting(.signedInAs(ids[2], insteadOf: ids[1], added: false))
        let words = [link.islandNotice(for: .loginEndsSoon(ids[1], at: now.addingTimeInterval(2 * 86400))),
                     link.islandNotice(for: .loginEnded(ids[0], nobodyElse: false)), link.islandNotice(for: .loginEnded(ids[0], nobodyElse: true)),
                     link.islandNotice(for: .switched(from: ids[0], to: ids[1], trigger: .loginRefused)), link.signInNotice()].compactMap { $0 }
        var cards: [[CGImage]] = []
        for w in words {
            log("\(w.text) | \(w.account ?? AccountStrings.title)\(w.text.count > 48 ? "   CUT at 48" : "")")
            var model = NotchModel()
            model.apply(state: w.problem ? .failed : .done, tab: "accounts", name: w.account ?? AccountStrings.title, text: "", progress: nil, headline: w.text, now: 0)
            if let image = IslandPicture.render(model, look: .card, plain: options.plain, telling: true, size: CGSize(width: 560, height: 130)) { cards.append([image]) }
        }
        if let out = options.out, let sheet = MenuBarSheet.compose(cards, dark: false) { write(sheet, to: out) }
    case "menubar":
        // Rows: every display; columns: calm, at the line, a full week behind calm 5 hours, an account with only a 5-hour
        // limit, one with only a weekly limit, one without any, one not read yet, no account at all, and one whose login ended.
        let cases: [(name: String, five: Double?, week: Double?, read: Bool)] = [
            ("calm", 42, 17, true), ("line", 92, 58, true), ("week full", 30, 100, true), ("5 h only", 42, nil, true),
            ("week only", nil, 63, true), ("no limit", nil, nil, true), ("not read", nil, nil, false), ("no account", nil, nil, false),
            ("login ended", 12, 17, true),
        ]
        var strips: [[CGImage]] = []
        for display in MenuBarDisplay.allCases {
            var row: [CGImage] = []
            for c in cases {
                let s = makeService(scene: c.name == "no account" ? "empty" : "normal")
                if let id = s.activeID {
                    if c.read {
                        s.setUsageForTesting(id, UsageReading(fiveHour: c.five.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(3600)) },
                                                              weekly: c.week.map { UsageWindow(percent: $0, resetsAt: now.addingTimeInterval(86400)) }, fetchedAt: now))
                    } else {
                        var state = s.state
                        if let i = state.accounts.firstIndex(where: { $0.id == id }) { state.accounts[i].usage = nil }
                        s.setStateForTesting(state)
                    }
                }
                if c.name == "login ended", let i = s.state.accounts.firstIndex(where: { $0.id == s.activeID }) {
                    var state = s.state
                    state.accounts[i].loginEndsAt = now.addingTimeInterval(-3600)
                    s.setStateForTesting(state)
                }
                let content = MenuBarContent.make(s, display: display, now: now)
                log("\(display) [\(c.name)] \(content.shown) \(content.figures.joined(separator: " / ")) template=\(content.isTemplate) width=\(MenuBarArt.width(content)) · \(content.accessibility)")
                if let image = MenuBarArt.picture(content, dark: dark, selected: c.name == "line") { row.append(image) }
            }
            strips.append(row)
        }
        if let out = options.out, let sheet = MenuBarSheet.compose(strips, dark: dark) { write(sheet, to: out) }
    case "menubar-names":
        // "Show account name": short, long and non-Latin names, and an account never renamed (its name is still the
        // e-mail's part before "@": the item shows its initials); a column per display, for an account with both windows
        // (and one with only a weekly limit in the last column, to show the caption beside a name).
        let names = ["Work", "Personal side projects", "Личный кабинет", "個人用アカウント", "حساب العمل الشخصي", ""]
        var strips: [[CGImage]] = []
        for name in names {
            var row: [CGImage] = []
            for (display, weekOnly) in MenuBarDisplay.allCases.map({ ($0, false) }) + [(MenuBarDisplay.automatic, true)] {
                let s = makeService(scene: "normal")
                guard let id = s.activeID else { continue }
                if name.isEmpty {
                    var state = s.state
                    if let i = state.accounts.firstIndex(where: { $0.id == id }) {
                        state.accounts[i].identity.email = "sam.taylor@work.example"
                        state.accounts[i].name = Account.defaultName(for: "sam.taylor@work.example")
                    }
                    s.setStateForTesting(state)
                } else {
                    s.rename(id, to: name)
                }
                if weekOnly {
                    s.setUsageForTesting(id, UsageReading(fiveHour: nil, weekly: UsageWindow(percent: 63, resetsAt: now.addingTimeInterval(86400)), fetchedAt: now))
                }
                let content = MenuBarContent.make(s, display: display, showsName: true, now: now)
                log("\(display)\(weekOnly ? " week only" : "") “\(content.name ?? "")” width=\(MenuBarArt.width(content)) · \(content.accessibility)")
                if let image = MenuBarArt.picture(content, dark: dark) { row.append(image) }
            }
            strips.append(row)
        }
        if let out = options.out, let sheet = MenuBarSheet.compose(strips, dark: dark) { write(sheet, to: out) }
    case "panel":
        let view = AccountsPanelView(service: service, theme: theme)
        view.now = { now }
        view.stillGlass = true
        view.display = .standard
        view.setDisplayOptions(contrast: options.contrast, transparency: options.transparency, motion: true)
        // As in the app: "Rules ›" opens the settings window there.
        view.onOpenRules = {}
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 10)
        view.refresh(animated: false)
        if options.expand > 0, service.accounts.indices.contains(options.expand - 1) { view.setExpanded(service.accounts[options.expand - 1].id, animated: false) }
        let h = view.preferredHeight()
        view.frame.size.height = h
        log(view.describe())
        if let out = options.out { render(view, size: NSSize(width: AccountsPanelView.width, height: h), dark: dark, background: 0, scale: options.scale, to: out, plainStage: true) }
    case "history":
        // The panel turned to its history page, as the clock beside "Rules ›" turns it.
        let s = listService(3)
        if options.scene != "empty" { fillNight(s, many: options.scene == "many", skipped: options.scene == "skipped") }
        // door: every account removed; the history's door is the header's clock (the auto-switch block is gone).
        if options.scene == "door" {
            var state = s.state
            state.accounts = []
            s.setStateForTesting(state)
            s.setActiveForTesting(nil)
        }
        let view = AccountsPanelView(service: s, theme: theme)
        view.now = { now }
        view.stillGlass = true
        view.setDisplayOptions(contrast: options.contrast, transparency: options.transparency, motion: true)
        view.onOpenRules = {}
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 10)
        view.refresh(animated: false)
        if options.scene != "door" { view.showPage(.history, animated: false) }
        if options.scene == "confirm" { view.askToClearHistory() }
        let h = view.preferredHeight()
        view.frame.size.height = h
        view.layoutSubtreeIfNeeded()
        log(view.describe())
        for sentence in view.historySentences { log("VO: \(sentence)") }
        if let out = options.out { render(view, size: NSSize(width: AccountsPanelView.width, height: h), dark: dark, background: 0, scale: options.scale, to: out, plainStage: true) }
    case "heights":
        // The accounts page's whole height (what the panel wants before the screen limits it), per number of accounts: all
        // cards closed, and the tallest open card (the second, near its weekly line, with a state line).
        for n in [2, 4, 6] {
            let s = listService(n)
            let view = AccountsPanelView(service: s, theme: theme)
            view.now = { now }
            view.stillGlass = true
            view.setDisplayOptions(contrast: false, transparency: false, motion: true)
            view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 10)
            view.refresh(animated: false)
            let closed = view.preferredHeight()
            let open = s.accounts.map { id -> CGFloat in
                view.setExpanded(id.id, animated: false)
                return view.preferredHeight()
            }.max() ?? closed
            print("\(n) accounts: \(Int(closed.rounded())) pt, one open (tallest): \(Int(open.rounded())) pt")
        }
    case "screen":
        // The only command that shows a window: accessory (no Dock icon), never activated.
        app.setActivationPolicy(.accessory)
        let themes: [Bool] = options.theme == "both" ? [true, false] : [dark]
        let shots = OnScreenShots(dir: options.out ?? ".", themes: themes, service: service, fill: options.fill, layers: options.layers)
        DispatchQueue.main.async { shots.start() }
        app.run()
    case "motion":
        app.setActivationPolicy(.accessory)
        let s = listService(min(4, options.accounts))
        fillNight(s, many: false, skipped: false)
        let shots = MotionShots(dir: options.out ?? ".", service: s, transparency: options.transparency, pictures: options.pictures)
        DispatchQueue.main.async { shots.start() }
        app.run()
    case "island":
        let line = AccountIslandLine.make(service, now: now)
        log(line?.text ?? "(nothing)")
        let view = AccountIslandLineView(theme: theme)
        view.apply(line, theme: theme, animated: false)
        if let out = options.out { render(view, size: NSSize(width: 240, height: 18), dark: dark, background: 0x000000, to: out) }
    default:
        let section = AccountsSectionView(service: service, theme: theme)
        section.now = { now }
        section.frame = NSRect(x: 0, y: 0, width: options.width, height: 400)
        section.refresh(animated: false)
        print(section.describe())
    }
}
