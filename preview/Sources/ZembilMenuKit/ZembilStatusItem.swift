import AccountViewKit
import AppKit
import NotchKit

/// The screen's menu bar for Zembil's own item. As before feat/v2-zembil-panel: no autosave name, so the item keeps the
/// place the system gave it.
@MainActor
public final class ZembilStatusBar: StatusBarHost {
    public init() {}
    public func addSlot() -> StatusBarSlot { NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength) }
    public func removeSlot(_ slot: StatusBarSlot) {
        if let item = slot as? NSStatusItem { NSStatusBar.system.removeStatusItem(item) }
    }
}

/// Zembil's menu bar item: always the bat (owner, 2026-12-19: the app's icon does not turn into a tab's spinner; the
/// notch, or the menu bar capsule on a Mac without one, shows the tabs' state). A click opens the glass panel hanging
/// from it and the same click closes it; a right click or a Control-click shows the classic menu instead.
@MainActor
public final class ZembilStatusItem: NSObject {
    public let controller: ZembilMenuController
    /// The classic menu, made when it is asked for.
    public var classicMenu: (() -> NSMenu)?
    /// Shows the classic menu hanging from the item. The system's way on the menu bar; tests record instead.
    public var presentMenu: (NSMenu, StatusBarSlot) -> Void = { menu, slot in ZembilStatusItem.present(menu, from: slot) }
    /// For tests: how often the classic menu was shown.
    public private(set) var menuCount = 0

    private let host: StatusBarHost
    private var slot: StatusBarSlot?

    public init(controller: ZembilMenuController, host: StatusBarHost) {
        self.controller = controller
        self.host = host
        super.init()
        controller.onOpenChangeForItem = { [weak self] open in self?.highlight(open) }
    }

