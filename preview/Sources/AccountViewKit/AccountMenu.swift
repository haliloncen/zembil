import AccountKit
import AppKit

/// The compact submenu for the menu bar item: one row per account with its usage, a check on the active one; choosing
/// a row switches. The app builds it in its `menuNeedsUpdate` and hangs it under an item titled `AccountStrings.title`.
@MainActor
public enum AccountMenu {
    /// What the menu needs from the app: the service and two actions it cannot do itself.
    public struct Actions {
        public var showAccounts: () -> Void
        public var openSettings: () -> Void
        /// Opens the accounts panel (the priority order, auto-switch's switch with a summary of its rules and "Rules ›",
        /// which opens the rules in the settings window's Claude accounts; what the menu bar shows); nil leaves the item
        /// out.
        public var showRules: (() -> Void)?
        public init(showAccounts: @escaping () -> Void, openSettings: @escaping () -> Void, showRules: (() -> Void)? = nil) {
            self.showAccounts = showAccounts
            self.openSettings = openSettings
            self.showRules = showRules
        }
    }

    /// One row, as plain values (tested, and drawn into the menu).
    public struct Row: Equatable, Sendable {
        public var id: AccountID
        public var name: String
        /// Its usage, and how long its login lasts still when that is three days or less; a login that is over says that alone.
        public var usage: String
        public var isActive: Bool
        public var enabled: Bool
        public var fiveHour: Double?
        public var weekly: Double?
        /// The account was read: a window without a figure is then a limit it does not have.
        public var isRead = false
    }

    public static func rows(_ service: AccountService, now: Date = Date()) -> [Row] {
        service.accounts.map { a in
            let five = a.usage?.fiveHour?.percent(at: now), week = a.usage?.weekly?.percent(at: now)
            // A limit the account does not have says so; "–" is a figure not read yet.
            func said(_ value: Double?) -> String { a.usage != nil && value == nil ? AccountStrings.noLimitShort : AccountFormat.percent(value) }
            let login = LoginLine(service.loginTime(of: a.id, now: now), now: now)
            let usage = AccountStrings.menuUsage(said(five), said(week))
            return Row(id: a.id, name: a.name, usage: login.tone == .ended ? login.text : login.tone == .soon ? usage + " · " + login.text : usage,
                       isActive: a.id == service.activeID,
                       enabled: a.id != service.activeID && service.canSwitch && login.tone != .ended, fiveHour: five, weekly: week, isRead: a.usage != nil)
        }
    }

    /// The submenu. Items keep a strong reference to their handler, so the menu works on its own.
    public static func make(_ service: AccountService, actions: Actions, appearance: NSAppearance? = nil, now: Date = Date()) -> NSMenu {
        let menu = NSMenu(title: AccountStrings.title)
        menu.autoenablesItems = false
        let dark = (appearance ?? NSApp?.effectiveAppearance)?.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let style = AccountStyle(theme: dark ? .dark : .light)
        guard service.settings.enabled else {
            menu.addItem(disabled(AccountStrings.offTitle))
            menu.addItem(handler(AccountStrings.openSettings + "…", actions.openSettings))
            return menu
        }
        if service.swapToolRunning {
            menu.addItem(disabled(AccountStrings.swapToolTitle))
            menu.addItem(.separator())
        }
        if service.accounts.isEmpty { menu.addItem(disabled(AccountStrings.emptyTitle)) }
        for row in rows(service, now: now) {
            let item = handler(row.name) { Task { await service.requestSwitch(to: row.id) } }
            item.attributedTitle = title(row, style: style)
            item.state = row.isActive ? .on : .off
            item.isEnabled = row.enabled
            item.image = gauge(row, style: style, lines: service.settings.lines)
            item.setAccessibilityLabel("\(row.name), \(row.usage)")
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let auto = handler(AccountStrings.autoSwitch) { service.setAutoSwitch(!service.settings.autoSwitch) }
        auto.state = service.settings.autoSwitch ? .on : .off
        auto.isEnabled = !service.swapToolRunning
        menu.addItem(auto)
        menu.addItem(handler(AccountStrings.showInPanel + "…", actions.showAccounts))
        if let showRules = actions.showRules { menu.addItem(handler(AccountStrings.rulesAndOrder + "…", showRules)) }
        return menu
    }

    private static func disabled(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: text, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private static func handler(_ text: String, _ run: @escaping () -> Void) -> NSMenuItem {
        let target = MenuHandler(run)
        let item = NSMenuItem(title: text, action: #selector(MenuHandler.fire), keyEquivalent: "")
        item.target = target
        item.representedObject = target
        return item
    }

    /// The name on the first line, the usage quieter on the second.
    static func title(_ row: Row, style: AccountStyle) -> NSAttributedString {
        let s = NSMutableAttributedString(string: row.name, attributes: [.font: NSFont.menuFont(ofSize: 0), .foregroundColor: NSColor.labelColor])
        s.append(NSAttributedString(string: "\n" + row.usage, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular),
            .foregroundColor: NSColor.secondaryLabelColor,
        ]))
        return s
    }

    /// Two short bars, 5 hours over week, coloured by how close each is to its line. A window the account does not have
    /// has no bar (its track stays away too), so an empty track always means "not read yet".
    static func gauge(_ row: Row, style: AccountStyle, lines: Lines = Lines(fiveHour: 90, weekly: 95)) -> NSImage {
        let size = NSSize(width: 22, height: 14)
        let image = NSImage(size: size, flipped: true) { _ in
            for (i, (value, line)) in [(row.fiveHour, lines.fiveHour), (row.weekly, lines.weekly)].enumerated() {
                if row.isRead, value == nil { continue }
                let y = CGFloat(i) * 7 + 2
                let track = NSBezierPath(roundedRect: NSRect(x: 1, y: y, width: 20, height: 3.5), xRadius: 1.75, yRadius: 1.75)
                NSColor.tertiaryLabelColor.withAlphaComponent(0.35).setFill()
                track.fill()
                guard let value else { continue }
                let w = max(3.5, 20 * min(1, value / 100))
                style.fill(percent: value, line: line).setFill()
                NSBezierPath(roundedRect: NSRect(x: 1, y: y, width: w, height: 3.5), xRadius: 1.75, yRadius: 1.75).fill()
            }
            return true
        }
        image.isTemplate = false
        return image
    }
}

@MainActor
final class MenuHandler: NSObject {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
    @objc func fire() { run() }
}

/// One line for the island's hover list: the active account and its 5-hour usage, with a tiny bar. An account without a
/// 5-hour limit shows its week; one without any limit says so and has no bar (fix/v2-accounts-menubar).
public struct AccountIslandLine: Equatable, Sendable {
    public var name: String
    /// The window shown; nil for an account without any limit.
    public var kind: UsageWindowKind?
    public var percent: Double?
    public var text: String
    /// Near or at the shown window's line: the island may tint the line.
    public var warn: Bool
    /// The shown window's auto-switch line, 0…100.
    public var line: Double
    /// Its login is over: said in place of its usage, without a bar.
    public var loginEnded = false

