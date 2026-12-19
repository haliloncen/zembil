import AccountViewKit
import AgentPanelKit
import AppKit
import NotchKit
import TourKit
import ZembilMenuKit

/// The menu bar item. A click opens Zembil's glass panel hanging from it (ZembilMenuKit, docs/v2/zembilpanel.md) and the
/// same click closes it; a right click or a Control-click shows the classic menu, which lists what it always did.
@MainActor
final class StatusMenu {
    /// What the classic menu lists.
    struct State {
        var items: [NotchItem]
        var panelOpen: Bool
        var hotKeyLabel: String
        /// nil when the key works.
        var hotKeyProblem: String?
        /// nil: nothing checks for updates in this copy (agent runs, builds without a channel).
        var update: ZembilMenuUpdate?
        /// The notch's sounds play (feat/v2-sounds): the menus offer to mute them, or to bring them back.
        var soundsOn = true
    }

    var state: (() -> State)?
    /// What the panel shows; read only while it is open.
    var panelState: (() -> ZembilMenuState)?
    var onAction: ((ZembilMenuAction) -> Void)?
    let controller: ZembilMenuController
    let item: ZembilStatusItem

    init(host: StatusBarHost = ZembilStatusBar()) {
        controller = ZembilMenuController(state: { ZembilMenuState(version: nil, hotKeyLabel: "", panelShown: false, rows: []) })
        item = ZembilStatusItem(controller: controller, host: host)
        controller.state = { [unowned self] in panelState?() ?? ZembilMenuState(version: nil, hotKeyLabel: "", panelShown: false, rows: []) }
        controller.onAction = { [weak self] in self?.onAction?($0) }
        item.classicMenu = { [unowned self] in classicMenu() }
    }

    func showStatusItem(_ show: Bool) { item.show(show) }

    /// Something the panel shows changed; nothing happens while it is closed.
    func setNeedsUpdate() { controller.setNeedsUpdate() }

    static var words: ZembilClassicMenu.Words {
        ZembilClassicMenu.Words(showPanel: TerminalPreviewStrings.showPanel, hidePanel: TerminalPreviewStrings.hidePanel,
                                settings: TerminalPreviewStrings.settingsItem, agents: AgentPanelKitStrings.menuItem, tour: TourStrings.tourName,
                                about: TerminalPreviewStrings.about, quit: TerminalPreviewStrings.quit,
                                muteSounds: TerminalPreviewStrings.muteSounds, unmuteSounds: TerminalPreviewStrings.unmuteSounds)
    }

    func classicMenu() -> NSMenu {
        let s = state?() ?? State(items: [], panelOpen: false, hotKeyLabel: "", hotKeyProblem: nil)
        return ZembilClassicMenu.make(items: s.items, panelShown: s.panelOpen, hotKeyLabel: s.hotKeyLabel, hotKeyProblem: s.hotKeyProblem,
                                      update: s.update, soundsOn: s.soundsOn, words: Self.words) { [weak self] in self?.onAction?($0) }
    }

    /// The classic menu as text, for the scripts.
    func describe() -> String { ZembilClassicMenu.describe(classicMenu()) }

    // MARK: agent runs (`ctl zpanel …`)

    /// Agent runs have no item: the panel hangs below a rectangle off every screen unless one is given, and never takes the
    /// keyboard.
    func openForScript(at point: NSPoint?) {
        let p = point ?? NSPoint(x: -30000, y: 900)
        controller.open(below: NSRect(x: p.x, y: p.y, width: 30, height: 22), screen: nil, takeKey: false)
    }

    func describePanel() -> String {
        // l10n-scan: off (script output)
        let frame = controller.windowForTesting.map { "\(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" } ?? "-"
        return "zpanel open=\(controller.isOpen) key=\(controller.tookKey) opens=\(controller.openCount) reads=\(controller.stateReads) frame=\(frame)\n"
            + controller.view.describe()
        // l10n-scan: on
    }

    /// The panel's picture as it is now, its glass drawn still (a live glass draws nothing off screen).
    func renderPanel(to path: String) -> Bool {
        let view = controller.view
        guard controller.isOpen, view.bounds.width > 0 else { return false }
        let still = view.stillGlass
        view.stillGlass = true
        defer { view.stillGlass = still }
        view.layoutSubtreeIfNeeded()
        view.display()
        let scale = controller.windowForTesting?.backingScaleFactor ?? 2
        let size = view.bounds.size
        guard let layer = view.layer,
              let ctx = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        ctx.translateBy(x: 0, y: size.height * scale)
        ctx.scaleBy(x: scale, y: -scale)
        CATransaction.flush()
        layer.render(in: ctx)
        guard let image = ctx.makeImage(),
              let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(out, image, nil)
        return CGImageDestinationFinalize(out)
    }

    /// The classic menu drawn the way the system draws it, on a plate in a view that is never shown (`ctl menu render`): a
    /// real menu draws only on screen while it is open.
    func picture(dark: Bool) -> NSBitmapImageRep? {
        ZembilClassicMenu.picture(of: classicMenu().items, dark: dark)
    }
}
