import AccountKit
import AppKit
import Observation

/// One place on a menu bar: the button the item draws into.
@MainActor
public protocol StatusBarSlot: AnyObject {
    var slotButton: NSButton? { get }
}

/// Where the accounts' item lives: the system's menu bar in the app (`SystemStatusBar`), a stand-in in tests, so that
/// nothing a test or a picture does reaches the screen's menu bar.
@MainActor
public protocol StatusBarHost: AnyObject {
    func addSlot() -> StatusBarSlot
    func removeSlot(_ slot: StatusBarSlot)
}

extension NSStatusItem: StatusBarSlot {
    public var slotButton: NSButton? { button }
}

/// The screen's menu bar. Only the app makes one.
@MainActor
public final class SystemStatusBar: StatusBarHost {
    public init() {}

    public func addSlot() -> StatusBarSlot {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // l10n-scan: off (an autosave name, not UI)
        item.autosaveName = "works.halil.zembil.accounts"
        // l10n-scan: on
        return item
    }

    public func removeSlot(_ slot: StatusBarSlot) {
        if let item = slot as? NSStatusItem { NSStatusBar.system.removeStatusItem(item) }
    }
}

/// The accounts' own menu bar item, beside Zembil's: our glyph and, as chosen, the active account's usage. A click opens
/// the accounts panel hanging from it. Drawn again only when what it shows changes (a reading, the active account, the
/// lines, the display, the bar's appearance); nothing ticks.
@MainActor
public final class AccountStatusItem: NSObject {
    public let service: AccountService
    public let panel: AccountsPanelController
    public var display: MenuBarDisplay { didSet { if display != oldValue { update() } } }
    /// The active account's name before the figures ("Show account name").
    public var showsName = false { didSet { if showsName != oldValue { update() } } }
    /// The clock the figures are read against; pictures and tests fix it.
    public var now: () -> Date = { Date() }
    /// The bar's appearance; tests fix it.
    var isDarkBar: () -> Bool = { NSApp?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }

    private let host: StatusBarHost
    private var item: StatusBarSlot?
    /// What the item shows now, and for which bar.
    public private(set) var shown: MenuBarContent?
    private var shownDark: Bool?
    /// How often what it shows changed (and, on the menu bar, its image was made); tests count redraws.
    public private(set) var drawCount = 0
    private var watching = false
    private var appearanceWatch: NSKeyValueObservation?

    /// `host` is where the item goes when shown: `SystemStatusBar` in the app, a stand-in in tests.
    public init(service: AccountService, panel: AccountsPanelController, display: MenuBarDisplay = .standard, host: StatusBarHost) {
        self.service = service
        self.panel = panel
        self.display = display
        self.host = host
        super.init()
        panel.onClose = { [weak self] in self?.item?.slotButton?.highlight(false) }
    }

    public var isShown: Bool { item != nil }

    /// Shows or removes the item. Removing it closes its panel.
    public func show(_ on: Bool) {
        guard on != isShown else { return }
        if on {
            let new = host.addSlot()
            if let button = new.slotButton {
                button.target = self
                button.action = #selector(clicked)
                button.sendAction(on: [.leftMouseDown, .rightMouseDown])
                button.imagePosition = .imageOnly
                // A global press on it is the item's own click, not a click elsewhere (`MenuBarClicks.place`).
                panel.ownButton = button
                appearanceWatch = button.observe(\.effectiveAppearance) { [weak self] _, _ in
                    MainActor.assumeIsolated { self?.update() }
                }
            }
            item = new
            shown = nil
            update()
            watch()
        } else if let item {
            panel.close(animated: false)
            panel.ownButton = nil
            appearanceWatch = nil
            host.removeSlot(item)
            self.item = nil
            shown = nil
        }
    }

    /// The content as it should be now; drawn only if it differs from what shows.
    public func update() {
        let content = MenuBarContent.make(service, display: display, showsName: showsName, now: now())
        let dark = item?.slotButton?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]).map { $0 == .darkAqua } ?? isDarkBar()
        guard content != shown || (!content.isTemplate && dark != shownDark) else { return }
        shown = content
        shownDark = dark
        drawCount += 1
        guard let button = item?.slotButton else { return }
        button.image = MenuBarArt.image(content, dark: dark)
        button.setAccessibilityLabel(content.accessibility)
        button.toolTip = content.accessibility
    }

    /// Follows the service: readings, the active account, the lines. A change elsewhere in the state (a fetch time) is
    /// looked at and dropped by `update`, which compares.
    private func watch() {
        guard !watching, isShown else { return }
        watching = true
        withObservationTracking {
            _ = service.state
            _ = service.activeID
            _ = service.swapToolRunning
            // The active login may be refused without anything else changing.
            _ = service.activeID.map { service.loginTime(of: $0) }
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.watching = false
                guard self.isShown else { return }
                self.update()
                self.watch()
            }
        }
    }

    /// A click on the item, or on its copy in another display's menu bar (AppKit keeps one window per menu bar and puts the
    /// button in only one of them): opens the panel under the item that was clicked, or closes it.
    @objc private func clicked() {
        let event = panel.currentEvent()
        panel.toggle(event: event) {
            if let copy = event?.window, copy !== button?.window, copy.level == .statusBar, copy.frame.width > 0 {
                button?.highlight(true)
                panel.open(at: copy.frame, screen: copy.screen)
            } else {
                openPanel()
            }
        }
    }

    /// Opens the panel hanging from the item (its button pressed while it shows).
    public func openPanel() {
        guard let button = item?.slotButton, button.window != nil else { return }
        button.highlight(true)
        panel.open(below: button)
    }

    /// The button the item draws into, while it shows.
    public var button: NSButton? { item?.slotButton }

    /// The button's frame on the screen, for the panel and the scripts.
    public var buttonFrame: NSRect? {
        guard let button = item?.slotButton, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }
}
