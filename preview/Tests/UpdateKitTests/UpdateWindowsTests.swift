import AppKit
import ObjectiveC
@testable import PanelKit
import Sparkle
import Testing
import TestWaits
@testable import UpdateKit

/// Sparkle's windows in front of Zembil's (docs/v2/updates.md, "In front"). Sparkle itself shows nothing here: its windows
/// are made up, owned by a class of this bundle, which stands for its framework. Everything lies far from every display,
/// nothing is activated and no window becomes key.
@MainActor @Suite(.serialized) struct UpdateWindowsTests {
    /// Stays where it is put: AppKit would move a titled window onto a display.
    private final class FarWindow: NSWindow {
        init(x: CGFloat = -30000) {
            super.init(contentRect: CGRect(x: x, y: -30000, width: 400, height: 146), styleMask: [.titled], backing: .buffered, defer: false)
            isReleasedWhenClosed = false
            animationBehavior = .none
        }

        override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    }

    /// As the framework's: they own the window in one way or another.
    private final class Controller: NSWindowController {}
    private final class Delegate: NSObject, NSWindowDelegate {}
    private final class Content: NSViewController {
        override func loadView() { view = NSView(frame: CGRect(x: 0, y: 0, width: 400, height: 146)) }
    }

    /// Zembil's two floating windows, on screen, and the watch over the updater's.
    @MainActor private final class Rig {
        var isActive = true
        /// Of no class of this bundle: it is not the updater's.
        let settings = NSWindow(contentRect: CGRect(x: -30000, y: -30000, width: 400, height: 300), styleMask: [.borderless], backing: .buffered, defer: false)
        let panel = BodyPanel(contentRect: CGRect(x: -30000, y: -30000, width: 900, height: 400))
        let peers = PanelPeers()
        private(set) var windows: UpdateWindows?
        private var shown: [NSWindow] = []
        private(set) var activations = 0

        init(framework: Bundle = Bundle(for: Controller.self)) {
            settings.isReleasedWhenClosed = false
            windows = UpdateWindows(of: framework, peers: peers, isActive: { [unowned self] in isActive })
            windows?.activate = { [unowned self] in activations += 1 }
            // Not under a window of whoever sits at this Mac.
            peers.frontWindow = { nil }
            peers.keyWindow = { nil }
            peers.add(settings, active: true)
            for window in [panel, settings] { show(window) }
        }

        /// Far from every display. A titled window that is given to a window controller is moved onto one, whatever its own
        /// `constrainFrameRect` says, so it is put away again just before it comes up.
        func show(_ window: NSWindow, at place: SourceLocation = #_sourceLocation) {
            window.setFrameOrigin(CGPoint(x: -30000, y: -30000))
            window.orderFrontRegardless()
            #expect(!NSScreen.screens.contains { $0.frame.intersects(window.frame) }, "\(window.frame)", sourceLocation: place)
            shown.append(window)
        }

        func tell(_ name: Notification.Name) {
            // No object: AppKit's own observers ask for the application's.
            NotificationCenter.default.post(name: name, object: nil)
        }

        /// Those of ours on the screen: their order from front to back is this one, and stays it.
        func expect(_ what: Comment? = nil, at place: SourceLocation = #_sourceLocation, _ isSo: ([NSWindow]) -> Bool) {
            let order = lastingOrder(of: shown, isSo)
            #expect(isSo(order), "\(what.map { "\($0): " } ?? "")\(order.map { $0 === panel ? "panel" : $0 === settings ? "settings" : "update" })", sourceLocation: place)
        }

        /// The user goes on in another app; the panel stays, the last of ours in front.
        func leave() {
            isActive = false
            tell(NSApplication.didResignActiveNotification)
            panel.orderFrontRegardless()
            expect { $0.first === panel }
        }

        func comeBack() {
            isActive = true
            tell(NSApplication.didBecomeActiveNotification)
        }

        func close() {
            windows = nil
            shown.forEach { $0.close() }
        }
    }

    init() { _ = NSApplication.shared }

    /// The owner's report: Check for Updates with the settings window open. Each window of the session comes above the
    /// settings window and the quake panel, the next one as the first; the one before is closed, as Sparkle does.
    @Test func everyWindowOfASessionComesInFront() {
        let rig = Rig()
        defer { rig.close() }
        var last: Controller?
        for step in ["checking", "found", "downloading"] {
            last?.close()
            let next = Controller(window: FarWindow())
            rig.show(next.window!)
            #expect(next.window?.level == .floating, "\(step)")
            rig.expect("\(step)") { $0.first === next.window }
            last = next
        }
    }