    /// The button stays pressed while the panel hangs from it. A real menu bar button ends its own click tracking on
    /// mouse-up and may let go of the highlight then, so it is taken again on the next turn (and after a mouse-up).
    private func highlight(_ on: Bool) {
        button?.highlight(on)
        guard on else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.controller.isOpen else { return }
            self.button?.highlight(true)
        }
    }

    public var isShown: Bool { slot != nil }
    public var button: NSButton? { slot?.slotButton }

    /// The button's frame on the screen, for the accounts panel and the scripts.
    public var buttonFrame: NSRect? {
        guard let button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    public func show(_ on: Bool) {
        guard on != isShown else { return }
        if on {
            let new = host.addSlot()
            if let button = new.slotButton {
                button.target = self
                button.action = #selector(clicked(_:))
                // On the press, as a menu: the panel is there while the button is still down.
                button.sendAction(on: [.leftMouseDown, .rightMouseDown])
                controller.ownButton = button
            }
            slot = new
            drawBat()
        } else if let slot {
            controller.close(animated: false)
            controller.ownButton = nil
            host.removeSlot(slot)
            self.slot = nil
        }
    }

    /// The bat, with the app's name for VoiceOver; nothing a tab does changes it.
    private func drawBat() {
        guard let button else { return }
        button.title = ""
        button.image = BrandGlyph.statusItemImage()
        button.imagePosition = .imageOnly
        // l10n-scan: off (the app's name)
        button.setAccessibilityLabel("Zembil")
        // l10n-scan: on
    }

    @objc private func clicked(_ sender: Any?) { click(NSApp.currentEvent) }

    /// A press on the item, or on its copy in another display's menu bar (AppKit keeps one window per menu bar and puts the
    /// button in only one of them). Left: the panel opens with the keyboard under the item that was pressed, or closes;
    /// the press that just closed it from outside leaves it closed. Right, or Control and left: the classic menu (the
    /// panel closes first).
    public func click(_ event: NSEvent?) {
        let secondary = event?.type == .rightMouseDown || (event?.type == .leftMouseDown && event?.modifierFlags.contains(.control) == true)
        if secondary {
            controller.close(animated: false)
            guard let slot, let menu = classicMenu?() else { return }
            menuCount += 1
            presentMenu(menu, slot)
            return
        }
        guard let button else { return }
        let controller = controller
        controller.toggle(event: event) {
            if let copy = event?.window, copy !== button.window, copy.level == .statusBar, copy.frame.width > 0 {
                controller.open(below: copy.frame, screen: copy.screen, takeKey: true)
            } else {
                controller.open(below: button, takeKey: true)
            }
        }
    }

    /// The system's own placement and highlight: the menu is the item's for the length of one click.
    static func present(_ menu: NSMenu, from slot: StatusBarSlot) {
        if let item = slot as? NSStatusItem {
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else if let button = slot.slotButton {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
        }
    }
}

/// The menu as it was before the panel: what waits, Show or Hide, Settings, Mute Sounds, Agents, the key's problem, the
/// tour, About, the updater's items and Quit. It stays one right click away; its words are the app's (`Words`), the updater's its own
/// (`ZembilMenuUpdate`).
@MainActor
public enum ZembilClassicMenu {
    public struct Words: Sendable {
        public var showPanel, hidePanel, settings, agents, tour, about, quit: String
        /// "Mute Sounds" / "Unmute Sounds" (feat/v2-sounds); used only when the menu is given `soundsOn`.
        public var muteSounds, unmuteSounds: String
        public init(showPanel: String, hidePanel: String, settings: String, agents: String, tour: String, about: String, quit: String,
                    muteSounds: String = "", unmuteSounds: String = "") {
            self.showPanel = showPanel
            self.hidePanel = hidePanel
            self.settings = settings
            self.agents = agents
            self.tour = tour
            self.about = about
            self.quit = quit
            self.muteSounds = muteSounds
            self.unmuteSounds = unmuteSounds
        }
    }

    /// - Parameter update: nil where nothing checks for updates (no items); an update that waits adds its item after About
    ///   ("Restart to Install Zembil 0.3", "Zembil 0.3 is available"), and "Check for Updates…" is there, disabled while a
    ///   check may not start.
    /// - Parameter soundsOn: nil leaves the sounds' item out; otherwise "Mute Sounds" (or "Unmute Sounds" while they are off)
    ///   follows Settings, in words only as the items around it.
    public static func make(items: [NotchItem], panelShown: Bool, hotKeyLabel: String, hotKeyProblem: String?, update: ZembilMenuUpdate? = nil,
                            soundsOn: Bool? = nil, words: Words, act: @escaping (ZembilMenuAction) -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        for item in items {
            let detail = StatusText.sanitize(item.text, limit: 60)
            let entry = ActionItem("\(item.title) · \(item.name)" + (detail.isEmpty ? "" : ": \(detail)"), .open(row: item.tab, pane: item.tab), act)
            entry.image = GlyphImage.make(GlyphKind(item))
            menu.addItem(entry)
        }
        if !items.isEmpty { menu.addItem(.separator()) }
        // The global key after the item, as the agents item shows its own: a key cap, not a word.
        menu.addItem(ActionItem((panelShown ? words.hidePanel : words.showPanel) + (hotKeyLabel.isEmpty ? "" : "  (\(hotKeyLabel))"), .toggle, act))
        menu.addItem(ActionItem(words.settings, .settings, act))
        if let soundsOn { menu.addItem(ActionItem(soundsOn ? words.muteSounds : words.unmuteSounds, .toggleSounds, act)) }
        menu.addItem(ActionItem(words.agents + "  (⇧⌘A)", .agents, act))
        if let hotKeyProblem { menu.addItem(ActionItem(hotKeyProblem, .hotKey, act)) }
        menu.addItem(ActionItem(words.tour, .tour, act))
        menu.addItem(ActionItem(words.about, .about, act))
        if let update {
            if let notice = update.notice { menu.addItem(ActionItem(notice.menuTitle, notice.action, act)) }
            let check = ActionItem(update.check, .checkForUpdates, act)
            check.isEnabled = update.canCheck
            menu.addItem(check)
        }
        menu.addItem(.separator())
        menu.addItem(ActionItem(words.quit, .quit, act))
        return menu
    }

    /// Every action the menu offers, in its order.
    public static func actions(_ menu: NSMenu) -> [ZembilMenuAction] { menu.items.compactMap { ($0 as? ActionItem)?.choice } }

    /// The menu as text, for the scripts.
    public static func describe(_ menu: NSMenu) -> String {
        menu.items.map { $0.isSeparatorItem ? "  —" : "  " + $0.title }.joined(separator: "\n")
    }

    /// Chooses an item as a click would (tests).
    public static func choose(_ action: ZembilMenuAction, in menu: NSMenu) -> Bool {
        guard let item = menu.items.first(where: { ($0 as? ActionItem)?.choice == action }) as? ActionItem else { return false }
        item.fire()
        return true
    }
}

/// A menu item that carries its action and runs it.
@MainActor
final class ActionItem: NSMenuItem {
    let choice: ZembilMenuAction
    private let run: (ZembilMenuAction) -> Void

    init(_ title: String, _ choice: ZembilMenuAction, _ run: @escaping (ZembilMenuAction) -> Void) {
        self.choice = choice
        self.run = run
        super.init(title: title, action: #selector(fire), keyEquivalent: "")
        target = self
    }

    @available(*, unavailable) required init(coder: NSCoder) { fatalError() }

    @objc func fire() { run(choice) }
}
