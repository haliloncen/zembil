import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

/// pack6 wires the accounts into the app through `AccountsLink`: the settings switch, Zembil's own turns, the menu bar
/// item, the island's line and notices. Made-up accounts only: keychains in memory, a transport that answers nothing,
/// a temporary home; nothing here reaches the real keychain, Claude's files or the network.
@MainActor @Suite(.serialized) struct AccountsLinkTests {
    /// A service as `AccountEnvironment.live` makes it, but on fakes; `stateFile` nil keeps the state in memory.
    private static func fake(stateFile: URL? = nil) -> (AccountService, MemoryKeychain, MemoryKeychain, FakeTransport, URL) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-link-\(UUID().uuidString)")
        let claude = MemoryKeychain(), vault = MemoryKeychain(), http = FakeTransport()
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: claude, vaultKeychain: vault,
                                     vaultService: "works.halil.zembil.test.link", transport: http, stateFile: AccountStateFile(url: stateFile),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"))
        return (AccountService(environment: env), claude, vault, http, dir)
    }

    private static func settle() async {
        for _ in 0 ..< 5 { try? await Task.sleep(for: .milliseconds(20)) }
    }

    /// An agent run (`mayRun` false) keeps the feature off whatever the switch says: no loop, no keychain, no request.
    @Test func anAgentRunNeverTurnsItOn() async {
        let (service, claude, vault, http, _) = Self.fake()
        let link = AccountsLink(service: service, mayRun: false)
        link.apply(switchOn: true)
        await Self.settle()
        #expect(link.switchedOn && !link.isRunning && !service.settings.enabled)
        #expect(service.sleepingLoopsForTesting == 0)
        #expect(claude.readCount == 0 && vault.readCount == 0 && claude.writeCount == 0 && vault.writeCount == 0)
        #expect(http.sent.isEmpty)
        #expect(link.islandLine == nil && link.islandView.isHidden)
        // The menu says it is off and offers the settings.
        let menu = link.menu(actions: .init(showAccounts: {}, openSettings: {}))
        #expect(menu.items.first?.title == AccountStrings.offTitle)
    }

    /// The switch on starts the service, off stops it; at launch with the switch off nothing is written.
    @Test func theSwitchStartsAndStopsTheService() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-link-state-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("accounts.json")
        let (service, _, _, _, _) = Self.fake(stateFile: file)
        let link = AccountsLink(service: service, mayRun: true)
        link.apply(switchOn: false)
        #expect(!link.isRunning && !FileManager.default.fileExists(atPath: file.path))
        link.apply(switchOn: true)
        #expect(link.isRunning && service.settings.enabled)
        #expect(FileManager.default.fileExists(atPath: file.path))
        await Self.settle()
        link.apply(switchOn: false)
        #expect(!link.isRunning && !service.settings.enabled)
        await Self.settle()
        #expect(service.sleepingLoopsForTesting == 0)
        // Zembil quit with it on: the next launch starts it again without being told twice.
        let (again, _, _, _, _) = Self.fake(stateFile: file)
        let next = AccountsLink(service: again, mayRun: true)
        next.apply(switchOn: true)
        #expect(next.isRunning)
        next.apply(switchOn: false)
    }

    /// The island's line comes with an active saved account while the feature runs, and goes when it is turned off.
    @Test func theIslandLineFollowsTheService() async {
        let (service, work, _) = demoService(enabled: false)
        let link = AccountsLink(service: service, mayRun: true)
        link.now = { t0 }
        var told: [Bool] = []
        link.onIslandLine = { told.append($0) }
        link.apply(switchOn: false)
        #expect(link.islandLine == nil && told.isEmpty)
        var state = service.state
        state.settings.enabled = true
        service.setStateForTesting(state)
        service.setActiveForTesting(work)
        link.apply(switchOn: true)
        #expect(link.islandLine?.name == "Work")
        #expect(!link.islandView.isHidden && told == [true])
        #expect(link.islandView.accessibilityLabel() == link.islandLine?.text)
        link.apply(switchOn: false)
        await Self.settle()
        #expect(link.islandLine == nil && link.islandView.isHidden && told == [true, false])
    }

    /// What the island says after a switch, an automatic one and a failure.
    @Test func islandNotices() {
        let (service, work, personal) = demoService()
        let link = AccountsLink(service: service, mayRun: false)
        #expect(link.islandNotice(for: .switched(from: work, to: personal, trigger: .manual))?.text == AccountStrings.switched("Personal"))
        #expect(link.islandNotice(for: .switched(from: work, to: personal, trigger: .fiveHour))?.text == AccountStrings.autoSwitched("Work", "Personal"))
        #expect(link.islandNotice(for: .switchFailed(personal))?.problem == true)
        #expect(link.islandNotice(for: .swapToolChanged(true)) == nil)
    }

    /// After auto-switch passed over an account that has to sign in again, the island says both; a login that was refused
    /// is said as that, not as a limit; accounts that go on failing for the same reason are said once.
    @Test func islandNoticesOfAccountsPassedOver() {
        LanguageScope.$code.withValue("en") {
            let (service, work, personal) = demoService()
            let link = AccountsLink(service: service, mayRun: false)
            let both = link.islandNotice(for: .switched(from: nil, to: personal, trigger: .fiveHour, signedOut: [work]))
            #expect(both?.text == "Switched to Personal · Work has to sign in again" && both?.problem == false)
            #expect(link.islandNotice(for: .switched(from: work, to: personal, trigger: .loginRefused))?.text == "The login of Work was refused; switched to Personal")
            service.setNoticeForTesting(.noneUsable(signedOut: [personal]))
            #expect(link.islandNotice(for: .switchFailed(personal))?.text == "No other account could be used · Personal has to sign in again")
            #expect(link.islandNotice(for: .switchFailed(personal, again: true)) == nil)
        }
    }

    /// The standalone section is the lane's, with the link's clock; in the settings window's presentation a feature that
    /// does not run shows nothing (the section's switch above it says so).
    @Test func theSectionShowsItsOffStateWhenOff() {
        let (service, _, _, _, _) = Self.fake()
        let link = AccountsLink(service: service, mayRun: false)
        link.apply(switchOn: true)
        let section = link.makeSection(theme: .dark)
        section.frame = CGRect(x: 0, y: 0, width: 340, height: section.preferredHeight(width: 340))
        section.refresh(animated: false)
        section.layoutSubtreeIfNeeded()
        #expect(section.describe().contains("empty: \(AccountStrings.offTitle)"))
        #expect(section.preferredHeight(width: 340) > 0)
        let inWindow = link.makeSection(theme: .dark, presentation: .settingsWindow)
        #expect(inWindow.preferredHeight(width: 340) == 0)
        #expect(inWindow.emptyForTesting.title == nil && !inWindow.emptyForTesting.settings)
    }
}
