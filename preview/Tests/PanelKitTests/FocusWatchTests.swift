import AppKit
import Testing
@testable import PanelKit

/// The watch around `FocusAway`, with a made-up Mac: the panel hides the way it always does, nothing is watched while the
/// switch is off or the panel is away. The panel rests far from every display and never takes the keyboard.
@MainActor @Suite(.serialized) struct FocusWatchTests {
    @MainActor private final class Mac {
        var front = FocusAway.Front.regular(10)
        var hasKeyboard = true
        var isPressed = false
        var spot = FocusAway.Spot.regularApp
        var pointer = CGPoint.zero
        var windows: [FocusWatch.Window] = []
        var now: TimeInterval = 100
        private var later: [(at: TimeInterval, body: @MainActor () -> Void)] = []

        let panel: BodyPanelController
        private(set) var watch: FocusWatch!

        init() {
            panel = BodyPanelController(content: NSView(), theme: PanelTheme(background: 0x17_17_17, isDark: true))
            panel.log = { _ in }
            panel.reduceMotionOverride = true
            panel.wantsShadow = false
            panel.geometryOf = { _ in
                ScreenGeometry(frame: CGRect(x: -40000, y: -40000, width: 1728, height: 1117), menuBarHeight: 33, dock: .none, notchRect: nil)
            }
            watch = FocusWatch(panel: panel, system: .init(
                front: { [unowned self] in front }, hasKeyboard: { [unowned self] in hasKeyboard }, isPressed: { [unowned self] in isPressed },
                pointer: { [unowned self] in pointer }, spot: { [unowned self] _, _ in spot }, numbers: { [unowned self] in Set(windows.map(\.number)) },
                windows: { [unowned self] without in windows.filter { !without.contains($0.number) } }, now: { [unowned self] in now },
                after: { [unowned self] delay, body in later.append((now + delay, body)) }))
            panel.onWillShow = { [unowned self] in watch.panelWillShow() }
            panel.onWillHide = { [unowned self] in watch.panelWillHide() }
            panel.onSettled = { [unowned self] shown in if shown { watch.panelRests() } }
        }

        /// The time goes on, with what was left for later.
        func pass(_ seconds: TimeInterval) {
            let end = now + seconds
            while let next = later.indices.filter({ later[$0].at <= end }).min(by: { later[$0].at < later[$1].at }) {
                let (at, body) = later.remove(at: next)
                now = max(now, at)
                body()
            }
            now = end
        }

        func show() {
            panel.show(makeKey: false)
            pass(0.1)
            panel.finish()
            pass(2)
        }

        /// The keyboard goes, as macOS says it.
        func loseKeyboard() {
            hasKeyboard = false
            NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel.panel)
            pass(0.01)
        }

        /// A button goes down there and takes the keyboard; with `drag` it comes up over the panel.
        func press(_ on: FocusAway.Spot, dragIntoPanel drag: Bool = false) {
            spot = on
            isPressed = true
            hasKeyboard ? loseKeyboard() : watch.pressed()
            pass(0.1)
            if drag {
                pointer.x += 300
                spot = .zembil
                pass(1)
            }
            isPressed = false
            pass(2)
        }

