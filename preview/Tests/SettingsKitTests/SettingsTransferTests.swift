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
        m.sizes = [.ust: SettingsSize(width: 63.472811234, height: 41.5), .orta: SettingsSize(width: 55, height: 60, drop: 50), .free: SettingsSize(width: 44, height: 33, place: 12.3456789, drop: 87.6), .tam: SettingsSize(width: 99, height: 98)]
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
        m.hideOnFocusLoss = true
        m.edgeOnFocusLoss = false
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
                                        "soundCommandFailed", "soundBell", "soundAccountSwitched", "soundUpdateReady", "restoreTabs",
                                        "hideOnFocusLoss", "edgeOnFocusLoss"])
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
        // Nothing of the accounts either (they belong to the Mac and its keychain): no names, no order, no "Use in auto-switch".
        for word in ["@", "oauth", "accounts.json", "inRotation", "priority\"", "\"accounts\":", "email"] { #expect(!text.contains(word), "\(word)") }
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
    }

    /// A file from before the edge holds only `hideOnFocusLoss`: it says nothing about the edge, so this Mac's own answer to
    /// that stays, whichever it is.
    @Test func aFileFromBeforeTheEdgeLeavesItAsItIs() throws {
        for edge in [true, false] {
            let model = freshModel()
            model.edgeOnFocusLoss = edge
            let old = json(#""hideOnFocusLoss": true"#)
            let file = try read(old, into: model).get()
            #expect(file.changes.map(\.setting) == [.hideOnFocusLoss] && file.ignored == 0 && file.remarks.isEmpty)
            let (transfer, _) = state(model)
            transfer.read(try temporaryFile(old))
            transfer.apply()
            #expect(model.hideOnFocusLoss && model.edgeOnFocusLoss == edge && model.onFocusLoss == (edge ? .edge : .hide))
        }
    }

    /// The editor for ⌘O travels also when this Mac lacks it or this version does not know it (⌘O then uses the first
    /// installed one); a page of control characters is damage.
    @Test func theEditorTravelsByItsOwnName() throws {
        // Read as the editor's own id, as its tile stores it: Sublime Text 3 and 4 are one editor.
        let known = try read(json(#""smartEditor": "com.sublimetext.3""#), into: freshModel()).get()
        #expect(known.after.values[.smartEditor] == .text("com.sublimetext.4") && known.changes.map(\.to) == ["Sublime Text"])
        #expect(try read(json(#""smartEditor": "com.example.Editor""#), into: freshModel()).get().changes.map(\.to) == ["com.example.Editor"])
        #expect(read(json(#""smartEditor": "a\u0007b""#), into: freshModel()) == .failure(.damaged(SettingsTransfer.Failure.inSentence(SmartKitStrings.editorTitle))))
    }

    /// A choice made in a later version keeps the present one and is said; the words themselves are the file's format.
    @Test func anUnknownChoiceKeepsThePresentOne() throws {
        for name in ["tabTitle", "backdrop", "position", "mascotPlace", "mascotEnergy", "accountsMenuBarShows", "accountsStrategy", "smartHints", "smartFolderAction", "agentsTab"] {
            let file = try read(json("\"\(name)\": \"sparkles\""), into: changedModel()).get()
            #expect(file.changesNothing && file.remarks.count == 1 && file.remarks[0].contains("sparkles"), "\(name): \(file.remarks)")
        }
        // The app stores the same words, and hands the energy's to NotchKit and the tab title's to SessionKit: a word that
        // changed would lose the choice without a sound.
        #expect(SettingsTabTitle.allCases.map(\.rawValue) == ["automatic", "folder", "path", "program"])
        #expect(SettingsMascotEnergy.allCases.map(\.rawValue) == ["calm", "normal", "playful"])
        #expect(SwitchStrategy.allCases.map(\.rawValue) == ["priority", "mostRoom"])
        #expect(SmartHoverHints.allCases.map(\.rawValue) == ["off", "underline", "underlineAndTip"])
        #expect(SmartFolderAction.allCases.map(\.rawValue) == ["finder", "card"])
        #expect(SettingsAgentsTab.allCases.map(\.rawValue) == ["summary", "claude", "codex", "opencode", "gemini", "cursor"])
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
        // No setting is a list.
        for field in SettingsTransfer.fields {
            #expect(read(json("\"\(field.name)\": [1]"), into: freshModel()) == .failure(.damaged(SettingsTransfer.Failure.inSentence(field.title))), "\(field.name)")
        }
        #expect(read(json(#""fontSize": "big""#), into: freshModel()) == .failure(.damaged("punto")))
        #expect(read(json(#""notchStatus": 1"#), into: freshModel()) == .failure(.damaged("çentikte durum")))
        #expect(read(json(#""sizes": {"ust": {"width": "x", "height": 40}}"#), into: freshModel()) == .failure(.damaged("boyut")))
        #expect(read(json(#""hotKey": {"keyCode": 96, "modifiers": ["hyper"]}"#), into: freshModel()) == .failure(.damaged("kısayol")))
        #expect(read(Data(#"{"format": "zembil-settings", "formatVersion": "1", "settings": {}}"#.utf8), into: freshModel()) == .failure(.damaged("biçim bilgisi")))
        #expect(read(Data(#"{"format": "zembil-settings", "formatVersion": 1, "settings": []}"#.utf8), into: freshModel()) == .failure(.damaged("biçim bilgisi")))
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
        let file = try read(json(#""fontSize": 99, "lineHeight": 0, "opacity": -1, "cornerRadius": 1e9, "notchMinimumSeconds": 600, "notchCardSeconds": -5, "accountsFiveHourLine": 120, "accountsMinimumGain": -4, "accountsStaleMinutes": 1, "sizes": {"ust": {"width": 500, "height": 3}}"#), into: freshModel()).get()
        let v = file.after.values
        #expect(v[.fontSize] == .number(20))
        #expect(v[.lineHeight] == .number(1.1))
        #expect(v[.opacity] == .number(0.5))
        #expect(v[.cornerRadius] == .number(34))
        #expect(v[.notchMinimumSeconds] == .number(60))
        #expect(v[.notchCardSeconds] == .number(0))
        #expect(v[.accountsFiveHourLine] == .number(SettingsLimits.accountsLine.upperBound))
        #expect(v[.accountsMinimumGain] == .number(0))
        #expect(v[.accountsStaleMinutes] == .number(SettingsLimits.accountsStaleMinutes.lowerBound))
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
        // 56 is ⇧ by itself, 53 Esc: there is no key to name.
        for code in [56, 53] {
            let bare = try read(json("\"hotKey\": {\"keyCode\": \(code), \"modifiers\": []}"), into: freshModel()).get()
            #expect(bare.remarks == ["Dosyadaki kısayol geçersiz; kısayol aynı kaldı."], "\(code)")
        }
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

    /// A free panel travels with its place. A file that knows none, as every file before 1.0.2, says nothing about it; one that
    /// brings a free panel without its place, or with a word for it, is damaged.
    @Test func aFreePanelTravelsWithItsPlace() throws {
        let model = freshModel()
        model.sizes[.free] = SettingsSize(width: 60, height: 50, place: 0, drop: 100)
        model.position = .free
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""sizes": {"ust": {"width": 70, "height": 50}}"#)))
        transfer.apply()
        #expect(model.position == .free && model.size == SettingsSize(width: 60, height: 50, place: 0, drop: 100))
        #expect(model.sizes[.ust] == SettingsSize(width: 70, height: 50))
        let file = try LanguageScope.$code.withValue("en") {
            try read(json(#""sizes": {"free": {"width": 60, "height": 50, "place": 900, "drop": 25}}"#), into: model).get()
        }
        #expect(file.changes.first.map { "\($0.from) → \($0.to)" } == "Free 60×50 ↔ 0% ↕ 100% → Free 60×50 ↔ 100% ↕ 25%")
        let first = try LanguageScope.$code.withValue("en") {
            try read(json(#""sizes": {"free": {"width": 60, "height": 50, "place": 0, "drop": 25}}"#), into: freshModel()).get()
        }
        #expect(first.changes.first.map { "\($0.from) → \($0.to)" } == "– → Free 60×50 ↔ 0% ↕ 25%")
        for broken in [#"{"width": 60, "height": 50}"#, #"{"width": 60, "height": 50, "place": "left", "drop": 0}"#] {
            guard case .failure(.damaged) = read(json("\"sizes\": {\"free\": \(broken)}"), into: model) else { Issue.record("\(broken)"); continue }
        }
    }

    @Test func whatMovedAfterReadingStays() throws {
        let model = freshModel()
        let (transfer, _) = state(model)
        transfer.read(try temporaryFile(json(#""theme": "nord", "opacity": 0.9, "sizes": {"tam": {"width": 90, "height": 90}}"#)))
        model.fontSize = 18
        model.opacity = 0.6
        model.sizes[.ust] = SettingsSize(width: 50, height: 30)
        transfer.apply()
        #expect(model.themeID == "nord")
        #expect(model.opacity == 0.9)
        #expect(model.fontSize == 18)
        #expect(model.sizes[.tam] == SettingsSize(width: 90, height: 90))
        #expect(model.sizes[.ust] == SettingsSize(width: 50, height: 30))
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
        settle(view) { view.focusOrder().contains { $0.accessibilityLabel() == "Uygula" } }
        // Uygula is inside the window, under the title strip.
        let apply = try #require(view.focusOrder().first { $0.accessibilityLabel() == "Uygula" })
        let frame = apply.convert(apply.bounds, to: view)
        #expect(view.bounds.contains(frame))
        #expect(frame.maxY <= size.height - SettingsWindowMetrics.titleBar, "\(frame)")
        // Closing the window lets the file go, as Vazgeç would.
        view.removeFromSuperview()
        #expect(view.transferSummary == "idle")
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
        // Nothing left to take back: it says so.
        transfer.read(try temporaryFile(json(#""opacity": 0.9"#)))
        transfer.apply()
        model.opacity = 0.7
        transfer.undo()
        #expect(model.opacity == 0.7 && transfer.summary == "message Hiçbir ayar değişmedi.")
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
