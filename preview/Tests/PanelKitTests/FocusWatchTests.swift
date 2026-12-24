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
        var spot = FocusWatch.Spot.regularApp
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
                spot: { [unowned self] in spot }, numbers: { [unowned self] in Set(windows.map(\.number)) },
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
