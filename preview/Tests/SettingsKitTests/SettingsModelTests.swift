import Testing
import Foundation
import HotKeyKit
import PanelKit
import SoundKit
@testable import SettingsKit

@MainActor
@Suite("Settings model")
struct SettingsModelTests {
    private func recording() -> (SettingsModel, () -> [SettingsChange]) {
        let model = SettingsModel()
        final class Log { var changes: [SettingsChange] = [] }
        let log = Log()
        model.onChange = { log.changes.append($0) }
        return (model, { log.changes })
    }

    @Test func everyValueReportsItselfOnce() {
        let (model, changes) = recording()
        model.themeID = "nord"
        model.fontFamily = "Menlo"
        model.fontSize = 15
        model.lineHeight = 1.5
        model.tabTitle = .path
        model.backdrop = .glass
        model.opacity = 0.7
        model.position = .orta
        model.width = 60
        model.cornerRadius = 20
        model.hotKey = HotKeyCombo(keyCode: 49, modifiers: .option)
        model.mascotID = "x"
        model.mascotPlace = .beside
        model.mascotEnergy = .calm
        model.notchStatus = false
        model.notchHoverDetails = false
        model.notchMinimumSeconds = 20
        model.notchCardSeconds = 0
        model.capsuleWithoutNotch = false
        model.claudeAccounts = true
        model.accountsMenuBar = false
        model.accountsMenuBarShows = .bars
        model.accountsMenuBarName = true
        model.accountsFiveHourLine = 80
        model.accountsWeeklyLine = 90
        model.accountsStrategy = .mostRoom
        model.accountsReturnToPriority = false
        model.accountsMinimumGain = 20
        model.accountsPauseMinutes = 0
        model.accountsStaleMinutes = 30
        model.smartLinks = false
        model.smartEditor = "dev.zed.Zed"
        model.smartHints = .off
        model.smartFolderAction = .card
        model.agentsTab = .codex
        model.soundsEnabled = false
        model.soundVolume = 0.3
        model.soundsWhenLooking = true
        model.soundNeedsYou.name = "Ping"
        model.soundAgentFinished.isOn = false
        model.soundCommandFinished = EventSound(isOn: false, name: "")
        model.soundCommandFailed.name = "Sosumi"
        model.soundBell.isOn = false
        model.soundAccountSwitched.isOn = true
        model.soundUpdateReady.isOn = false
        model.restoreTabs = false
        #expect(changes().map(\.setting) == SettingsChange.Setting.allCases)
        #expect(changes().allSatisfy { !$0.isDragging })
    }

    @Test func unknownWaysToNameATabAreNone() {
        #expect(SettingsTabTitle(rawValue: "kabuk") == nil)
        #expect(SettingsModel().tabTitle == .automatic)
        #expect(Set(SettingsTabTitle.allCases.map(TabTitleRow.example)).count == SettingsTabTitle.allCases.count)
    }

    /// The tab of an agent is called by its session's topic; the program's name is what the other way shows.
    @Test func theAutomaticExampleIsATopic() {
        let topic = TabTitleRow.example(.automatic)
        #expect(topic == SettingsKitStrings.sampleTopic && topic.contains(" ") && !topic.lowercased().contains("claude"))
        #expect(TabTitleRow.example(.program).hasPrefix("claude · "))
    }

    @Test func theSameValueIsNoChange() {
        let (model, changes) = recording()
        model.themeID = model.themeID
        model.fontSize = 14
        model.width = 100
        #expect(changes().isEmpty)
    }

    @Test func valuesStayInRange() {
        let (model, changes) = recording()
        model.fontSize = 99
        #expect(model.fontSize == 20)
        model.opacity = -3
        #expect(model.opacity == 0.5)
        model.lineHeight = .nan
        #expect(model.lineHeight == 1.4)
        model.height = 5
        #expect(model.height == 28)
        // One report for each value that moved, with the clamped value already in place; nothing for the NaN.
        #expect(changes().map(\.setting) == [.fontSize, .opacity, .size])
    }

    @Test func aDragEndsWithOneFinalChange() {
        let (model, changes) = recording()
        model.write(.opacity, .drag, 0.7, to: \.opacity)
        model.write(.opacity, .drag, 0.6, to: \.opacity)
        model.write(.opacity, .end, 0.6, to: \.opacity)
        #expect(changes() == [.init(setting: .opacity, isDragging: true), .init(setting: .opacity, isDragging: true), .init(setting: .opacity, isDragging: false)])
        model.write(.opacity, .jump, 0.9, to: \.opacity)
        #expect(changes().last == .init(setting: .opacity, isDragging: false))
    }

    @Test func eachPositionKeepsItsOwnSize() {
        let model = SettingsModel()
        model.width = 80
        model.position = .orta
        #expect(model.width == 72)
        model.height = 50
        model.position = .ust
        #expect(model.size == SettingsSize(width: 80, height: 66.4))
        #expect(model.sizes[.orta] == SettingsSize(width: 72, height: 50))
    }

    @Test func valuesFromTheAppDoNotComeBack() {
        let (model, changes) = recording()
        model.setSilently {
            $0.themeID = "gun"
            $0.size = SettingsSize(width: 50, height: 50)
        }
        #expect(changes().isEmpty)
        #expect(model.theme.name == "Gün")
        model.themeID = "nord"
        #expect(changes().count == 1)
    }

    /// SwiftUI may read a value inside the announcement of its change, when the old one is still there. It has to hear
    /// about the change once more, or it keeps showing the old value.
    @Test func anEarlyReaderIsToldAgain() {
        let model = SettingsModel()
        let reader = EarlyReader(model)
        model.width = 80
        #expect(reader.width == 80)
        model.opacity = 0.6
        #expect(reader.opacity == 0.6)
        model.themeID = "nord"
        #expect(reader.theme == "nord")
    }

    @Test func energyMatchesTheMascotsRawValues() {
        // NotchKit's MascotEnergy (docs/v2.md): calm, normal, playful.
        #expect(SettingsMascotEnergy.allCases.map(\.rawValue) == ["calm", "normal", "playful"])
    }
}

/// Looks again inside the announcement, as SwiftUI does when an older change is still waiting.
@MainActor
private final class EarlyReader {
    let model: SettingsModel
    var width = 0.0, opacity = 0.0, theme = ""

    init(_ model: SettingsModel) {
        self.model = model
        look()
    }

    func look() {
        withObservationTracking {
            (width, opacity, theme) = (model.width, model.opacity, model.themeID)
        } onChange: {
            MainActor.assumeIsolated { self.look() }
        }
    }
}
