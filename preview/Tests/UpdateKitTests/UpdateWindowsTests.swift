import AppKit
import ObjectiveC
@testable import PanelKit
import Sparkle
import Testing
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
        var isActive: Bool
        let settings = FarWindow(), panel = BodyPanel(contentRect: CGRect(x: -30000, y: -30000, width: 900, height: 400))
        let peers = PanelPeers()
        private var windows: UpdateWindows?
        private var shown: [NSWindow] = []

        init(active: Bool = true, framework: Bundle = Bundle(for: Controller.self)) {
            isActive = active
            windows = UpdateWindows(of: framework, peers: peers, isActive: { [unowned self] in isActive })
            // Not under a window of whoever sits at this Mac.
            peers.frontWindow = { nil }
            peers.add(settings, active: active)
            for window in [panel, settings] { show(window) }
        }

        func show(_ window: NSWindow) {
            window.orderFrontRegardless()
            shown.append(window)
        }

        func tell(_ name: Notification.Name) {
            // No object: AppKit's own observers ask for the application's.
            NotificationCenter.default.post(name: name, object: nil)
        }

        /// Ours on the screen, front to back.
        var order: [NSWindow] {
            (NSWindow.windowNumbers(options: []) ?? []).compactMap { number in shown.first { $0.isVisible && $0.windowNumber == number.intValue } }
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
            #expect(rig.order.first === next.window, "\(step): \(rig.order)")
            last = next
        }
    }

    /// The user went on in another app: the update's window does not float over it, and comes up again with Zembil, still
    /// in front of the settings window.
    @Test func itFollowsTheActivation() {
        let rig = Rig(active: false)
        defer { rig.close() }
        let update = Controller(window: FarWindow())
        rig.show(update.window!)
        #expect(update.window?.level == .normal, "Zembil was not active when it came")
        for _ in 0 ..< 2 {
            rig.isActive = true
            rig.tell(NSApplication.didBecomeActiveNotification)
            #expect(update.window?.level == .floating)
            #expect(rig.settings.level == .floating)
            #expect(rig.order == [update.window, rig.settings, rig.panel])
            rig.isActive = false
            rig.tell(NSApplication.didResignActiveNotification)
            #expect(update.window?.level == .normal)
            #expect(rig.settings.level == .normal)
            #expect(rig.panel.level == .floating)
        }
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
            window.setFrameOrigin(CGPoint(x: -30000, y: -30000))
            rig.show(window)
            #expect(window.level == .floating, "\(name)")
            #expect(rig.order.first === window, "\(name)")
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
        #expect(rig.order == [rig.settings, rig.panel, ours.window])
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