    public init(name: String, kind: UsageWindowKind? = .fiveHour, percent: Double?, text: String, warn: Bool, line: Double = 90) {
        self.name = name
        self.kind = kind
        self.percent = percent
        self.text = text
        self.warn = warn
        self.line = line
    }

    /// nil when the feature is off, claude-swap manages, or no saved account is active: the island then shows nothing.
    @MainActor
    public static func make(_ service: AccountService, now: Date = Date()) -> AccountIslandLine? {
        guard service.settings.enabled, !service.swapToolRunning, let account = service.activeAccount else { return nil }
        if case .ended = service.loginTime(of: account.id, now: now) {
            var line = AccountIslandLine(name: account.name, kind: nil, percent: nil, text: account.name + " · " + AccountStrings.loginEnded, warn: true)
            line.loginEnded = true
            return line
        }
        let usage = account.usage
        // Not read yet: the 5 hours, as "–". Read: the 5 hours if the account has them, else the week, else no limit.
        let kind: UsageWindowKind? = usage == nil ? .fiveHour : usage?.kinds.first
        guard let kind else {
            return AccountIslandLine(name: account.name, kind: nil, percent: nil, text: AccountStrings.islandLineNoLimit(account.name), warn: false)
        }
        let percent = usage?.window(kind)?.percent(at: now)
        let line = service.settings.lines.line(for: kind)
        let text = kind == .fiveHour ? AccountStrings.islandLine(account.name, AccountFormat.percent(percent))
            : AccountStrings.islandLineWeekly(account.name, AccountFormat.percent(percent))
        return AccountIslandLine(name: account.name, kind: kind, percent: percent, text: text, warn: (percent ?? 0) >= line - 15, line: line)
    }
}

/// The island line drawn: a person glyph, the text, and a short bar. The island lays it out at its own width.
@MainActor
public final class AccountIslandLineView: NSView {
    private let icon = NSImageView()
    private let label = Label(font: NSFont.systemFont(ofSize: 11, weight: .medium))
    private let bar: UsageBar
    private(set) var style: AccountStyle
    private var last: (line: AccountIslandLine?, theme: AccountTheme)?
    /// The system's accessibility display settings; tests replace it.
    var systemOptions: () -> DisplayOptions = { DisplayOptions.system() }

    public init(theme: AccountTheme) {
        style = AccountStyle(theme: theme)
        bar = UsageBar(style: style)
        super.init(frame: NSRect(x: 0, y: 0, width: 220, height: 18))
        wantsLayer = true
        icon.image = NSImage(systemSymbolName: "person.crop.circle", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 11, weight: .medium))
        for v in [icon, label, bar] as [NSView] { addSubview(v) }
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override public var isFlipped: Bool { true }

    /// The system's display settings changed: the line is drawn again with them.
    @objc private func displayOptionsChanged() {
        guard let last else {
            style = AccountStyle(theme: style.theme, options: systemOptions())
            bar.style = style
            return
        }
        apply(last.line, theme: last.theme, animated: false)
    }

    public func apply(_ line: AccountIslandLine?, theme: AccountTheme, animated: Bool) {
        last = (line, theme)
        style = AccountStyle(theme: theme, options: systemOptions())
        bar.style = style
        isHidden = line == nil
        guard let line else { return }
        label.stringValue = line.text
        label.textColor = style.label2
        icon.contentTintColor = line.loginEnded ? style.coral : line.warn ? style.fill(percent: line.percent ?? 0, line: line.line) : style.label3
        bar.isHidden = line.kind == nil
        bar.set(fraction: line.percent.map { min(1, $0 / 100) }, line: line.line / 100, color: style.fill(percent: line.percent ?? 0, line: line.line), animated: animated)
        setAccessibilityLabel(line.text)
        needsLayout = true
    }

    override public func layout() {
        super.layout()
        let b = bounds
        icon.frame = CGRect(x: 0, y: (b.height - 14) / 2, width: 14, height: 14)
        let barW: CGFloat = 36
        bar.frame = CGRect(x: b.width - barW, y: (b.height - 7) / 2, width: barW, height: 7)
        label.frame = CGRect(x: 19, y: (b.height - 15) / 2, width: max(0, b.width - 19 - (bar.isHidden ? 0 : barW + 8)), height: 15)
    }
}
