import AppKit
import CoreServices
import Foundation
import Testing
@testable import LoginItemKit

/// The notes of `LoginItemLedger` in a dictionary: nothing here touches the defaults of any app.
private final class Notes: LoginItemNotes {
    var values: [String: Any] = [:]
    func string(forKey key: String) -> String? { values[key] as? String }
    func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    func set(_ value: Any?, forKey key: String) { values[key] = value }
}

@Suite("Open at login: the service and the switch")
@MainActor
struct LoginItemKitTests {
    // MARK: safety

    /// Only the user's own Zembil talks to the system: an app bundle started without an agent's flag. Agent runs
    /// (`--no-hotkey`, `--ctl-target NAME`), `swift run`, demos and this test runner get the one in memory.
    @Test func agentRunsAndTestsNeverGetTheSystemsLoginItem() {
        let app = "/Applications/Zembil.app"
        #expect(LoginItemServices.usesSystem(arguments: ["/Applications/Zembil.app/Contents/MacOS/Zembil"], bundlePath: app))
        #expect(!LoginItemServices.usesSystem(arguments: ["Zembil", "--no-hotkey"], bundlePath: app))
        #expect(!LoginItemServices.usesSystem(arguments: ["Zembil", "--ctl-target", "login"], bundlePath: app))
        #expect(!LoginItemServices.usesSystem(arguments: ["Zembil", "--no-hotkey", "--ctl-target", "login"], bundlePath: app))
        // A bare executable (`swift run TerminalPreview`) is no app the system could open at login.
        #expect(!LoginItemServices.usesSystem(arguments: ["TerminalPreview"], bundlePath: "/tmp/preview/.build/debug"))
        #expect(LoginItemServices.forLaunch(arguments: ["Zembil", "--no-hotkey"], bundlePath: app) is MemoryLoginItemService)
        #expect(LoginItemServices.forLaunch(arguments: ["Zembil", "--ctl-target", "login"], bundlePath: app) is MemoryLoginItemService)
        // The test runner itself, with its own arguments and bundle.
        #expect(LoginItemServices.forLaunch() is MemoryLoginItemService)
        #expect(!LoginItemServices.forLaunch().isSystem && !MemoryLoginItemService().isSystem)
        // The program's own name is no flag: only what follows it counts.
        #expect(LoginItemServices.usesSystem(arguments: ["--no-hotkey"], bundlePath: app))
    }

    // MARK: the switch

    @Test func theSwitchFollowsTheSystemNotAStoredFlag() {
        let system = MemoryLoginItemService(status: .enabled)
        let preference = LoginItemPreference(service: system)
        #expect(preference.isOn && preference.status == .enabled)
        // Removed in System Settings → General → Login Items while Zembil runs: the next reading turns the switch off.
        system.status = .notRegistered
        #expect(preference.isOn) // nothing is read by itself
        preference.refresh()
        #expect(!preference.isOn && preference.status == .notRegistered && preference.problem == nil)
        for status in LoginItemStatus.allCases {
            system.status = status
            preference.refresh()
            #expect(preference.status == status)
            #expect(preference.isOn == (status == .enabled || status == .requiresApproval), "\(status)")
            #expect(preference.needsApproval == (status == .requiresApproval), "\(status)")
        }
        #expect(system.registerCalls == 0 && system.unregisterCalls == 0 && system.openCalls == 0)
    }

    @Test func turningRegistersAndUnregisters() {
        let system = MemoryLoginItemService()
        let preference = LoginItemPreference(service: system)
        var heard: [LoginItemStatus] = []
        preference.onChange = { heard.append($0) }
        #expect(!preference.isOn) // off for a new user: nothing registers by itself
        preference.turn(true)
        #expect(system.registerCalls == 1 && preference.status == .enabled && preference.problem == nil)
        preference.turn(false)
        #expect(system.unregisterCalls == 1 && preference.status == .notRegistered && preference.problem == nil)
        #expect(heard == [.enabled, .notRegistered])
        #expect(system.openCalls == 0)
    }

    @Test func approvalIsOnWithALineAndTheButtonOpensSettingsOnlyWhenPressed() {
        let system = MemoryLoginItemService()
        system.registersAs = .requiresApproval
        let preference = LoginItemPreference(service: system)
        preference.turn(true)
        #expect(preference.isOn && preference.needsApproval && preference.problem == nil)
        #expect(system.openCalls == 0)
        preference.openSystemSettings()
        #expect(system.openCalls == 1)
        // Allowed in System Settings: the next reading drops the line.
        system.status = .enabled
        preference.refresh()
        #expect(preference.isOn && !preference.needsApproval)
        // Turned off from the approval state: unregisters.
        system.status = .requiresApproval
        preference.refresh()
        preference.turn(false)
        #expect(system.unregisterCalls == 1 && !preference.isOn)
    }