        func close() {
            watch.isOn = false
            panel.hide()
            panel.finish()
        }
    }

    @Test func aClickInTheWindowBehindHides() {
        let mac = Mac()
        defer { mac.close() }
        mac.watch.isOn = true
        mac.show()
        mac.isPressed = true
        mac.loseKeyboard()
        mac.pass(1)
        #expect(mac.panel.wantShown, "the button is still down")
        mac.isPressed = false
        mac.pass(0.1)
        #expect(!mac.panel.wantShown)
        #expect(mac.watch.swallowsToggle)
        // Shown again it is as before, and it goes again.
        mac.panel.finish()
        mac.hasKeyboard = true
        mac.show()
        #expect(mac.panel.wantShown)
        mac.front = .regular(20)
        mac.loseKeyboard()
        mac.watch.activated(.regular(20))
        #expect(!mac.panel.wantShown)
    }

    /// A window that has just come and belongs to no regular app has taken the keyboard; one that was there before has not, nor
    /// has a banner.
    @Test func whoTookTheKeyboard() {
        let spotlight = FocusWatch.Window(number: 7, owner: "com.apple.Spotlight", isRegular: false)
        let banner = FocusWatch.Window(number: 8, owner: "com.apple.notificationcenterui", isRegular: false)
        let page = FocusWatch.Window(number: 9, owner: "com.example.browser", isRegular: true)
        for (before, after, hides) in [([], [spotlight], false), ([spotlight], [spotlight], true), ([], [banner, page], true), ([], [], true)] as [([FocusWatch.Window], [FocusWatch.Window], Bool)] {
            let mac = Mac()
            defer { mac.close() }
            mac.watch.isOn = true
            mac.windows = before
            mac.show()
            mac.windows = after
            mac.loseKeyboard()
            mac.pass(1)
            #expect(mac.panel.wantShown != hides, "\(before.map(\.owner)) → \(after.map(\.owner))")
        }
    }

    /// A helper's window that somebody clicked has the keyboard, however long it was there and however quiet it is otherwise.
    @Test func aHelpersWindowIsClicked() {
        let banner = FocusWatch.Window(number: 8, owner: "com.apple.notificationcenterui", isRegular: false)
        let viewer = FocusWatch.Window(number: 9, owner: "com.apple.CharacterPaletteIM", isRegular: false)
        for (before, after) in [([], [banner]), ([viewer], [viewer])] as [([FocusWatch.Window], [FocusWatch.Window])] {
            let mac = Mac()
            defer { mac.close() }
            mac.watch.isOn = true
            mac.windows = before
            mac.show()
            mac.windows = after
            mac.press(.helper)
            #expect(mac.panel.wantShown, "\(after.map(\.owner))")
            mac.press(.regularApp)
            #expect(!mac.panel.wantShown)
        }
    }

    /// Finder is a regular app. Nobody types into the Dock, the menu bar's items or the desktop's widgets. The rest is a helper.
    @Test func whoseWindowWasHit() {
        let desktop = Int(CGWindowLevelForKey(.desktopWindow))
        for (owner, isRegular, layer, spot) in [("com.apple.finder", true, desktop, .regularApp), ("com.apple.notificationcenterui", false, 23, .helper),
                                                ("com.apple.notificationcenterui", false, desktop, .other), ("com.apple.CharacterPaletteIM", false, 3, .helper),
                                                ("com.apple.dock", false, 20, .other), ("com.apple.controlcenter", false, 25, .other),
                                                ("Window Server", false, 24, nil)] as [(String, Bool, Int, FocusAway.Spot?)] {
            #expect(FocusWatch.spot(owner: owner, isRegular: isRegular, layer: layer) == spot, "\(owner) \(layer)")
        }
    }

    /// Something dragged into the panel leaves it out, wherever it comes from. A click is no drag: on ⌘-Tab's row or in
    /// Mission Control, which lie over the panel, it goes to another app, and the panel is under the pointer when they are gone.
    @Test func draggedOrClicked() {
        for (from, drags) in [(.regularApp, true), (.helper, true), (.other, true), (.other, false)] as [(FocusAway.Spot, Bool)] {
            let mac = Mac()
            defer { mac.close() }
            mac.watch.isOn = true
            mac.show()
            if drags {
                mac.press(from, dragIntoPanel: true)
            } else {
                mac.isPressed = true
                mac.spot = from
                mac.loseKeyboard()
                mac.spot = .zembil
                mac.isPressed = false
                mac.pass(0.1)
                mac.front = .regular(20)
                mac.watch.activated(.regular(20))
                mac.pass(2)
            }
            #expect(mac.panel.wantShown == drags, "\(from), drag: \(drags)")
        }
    }

    /// The Dock shown for good after the panel looks like ⌘-Tab's row: the windows are not asked about for ever.
    @Test func theDockThatStays() {
        let mac = Mac()
        defer { mac.close() }
        mac.watch.isOn = true
        mac.show()
        mac.windows = [.init(number: 12, owner: "com.apple.dock", isRegular: false)]
        mac.loseKeyboard()
        mac.pass(5)
        #expect(mac.panel.wantShown, "somebody may still be choosing")
        mac.pass(60)
        #expect(!mac.panel.wantShown)
    }

    @Test func offItWatchesNothing() {
        let mac = Mac()
        defer { mac.close() }
        #expect(mac.watch.state["watching"] as? String == "nothing")
        mac.show()
        #expect(mac.watch.state["watching"] as? String == "nothing")
        mac.loseKeyboard()
        mac.pass(1)
        #expect(mac.panel.wantShown)
        mac.hasKeyboard = true
        // Turned on while the panel is out, off again, and with the panel away.
        mac.watch.isOn = true
        #expect(mac.watch.state["watching"] as? String == "everything")
        mac.watch.isOn = false
        #expect(mac.watch.state["watching"] as? String == "nothing")
        mac.watch.isOn = true
        mac.panel.hide()
        #expect(mac.watch.state["watching"] as? String == "nothing")
    }

    /// The rule's leaving is the panel's own: with the edge on it leaves one, and a hidden panel behind it. Sent away by
    /// somebody it leaves none.
    @Test func theRuleLeavesAnEdge() {
        for leavesEdge in [true, false] {
            let mac = Mac()
            defer { mac.close() }
            mac.panel.hiddenDockSide = { nil }
            mac.panel.leavesEdge = leavesEdge
            mac.watch.isOn = true
            mac.show()
            mac.press(.regularApp)
            #expect(!mac.panel.wantShown)
            mac.panel.finish()
            #expect(mac.panel.isEdgeOut == leavesEdge && !mac.panel.isVisible && mac.watch.state["watching"] as? String == "nothing")
            mac.hasKeyboard = true
            mac.show()
            #expect(!mac.panel.isEdgeOut && mac.panel.isVisible)
            mac.panel.hide()
            mac.panel.finish()
            #expect(!mac.panel.isEdgeOut)
        }
    }

    /// The panel that comes back with the settings window stays behind it, also once it rests.
    @Test func behindAnotherWindow() throws {
        let mac = Mac()
        defer { mac.close() }
        let front = NSWindow(contentRect: CGRect(x: -39800, y: -39600, width: 300, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
        front.isReleasedWhenClosed = false
        front.level = .floating
        front.orderFrontRegardless()
        defer { front.close() }
        mac.panel.show(makeKey: false, behind: front)
        mac.panel.finish()
        let order = try #require(NSWindow.windowNumbers(options: [])).map(\.intValue)
        let window = try #require(order.firstIndex(of: front.windowNumber)), panel = try #require(order.firstIndex(of: mac.panel.panel.windowNumber))
        #expect(window < panel)
        #expect(mac.panel.panel.level == .floating)
    }
}
