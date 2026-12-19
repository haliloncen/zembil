import AccountKit
import AccountViewKit
import AppKit
import Foundation
import HotKeyKit
import LocaleKit
import LoginItemKit
import PanelKit
@testable import SettingsKit
import SmartKit
import SoundKit
import Testing

@MainActor
@Suite("Settings files", .turkish)
final class SettingsTransferTests {
    /// Every file a test writes goes in here, and the folder goes when the test is over.
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-test-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    private let catalog = TransferCatalog(fontFamilies: ["Fira Code", "Menlo", "JetBrains Mono"],
                                          mascots: [MascotChoice(id: "bat", name: "Yarasa"), MascotChoice(id: "cat", name: "Tekir")])

    /// Every value away from its default.
    private func changedModel() -> SettingsModel {
        let m = SettingsModel()
        m.themeID = "nord"
        m.fontFamily = "Menlo"
        m.fontSize = 16
        m.lineHeight = 1.6
        m.tabTitle = .path
        m.backdrop = .glass
        m.opacity = 0.65
        m.position = .orta
        m.sizes = [.ust: SettingsSize(width: 63.472811234, height: 41.5), .orta: SettingsSize(width: 55, height: 60), .tam: SettingsSize(width: 99, height: 98)]
        m.cornerRadius = 20
        m.hotKey = HotKeyCombo(keyCode: 49, modifiers: [.option, .control])
        m.mascotID = "cat"
        m.mascotPlace = .beside
        m.mascotEnergy = .calm
        m.notchStatus = false
        m.notchHoverDetails = false
        m.notchMinimumSeconds = 20
        m.notchCardSeconds = 0
        m.capsuleWithoutNotch = false
        m.claudeAccounts = true
        m.accountsMenuBar = false
        m.accountsMenuBarShows = .bars
        m.accountsMenuBarName = true
        m.accountsFiveHourLine = 80
        m.accountsWeeklyLine = 97
        m.accountsStrategy = .mostRoom
        m.accountsReturnToPriority = false
        m.accountsMinimumGain = 15
        m.accountsPauseMinutes = 0
        m.accountsStaleMinutes = 40
        m.smartLinks = false
        m.smartEditor = "dev.zed.Zed"
        m.smartHints = .underline
        m.smartFolderAction = .card
        m.agentsTab = .gemini
        m.soundsEnabled = false
        m.soundVolume = 0.35
        m.soundsWhenLooking = true
        m.soundNeedsYou = EventSound(isOn: true, name: "Ping")
        m.soundAgentFinished = EventSound(isOn: false, name: "Hero")
        m.soundCommandFinished = EventSound(isOn: true, name: "")
        m.soundCommandFailed = EventSound(isOn: true, name: "Sosumi")
        m.soundBell = EventSound(isOn: false, name: "Tink")
        m.soundAccountSwitched = EventSound(isOn: true, name: "Purr")
        m.soundUpdateReady = EventSound(isOn: false, name: "Submarine")
        m.restoreTabs = false
        return m
    }

    private func freshModel() -> SettingsModel {
        let m = SettingsModel()
        m.mascotID = "bat"
        return m
    }

