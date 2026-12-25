import AppKit
import Testing
@testable import PanelKit

/// The settings window and the updater's beside the quake panel (docs/v2/settingswindow.md, "Level"): floating while Zembil
/// is active, under the front window of the app in front otherwise, and always in the order the user left them in. Windows
/// far from every display; none becomes key and nothing is activated.
@MainActor @Suite(.serialized) struct PanelPeersTests {
    @MainActor private final class Rig {
        let peers = PanelPeers()
        /// "other" stands for the front window of the app the user goes to, "behind" for one further back.
        let windows: [(name: String, window: NSWindow)]
        var hasFront = true

        init() {
            windows = ["behind", "other", "panel", "settings", "update"].map { name in
                let window = NSWindow(contentRect: CGRect(x: -30000, y: -30000, width: 300, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                return (name, window)
            }
            self["panel"].level = .floating
            peers.frontWindow = { [unowned self] in hasFront ? self["other"].windowNumber : nil }
            for name in ["settings", "update"] { peers.add(self[name], active: true) }
            windows.forEach { $0.window.orderFrontRegardless() }
        }

        subscript(_ name: String) -> NSWindow { windows.first { $0.name == name }!.window }

        /// Front to back.
        var order: [String] {
            (NSWindow.windowNumbers(options: []) ?? []).compactMap { number in windows.first { $0.window.isVisible && $0.window.windowNumber == number.intValue }?.name }
        }

        func close() { windows.forEach { $0.window.close() } }
    }

    init() { _ = NSApplication.shared }

    @Test(arguments: [["settings", "update"], ["update", "settings"]])
    func theyKeepTheirOrder(rearFirst: [String]) {
        let rig = Rig()
        defer { rig.close() }
        rearFirst.forEach { rig[$0].orderFrontRegardless() }
        let front = Array(rearFirst.reversed())
        #expect(rig.order == front + ["panel", "other", "behind"])
        for _ in 0 ..< 2 {
            rig.peers.follow(active: false)
            #expect(rig.order == ["panel", "other"] + front + ["behind"], "right under the window of the app in front")
            #expect(rig["settings"].level == .normal && rig["update"].level == .normal)
            rig.peers.follow(active: true)
            #expect(rig.order == front + ["panel", "other", "behind"])
            #expect(rig["settings"].level == .floating && rig["update"].level == .floating)
        }
    }

    /// The window server does not say which window that is: under everything, still in order.
    @Test func withoutAFrontWindowTheyGoToTheBack() {
        let rig = Rig()
        defer { rig.close() }
        rig.hasFront = false
        rig.peers.follow(active: false)
        #expect(rig.order == ["panel", "other", "behind", "update", "settings"])
    }

    /// The settings window and the updater both hear of the activation and both say so. The second one moves nothing, also
    /// when the user has clicked one of the windows in between.
    @Test func theSecondWordMovesNothing() {
        let rig = Rig()
        defer { rig.close() }
        rig.peers.follow(active: false)
        rig.peers.follow(active: true)
        rig["panel"].orderFrontRegardless()
        rig["settings"].orderFrontRegardless()
        rig.peers.follow(active: true)
        #expect(rig.order == ["settings", "panel", "update", "other", "behind"])
    }

    /// The update came up while the activation was on its way and floats already; the settings window comes up to it later
    /// and stays behind.
    @Test func oneThatFloatsAlreadyStaysInFront() {
        let rig = Rig()
        defer { rig.close() }
        rig.peers.follow(active: false)
        rig.peers.add(rig["update"], active: true)
        #expect(rig.order == ["update", "panel", "other", "settings", "behind"])
        rig.peers.follow(active: true)
        #expect(rig.order == ["update", "settings", "panel", "other", "behind"])
    }

    /// A window that is not on the screen only gets its level: it is not ordered in.
    @Test func aHiddenOneStaysHidden() {
        let rig = Rig()
        defer { rig.close() }
        rig["update"].orderOut(nil)
        rig.peers.follow(active: false)
        rig.peers.follow(active: true)
        #expect(!rig["update"].isVisible)
        #expect(rig["update"].level == .floating)
        #expect(rig.order == ["settings", "panel", "other", "behind"])
    }

    /// Nobody keeps a closed window for the list's sake.
    @Test func aWindowThatIsGoneIsForgotten() {
        let peers = PanelPeers()
        weak var gone: NSWindow?
        autoreleasepool {
            let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            peers.add(window, active: false)
            #expect(peers.contains(window))
            gone = window
        }
        #expect(gone == nil)
    }
}
