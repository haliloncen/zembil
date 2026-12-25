import AppKit
import Testing
import TestWaits
@testable import PanelKit

/// The settings window and the updater's beside the quake panel (docs/v2/settingswindow.md, "Level"): floating while Zembil
/// is active, under the front window of the app in front otherwise, and always in the order the user left them in; the one the
/// user came for is over the panel. Windows far from every display; none becomes key and nothing is activated.
@MainActor @Suite(.serialized) struct PanelPeersTests {
    /// Tells who is brought to the front. Where the others end up beside the panel is the window server's choice.
    private final class CountedWindow: NSWindow {
        var lifts = 0
        override func orderFrontRegardless() {
            lifts += 1
            super.orderFrontRegardless()
        }
    }

    @MainActor private final class Rig {
        let peers = PanelPeers()
        /// "other" stands for the front window of the app the user goes to, "behind" for one further back.
        let windows: [(name: String, window: CountedWindow)]
        var hasFront = true
        /// The one with the keyboard, as far as the peers are told.
        var key: String?

        init() {
            windows = ["behind", "other", "panel", "settings", "update"].map { name in
                let window = CountedWindow(contentRect: CGRect(x: -30000, y: -30000, width: 300, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                return (name, window)
            }
            self["panel"].level = .floating
            peers.frontWindow = { [unowned self] in hasFront ? self["other"].windowNumber : nil }
            peers.keyWindow = { [unowned self] in key.map { self[$0] } }
            for name in ["settings", "update"] { peers.add(self[name], active: true) }
            windows.forEach { $0.window.orderFrontRegardless() }
        }

        subscript(_ name: String) -> CountedWindow { windows.first { $0.name == name }!.window }

        /// Their order from front to back is this one, and stays it.
        func expect(_ what: Comment? = nil, at place: SourceLocation = #_sourceLocation, _ isSo: ([String]) -> Bool) {
            func names(_ order: [NSWindow]) -> [String] { order.map { shown in windows.first { $0.window === shown }!.name } }
            let order = names(lastingOrder(of: windows.map(\.window)) { isSo(names($0)) })
            #expect(isSo(order), "\(what.map { "\($0): " } ?? "")\(order)", sourceLocation: place)
        }

        func expect(_ order: [String], _ what: Comment? = nil, at place: SourceLocation = #_sourceLocation) {
            expect(what, at: place) { $0 == order }
        }

        /// The user is in another app, and the panel was the last of ours in front: from there the window server was seen to put
        /// windows that come up to the panel's level under it.
        func away() {
            peers.follow(active: false)
            self["panel"].orderFrontRegardless()
            expect { $0.first == "panel" }
            for (_, window) in windows { window.lifts = 0 }
        }

        /// Zembil is active again: who was brought to the front?
        func comeBack() -> [String] {
            peers.follow(active: true)
            return windows.filter { $0.window.lifts > 0 }.map(\.name)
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
        rig.expect(front + ["panel", "other", "behind"])
        for _ in 0 ..< 2 {
            rig.peers.follow(active: false)
            rig.expect(["panel", "other"] + front + ["behind"], "right under the window of the app in front")
            #expect(rig["settings"].level == .normal && rig["update"].level == .normal)
            rig.peers.follow(active: true)
            // Over the panel or under it: nobody asked for them, and the window server puts them where it likes.
            rig.expect { $0.filter { $0 != "panel" } == front + ["other", "behind"] }
            #expect(rig["settings"].level == .floating && rig["update"].level == .floating)
        }
    }

    /// "View Update" on the island, or "Settings…" in the menu bar, from another app with the panel open: the window is shown
    /// first and Zembil becomes active some turns later. Over the panel, the next time too, and only this one.
    @Test(arguments: ["settings", "update"])
    func oneAskedForBeforeTheActivationComesOverThePanel(name: String) {
        let rig = Rig()
        defer { rig.close() }
        for _ in 0 ..< 2 {
            rig.away()
            rig.peers.add(rig[name], active: false)
            rig[name].orderFront(nil)
            rig.expect("Zembil is not active yet") { $0.first == "panel" }
            #expect(rig.comeBack() == [name])
            rig.expect { $0.first == name }
        }
    }

    /// The user comes back with a click on one of them: it has the keyboard, so nothing covers it.
    @Test(arguments: ["settings", "update"])
    func theOneWithTheKeyboardComesOverThePanel(name: String) {
        let rig = Rig()
        defer { rig.close() }
        rig.away()
        rig.key = name
        #expect(rig.comeBack() == [name])
        rig.expect { $0.first == name }
    }

    /// The user comes back with a click on the panel: it has the keyboard, and nobody is brought over it. What was asked for
    /// once does not count the next time.
    @Test func theyLeaveThePanelInFront() {
        let rig = Rig()
        defer { rig.close() }
        rig.away()
        for name in ["settings", "update"] { rig.peers.add(rig[name], active: false) }
        #expect(rig.comeBack() == ["settings", "update"])
        rig.expect(["update", "settings", "panel", "other", "behind"])
        rig.away()
        rig.key = "panel"
        #expect(rig.comeBack() == [])
    }

    /// The window server does not say which window that is: under everything, still in order.
    @Test func withoutAFrontWindowTheyGoToTheBack() {
        let rig = Rig()
        defer { rig.close() }
        rig.hasFront = false
        rig.peers.follow(active: false)
        rig.expect(["panel", "other", "behind", "update", "settings"])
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
        rig.expect(["settings", "panel", "update", "other", "behind"])
    }

    /// Zembil is active, but nobody has said so yet, and the update is shown just then: it floats, over the panel. The settings
    /// window comes up later. It stays behind the update and does not take it down under the panel with it.
    @Test func oneThatFloatsAlreadyStaysInFront() {
        let rig = Rig()
        defer { rig.close() }
        rig.away()
        rig.peers.add(rig["update"], active: true)
        rig["update"].orderFrontRegardless()
        rig.expect(["update", "panel", "other", "settings", "behind"])
        rig.peers.follow(active: true)
        rig.expect { $0.first == "update" }
        #expect(rig["settings"].level == .floating)
    }

    /// A window that is not on the screen only gets its level: it is not ordered in, also when it was asked for and closed
    /// before the activation came.
    @Test func aHiddenOneStaysHidden() {
        let rig = Rig()
        defer { rig.close() }
        rig["update"].orderOut(nil)
        rig.peers.follow(active: false)
        rig.peers.add(rig["update"], active: false)
        rig.peers.follow(active: true)
        #expect(!rig["update"].isVisible)
        #expect(rig["update"].level == .floating)
        rig.expect { Set($0) == ["settings", "panel", "other", "behind"] }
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
