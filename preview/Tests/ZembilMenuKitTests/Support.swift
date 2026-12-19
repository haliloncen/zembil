import AccountKit
import AccountViewKit
import AppKit
import Foundation
import NotchKit
import ToolKit
@testable import ZembilMenuKit

/// A menu bar that is not the screen's: each slot's button sits in a window far off every screen that is never shown, so
/// the panel can hang from it and nothing reaches the owner's menu bar.
@MainActor
final class FakeStatusBar: StatusBarHost {
    final class Slot: StatusBarSlot {
        let window: NSWindow
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 30, height: 22))
        var slotButton: NSButton? { button }
        init(x: CGFloat) {
            window = NSWindow(contentRect: NSRect(x: x, y: 900, width: 30, height: 22), styleMask: .borderless, backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            window.contentView?.addSubview(button)
        }
    }
    private(set) var added = 0, removed = 0
    private(set) var slots: [Slot] = []
    private let x: CGFloat
    init(x: CGFloat = -30000) { self.x = x }

    func addSlot() -> StatusBarSlot {
        added += 1
        let slot = Slot(x: x + CGFloat(slots.count) * 40)
        slots.append(slot)
        return slot
    }

    func removeSlot(_ slot: StatusBarSlot) { removed += 1 }
}

/// The keyboard, counted instead of taken: the real calls would take the keyboard of whoever sits at the Mac.
@MainActor
final class FakeKeyboard {
    var key: NSWindow?
    private(set) var taken: [NSWindow] = []
    private(set) var givenBack: [NSWindow] = []

    var keyboard: ZembilMenuController.Keyboard {
        ZembilMenuController.Keyboard(current: { [unowned self] in key },
                                      take: { [unowned self] w in taken.append(w); key = w },
                                      giveBack: { [unowned self] w in givenBack.append(w); key = w },
                                      isKey: { [unowned self] w in key === w })
    }
}

/// A mouse press as the system delivers it.
@MainActor
func press(_ type: NSEvent.EventType = .leftMouseDown, flags: NSEvent.ModifierFlags = [], in window: NSWindow? = nil, at point: NSPoint = NSPoint(x: 5, y: 5)) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: point, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window?.windowNumber ?? 0,
                       context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}

@MainActor
func key(_ code: UInt16, _ characters: String = "", flags: NSEvent.ModifierFlags = [], repeat isRepeat: Bool = false) -> NSEvent {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                     characters: characters, charactersIgnoringModifiers: characters, isARepeat: isRepeat, keyCode: code)!
}