    @Test func aFailureShowsOneLineUntilTheNextTurnOrAReadingThatAgrees() {
        let system = MemoryLoginItemService()
        let preference = LoginItemPreference(service: system)
        var failures = 0
        preference.onFailure = { _ in failures += 1 }
        system.failNext = .init(code: 2)
        preference.turn(true)
        #expect(!preference.isOn && preference.problem == .couldNotTurnOn && failures == 1)
        // A reading that still finds it off keeps the line.
        preference.refresh()
        #expect(preference.problem == .couldNotTurnOn)
        // The user tried again: the line goes with the turn, the second try works.
        preference.turn(true)
        #expect(preference.isOn && preference.problem == nil)

        system.failNext = .init(code: 2)
        preference.turn(false)
        #expect(preference.isOn && preference.problem == .couldNotTurnOff)
        // Removed in System Settings meanwhile: what the user wanted, the line goes.
        system.status = .notRegistered
        preference.refresh()
        #expect(!preference.isOn && preference.problem == nil)
    }

    /// "Already registered" and the like are errors on the way to the asked-for state: the status decides, no line.
    @Test func anErrorThatStillReachesTheStateShowsNothing() {
        final class AlreadyThere: LoginItemService {
            var status = LoginItemStatus.enabled
            func register() throws { throw MemoryLoginItemService.Failure(code: 12) } // kSMErrorAlreadyRegistered
            func unregister() throws { status = .notRegistered; throw MemoryLoginItemService.Failure(code: 5) }
            func openSystemSettings() {}
        }
        let preference = LoginItemPreference(service: AlreadyThere())
        preference.turn(true)
        #expect(preference.isOn && preference.problem == nil)
        preference.turn(false)
        #expect(!preference.isOn && preference.problem == nil)
    }

    // MARK: the login launch

    @Test func aLoginLaunchIsToldByTheOpenEventsMark() {
        #expect(LoginLaunch.isLoginLaunch(LoginLaunch.openEvent(asLoginItem: true)))
        #expect(!LoginLaunch.isLoginLaunch(LoginLaunch.openEvent(asLoginItem: false)))
        #expect(!LoginLaunch.isLoginLaunch(nil))
        // Another event with the same property is no launch.
        let reopen = NSAppleEventDescriptor(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEReopenApplication), targetDescriptor: nil,
                                            returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        reopen.setParam(NSAppleEventDescriptor(enumCode: OSType(keyAELaunchedAsLogInItem)), forKeyword: AEKeyword(keyAEPropData))
        #expect(!LoginLaunch.isLoginLaunch(reopen))
        // Launched as a service item ('svit') is not a login launch either.
        let service = LoginLaunch.openEvent(asLoginItem: false)
        service.setParam(NSAppleEventDescriptor(enumCode: OSType(keyAELaunchedAsServiceItem)), forKeyword: AEKeyword(keyAEPropData))
        #expect(!LoginLaunch.isLoginLaunch(service))
        // The test runner was not opened at login.
        #expect(!LoginLaunch.current())
    }

    // MARK: the carry-over to a new bundle id

