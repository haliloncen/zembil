import AccountViewKit
import AppKit
import LocaleKit
import LoginItemKit
import Testing
@testable import SettingsKit

/// "Open at login" in General (feat/v2-open-at-login): the switch shows the system's status, read when General appears,
/// and turning it registers or unregisters; the wait for approval and a failed turn show their line, the approval its
/// button. Every service here lives in memory: no test calls the system's register, unregister or Login Items. Since
/// feat/v2-settings-window in the settings window (the panel's surface is retired); where the row stands at each width is
/// `SettingsWindowSectionsTests.generalFitsTheFirstSize`'s.
@MainActor
@Suite("Settings: open at login", .english)
struct SettingsLoginItemTests {
    /// General with this login item, motion off, in the window at its smallest size by default: one column, the row under
    /// the language, so the page grows with what the row adds.
    static func general(_ service: MemoryLoginItemService, size: CGSize = SettingsWindowMetrics.minimumSize, theme: String = "wombat",
                        configure: (inout SettingsContext) -> Void = { _ in }, model: (SettingsModel) -> Void = { _ in })
        -> (SettingsWindowView, NSWindow, LoginItemPreference) {
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: [])
        context.showTour = {}
        let preference = LoginItemPreference(service: service)
        context.loginItem = preference
        configure(&context)
        let settings = SettingsModel()
        settings.themeID = theme
        model(settings)
        let view = SettingsWindowView(model: settings, context: context)
        view.reduceMotionOverride = true
        view.section = .general
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        SettingsLanguageTests.settle(view)
        return (view, window, preference)
    }

    static func control(_ label: String, in view: SettingsWindowView) -> PointerSurfaceView? {
        view.focusOrder().first { $0.accessibilityLabel() == label }
    }

    static func toggle(_ view: SettingsWindowView) throws -> PointerSurfaceView {
        try #require(control(SettingsKitStrings.openAtLogin, in: view))
    }

    /// How tall General's page is (it was what the surface wanted for Genel).
    static func wanted(_ view: SettingsWindowView) throws -> CGFloat {
        let height = view.nav.pageHeight
        #expect(height > 0)
        return height
    }

    @Test func itSitsUnderTheLanguageAndFollowsTheSystemWhenGeneralAppears() throws {
        let system = MemoryLoginItemService(status: .notRegistered)
        let (view, window, preference) = Self.general(system)
        defer { window.close() }
        let toggle = try Self.toggle(view)
        let language = try SettingsLanguageTests.button(view)
        let frame = { (v: NSView) in v.convert(v.bounds, to: view) }
        // At the smallest width: under the language (y grows upward in the view).
        #expect(frame(toggle).maxY < frame(language).minY)
        #expect(toggle.accessibilityValue() as? Int == 0)
        #expect(toggle.accessibilityHelp() == SettingsKitStrings.openAtLoginHelp)
        // Turned on elsewhere (an earlier Zembil, System Settings): General shows it the next time it appears.
        system.status = .enabled
        view.section = .appearance
        SettingsLanguageTests.settle(view)
        view.section = .general
        SettingsLanguageTests.settle(view)
        #expect(preference.status == .enabled)
        #expect(try Self.toggle(view).accessibilityValue() as? Int == 1)
        // Removed in System Settings → General → Login Items: off again.
        system.status = .notRegistered
        view.section = .panel
        SettingsLanguageTests.settle(view)
        view.section = .general
        SettingsLanguageTests.settle(view)
        #expect(try Self.toggle(view).accessibilityValue() as? Int == 0)
        #expect(system.registerCalls == 0 && system.unregisterCalls == 0 && system.openCalls == 0)
    }

    @Test func turningTheSwitchRegistersAndUnregisters() throws {
        let system = MemoryLoginItemService()
        let (view, window, preference) = Self.general(system)
        defer { window.close() }
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        #expect(system.registerCalls == 1 && preference.isOn)
        #expect(try Self.toggle(view).accessibilityValue() as? Int == 1)
        #expect(Self.control(SettingsKitStrings.openLoginItems, in: view) == nil)
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        #expect(system.unregisterCalls == 1 && !preference.isOn)
        #expect(system.openCalls == 0)
    }

    @Test func waitingForApprovalShowsTheLineAndTheButtonWhichOpensLoginItemsOnlyWhenPressed() throws {
        let system = MemoryLoginItemService()
        system.registersAs = .requiresApproval
        let (view, window, preference) = Self.general(system)
        defer { window.close() }
        let off = try Self.wanted(view)
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        let toggle = try Self.toggle(view)
        #expect(toggle.accessibilityValue() as? Int == 1)
        // The line (VoiceOver reads it as the switch's help) and the button take their room.
        #expect(OpenAtLoginRow.line(preference)?.text == SettingsKitStrings.loginItemNeedsApproval && OpenAtLoginRow.line(preference)?.warns == false)
        #expect(toggle.accessibilityHelp() == SettingsKitStrings.loginItemNeedsApproval)
        let waiting = try Self.wanted(view)
        #expect(waiting > off + 40, "\(off) → \(waiting)")
        let button = try #require(Self.control(SettingsKitStrings.openLoginItems, in: view))
        // Under the switch, inside the window.
        let b = button.convert(button.bounds, to: view), t = toggle.convert(toggle.bounds, to: view)
        #expect(b.maxY < t.minY && view.bounds.contains(b))
        #expect(system.openCalls == 0)
        #expect(button.accessibilityPerformPress())
        #expect(system.openCalls == 1)
        // Allowed in System Settings: the line and the button go when Genel shows again.
        system.status = .enabled
        view.section = .notch
        SettingsLanguageTests.settle(view)
        view.section = .general
        SettingsLanguageTests.settle(view)
        #expect(Self.control(SettingsKitStrings.openLoginItems, in: view) == nil)
        #expect(try OpenAtLoginRow.line(preference) == nil && Self.wanted(view) == off)
    }

    @Test func aFailedTurnShowsOneLineAndNoButton() throws {
        let system = MemoryLoginItemService()
        system.failNext = .init(code: 2)
        let (view, window, preference) = Self.general(system)
        defer { window.close() }
        let quiet = try Self.wanted(view)
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        #expect(!preference.isOn && preference.problem == .couldNotTurnOn)
        #expect(try Self.toggle(view).accessibilityValue() as? Int == 0)
        #expect(OpenAtLoginRow.line(preference)?.text == SettingsKitStrings.loginItemNotAdded && OpenAtLoginRow.line(preference)?.warns == true)
        #expect(try Self.toggle(view).accessibilityHelp() == SettingsKitStrings.loginItemNotAdded)
        // One line: about one line of 12 pt text more, no button.
        let failed = try Self.wanted(view)
        #expect(failed > quiet + 10 && failed < quiet + 36, "\(quiet) → \(failed)")
        #expect(Self.control(SettingsKitStrings.openLoginItems, in: view) == nil)
        // The next turn takes the line away.
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        #expect(preference.isOn && preference.problem == nil)
        #expect(try OpenAtLoginRow.line(preference) == nil && Self.wanted(view) == quiet)
        // Turning off fails: its own line.
        system.failNext = .init(code: 2)
        #expect(try Self.toggle(view).accessibilityPerformPress())
        SettingsLanguageTests.settle(view)
        #expect(try OpenAtLoginRow.line(preference)?.text == SettingsKitStrings.loginItemNotRemoved && Self.wanted(view) == failed)
        #expect(system.openCalls == 0)
    }

    /// The user answers in System Settings while Zembil's window stays in view: nothing is activated, General does not
    /// appear again, and yet the line and the button go, because the row reads the status while it waits for approval.
    /// Once the settings close it reads no more. Async: the row's task runs while the test waits, not while it turns the
    /// run loop itself.
    @Test func whileWaitingForApprovalTheRowReadsTheStatusByItself() async throws {
        let system = MemoryLoginItemService(status: .requiresApproval)
        let (view, window, preference) = Self.general(system)
        defer { window.close() }
        var readings = 0
        preference.onChange = { _ in readings += 1 }
        func pump(_ times: Int = 1, layout: Bool = true) async {
            for _ in 0 ..< times {
                if layout { SettingsLanguageTests.settle(view) }
                try? await Task.sleep(for: .milliseconds(60))
            }
        }
        // At a quick pace for the test: the wait is seen anew, the task starts again.
        preference.approvalPoll = .milliseconds(50)
        system.status = .notRegistered
        preference.refresh()
        await pump()
        system.status = .requiresApproval
        preference.refresh()
        await pump(2)
        let waiting = try Self.wanted(view)
        #expect(Self.control(SettingsKitStrings.openLoginItems, in: view) != nil)
        // Allowed in System Settings; nothing else happens.
        system.status = .enabled
        let deadline = ContinuousClock.now + .seconds(5)
        while preference.needsApproval, ContinuousClock.now < deadline { await pump() }
        await pump()
        #expect(preference.status == .enabled && OpenAtLoginRow.line(preference) == nil)
        #expect(Self.control(SettingsKitStrings.openLoginItems, in: view) == nil)
        #expect(try Self.wanted(view) < waiting)
        // Waiting again: it reads again.
        system.status = .requiresApproval
        preference.refresh()
        let before = readings
        await pump(3)
        #expect(readings > before + 1, "\(before) → \(readings)")
        // The settings close (the view leaves its window) and nobody lays the row out again: no more readings.
        view.removeFromSuperview()
        try? await Task.sleep(for: .milliseconds(120))
        let closed = readings
        system.status = .enabled
        await pump(5, layout: false)
        #expect(readings == closed && preference.status == .requiresApproval, "\(closed) → \(readings)")
        #expect(system.registerCalls == 0 && system.unregisterCalls == 0 && system.openCalls == 0)
    }

    /// The settings alone (settings-demo, a host without its own login item) get one in memory.
    @Test func theDefaultContextNeverHasTheSystemsLoginItem() {
        #expect(SettingsContext().loginItem.service is MemoryLoginItemService)
    }

    @Test(.turkish) func turkishWords() {
        #expect(SettingsKitStrings.openAtLogin == "Girişte aç")
        #expect(SettingsKitStrings.openLoginItems == "Giriş Öğeleri’ni aç…")
        #expect(SettingsKitStrings.loginItemNeedsApproval == "Sistem Ayarları’nda onayını bekliyor.")
        #expect(SettingsKitStrings.loginItemNotAdded == "Zembil, Giriş Öğeleri’ne eklenemedi.")
        #expect(SettingsKitStrings.loginItemNotRemoved == "Zembil, Giriş Öğeleri’nden çıkarılamadı.")
    }

    @Test func englishWords() {
        #expect(SettingsKitStrings.openAtLogin == "Open at login")
        #expect(SettingsKitStrings.openLoginItems == "Open Login Items…")
    }

    // MARK: pictures

    /// With `ZEMBIL_SETTINGS_PICTURES=<folder>`: the row in its four states (off, on, waiting for approval with the button,
    /// a failed turn) in English, Turkish and German, dark (Wombat) and light (Gün), as `login-<state>-<lang>-<look>.png`.
    /// Drawn off screen into a bitmap; the system's glass is not drawn that way, our own wash and rims are.
    @Test func pictures() throws {
        guard ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"]?.isEmpty == false else { return }
        for code in ["en", "tr", "de"] {
            try LanguageScope.$code.withValue(code) {
                for (look, theme) in [("dark", "wombat"), ("light", "gun")] {
                    for state in ["off", "on", "approval", "error"] {
                        let system = MemoryLoginItemService(status: state == "on" ? .enabled : state == "approval" ? .requiresApproval : .notRegistered)
                        if state == "error" { system.failNext = .init(code: 2) }
                        let (view, window, preference) = Self.general(system, theme: theme, model: { $0.claudeAccounts = true })
                        defer { window.close() }
                        if state == "error" {
                            preference.turn(true)
                            SettingsLanguageTests.settle(view)
                        }
                        SettingsLanguageTests.settle(view)
                        try Pictures.write(view, name: "login-\(state)-\(code)-\(look)")
                    }
                }
            }
        }
    }
}
