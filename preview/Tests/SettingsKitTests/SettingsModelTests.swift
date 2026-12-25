import AccountKit
import Testing
import Foundation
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

    /// The auto-switch rules are one value for the app and a setting each here: all of them arrive, and of a changed value
    /// only the fields that differ are told.
    @Test func theAccountRulesAreOneValue() {
        let (model, changes) = recording()
        #expect(model.accountRules == AutoSwitchRules())
        var rules = model.accountRules
        rules.weeklyLine = 90
        rules.cooldown = 600
        model.accountRules = rules
        #expect(changes().map(\.setting) == [.accountsWeeklyLine, .accountsPauseMinutes] && model.accountsPauseMinutes == 10)
        let other = AutoSwitchRules(fiveHourLine: 85, weeklyLine: 99, strategy: .mostRoom, returnToPriority: false, minimumGain: 5, cooldown: 12 * 60, staleAfter: 30 * 60)
        model.accountRules = other
        #expect(model.accountRules == other)
    }

    /// What the panel does when another app gets the keyboard is one answer in the window and two switches in the app: every
    /// way from one answer to another, the app told only of what changed, and of the edge before the hiding. "Stay open" keeps
    /// the edge's switch, so a Mac that hid the panel before there was an edge gets one.
    @Test func theAnswerToAnotherAppIsTwoSwitches() {
        #expect(SettingsModel().onFocusLoss == .stay && SettingsModel().edgeOnFocusLoss)
        typealias Way = (hides: Bool, edge: Bool, to: SettingsFocusLoss, edgeAfter: Bool, told: [SettingsChange.Setting])
        let ways: [Way] = [
            (false, true, .stay, true, []), (false, true, .edge, true, [.hideOnFocusLoss]), (false, true, .hide, false, [.edgeOnFocusLoss, .hideOnFocusLoss]),
            (false, false, .stay, false, []), (false, false, .edge, true, [.edgeOnFocusLoss, .hideOnFocusLoss]), (false, false, .hide, false, [.hideOnFocusLoss]),
            (true, true, .stay, true, [.hideOnFocusLoss]), (true, true, .edge, true, []), (true, true, .hide, false, [.edgeOnFocusLoss]),
            (true, false, .stay, false, [.hideOnFocusLoss]), (true, false, .edge, true, [.edgeOnFocusLoss]), (true, false, .hide, false, [])
        ]
        for way in ways {
            let (model, changes) = recording()
            model.setSilently {
                $0.hideOnFocusLoss = way.hides
                $0.edgeOnFocusLoss = way.edge
            }
            #expect(model.onFocusLoss == (!way.hides ? .stay : way.edge ? .edge : .hide))
            model.onFocusLoss = way.to
            #expect(model.onFocusLoss == way.to && model.hideOnFocusLoss == (way.to != .stay) && model.edgeOnFocusLoss == way.edgeAfter, "\(way)")
            #expect(changes().map(\.setting) == way.told, "\(way)")
        }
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
        #expect(model.sizes[.orta] == SettingsSize(width: 72, height: 50, drop: 50))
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