/// The same key coming up.
@MainActor
func keyUp(_ code: UInt16, _ characters: String = "") -> NSEvent {
    NSEvent.keyEvent(with: .keyUp, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                     characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!
}

/// A window of the menu bar off every screen, never shown: the item's copy on another display, the accounts' item.
@MainActor
func barWindow(x: CGFloat, level: NSWindow.Level = .statusBar) -> NSWindow {
    let w = NSWindow(contentRect: NSRect(x: x, y: 900, width: 30, height: 22), styleMask: .borderless, backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    w.level = level
    return w
}

/// A panel that can take the keyboard, as the app's terminal panel (`BodyPanel`) can.
final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// The terminal panel, off every screen, ordered in (the keyboard goes back only to a window that can be seen and take it,
/// `HangingPanel.keyReturnTarget`).
@MainActor
func terminalPanel() -> NSPanel {
    let p = KeyablePanel(contentRect: NSRect(x: -30000, y: -3000, width: 60, height: 60), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    p.isReleasedWhenClosed = false
    p.orderFrontRegardless()
    return p
}

/// Tabs as the app would describe them.
func tabs(_ n: Int) -> [ZembilMenuTabSource] {
    let states: [ZembilMenuTabState] = [.waiting, .busy(progress: nil), .done, .failed, .busy(progress: 0.42), .quiet]
    let tools: [ToolMark?] = [.claude, .package, .branch, .tests, .container, nil]
    return (0 ..< n).map { i in
        let state = states[i % states.count]
        return ZembilMenuTabSource(id: "t\(i + 1)", title: "tab \(i + 1)", panes: ["\(2 * i + 1)", "\(2 * i + 2)"], state: state,
                                   statePane: state == .quiet ? nil : "\(2 * i + 2)", unread: i == 5, tool: tools[i % tools.count], isCurrent: i == 0)
    }
}

@MainActor
func state(tabs n: Int = 3, accounts: ZembilMenuAccounts? = nil, shown: Bool = false, problem: String? = nil, island: [NotchItem] = []) -> ZembilMenuState {
    ZembilMenuState(version: "0.2", hotKeyLabel: "F2", hotKeyProblem: problem, panelShown: shown, rows: ZembilMenuRow.rows(tabs: tabs(n), island: island), accounts: accounts)
}

/// A controller and an item on a fake menu bar, with the keyboard counted.
@MainActor
final class Rig {
    let bar = FakeStatusBar()
    let keyboard = FakeKeyboard()
    let controller: ZembilMenuController
    let item: ZembilStatusItem
    var chosen: [ZembilMenuAction] = []
    var current: ZembilMenuState

    /// `reducedMotion` false: the panel fades out as on screen (it closes at once otherwise).
    init(_ initial: ZembilMenuState = state(), reducedMotion: Bool = true) {
        current = initial
        let look = PanelLook(theme: .dark, contrast: false, transparency: false, motion: reducedMotion)
        var provider: (() -> ZembilMenuState)?
        controller = ZembilMenuController(state: { provider?() ?? initial }, look: look)
        item = ZembilStatusItem(controller: controller, host: bar)
        provider = { [unowned self] in current }
        controller.state = { [unowned self] in current }
        controller.lookFor = { _ in look }
        controller.keyboard = keyboard.keyboard
        // The pointer stays put, off every screen (the owner's is never read).
        controller.pointer = { NSPoint(x: -50000, y: -50000) }
        controller.onAction = { [unowned self] in chosen.append($0) }
        item.presentMenu = { _, _ in }
        item.show(true)
    }

    var button: NSButton { item.button! }
    var buttonWindow: NSWindow { item.button!.window! }

    /// A click on the item, in the order the system delivers it: the app's mouse-down monitors see the press first,
    /// then the button sends its action.
    func clickItem(_ type: NSEvent.EventType = .leftMouseDown, flags: NSEvent.ModifierFlags = []) {
        click(in: buttonWindow, type, flags: flags)
    }

    /// A press in a window of the menu bar (the item's, its copy on another display), as the system delivers it.
    func click(in window: NSWindow, _ type: NSEvent.EventType = .leftMouseDown, flags: NSEvent.ModifierFlags = []) {
        let event = press(type, flags: flags, in: window)
        controller.currentEvent = { event }
        controller.mouseDown(event, in: window)
        item.click(event)
        controller.currentEvent = { nil }
    }
}

let t0 = Date(timeIntervalSince1970: 1_800_000_000)

/// A service on made-up accounts (Work active, Personal), in memory: no keychain, no file, no network. `read` false: the
/// active account has no reading yet (a reading without `five` and `week` is an account without any limit).
@MainActor
func fakeService(enabled: Bool = true, five: Double? = 64, week: Double? = 41, active: Bool = true, swapTool: Bool = false, read: Bool = true) -> AccountService {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-menu-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.test.menu", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: swapTool), signInDirectory: dir.appendingPathComponent("signin"),
                                 clock: { t0 })
    let service = AccountService(environment: env)
    var s = AccountsState()
    s.settings.enabled = enabled
    s.accounts = [Account(id: AccountID("work"), name: "Work", identity: AccountIdentity(email: "w@example.com"), plan: Plan(kind: .max20x)),
                  Account(id: AccountID("personal"), name: "Personal", identity: AccountIdentity(email: "p@example.com"), plan: Plan(kind: .pro))]
    service.setStateForTesting(s)
    service.setSwapToolForTesting(swapTool)
    if active {
        service.setActiveForTesting(AccountID("work"))
    }
    if active, read {
        service.setUsageForTesting(AccountID("work"), UsageReading(fiveHour: five.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval(3600)) },
                                                                    weekly: week.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval(86400)) },
                                                                    fetchedAt: t0))
    }
    return service
}