    private func json(_ settings: String, version: Int = 1, format: String = SettingsTransfer.format) -> Data {
        Data(#"{"format": "\#(format)", "formatVersion": \#(version), "appVersion": "1", "settings": {\#(settings)}}"#.utf8)
    }

    private func read(_ data: Data, into model: SettingsModel) -> Result<SettingsImport, SettingsTransfer.Failure> {
        SettingsTransfer.read(data, into: model, catalog: catalog)
    }

    private func state(_ model: SettingsModel, refuse: Set<Int> = []) -> (TransferState, () -> [Int]) {
        final class Log { var keys: [Int] = [] }
        let log = Log()
        let context = SettingsContext(fontFamilies: catalog.fontFamilies, mascots: catalog.mascots,
                                      registerHotKey: { combo in
                                          log.keys.append(combo.keyCode)
                                          return refuse.contains(combo.keyCode) ? "tutulmuş" : nil
                                      }, functionKeysNeedFn: false)
        return (TransferState(model: model, context: context), { log.keys })
    }

    private func temporaryFile(_ data: Data, name: String? = nil) throws -> URL {
        let url = folder.appendingPathComponent(name ?? "\(UUID().uuidString).json")
        try data.write(to: url)
        return url
    }

    // MARK: the table

    @Test func everySettingHasOneEntryWithAStableName() {
        let fields = SettingsTransfer.fields
        #expect(fields.map(\.setting) == SettingsChange.Setting.allCases)
        #expect(Set(fields.map(\.name)).count == fields.count)
        #expect(fields.allSatisfy { !$0.title.isEmpty })
        // The names are the file format: changing one breaks every file written before.
        #expect(fields.map(\.name) == ["theme", "fontFamily", "fontSize", "lineHeight", "tabTitle", "backdrop", "opacity", "position", "sizes", "cornerRadius",
                                        "hotKey", "mascot", "mascotPlace", "mascotEnergy", "notchStatus", "notchHoverDetails", "notchMinimumSeconds",
                                        "notchCardSeconds", "capsuleWithoutNotch", "claudeAccounts", "accountsMenuBar", "accountsMenuBarShows",
                                        "accountsMenuBarName", "accountsFiveHourLine", "accountsWeeklyLine", "accountsStrategy", "accountsReturnToPriority", "accountsMinimumGain",
                                        "accountsPauseMinutes", "accountsStaleMinutes", "smartLinks", "smartEditor", "smartHints", "smartFolderAction",
                                        "agentsTab", "sounds", "soundVolume", "soundsWhenLooking", "soundNeedsYou", "soundAgentFinished", "soundCommandFinished",
                                        "soundCommandFailed", "soundBell", "soundAccountSwitched", "soundUpdateReady", "restoreTabs"])
    }

    @Test func theFileHasEverySettingAndNothingAboutThePerson() throws {
        let data = SettingsTransfer.export(changedModel(), appVersion: "0.2")
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(root.keys) == ["format", "formatVersion", "app", "appVersion", "settings"])
        #expect(root["formatVersion"] as? Int == 1)
        let settings = try #require(root["settings"] as? [String: Any])
        #expect(Set(settings.keys) == Set(SettingsTransfer.fields.map(\.name)))
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains(NSUserName()))
        #expect(!text.contains(NSHomeDirectory()))
        #expect(!text.contains("/Users/"))
        // Readable: one setting a line, in the order of the surface.
        #expect(text.contains("\n    \"theme\": \"nord\",\n    \"fontFamily\": \"Menlo\",\n"))
        #expect(text.contains("\"hotKey\": { \"keyCode\": 49, \"modifiers\": [\"control\", \"option\"], \"label\": "))
        #expect(text.contains("\"mascot\": \"cat\""))
    }

    @Test func defaultName() throws {
        var day = DateComponents()
        (day.year, day.month, day.day, day.hour) = (2026, 12, 18, 23)
        let date = try #require(Calendar(identifier: .gregorian).date(from: day))
        #expect(SettingsTransfer.suggestedName(on: date) == "Zembil Ayarları 2026-12-18.json")
    }

    // MARK: round trip

    @Test func everySettingTravels() throws {
        let source = changedModel()
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(SettingsTransfer.export(source, appVersion: "0.2"), into: target).get()
        #expect(file.changes.count == SettingsChange.Setting.allCases.count)
        #expect(file.remarks.isEmpty)
        let (transfer, keys) = state(target)
        transfer.read(try temporaryFile(SettingsTransfer.export(source, appVersion: "0.2")))
        transfer.apply()
        #expect(SettingsSnapshot(target) == SettingsSnapshot(source))
        #expect(target.sizes[.ust]?.width == 63.472811234)
        // The app hears each one once, as if a control had moved it, and stores it.
        #expect(heard == SettingsChange.Setting.allCases)
        #expect(keys() == [49])
        #expect(transfer.summary.hasPrefix("applied \(SettingsChange.Setting.allCases.count) undo"))
    }

    /// "Open at login" (feat/v2-open-at-login) is the Mac's state, not a terminal setting: it is no `SettingsChange`, no
    /// file has it, and a file that names it (made by hand, or by a later version) never registers or unregisters a login
    /// item: the names count as unknown, applying the rest calls nothing.
    @Test func theLoginItemNeverTravels() throws {
        #expect(!SettingsChange.Setting.allCases.contains { $0.rawValue.lowercased().contains("login") })
        let exported = String(decoding: SettingsTransfer.export(changedModel(), appVersion: "0.2"), as: UTF8.self).lowercased()
        #expect(!exported.contains("login") && !exported.contains("startup"))
        for (status, value) in [(LoginItemStatus.notRegistered, "true"), (.enabled, "false")] {
            let system = MemoryLoginItemService(status: status)
            let model = freshModel()
            var context = SettingsContext(fontFamilies: catalog.fontFamilies, mascots: catalog.mascots, functionKeysNeedFn: false)
            context.loginItem = LoginItemPreference(service: system)
            let transfer = TransferState(model: model, context: context)
            transfer.read(try temporaryFile(json(#""theme": "nord", "openAtLogin": \#(value), "launchAtLogin": \#(value), "loginItem": "enabled""#)))
            let file = try read(json(#""theme": "nord", "openAtLogin": \#(value), "launchAtLogin": \#(value), "loginItem": "enabled""#), into: freshModel()).get()
            #expect(file.changes.map(\.setting) == [.theme] && file.ignored == 3)
            transfer.apply()
            #expect(model.themeID == "nord")
            #expect(system.registerCalls == 0 && system.unregisterCalls == 0 && system.openCalls == 0, "\(status)")
            #expect(system.status == status && context.loginItem.status == status)
        }
    }

    /// feat/v2-titles' setting in feat/v2-transfer's file: written, read, shown, and an unknown value keeps the present one.
    @Test func theTabTitleTravelsWithTheFile() throws {
        let source = freshModel()
        source.tabTitle = .program
        let text = String(decoding: SettingsTransfer.export(source, appVersion: "0.2"), as: UTF8.self)
        #expect(text.contains("\n    \"tabTitle\": \"program\",\n"))
        let target = freshModel()
        let file = try read(SettingsTransfer.export(source, appVersion: "0.2"), into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == ["Sekme başlığı  Otomatik → Program"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(SettingsTransfer.export(source, appVersion: "0.2")))
        transfer.apply()
        #expect(target.tabTitle == .program)
        transfer.undo()
        #expect(target.tabTitle == .automatic)
        let unknown = try read(json(#""tabTitle": "emoji""#), into: target).get()
        #expect(unknown.changes.isEmpty)
        #expect(unknown.remarks == ["Sekme başlığı için “emoji” bu sürümde yok; aynı kaldı."])
        #expect(read(json(#""tabTitle": 3"#), into: target) == .failure(.damaged("sekme başlığı")))
    }

    /// pack6: the switch of feat/v2-accounts (Ayarlar → Genel) travels by a stable name, off by default; the accounts
    /// themselves (names, e-mails, logins) never do, they belong to the Mac and its keychain.
    @Test func theAccountsSwitchTravelsAndNothingOfTheAccounts() throws {
        #expect(SettingsModel().claudeAccounts == false)
        let source = freshModel()
        source.claudeAccounts = true
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        // pack6: the smart settings come after it in Genel's order, hence the comma.
        #expect(text.contains("\n    \"claudeAccounts\": true,\n"))
        #expect(!text.contains("@") && !text.contains("oauth") && !text.contains("accounts.json"))
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(data, into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == ["\(AccountStrings.settingsTitle)  Kapalı → Açık"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        #expect(target.claudeAccounts && heard == [.claudeAccounts])
        transfer.undo()
        #expect(!target.claudeAccounts)
        // A file from before the switch leaves it as it is; a wrong kind of value is damage.
        #expect(try read(json(#""theme": "nord""#), into: target).get().changes.map(\.setting) == [.theme])
        #expect(read(json(#""claudeAccounts": "yes""#), into: target) == .failure(.damaged(AccountStrings.settingsTitle.lowercased(with: Locale(identifier: "tr_TR")))))
    }

    /// fix/v2-accounts-menubar: a file from before the automatic display holds the old default "fiveHour" for everybody who
    /// never chose, and no "accountsMenuBarName": it reads as automatic, as the stored setting does once. A later file, or
    /// any other display in an old file, keeps its meaning; the two new displays travel by their names.
    @Test func olderFilesStillImportAndTheOldDefaultBecomesAutomatic() throws {
        let model = freshModel()
        model.accountsMenuBarShows = .bars
        let old = try read(json(#""accountsMenuBar": true, "accountsMenuBarShows": "fiveHour""#), into: model).get()
        #expect(old.changes.map(\.setting) == [.accountsMenuBarShows] && old.changes.first?.to == MenuBarDisplay.automatic.label)
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""accountsMenuBar": true, "accountsMenuBarShows": "fiveHour""#)))
        transfer.apply()
        #expect(model.accountsMenuBarShows == .automatic && !model.accountsMenuBarName)
        // A file that knows the name switch meant "fiveHour" when it said so.
        let chosen = try read(json(#""accountsMenuBarShows": "fiveHour", "accountsMenuBarName": false"#), into: freshModel()).get()
        #expect(chosen.changes.map(\.to) == [MenuBarDisplay.fiveHour.label])
        for raw in ["icon", "both", "bars", "weekly", "automatic"] {
            let r = try read(json(#""accountsMenuBarShows": "\#(raw)""#), into: freshModel()).get()
            #expect(r.after == r.before || r.changes.map(\.to) == [MenuBarDisplay(rawValue: raw)!.label], "\(raw)")
        }
        #expect(read(json(#""accountsMenuBarName": "yes""#), into: freshModel()) == .failure(.damaged(AccountStrings.showAccountName.lowercased(with: Locale(identifier: "tr_TR")))))
    }

    /// accounts2: the menu bar item (its switch and what it shows) and the rules of auto-switch are settings with stable
    /// names; the accounts themselves, their order and which of them auto-switch may use stay with the accounts and never
    /// travel. Values outside a rule's range are pulled into it; a wrong kind of value is damage; an unknown display or
    /// strategy keeps the present one.
    @Test func theAccountsMenuBarAndRulesTravelButNotTheAccounts() throws {
        let fresh = SettingsModel()
        #expect(fresh.accountsMenuBar && fresh.accountsMenuBarShows == .automatic && !fresh.accountsMenuBarName)
        #expect(fresh.accountRules == AutoSwitchRules())
        let source = freshModel()
        source.claudeAccounts = true
        source.accountsMenuBarShows = .both
        source.accountsMenuBarName = true
        source.accountsFiveHourLine = 85
        source.accountsWeeklyLine = 99
        source.accountsStrategy = .mostRoom
        source.accountsReturnToPriority = false
        source.accountsMinimumGain = 5
        source.accountsPauseMinutes = 12
        source.accountsStaleMinutes = 30
        let data = SettingsTransfer.export(source, appVersion: "0.3")
        let text = String(decoding: data, as: UTF8.self)
        for line in ["\"accountsMenuBar\": true", "\"accountsMenuBarShows\": \"both\"", "\"accountsMenuBarName\": true", "\"accountsFiveHourLine\": 85", "\"accountsWeeklyLine\": 99",
                     "\"accountsStrategy\": \"mostRoom\"", "\"accountsReturnToPriority\": false", "\"accountsMinimumGain\": 5",
                     "\"accountsPauseMinutes\": 12", "\"accountsStaleMinutes\": 30"] {
            #expect(text.contains(line), "\(line)")
        }
        // Nothing of the accounts: no names, no order, no "Use in auto-switch".
        for word in ["@", "oauth", "accounts.json", "inRotation", "priority\"", "\"accounts\":", "email"] { #expect(!text.contains(word), "\(word)") }
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        #expect(target.accountRules == AutoSwitchRules(fiveHourLine: 85, weeklyLine: 99, strategy: .mostRoom, returnToPriority: false, minimumGain: 5,
                                                       cooldown: 12 * 60, staleAfter: 30 * 60))
        #expect(target.accountsMenuBarShows == .both && target.accountsMenuBarName)
        #expect(heard == [.claudeAccounts, .accountsMenuBarShows, .accountsMenuBarName, .accountsFiveHourLine, .accountsWeeklyLine, .accountsStrategy, .accountsReturnToPriority,
                          .accountsMinimumGain, .accountsPauseMinutes, .accountsStaleMinutes])
        // Out of range: pulled in. Unknown words: the present value stays (a remark). Wrong kind: damage.
        let far = freshModel()
        let (farTransfer, _) = state(far)
        farTransfer.read(try temporaryFile(json(#""accountsFiveHourLine": 120, "accountsMinimumGain": -4, "accountsStaleMinutes": 1"#)))
        farTransfer.apply()
        #expect(far.accountsFiveHourLine == SettingsLimits.accountsLine.upperBound)
        #expect(far.accountsMinimumGain == 0)
        #expect(far.accountsStaleMinutes == SettingsLimits.accountsStaleMinutes.lowerBound)
        let unknown = try read(json(#""accountsMenuBarShows": "sparkline", "accountsStrategy": "random""#), into: freshModel()).get()
        #expect(unknown.changes.isEmpty)
        #expect(read(json(#""accountsWeeklyLine": "high""#), into: freshModel()) == .failure(.damaged(AccountStrings.weeklyLineTitle.lowercased(with: Locale(identifier: "tr_TR")))))
        // The rules as one value: each differing field is set once, and the model reports only those.
        let model = freshModel()
        var told: [SettingsChange.Setting] = []
        model.onChange = { told.append($0.setting) }
        var rules = model.accountRules
        rules.weeklyLine = 90
        rules.cooldown = 600
        model.accountRules = rules
        #expect(told == [.accountsWeeklyLine, .accountsPauseMinutes] && model.accountsPauseMinutes == 10)
    }

    /// pack6: smart paths and links (feat/v2-smart) keep two settings, the switch (on by default) and the editor for ⌘O
    /// (Visual Studio Code by default, SmartKit's own defaults). Both travel by stable names; an editor this Mac lacks or
    /// this version does not know still travels (⌘O then uses the first installed one); a wrong kind of value is damage.
    @Test func theSmartSettingsTravel() throws {
        #expect(SettingsModel().smartLinks == SmartSettings().enabled && SettingsModel().smartLinks)
        #expect(SettingsModel().smartEditor == EditorCatalog.defaultID && SettingsModel().smartEditor == SmartSettings().editorID)
        let source = freshModel()
        source.smartLinks = false
        source.smartEditor = "com.sublimetext.3"
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\n    \"smartLinks\": false,\n"))
        // Not the last line any more: "smartHints" follows it (feat/v2-smart-hints).
        #expect(text.contains("\n    \"smartEditor\": \"com.sublimetext.3\",\n"))
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(data, into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" }
            == ["\(SmartKitStrings.settingTitle)  Açık → Kapalı", "\(SmartKitStrings.editorTitle)  Visual Studio Code → Sublime Text"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        // Read as the editor's own id, as its tile stores it: Sublime Text 3 and 4 are one editor.
        #expect(!target.smartLinks && target.smartEditor == "com.sublimetext.4" && heard == [.smartLinks, .smartEditor])
        transfer.undo()
        #expect(target.smartLinks && target.smartEditor == EditorCatalog.defaultID)
        // Unknown to this version: kept as it is. Not text, or a page of control characters: damage.
        #expect(try read(json(#""smartEditor": "com.example.Editor""#), into: target).get().changes.map(\.to) == ["com.example.Editor"])
        #expect(read(json(#""smartEditor": 3"#), into: target) == .failure(.damaged(SmartKitStrings.editorTitle.lowercased(with: Locale(identifier: "tr_TR")))))
        #expect(read(json(#""smartEditor": "a\u0007b""#), into: target) == .failure(.damaged(SmartKitStrings.editorTitle.lowercased(with: Locale(identifier: "tr_TR")))))
        #expect(read(json(#""smartLinks": "on""#), into: target) == .failure(.damaged(SmartKitStrings.settingTitle.lowercased(with: Locale(identifier: "tr_TR")))))
    }

    /// feat/v2-smart-hints: "Hints on hover" (underline and tip by default, SmartKit's own default) travels by a stable
    /// name with stable values; a value this version does not know is kept as it is and said so; a wrong kind is damage.
    @Test func theHoverHintsTravel() throws {
        #expect(SettingsModel().smartHints == SmartSettings().hints && SettingsModel().smartHints == .underlineAndTip)
        #expect(SmartHoverHints.allCases.map(\.rawValue) == ["off", "underline", "underlineAndTip"])
        let source = freshModel()
        source.smartHints = .off
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        // Not the last line any more: "smartFolderAction" follows it (feat/v2-folder-finder), "agentsTab" that (feat/v2-agent-tabs),
        // then the sounds (feat/v2-sounds).
        #expect(text.contains("\n    \"smartEditor\": \"com.microsoft.VSCode\",\n    \"smartHints\": \"off\",\n    \"smartFolderAction\": \"finder\",\n"))
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(data, into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == ["Üzerine gelince  Alt çizgi ve ipucu → Kapalı"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        #expect(target.smartHints == .off && heard == [.smartHints])
        transfer.undo()
        #expect(target.smartHints == .underlineAndTip)
        #expect(try read(json(#""smartHints": "underline""#), into: target).get().changes.map(\.to) == ["Yalnız alt çizgi"])
        let later = try read(json(#""smartHints": "sparkles""#), into: target).get()
        #expect(later.changes.isEmpty && later.remarks.count == 1)
        #expect(read(json(#""smartHints": true"#), into: target) == .failure(.damaged(SmartKitStrings.hintsTitle.lowercased(with: Locale(identifier: "tr_TR")))))
    }

    /// feat/v2-folder-finder: "⌘-click on a folder" (Finder by default, SmartKit's own default) travels by a stable name with
    /// stable values; a file written before it has none and leaves the setting as it is; a value this version does not
    /// know is kept as it is and said so; a wrong kind is damage.
    @Test func theFolderActionTravels() throws {
        #expect(SettingsModel().smartFolderAction == SmartSettings().folderAction && SettingsModel().smartFolderAction == .finder)
        #expect(SmartFolderAction.allCases.map(\.rawValue) == ["finder", "card"])
        #expect(SettingsKitStrings.title(of: .smartFolderAction) == SmartKitStrings.folderActionTitle)
        let source = freshModel()
        source.smartFolderAction = .card
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        // In the order of the settings: after the hints (the agents' tab follows it since feat/v2-agent-tabs, the sounds since
        // feat/v2-sounds).
        #expect(text.contains("\n    \"smartHints\": \"underlineAndTip\",\n    \"smartFolderAction\": \"card\",\n"))
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(data, into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == ["Klasöre ⌘-tık  Finder'da açar → Önizleme kartını gösterir"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        #expect(target.smartFolderAction == .card && heard == [.smartFolderAction])
        transfer.undo()
        #expect(target.smartFolderAction == .finder)
        // A file from before the setting: nothing about it, nothing changes.
        #expect(try read(json(#""smartHints": "off""#), into: target).get().changes.map(\.setting) == [.smartHints])
        #expect(try read(json(#""smartFolderAction": "card""#), into: target).get().changes.map(\.to) == ["Önizleme kartını gösterir"])
        let later = try read(json(#""smartFolderAction": "terminal""#), into: target).get()
        #expect(later.changes.isEmpty && later.remarks.count == 1)
        #expect(read(json(#""smartFolderAction": false"#), into: target)
            == .failure(.damaged(SmartKitStrings.folderActionTitle.lowercased(with: Locale(identifier: "tr_TR")))))
    }

    /// feat/v2-agent-tabs: the agents dashboard's last tab (the summary by default) travels by a stable name with the
    /// stable names of `DashboardTab`; a file from before it leaves the tab as it is; a tab this version does not know is
    /// kept as it is and said so; a wrong kind is damage.
    @Test func theAgentsTabTravels() throws {
        #expect(SettingsModel().agentsTab == .summary)
        #expect(SettingsAgentsTab.allCases.map(\.rawValue) == ["summary", "claude", "codex", "opencode", "gemini", "cursor"])
        #expect(SettingsKitStrings.title(of: .agentsTab) == "Ajanlar sekmesi")
        let source = freshModel()
        source.agentsTab = .claude
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        // After the folder action; the sounds follow it (pack9: feat/v2-sounds merged after feat/v2-agent-tabs).
        #expect(text.contains("\n    \"smartFolderAction\": \"finder\",\n    \"agentsTab\": \"claude\",\n    \"sounds\": "))
        let target = freshModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try read(data, into: target).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == ["Ajanlar sekmesi  Özet → Claude Code"])
        let (transfer, _) = state(target)
        transfer.read(try temporaryFile(data))
        transfer.apply()
        #expect(target.agentsTab == .claude && heard == [.agentsTab])
        transfer.undo()
        #expect(target.agentsTab == .summary)
        // A file from before the setting: nothing about it, nothing changes.
        #expect(try read(json(#""smartFolderAction": "card""#), into: target).get().changes.map(\.setting) == [.smartFolderAction])
        #expect(try read(json(#""agentsTab": "cursor""#), into: target).get().changes.map(\.to) == ["Cursor"])
        let later = try read(json(#""agentsTab": "aider""#), into: target).get()
        #expect(later.changes.isEmpty && later.remarks.count == 1)
        #expect(read(json(#""agentsTab": 2"#), into: target) == .failure(.damaged("ajanlar sekmesi")))
    }

    @Test func theSameSettingsChangeNothing() throws {
        let model = changedModel()
        let file = try read(SettingsTransfer.export(model, appVersion: "0.2"), into: model).get()
        #expect(file.changesNothing)
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(SettingsTransfer.export(model, appVersion: "0.2")))
        #expect(transfer.summary == "message Bu dosya hiçbir ayarı değiştirmiyor.")
    }

    @Test func previewLines() throws {
        let file = try read(json(#""theme": "nord", "fontSize": 16, "notchStatus": false, "mascot": null, "hotKey": {"keyCode": 96, "modifiers": []}"#), into: freshModel()).get()
        let lines = file.changes.map { "\($0.title)  \($0.from) → \($0.to)" }
        #expect(lines == ["Tema  Wombat → Nord", "Punto  14 pt → 16 pt", "Kısayol  F1 → F5", "Maskot  Yarasa → Yok", "Çentikte durum  Açık → Kapalı"])
    }

    // MARK: damage

    @Test func filesThatAreNotOursAreRefused() {
        #expect(read(Data("not json".utf8), into: freshModel()) == .failure(.notOurs))
        #expect(read(Data("[1, 2]".utf8), into: freshModel()) == .failure(.notOurs))
        #expect(read(Data(#"{"settings": {"theme": "nord"}}"#.utf8), into: freshModel()) == .failure(.notOurs))
        #expect(read(json(#""theme": "nord""#, format: "iterm"), into: freshModel()) == .failure(.notOurs))
        #expect(read(Data(#"{"format": "zembil-settings", "formatVersion": 1, "set"#.utf8), into: freshModel()) == .failure(.notOurs))
        #expect(SettingsTransfer.Failure.notOurs.message == "Bu bir Zembil ayar dosyası değil.")
    }

    @Test func largeFilesAreRefusedUnread() throws {
        let big = Data(repeating: 0x20, count: SettingsTransfer.largestFile + 1)
        #expect(read(big, into: freshModel()) == .failure(.tooLarge))
        let url = try temporaryFile(big)
        #expect(SettingsTransfer.read(url, into: freshModel(), catalog: catalog) == .failure(.tooLarge))
        #expect(SettingsTransfer.read(URL(fileURLWithPath: "/nonexistent/zembil.json"), into: freshModel(), catalog: catalog) == .failure(.unreadable))
    }

    @Test func aWrongKindOfValueIsDamage() {
        #expect(read(json(#""fontSize": "big""#), into: freshModel()) == .failure(.damaged("punto")))
        #expect(read(json(#""notchStatus": 1"#), into: freshModel()) == .failure(.damaged("çentikte durum")))
        #expect(read(json(#""sizes": {"ust": {"width": "x", "height": 40}}"#), into: freshModel()) == .failure(.damaged("boyut")))
        #expect(read(json(#""hotKey": {"keyCode": 96, "modifiers": ["hyper"]}"#), into: freshModel()) == .failure(.damaged("kısayol")))
        #expect(read(Data(#"{"format": "zembil-settings", "formatVersion": "1", "settings": {}}"#.utf8), into: freshModel()) == .failure(.damaged("biçim bilgisi")))
        #expect(read(Data(#"{"format": "zembil-settings", "formatVersion": 1, "settings": []}"#.utf8), into: freshModel()) == .failure(.damaged("biçim bilgisi")))
        #expect(SettingsTransfer.Failure.damaged("punto").message == "Dosya bozuk: punto okunamadı.")
    }

    @Test func aRefusedFileChangesNothing() throws {
        let model = freshModel()
        let before = SettingsSnapshot(model)
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord", "fontSize": "big""#)))
        #expect(transfer.summary == "problem Dosya bozuk: punto okunamadı.")
        transfer.apply()
        #expect(SettingsSnapshot(model) == before)
    }

    // MARK: age

    @Test func unknownNamesAreCountedMissingOnesStay() throws {
        let model = freshModel()
        model.opacity = 0.7
        let file = try read(json(#""theme": "nord", "cursorStyle": "bar", "cursorBlink": true"#), into: model).get()
        #expect(file.changes.map(\.setting) == [.theme])
        #expect(file.ignored == 2)
        #expect(file.remarks == ["Tanınmayan 2 ayar atlandı."])
        #expect(file.after.values[.opacity] == .number(0.7))
    }

    @Test func numbersAreHeldWithinTheModelsRanges() throws {
        let file = try read(json(#""fontSize": 99, "lineHeight": 0, "opacity": -1, "cornerRadius": 1e9, "notchMinimumSeconds": 600, "notchCardSeconds": -5, "sizes": {"ust": {"width": 500, "height": 3}}"#), into: freshModel()).get()
        let v = file.after.values
        #expect(v[.fontSize] == .number(20))
        #expect(v[.lineHeight] == .number(1.1))
        #expect(v[.opacity] == .number(0.5))
        #expect(v[.cornerRadius] == .number(34))
        #expect(v[.notchMinimumSeconds] == .number(60))
        #expect(v[.notchCardSeconds] == .number(0))
        guard case let .object(sizes)? = v[.size], case let .object(ust)? = sizes["ust"] else { Issue.record("no sizes"); return }
        #expect(ust == ["width": .number(100), "height": .number(28)])
    }

    @Test func partOfTheSizesLeavesTheOthers() throws {
        let model = freshModel()
        // The position's name comes from PanelKit's catalog: read in Turkish, as the words asserted below.
        let file = try LanguageScope.$code.withValue("tr") { try read(json(#""sizes": {"tam": {"width": 90, "height": 90}}"#), into: model).get() }
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""sizes": {"tam": {"width": 90, "height": 90}}"#)))
        transfer.apply()
        #expect(model.sizes[.tam] == SettingsSize(width: 90, height: 90))
        #expect(model.sizes[.ust] == SettingsModel.defaultSizes[.ust])
        #expect(file.changes.count == 1)
        // Only the size that changes is named.
        #expect(file.changes.first.map { "\($0.title)  \($0.from) → \($0.to)" } == "Boyut  Tam 100×100 → Tam 90×90")
    }

    @Test func whatThisMacCannotHaveStaysAndIsMentioned() throws {
        let model = freshModel()
        let file = try read(json(#""theme": "solarized-pink", "fontFamily": "Comic Mono", "mascot": "dragon", "backdrop": "frosted", "fontSize": 15"#), into: model).get()
        #expect(file.changes.map(\.setting) == [.fontSize])
        #expect(file.remarks == [
            "“solarized-pink” teması bu sürümde yok; tema aynı kaldı.",
            "“Comic Mono” yazı tipi bu Mac'te yüklü değil; yazı tipi aynı kaldı.",
            "Arka plan için “frosted” bu sürümde yok; aynı kaldı.",
            "“dragon” maskotu bu sürümde yok; maskot aynı kaldı.",
        ])
    }

    @Test func familiesAreMatchedWithoutCaseAndOldThemeNamesFollow() throws {
        let file = try read(json(#""fontFamily": "jetbrains mono", "theme": "tabby""#), into: freshModel()).get()
        #expect(file.after.values[.fontFamily] == .text("JetBrains Mono"))
        // "tabby" became "wombat", which is already the theme.
        #expect(file.changes.map(\.setting) == [.fontFamily])
    }

    @Test func aNewerFormatIsReadAsFarAsItGoes() throws {
        let file = try read(json(#""theme": "nord", "fontSize": "large", "glow": 3"#, version: 2), into: freshModel()).get()
        #expect(file.newerFormat)
        #expect(file.changes.map(\.setting) == [.theme])
        #expect(file.ignored == 2)
        #expect(file.remarks == ["Dosya Zembil'in daha yeni bir sürümünden; tanınan ayarlar okundu.", "Tanınmayan 2 ayar atlandı."])
    }

    @Test func aKeyThatCannotStandAloneIsKept() throws {
        let file = try read(json(#""hotKey": {"keyCode": 0, "modifiers": []}"#), into: freshModel()).get()
        #expect(file.changesNothing)
        #expect(file.remarks.count == 1)
        #expect(file.remarks[0].hasSuffix("tek başına kullanılamaz; kısayol aynı kaldı."))
        let wild = try read(json(#""hotKey": {"keyCode": 4000, "modifiers": ["command"]}"#), into: freshModel()).get()
        #expect(wild.remarks == ["Dosyadaki kısayol geçersiz; kısayol aynı kaldı."])
    }

    // MARK: applying

    @Test func aRefusedKeyLeavesTheOldOneAndTheRestApplies() throws {
        let model = freshModel()
        let (transfer, keys) = state(model, refuse: [96])
        transfer.read(try temporaryFile(json(#""theme": "nord", "hotKey": {"keyCode": 96, "modifiers": []}"#)))
        transfer.apply()
        #expect(keys() == [96])
        #expect(model.hotKey == .f1)
        #expect(model.themeID == "nord")
        #expect(transfer.summary == "applied 1 undo | F5 bu Mac'te alınamadı; kısayol F1 kaldı.")
    }

    @Test func undoBringsEverythingBack() throws {
        let model = freshModel()
        let before = SettingsSnapshot(model)
        let (transfer, keys) = state(model)
        transfer.read(try temporaryFile(SettingsTransfer.export(changedModel(), appVersion: "0.2")))
        transfer.apply()
        #expect(SettingsSnapshot(model) != before)
        transfer.undo()
        #expect(SettingsSnapshot(model) == before)
        // The new key was taken, then the old one again.
        #expect(keys() == [49, HotKeyCombo.f1.keyCode])
        #expect(transfer.summary == "message Önceki ayarlar geri geldi.")
        // Only once.
        transfer.undo()
        #expect(SettingsSnapshot(model) == before)
    }

    @Test func whatMovedAfterReadingStays() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord", "opacity": 0.9"#)))
        model.fontSize = 18
        model.opacity = 0.6
        transfer.apply()
        #expect(model.themeID == "nord")
        #expect(model.opacity == 0.9)
        #expect(model.fontSize == 18)
    }

    @Test func cancelChangesNothing() throws {
        let model = freshModel()
        let before = SettingsSnapshot(model)
        let (transfer, keys) = state(model)
        transfer.read(try temporaryFile(SettingsTransfer.export(changedModel(), appVersion: "0.2")))
        #expect(transfer.summary.hasPrefix("preview "))
        transfer.cancel()
        transfer.apply()
        #expect(SettingsSnapshot(model) == before)
        #expect(keys().isEmpty)
        #expect(transfer.summary == "idle")
    }

    @Test func exportWritesAndSays() throws {
        let model = changedModel()
        let (transfer, _) = state(model)
        let url = folder.appendingPathComponent("out.json")
        #expect(transfer.export(to: url))
        #expect(transfer.summary == "message Ayarlar kaydedildi.")
        #expect(try Data(contentsOf: url) == SettingsTransfer.export(model, appVersion: SettingsContext.bundleVersion()))
        #expect(!transfer.export(to: URL(fileURLWithPath: "/nonexistent/folder/x.json")))
        #expect(transfer.summary == "problem Dosya yazılamadı.")
    }

    // MARK: text from the file

    @Test func cleaningFollowsTheRulesOfTextFromOutside() {
        #expect(TransferText.clean("Nord\n\n\n\nyok\u{202E}karakter\u{07}") == "Nord yokkarakter")
        #expect(TransferText.clean("a\u{0}b\tc\u{2028}d\u{200B}e\u{FEFF}f\u{2066}g\u{2069}\u{200E}") == "ab c defg")
        #expect(TransferText.clean("  \u{202E}  ") == "")
        // Emoji sequences keep their joiners.
        #expect(TransferText.clean("👩‍💻") == "👩‍💻")
        // A stack of marks is cut, one character stays one character.
        let zalgo = "a" + String(repeating: "\u{0301}", count: 40)
        #expect(TransferText.clean(zalgo).unicodeScalars.count == TransferText.maxScalarsPerGrapheme)
        // Too long: start and end, the middle gives way; `limit` characters in all.
        let long = TransferText.clean(String(repeating: "x", count: 10_000) + "son")
        #expect(long.count == TransferText.valueLimit)
        #expect(long.hasPrefix("xxxx") && long.hasSuffix("son") && long.contains("…"))
        #expect(TransferText.clean("Menlo") == "Menlo")
        #expect(TransferText.clean(String(repeating: "y", count: 32)).count == 32)
    }

    @Test func longValuesInTheFileMakeShortNotes() throws {
        let x = String(repeating: "x", count: 10_000)
        let file = try read(json(#""theme": "\#(x)", "fontFamily": "\#(x)", "mascot": "\#(x)", "position": "\#(x)", "fontSize": 17"#), into: freshModel()).get()
        #expect(file.changes.map(\.setting) == [.fontSize])
        #expect(file.remarks.count == 4)
        #expect(file.remarks.allSatisfy { $0.count < 90 && $0.contains("…") })
        #expect(file.remarks.first == "“xxxxxxxxxxxxxxxx…xxxxxxxxxxxxxxx” teması bu sürümde yok; tema aynı kaldı.")
    }

    @Test func controlAndDirectionCharactersNeverReachTheSurface() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        let data = json(#""theme": "Nord\n\n\n\nyok\u202Ekarakter\u0007", "mascot": "\u202Ebat-ters\u0000", "backdrop": "a\u2066b", "fontSize": 17"#)
        // A name that would show "exe.txt" for "txt.exe".
        transfer.read(try temporaryFile(data, name: "rtl-\u{202E}txt.exe.json"))
        guard case let .preview(file, name) = transfer.phase else { Issue.record("no preview: \(transfer.summary)"); return }
        #expect(name == "rtl-txt.exe")
        #expect(file.remarks == [
            "“Nord yokkarakter” teması bu sürümde yok; tema aynı kaldı.",
            "Arka plan için “ab” bu sürümde yok; aynı kaldı.",
            "“bat-ters” maskotu bu sürümde yok; maskot aynı kaldı.",
        ])
        let shown = ([name] + file.remarks + file.changes.flatMap { [$0.from, $0.to] }).joined()
        #expect(!shown.unicodeScalars.contains { $0.properties.generalCategory == .control || $0.properties.generalCategory == .format })
    }

    @Test func withoutAListNamesNoFontCouldHaveStay() throws {
        let open = TransferCatalog(fontFamilies: [], mascots: [])
        let fine = try SettingsTransfer.read(json(#""fontFamily": "Iosevka Term", "mascot": "owl""#), into: freshModel(), catalog: open).get()
        #expect(fine.after.values[.fontFamily] == .text("Iosevka Term"))
        #expect(fine.after.values[.mascot] == .text("owl"))
        let odd = try SettingsTransfer.read(json(#""fontFamily": "Menlo\u202E\nfont-size = 99", "mascot": "\#(String(repeating: "m", count: 500))""#), into: freshModel(), catalog: open).get()
        #expect(odd.changesNothing)
        #expect(odd.remarks.first == "“Menlo font-size = 99” yazı tipi bu Mac'te yüklü değil; yazı tipi aynı kaldı.")
        #expect(odd.remarks.count == 2)
    }

    @Test func aModifierAloneIsNoKey() throws {
        // 56 is ⇧ by itself: there is no key to name.
        let file = try read(json(#""hotKey": {"keyCode": 56, "modifiers": []}"#), into: freshModel()).get()
        #expect(file.remarks == ["Dosyadaki kısayol geçersiz; kısayol aynı kaldı."])
        let escape = try read(json(#""hotKey": {"keyCode": 53, "modifiers": []}"#), into: freshModel()).get()
        #expect(escape.remarks == ["Dosyadaki kısayol geçersiz; kısayol aynı kaldı."])
    }

    /// In the settings window at its smallest (since feat/v2-settings-window; the surface's version held the card under
    /// its header): the card is held at the pane's foot, its buttons inside the window under the title, and closing the
    /// window lets the file go, as Cancel would.
    @Test func aLongFileLeavesTheTitleAndTheButtonsInSight() throws {
        let model = freshModel()
        let view = SettingsWindowView(model: model, context: SettingsContext(fontFamilies: ["Menlo"], mascots: [MascotChoice(id: "bat", name: "Yarasa")]))
        view.reduceMotionOverride = true
        let size = SettingsWindowMetrics.minimumSize
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        let x = String(repeating: "x", count: 10_000)
        // Every note there can be, each from a long value, and more lines than the card shows.
        let settings = #""theme": "\#(x)", "fontFamily": "\#(x)", "mascot": "\#(x)", "backdrop": "\#(x)", "position": "\#(x)", "mascotPlace": "\#(x)", "#
            + #""mascotEnergy": "\#(x)", "hotKey": {"keyCode": 56, "modifiers": []}, "fontSize": 17, "lineHeight": 1.6, "opacity": 0.6, "cornerRadius": 20, "#
            + #""notchStatus": false, "notchHoverDetails": false, "a": 1"#
        view.importSettings(from: try temporaryFile(json(settings, version: 2)))
        #expect(view.transferSummary.hasPrefix("preview "))
        for _ in 0 ..< 4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        // Uygula is inside the window, under the title strip.
        let apply = try #require(view.focusOrder().first { $0.accessibilityLabel() == "Uygula" })
        let frame = apply.convert(apply.bounds, to: view)
        #expect(view.bounds.contains(frame))
        #expect(frame.maxY <= size.height - SettingsWindowMetrics.titleBar, "\(frame)")
        // Closing the window lets the file go, as Vazgeç would.
        view.removeFromSuperview()
        #expect(view.transferSummary == "idle")
    }

    @Test func roomForTheChangingPart() {
        #expect(FootMetrics.scrollRoom(.infinity) == FootMetrics.tallest)
        #expect(FootMetrics.scrollRoom(1000) == FootMetrics.tallest)
        #expect(FootMetrics.scrollRoom(400) == 400 - FootMetrics.keepAbove - FootMetrics.cardChrome)
        #expect(FootMetrics.scrollRoom(120) == 48)
    }

    // MARK: undo, count, export

    @Test func undoLeavesWhatWasMovedByHand() throws {
        let model = freshModel()
        let before = SettingsSnapshot(model)
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord", "opacity": 0.9, "sizes": {"tam": {"width": 90, "height": 90}, "orta": {"width": 60, "height": 50}}"#)))
        transfer.apply()
        #expect(transfer.summary == "applied 3 undo")
        // By hand, after Uygula: one value the file wrote, one it did not, one of the three sizes.
        model.opacity = 0.6
        model.fontSize = 18
        model.sizes[.tam] = SettingsSize(width: 80, height: 80)
        transfer.undo()
        #expect(model.themeID == "wombat")
        #expect(model.opacity == 0.6)
        #expect(model.fontSize == 18)
        #expect(model.sizes[.tam] == SettingsSize(width: 80, height: 80))
        #expect(model.sizes[.orta] == SettingsModel.defaultSizes[.orta])
        #expect(model.sizes[.ust] == SettingsModel.defaultSizes[.ust])
        #expect(transfer.summary == "message Önceki ayarlar geri geldi.")
        #expect(SettingsSnapshot(model) != before)
    }

    @Test func undoWithNothingLeftToTakeBackSaysSo() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""opacity": 0.9"#)))
        transfer.apply()
        model.opacity = 0.7
        transfer.undo()
        #expect(model.opacity == 0.7)
        #expect(transfer.summary == "message Hiçbir ayar değişmedi.")
    }

    @Test func aSizeMovedBeforeUygulaStays() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""sizes": {"tam": {"width": 90, "height": 90}}"#)))
        model.sizes[.ust] = SettingsSize(width: 50, height: 30)
        transfer.apply()
        #expect(model.sizes[.tam] == SettingsSize(width: 90, height: 90))
        #expect(model.sizes[.ust] == SettingsSize(width: 50, height: 30))
    }

    @Test func theCountIsWhatChanged() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord", "fontSize": 17"#)))
        // Moved to the file's value by hand while the preview was open.
        model.themeID = "nord"
        transfer.apply()
        #expect(transfer.summary == "applied 1 undo")
        transfer.undo()
        #expect(model.fontSize == 14)
        #expect(model.themeID == "nord")
    }

    @Test func savingAfterUygulaKeepsGeriAl() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord""#)))
        transfer.apply()
        let backup = folder.appendingPathComponent("backup.json")
        #expect(transfer.export(to: backup))
        #expect(transfer.summary == "applied 1 undo exported")
        #expect(try Data(contentsOf: backup) == SettingsTransfer.export(model, appVersion: SettingsContext.bundleVersion()))
        #expect(!transfer.export(to: URL(fileURLWithPath: "/nonexistent/folder/x.json")))
        #expect(transfer.summary == "applied 1 undo export failed")
        transfer.undo()
        #expect(model.themeID == "wombat")
        // With nothing to take back, a save says so on its own.
        #expect(transfer.export(to: backup))
        #expect(transfer.summary == "message Ayarlar kaydedildi.")
    }

    @Test func closingTheSurfaceLetsAPreviewGoButNotGeriAl() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord""#)))
        transfer.surfaceClosed()
        #expect(transfer.summary == "idle")
        transfer.apply()
        #expect(model.themeID == "wombat")
        transfer.read(try temporaryFile(json(#""theme": "nord""#)))
        transfer.apply()
        transfer.surfaceClosed()
        #expect(transfer.summary == "applied 1 undo")
    }
}