    @Test func everyReadingNotesWhoHasItOn() {
        let notes = Notes()
        let ledger = LoginItemLedger(notes: notes, bundleID: "works.halil.terminal.preview", readEarlier: { _ in nil })
        ledger.note(.enabled)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == "works.halil.terminal.preview")
        ledger.note(.requiresApproval)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == "works.halil.terminal.preview")
        ledger.note(.notRegistered)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == nil)
        ledger.note(.notFound)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == nil)
    }

    /// A main app that was never registered reads `notFound` (measured on macOS 27, ad-hoc and Apple Development signed,
    /// also after `lsregister`): that is what the new id reads on its first launch, so it is carried over to as well as
    /// `notRegistered`.
    @Test(arguments: [LoginItemStatus.notFound, .notRegistered])
    func theNewIdRegistersOnceWhenTheOldOneHadItOn(newIdReads start: LoginItemStatus) {
        let old = "works.halil.terminal.preview", new = "works.halil.zembil"
        let notes = Notes()
        var asked: [String] = []
        let ledger = LoginItemLedger(notes: notes, bundleID: new, readEarlier: { asked.append($0); return $0 == old ? old : nil })
        let system = MemoryLoginItemService(status: start)
        let preference = LoginItemPreference(service: system)
        preference.onChange = { ledger.note($0) }
        #expect(ledger.carryOver(preference) == old)
        #expect(asked == [old] && system.registerCalls == 1 && preference.isOn)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == new && notes.bool(forKey: LoginItemLedger.Key.carriedOver))
        // Removed in System Settings afterwards: never again, whatever the status reads.
        for status in [LoginItemStatus.notRegistered, .notFound] {
            system.status = status
            preference.refresh()
            #expect(ledger.carryOver(preference) == nil && system.registerCalls == 1, "\(status)")
        }
    }

    @Test func nothingIsCarriedOverWithoutTheOldIdsNote() {
        let old = "works.halil.terminal.preview", new = "works.halil.zembil"
        // The old id never had it on (or the user turned it off there): a new user's default, off.
        let system = MemoryLoginItemService()
        let quiet = LoginItemLedger(notes: Notes(), bundleID: new, readEarlier: { _ in nil })
        #expect(quiet.carryOver(LoginItemPreference(service: system)) == nil && system.registerCalls == 0)
        // The note names another id than its own domain's: not trusted.
        let odd = LoginItemLedger(notes: Notes(), bundleID: new, readEarlier: { _ in new })
        #expect(odd.carryOverFrom(status: .notRegistered) == nil)
        // The new id is on already, or waits for approval: nothing to do. Off, never registered (`notFound`) or not any
        // more (`notRegistered`): carried over.
        let had = LoginItemLedger(notes: Notes(), bundleID: new, readEarlier: { $0 == old ? old : nil })
        for status in [LoginItemStatus.enabled, .requiresApproval] { #expect(had.carryOverFrom(status: status) == nil, "\(status)") }
        for status in [LoginItemStatus.notFound, .notRegistered] { #expect(had.carryOverFrom(status: status) == old, "\(status)") }
        // The same id as before (today's Zembil): there is nothing earlier than itself.
        let same = LoginItemLedger(notes: Notes(), bundleID: old, readEarlier: { $0 })
        for status in [LoginItemStatus.notFound, .notRegistered] { #expect(same.carryOverFrom(status: status) == nil, "\(status)") }
        // This id had it on and it is off now: the user removed it. Nothing comes back.
        let removed = Notes()
        removed.set(new, forKey: LoginItemLedger.Key.registeredBy)
        for status in [LoginItemStatus.notFound, .notRegistered] {
            #expect(LoginItemLedger(notes: removed, bundleID: new, readEarlier: { $0 }).carryOverFrom(status: status) == nil, "\(status)")
        }
        // Defaults copied over from the old id bring its note: carried over without asking the old domain.
        let copied = Notes()
        copied.set(old, forKey: LoginItemLedger.Key.registeredBy)
        #expect(LoginItemLedger(notes: copied, bundleID: new, readEarlier: { _ in nil }).carryOverFrom(status: .notFound) == old)
    }

    /// The app keeps its ledger only beside the system's login item. A launch whose login item lives in memory (an agent
    /// run, or `--ctl-target` without `--no-hotkey`) would note its own "off" in the app's real defaults and delete the
    /// note the carry-over needs.
    @Test func onlyTheSystemsLoginItemKeepsALedger() throws {
        final class Pretend: LoginItemService {
            let isSystem = true
            var status = LoginItemStatus.enabled
            func register() throws {}
            func unregister() throws {}
            func openSystemSettings() {}
        }
        let id = "works.halil.terminal.preview"
        let notes = Notes()
        notes.set(id, forKey: LoginItemLedger.Key.registeredBy)
        let memory = LoginItemServices.forLaunch(arguments: ["Zembil", "--ctl-target", "login"], bundlePath: "/Applications/Zembil.app")
        #expect(LoginItemLedger.forApp(memory, bundleID: id, notes: notes) == nil)
        #expect(LoginItemLedger.forApp(MemoryLoginItemService(), bundleID: id, notes: notes) == nil)
        #expect(LoginItemLedger.forApp(Pretend(), bundleID: nil, notes: notes) == nil)
        // The memory's "off" never reached the note.
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == id)
        // Beside the system's item: the ledger, writing to the notes it was given.
        let ledger = try #require(LoginItemLedger.forApp(Pretend(), bundleID: id, notes: notes))
        ledger.note(.notRegistered)
        #expect(notes.string(forKey: LoginItemLedger.Key.registeredBy) == nil)
    }

    /// One try, whatever comes of it: a failure is not retried at every launch.
    @Test func aFailedCarryOverIsNotTriedAgain() {
        let old = "works.halil.terminal.preview"
        let notes = Notes()
        let ledger = LoginItemLedger(notes: notes, bundleID: "works.halil.zembil", readEarlier: { $0 == old ? old : nil })
        let system = MemoryLoginItemService()
        system.failNext = .init(code: 2)
        let preference = LoginItemPreference(service: system)
        #expect(ledger.carryOver(preference) == old)
        #expect(!preference.isOn && preference.problem == .couldNotTurnOn)
        #expect(ledger.carryOver(preference) == nil && system.registerCalls == 1)
    }

    // MARK: reading again after "Open Login Items…"

    /// The row follows the wait for approval: the status is read until the user has answered in System Settings.
    @Test func followingTheApprovalStopsOnceTheUserAnswered() async {
        let system = MemoryLoginItemService()
        system.registersAs = .requiresApproval
        let preference = LoginItemPreference(service: system)
        preference.approvalPoll = .milliseconds(20)
        preference.turn(true)
        #expect(preference.needsApproval)
        let following = Task { await preference.followApproval() }
        try? await Task.sleep(for: .milliseconds(100))
        #expect(preference.needsApproval) // still waiting, still following
        system.status = .enabled // allowed in System Settings, nothing else told
        await following.value
        #expect(preference.status == .enabled && !preference.needsApproval)
        // Not waiting: returns at once.
        await preference.followApproval()
        #expect(system.registerCalls == 1 && system.unregisterCalls == 0 && system.openCalls == 0)
    }

    @Test func followingTheApprovalEndsWithItsTask() async {
        let system = MemoryLoginItemService(status: .requiresApproval)
        let preference = LoginItemPreference(service: system)
        preference.approvalPoll = .seconds(60)
        let following = Task { await preference.followApproval() }
        try? await Task.sleep(for: .milliseconds(50))
        following.cancel()
        // Back long before the next reading would be due: Genel or the settings went away.
        let clock = ContinuousClock(), start = clock.now
        await following.value
        #expect(clock.now - start < .seconds(5))
        #expect(preference.needsApproval)
    }

    /// The settings closed while it waited: the next turn finds the row out of view, reads nothing and ends.
    @Test func followingTheApprovalEndsWhenTheRowIsNoLongerInView() async {
        let system = MemoryLoginItemService(status: .requiresApproval)
        let preference = LoginItemPreference(service: system)
        preference.approvalPoll = .milliseconds(20)
        var readings = 0
        preference.onChange = { _ in readings += 1 }
        var inView = true
        let following = Task { await preference.followApproval { inView } }
        try? await Task.sleep(for: .milliseconds(120))
        #expect(readings > 0)
        inView = false
        system.status = .enabled
        await following.value
        let after = readings
        try? await Task.sleep(for: .milliseconds(60))
        #expect(readings == after && preference.needsApproval) // nothing read once out of view
    }

    /// The panel is non-activating and stays in view above System Settings: clicking back into it makes it key and no app
    /// active. While the settings are shown, that reads the switch again; so does another app coming forward; Zembil
    /// becoming active always does. Private notification centers: nothing reaches the app's or the workspace's.
    @Test func theSwitchIsReadAgainWhenThePanelBecomesKeyOrAnAppComesForward() {
        let system = MemoryLoginItemService(status: .requiresApproval)
        let preference = LoginItemPreference(service: system)
        let center = NotificationCenter(), workspace = NotificationCenter()
        let panel = NSPanel(contentRect: CGRect(x: -30000, y: -30000, width: 10, height: 10), styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: true)
        panel.isReleasedWhenClosed = false
        let other = NSWindow(contentRect: CGRect(x: -30000, y: -30000, width: 10, height: 10), styleMask: .borderless, backing: .buffered, defer: true)
        other.isReleasedWhenClosed = false
        var shown = true
        var watch: LoginItemWatch? = LoginItemWatch(preference: preference, panel: panel, settingsShown: { shown }, center: center, workspace: workspace)
        #expect(watch != nil)
        // Approved in System Settings; the user clicks back into Zembil's panel.
        system.status = .enabled
        center.post(name: NSWindow.didBecomeKeyNotification, object: other)
        #expect(preference.needsApproval) // another window of the app is not the panel
        center.post(name: NSWindow.didBecomeKeyNotification, object: panel)
        #expect(preference.status == .enabled && !preference.needsApproval)
        // Removed in System Settings; the user comes back to another app first.
        system.status = .notRegistered
        workspace.post(name: NSWorkspace.didActivateApplicationNotification, object: nil)
        #expect(preference.status == .notRegistered)
        // The settings closed: neither is a reason to read any more.
        shown = false
        system.status = .enabled
        center.post(name: NSWindow.didBecomeKeyNotification, object: panel)
        workspace.post(name: NSWorkspace.didActivateApplicationNotification, object: nil)
        #expect(preference.status == .notRegistered)
        // Zembil becoming the active app always reads it.
        center.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        #expect(preference.status == .enabled)
        // Gone with the watch.
        watch = nil
        system.status = .notRegistered
        center.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        #expect(preference.status == .enabled)
        #expect(system.registerCalls == 0 && system.unregisterCalls == 0 && system.openCalls == 0)
        panel.close()
        other.close()
    }
}