    /// The user went on in another app: the update's window does not float over it, and comes up again with Zembil, still
    /// in front of the settings window.
    @Test func itFollowsTheActivation() {
        let rig = Rig()
        defer { rig.close() }
        let update = Controller(window: FarWindow())
        rig.show(update.window!)
        for _ in 0 ..< 2 {
            rig.leave()
            #expect(update.window?.level == .normal)
            #expect(rig.settings.level == .normal)
            #expect(rig.panel.level == .floating)
            rig.expect { $0 == [rig.panel, update.window, rig.settings] }
            rig.comeBack()
            #expect(update.window?.level == .floating)
            #expect(rig.settings.level == .floating)
            rig.expect { $0.filter { $0 !== rig.panel } == [update.window, rig.settings] }
        }
    }

    /// "View Update" on the island while the user types in another app: Sparkle shows its window at once and Zembil becomes
    /// active some turns later. The panel is open, and the window comes over it, as the next one does that came meanwhile.
    @Test func oneThatComesBeforeTheActivationIsInFrontToo() {
        let rig = Rig()
        defer { rig.close() }
        for step in ["checking", "found"] {
            rig.leave()
            let update = Controller(window: FarWindow())
            rig.show(update.window!)
            #expect(update.window?.level == .normal, "\(step): Zembil is not active yet")
            rig.comeBack()
            rig.expect("\(step)") { $0.first === update.window }
            update.close()
        }
    }

    /// Asked for once more while its window is open behind another app: Sparkle only shows it again.
    @Test func theOpenOneComesInFrontWhenItIsAskedForAgain() {
        let rig = Rig()
        defer { rig.close() }
        let update = Controller(window: FarWindow())
        rig.show(update.window!)
        rig.leave()
        rig.windows?.comeForward()
        #expect(rig.activations == 1)
        rig.show(update.window!)
        rig.comeBack()
        rig.expect { $0.first === update.window }
    }

    /// Whatever ties a window to the framework will do: its controller, its delegate, its content or its own class. No
    /// class of Sparkle is named, so new names in a later one change nothing.
    @Test func anyOwnerOfTheFrameworkCounts() {
        let rig = Rig()
        defer { rig.close() }
        let delegate = Delegate(), byDelegate = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        byDelegate.delegate = delegate
        let byContent = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        byContent.contentViewController = Content()
        // An observed object is of a class made at run time.
        let observed = Controller(window: NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false))
        let observation = observed.observe(\.shouldCascadeWindows) { _, _ in }
        defer { observation.invalidate() }
        for (name, window) in [("delegate", byDelegate), ("content", byContent), ("observed controller", observed.window!), ("own class", FarWindow())] {
            window.isReleasedWhenClosed = false
            rig.show(window)
            #expect(window.level == .floating, "\(name)")
            rig.expect("\(name)") { $0.first === window }
        }
    }

    /// Everything else stays as it is: a window of nobody's, and one of the framework's at a level of its own choice.
    @Test func otherWindowsStayWhereTheyAre() {
        let rig = Rig()
        defer { rig.close() }
        let nobodys = NSWindow(contentRect: CGRect(x: -30000, y: -30000, width: 200, height: 100), styleMask: [.borderless], backing: .buffered, defer: false)
        nobodys.isReleasedWhenClosed = false
        rig.show(nobodys)
        #expect(nobodys.level == .normal)
        let above = Controller(window: FarWindow())
        above.window?.level = .modalPanel
        rig.show(above.window!)
        #expect(above.window?.level == .modalPanel)
        #expect(!rig.peers.contains(nobodys) && !rig.peers.contains(above.window!))
    }

    /// Sparkle's own framework is the one looked for. A window that no class of it runs stays where it is put, as it would
    /// be if a later Sparkle made its windows without such a class.
    @Test func aWindowOfAnotherBundleIsNotSparkles() {
        let rig = Rig(framework: Bundle(for: SPUStandardUserDriver.self))
        defer { rig.close() }
        let ours = Controller(window: FarWindow())
        rig.show(ours.window!)
        #expect(ours.window?.level == .normal)
        rig.expect { $0 == [rig.settings, rig.panel, ours.window] }
    }

    /// The Sparkle we ship still runs its windows with controllers of its own, which is how they are told apart. If this
    /// fails after an update of Sparkle, look at where its windows come up.
    @Test func sparkleHasWindowControllersOfItsOwn() throws {
        #expect(Bundle(for: SPUStandardUserDriver.self).bundleIdentifier == "org.sparkle-project.Sparkle")
        let image = try #require(class_getImageName(SPUStandardUserDriver.self))
        var count: UInt32 = 0
        let names = try #require(objc_copyClassNamesForImage(image, &count))
        defer { free(names) }
        let controllers = (0 ..< Int(count)).compactMap { NSClassFromString(String(cString: names[$0])) }.filter { $0.isSubclass(of: NSWindowController.self) }
        #expect(controllers.count >= 2, "\(controllers)")
        #expect(controllers.allSatisfy { Bundle(for: $0) == Bundle(for: SPUStandardUserDriver.self) })
    }
}
