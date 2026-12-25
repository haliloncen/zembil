import AccountKit
import AccountViewKit
import Foundation
import HotKeyKit
import LocaleKit
import PanelKit
import SmartKit
import SoundKit

/// One value of a settings file, as JSON has it.
public indirect enum TransferValue: Equatable, Sendable {
    case number(Double), text(String), flag(Bool), null
    case object([String: TransferValue])
    case list([TransferValue])
}

/// What the reader needs to know about this Mac: which fonts and characters exist here.
public struct TransferCatalog: Sendable {
    /// Installed families. Empty: every family is taken as it is.
    public var fontFamilies: [String]
    public var mascots: [MascotChoice]
    /// The sounds this Mac has, by name (`SoundCatalog.all`). Empty: every clean name is taken as it is.
    public var sounds: [String]

    public init(fontFamilies: [String], mascots: [MascotChoice], sounds: [String] = []) {
        self.fontFamilies = fontFamilies
        self.mascots = mascots
        self.sounds = sounds
    }
}

/// One setting in the file: its stable name, its title in the language shown, and how it is read, written and described. Every
/// `SettingsChange.Setting` has exactly one entry; the switch in `field(_:)` does not compile without it.
struct TransferField {
    enum Decoded: Equatable {
        case value(TransferValue)
        /// Understood, but this Mac cannot have it: the current value stays, and the note says why.
        case kept(String)
        /// Understood in part: this much travels, and the note says what stays (a sound's switch, but not its sound).
        case partly(TransferValue, String)
        /// Not the kind of value this name holds.
        case damaged
    }

    let setting: SettingsChange.Setting
    let name: String
    /// Worked out each time: the table is made once, the language may differ (tests, pictures).
    var title: String { SettingsKitStrings.title(of: setting) }
    let read: @MainActor (SettingsModel) -> TransferValue
    let write: @MainActor (SettingsModel, TransferValue) -> Void
    /// From the file to the form `read` returns, within the model's ranges.
    let decode: @MainActor (TransferValue, TransferCatalog) -> Decoded
    let describe: @MainActor (TransferValue, TransferCatalog) -> String
    /// What the file carries in addition to `read`, for a person reading it.
    var export: @MainActor (SettingsModel) -> TransferValue

    init(_ setting: SettingsChange.Setting, _ name: String,
         read: @escaping @MainActor (SettingsModel) -> TransferValue, write: @escaping @MainActor (SettingsModel, TransferValue) -> Void,
         decode: @escaping @MainActor (TransferValue, TransferCatalog) -> Decoded, describe: @escaping @MainActor (TransferValue, TransferCatalog) -> String,
         export: (@MainActor (SettingsModel) -> TransferValue)? = nil) {
        self.setting = setting
        self.name = name
        self.read = read
        self.write = write
        self.decode = decode
        self.describe = describe
        self.export = export ?? read
    }
}

/// Reading and writing settings files: JSON with a format marker and version, every setting by a stable name.
public enum SettingsTransfer {
    public static let format = "zembil-settings"
    public static let formatVersion = 1
    /// Larger than this is not a settings file.
    public static let largestFile = 1 << 20
    /// Longer than this, or with control characters, a name from the file is no font or character there could be.
    static let nameLimit = 100

    /// The table, in the order of the surface.
    @MainActor static let fields: [TransferField] = SettingsChange.Setting.allCases.map { field($0) }

    /// "Zembil Settings 2026-12-18.json" ("Zembil Ayarları …" in Turkish), in local time. The date in digits, as files sort.
    public static func suggestedName(on date: Date = Date()) -> String {
        let day = Calendar(identifier: .gregorian).dateComponents(in: .current, from: date)
        // l10n-scan: off
        let digits = String(format: "%04d-%02d-%02d", locale: Locale(identifier: "en_US_POSIX"), day.year ?? 0, day.month ?? 0, day.day ?? 0)
        // l10n-scan: on
        return SettingsKitStrings.fileName(digits)
    }

    // MARK: writing

    @MainActor
    public static func export(_ model: SettingsModel, appVersion: String) -> Data {
        var settings: [(String, TransferValue)] = []
        for field in fields { settings.append((field.name, field.export(model))) }
        var out = "{\n"
        out += "  \"format\": \(quote(format)),\n"
        out += "  \"formatVersion\": \(formatVersion),\n"
        out += "  \"app\": \"Zembil\",\n"
        out += "  \"appVersion\": \(quote(appVersion)),\n"
        out += "  \"settings\": {\n"
        out += settings.map { "    \(quote($0.0)): \(text($0.1, indent: 4))" }.joined(separator: ",\n")
        out += "\n  }\n}\n"
        return Data(out.utf8)
    }

    /// Keys of small objects in a fixed order; the rest alphabetically.
    private static let keyOrder = PanelPreset.allCases.map(\.rawValue) + ["width", "height", "place", "drop", "keyCode", "modifiers", "label"]

    private static func text(_ value: TransferValue, indent: Int) -> String {
        switch value {
        case let .number(n): return number(n)
        case let .text(s): return quote(s)
        case let .flag(b): return b ? "true" : "false"
        case .null: return "null"
        case let .list(items): return "[" + items.map { text($0, indent: indent) }.joined(separator: ", ") + "]"
        case let .object(map):
            let keys = map.keys.sorted { a, b in
                let i = keyOrder.firstIndex(of: a) ?? keyOrder.count, j = keyOrder.firstIndex(of: b) ?? keyOrder.count
                return i != j ? i < j : a < b
            }
            // Small objects on one line, larger ones (the three sizes) one key a line.
            let nested = map.values.contains { if case .object = $0 { true } else { false } }
            let pairs = keys.map { "\(quote($0)): \(text(map[$0]!, indent: indent + 2))" }
            if !nested { return "{ " + pairs.joined(separator: ", ") + " }" }
            let pad = String(repeating: " ", count: indent + 2)
            return "{\n" + pairs.map { pad + $0 }.joined(separator: ",\n") + "\n" + String(repeating: " ", count: indent) + "}"
        }
    }

    private static func number(_ n: Double) -> String {
        guard n.isFinite else { return "0" }
        if n == n.rounded(), abs(n) < 1e15 { return String(Int(n)) }
        // The shortest text that reads back as the same number, so that a file read on the same Mac changes nothing.
        return "\(n)"
    }

    private static func quote(_ s: String) -> String {
        let data = (try? JSONSerialization.data(withJSONObject: s, options: [.fragmentsAllowed, .withoutEscapingSlashes])) ?? Data("\"\"".utf8)
        return String(decoding: data, as: UTF8.self)
    }

    // MARK: reading

    public enum Failure: Error, Equatable, Sendable {
        case tooLarge, notOurs
        /// A known name holds the wrong kind of value.
        case damaged(String)
        case unreadable

        /// One plain sentence for the surface.
        public var message: String {
            switch self {
            case .tooLarge: SettingsKitStrings.tooLarge(LocaleFormat.bytes(Int64(largestFile), locale: SettingsKitStrings.locale))
            case .notOurs: SettingsKitStrings.notOurs
            case let .damaged(title): SettingsKitStrings.damaged(title)
            case .unreadable: SettingsKitStrings.unreadable
            }
        }

        /// A setting's title inside the sentence above: in lower case where the language writes it so ("punto", "font
        /// size"); German keeps the capital of its nouns.
        static func inSentence(_ title: String) -> String {
            let locale = SettingsKitStrings.locale
            return locale.language.languageCode == .german ? title : title.lowercased(with: locale)
        }
    }

    /// Reads a file. Nothing changes yet: the result says what would.
    @MainActor
    public static func read(_ url: URL, into model: SettingsModel, catalog: TransferCatalog) -> Result<SettingsImport, Failure> {
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > largestFile { return .failure(.tooLarge) }
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return .failure(.unreadable) }
        return read(data, into: model, catalog: catalog)
    }

    @MainActor
    public static func read(_ data: Data, into model: SettingsModel, catalog: TransferCatalog) -> Result<SettingsImport, Failure> {
        guard data.count <= largestFile else { return .failure(.tooLarge) }
        guard let any = try? JSONSerialization.jsonObject(with: data), let root = any as? [String: Any],
              root["format"] as? String == format else { return .failure(.notOurs) }
        guard let version = root["formatVersion"] as? NSNumber, !isFlag(version), version.doubleValue >= 1,
              let settings = root["settings"] as? [String: Any] else { return .failure(.damaged(SettingsKitStrings.formatInformation)) }
        let newer = version.doubleValue > Double(formatVersion)

        var result = SettingsImport(before: SettingsSnapshot(model), newerFormat: newer)
        result.ignored = settings.keys.filter { key in !fields.contains { $0.name == key } }.count
        for field in fields {
            guard let raw = settings[field.name] else { continue }
            let decoded = convert(raw).map { field.decode($0, catalog) } ?? .damaged
            // An object in the file may leave parts out (one of the three sizes): those stay as they are.
            func take(_ value: TransferValue) {
                if case let .object(part) = value, case var .object(whole)? = result.before.values[field.setting] {
                    whole.merge(part) { $1 }
                    result.after.values[field.setting] = .object(whole)
                } else {
                    result.after.values[field.setting] = value
                }
            }
            switch decoded {
            case let .value(value):
                take(value)
            case let .partly(value, note):
                take(value)
                result.notes.append(note)
            case let .kept(note):
                result.notes.append(note)
            case .damaged:
                // A newer app may have changed what a name holds: read on. From this version it is damage.
                guard newer else { return .failure(.damaged(Failure.inSentence(field.title))) }
                result.ignored += 1
            }
        }
        // A file from before the automatic display (fix/v2-accounts-menubar) wrote the old default "fiveHour" for everybody
        // who never chose; every later file holds "accountsMenuBarName" beside it. Read as the stored setting is, once:
        // the old default is the new one.
        if settings["accountsMenuBarName"] == nil, settings["accountsMenuBarShows"] as? String == MenuBarDisplay.formerStandard.rawValue {
            result.after.values[.accountsMenuBarShows] = .text(MenuBarDisplay.standard.rawValue)
        }
        result.describe(catalog: catalog)
        return .success(result)
    }

    private static func isFlag(_ n: NSNumber) -> Bool { CFGetTypeID(n) == CFBooleanGetTypeID() }

    private static func convert(_ any: Any) -> TransferValue? {
        switch any {
        case is NSNull: return .null
        case let n as NSNumber: return isFlag(n) ? .flag(n.boolValue) : n.doubleValue.isFinite ? .number(n.doubleValue) : nil
        case let s as String: return .text(s)
        case let list as [Any]:
            let items = list.compactMap(convert)
            return items.count == list.count ? .list(items) : nil
        case let map as [String: Any]:
            var out: [String: TransferValue] = [:]
            for (key, value) in map {
                guard let v = convert(value) else { return nil }
                out[key] = v
            }
            return .object(out)
        default: return nil
        }
    }
}

/// Every setting's value at one moment, in the file's form.
public struct SettingsSnapshot: Equatable, Sendable {
    var values: [SettingsChange.Setting: TransferValue]

    @MainActor
    public init(_ model: SettingsModel) {
        values = Dictionary(uniqueKeysWithValues: SettingsTransfer.fields.map { ($0.setting, $0.read(model)) })
    }
}

/// What a file would change, before anything does.
public struct SettingsImport: Equatable, Sendable {
    /// One line of the preview: "Theme  Wombat → Nord".
    public struct Change: Equatable, Sendable {
        public var setting: SettingsChange.Setting
        public var title: String
        public var from: String
        public var to: String
    }

    public var before: SettingsSnapshot
    /// `before` with the file's values on top.
    public var after: SettingsSnapshot
    public internal(set) var changes: [Change] = []
    /// What could not be taken over, one sentence each.
    public internal(set) var notes: [String] = []
    /// Names this version does not know, and values of a newer format it could not read.
    public internal(set) var ignored = 0
    public let newerFormat: Bool

    init(before: SettingsSnapshot, newerFormat: Bool) {
        self.before = before
        after = before
        self.newerFormat = newerFormat
    }

    public var changesNothing: Bool { changes.isEmpty }

    /// A value in the preview: "Top 100×40, Center 70×60, Full 100×100, Free 40×50 ↔ 100% ↕ 100%" fits.
    static let describedLimit = 80

    /// The file's value for one setting, over the values there are now. Of the three sizes, only those the file changes:
    /// a size moved since the file was read stays.
    func value(of setting: SettingsChange.Setting, over now: SettingsSnapshot) -> TransferValue? {
        guard let new = after.values[setting] else { return nil }
        guard setting == .size, case let .object(read)? = before.values[setting], case let .object(file) = new,
              case var .object(current)? = now.values[setting] else { return new }
        for (key, value) in file where read[key] != value { current[key] = value }
        return .object(current)
    }

    @MainActor
    mutating func describe(catalog: TransferCatalog) {
        changes = SettingsTransfer.fields.compactMap { field in
            guard var old = before.values[field.setting], var new = after.values[field.setting], old != new else { return nil }
            // Of the three sizes, only those that change.
            if field.setting == .size, case var .object(a) = old, case var .object(b) = new {
                for key in a.keys where a[key] == b[key] { a[key] = nil; b[key] = nil }
                (old, new) = (.object(a), .object(b))
            }
            // Cleaned like any text from outside, even though only known values get this far.
            return Change(setting: field.setting, title: field.title, from: TransferText.clean(field.describe(old, catalog), limit: Self.describedLimit),
                          to: TransferText.clean(field.describe(new, catalog), limit: Self.describedLimit))
        }
    }

    /// The sentences under the changes: what stayed, what was skipped.
    public var remarks: [String] {
        var out = notes
        if newerFormat { out.append(SettingsKitStrings.newerVersion) }
        if ignored > 0 { out.append(SettingsKitStrings.skipped(ignored)) }
        return out
    }
}

// MARK: - the table

extension SettingsTransfer {
    // swiftlint:disable:next function_body_length cyclomatic_complexity
    @MainActor static func field(_ setting: SettingsChange.Setting) -> TransferField {
        switch setting {
        case .theme:
            return TransferField(setting, "theme", read: { .text($0.themeID) }, write: { m, v in v.text.map { m.themeID = $0 } },
                                 decode: { v, _ in
                                     guard let id = v.text else { return .damaged }
                                     guard let theme = ThemeCatalog.find(id) else { return .kept(SettingsKitStrings.themeMissing(TransferText.clean(id))) }
                                     return .value(.text(theme.id))
                                 },
                                 describe: { v, _ in v.text.map { ThemeCatalog.find($0)?.name ?? $0 } ?? "" })
        case .fontFamily:
            return TransferField(setting, "fontFamily", read: { .text($0.fontFamily) }, write: { m, v in v.text.map { m.fontFamily = $0 } },
                                 decode: { v, catalog in
                                     guard let family = v.text?.trimmingCharacters(in: .whitespacesAndNewlines), !family.isEmpty else { return .damaged }
                                     let missing = TransferField.Decoded.kept(SettingsKitStrings.fontMissing(TransferText.clean(family)))
                                     // Without a list every family is taken, but not one no font can have: control characters, a page of text.
                                     if catalog.fontFamilies.isEmpty { return TransferText.isClean(family, limit: nameLimit) ? .value(.text(family)) : missing }
                                     // Names are compared without regard to case: "Jetbrains Mono" is the same family.
                                     guard let here = catalog.fontFamilies.first(where: { $0.caseInsensitiveCompare(family) == .orderedSame }) else { return missing }
                                     return .value(.text(here))
                                 },
                                 describe: { v, _ in v.text ?? "" })
        case .fontSize:
            return number(setting, "fontSize", \.fontSize, SettingsLimits.fontSize) { SettingsKitStrings.points(short($0)) }
        case .lineHeight:
            return number(setting, "lineHeight", \.lineHeight, SettingsLimits.lineHeight) { Readout.plain($0, decimals: 2) }
        case .tabTitle:
            return choice(setting, "tabTitle", \.tabTitle)
        case .backdrop:
            return choice(setting, "backdrop", \.backdrop)
        case .opacity:
            return number(setting, "opacity", \.opacity, SettingsLimits.opacity) { Readout.percent($0 * 100) }
        case .position:
            return choice(setting, "position", \.position)
        case .size:
            return sizes(setting)
        case .cornerRadius:
            return number(setting, "cornerRadius", \.cornerRadius, SettingsLimits.cornerRadius) { SettingsKitStrings.points(short($0)) }
        case .hotKey:
            return hotKey(setting)
        case .mascot:
            return TransferField(setting, "mascot", read: { $0.mascotID.map(TransferValue.text) ?? .null },
                                 write: { m, v in m.mascotID = v.text },
                                 decode: { v, catalog in
                                     if v == .null { return .value(.null) }
                                     guard let id = v.text else { return .damaged }
                                     let known = catalog.mascots.isEmpty ? TransferText.isClean(id, limit: nameLimit) && !id.isEmpty : catalog.mascots.contains { $0.id == id }
                                     guard known else { return .kept(SettingsKitStrings.mascotMissing(TransferText.clean(id))) }
                                     return .value(.text(id))
                                 },
                                 describe: { v, catalog in v.text.map { id in catalog.mascots.first { $0.id == id }?.name ?? id } ?? SettingsKitStrings.noMascot })
        case .mascotPlace:
            return choice(setting, "mascotPlace", \.mascotPlace)
        case .mascotEnergy:
            return choice(setting, "mascotEnergy", \.mascotEnergy)
        case .notchStatus:
            return flag(setting, "notchStatus", \.notchStatus)
        case .notchHoverDetails:
            return flag(setting, "notchHoverDetails", \.notchHoverDetails)
        case .notchMinimumSeconds:
            return number(setting, "notchMinimumSeconds", \.notchMinimumSeconds, SettingsLimits.minimumSeconds) { SettingsKitStrings.seconds(short($0)) }
        case .notchCardSeconds:
            return number(setting, "notchCardSeconds", \.notchCardSeconds, SettingsLimits.cardSeconds) { $0 == 0 ? SettingsKitStrings.off : SettingsKitStrings.seconds(short($0)) }
        case .capsuleWithoutNotch:
            return flag(setting, "capsuleWithoutNotch", \.capsuleWithoutNotch)
        case .claudeAccounts:
            // Only the switch travels: the accounts themselves (names, e-mails, logins) belong to this Mac and its keychain.
            return flag(setting, "claudeAccounts", \.claudeAccounts)
        // Claude accounts (accounts2): the menu bar item and the auto-switch rules travel; the accounts, their order and
        // which of them auto-switch may use stay with the accounts on this Mac.
        case .accountsMenuBar:
            return flag(setting, "accountsMenuBar", \.accountsMenuBar)
        case .accountsMenuBarShows:
            return choice(setting, "accountsMenuBarShows", \.accountsMenuBarShows)
        case .accountsMenuBarName:
            return flag(setting, "accountsMenuBarName", \.accountsMenuBarName)
        case .accountsFiveHourLine:
            return number(setting, "accountsFiveHourLine", \.accountsFiveHourLine, SettingsLimits.accountsLine) { Readout.percent($0) }
        case .accountsWeeklyLine:
            return number(setting, "accountsWeeklyLine", \.accountsWeeklyLine, SettingsLimits.accountsLine) { Readout.percent($0) }
        case .accountsStrategy:
            return choice(setting, "accountsStrategy", \.accountsStrategy)
        case .accountsReturnToPriority:
            return flag(setting, "accountsReturnToPriority", \.accountsReturnToPriority)
        case .accountsMinimumGain:
            return number(setting, "accountsMinimumGain", \.accountsMinimumGain, SettingsLimits.accountsGain) { AccountStrings.points(Int($0.rounded())) }
        case .accountsPauseMinutes:
            return number(setting, "accountsPauseMinutes", \.accountsPauseMinutes, SettingsLimits.accountsPauseMinutes) {
                $0 == 0 ? AccountStrings.noPause : LocaleFormat.duration($0 * 60, locale: SettingsKitStrings.locale)
            }
        case .accountsStaleMinutes:
            return number(setting, "accountsStaleMinutes", \.accountsStaleMinutes, SettingsLimits.accountsStaleMinutes) { LocaleFormat.duration($0 * 60, locale: SettingsKitStrings.locale) }
        case .smartLinks:
            return flag(setting, "smartLinks", \.smartLinks)
        case .smartEditor:
            // Any editor id travels, also one this Mac lacks or this version does not know: ⌘O then uses the first installed
            // known editor, as the settings show (`EditorCatalog.effective`), and a later install or version picks it up.
            return TransferField(setting, "smartEditor", read: { .text($0.smartEditor) },
                                 write: { m, v in v.text.map { m.smartEditor = $0 } },
                                 decode: { v, _ in
                                     guard let id = v.text?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty,
                                           TransferText.isClean(id, limit: nameLimit) else { return .damaged }
                                     return .value(.text(EditorCatalog.editor(id)?.id ?? id))
                                 },
                                 describe: { v, _ in v.text.map { EditorCatalog.editor($0)?.name ?? $0 } ?? "" })
        case .smartHints:
            return choice(setting, "smartHints", \.smartHints)
        case .smartFolderAction:
            return choice(setting, "smartFolderAction", \.smartFolderAction)
        case .agentsTab:
            // The tab the agents dashboard opens on (feat/v2-agent-tabs); an agent this version does not know is kept as it is.
            return choice(setting, "agentsTab", \.agentsTab)
        // feat/v2-sounds. The app's stored defaults use the same names.
        case .sounds:
            return flag(setting, "sounds", \.soundsEnabled)
        case .soundVolume:
            return number(setting, "soundVolume", \.soundVolume, SettingsLimits.soundVolume) { Readout.percent($0 * 100) }
        case .soundsWhenLooking:
            return flag(setting, "soundsWhenLooking", \.soundsWhenLooking)
        case .soundNeedsYou: return sound(setting, .needsYou)
        case .soundAgentFinished: return sound(setting, .agentFinished)
        case .soundCommandFinished: return sound(setting, .commandFinished)
        case .soundCommandFailed: return sound(setting, .commandFailed)
        case .soundBell: return sound(setting, .bell)
        case .soundAccountSwitched: return sound(setting, .accountSwitched)
        case .soundUpdateReady: return sound(setting, .updateReady)
        // feat/session-restore: the switch travels; the tabs themselves belong to this Mac.
        case .restoreTabs:
            return flag(setting, "restoreTabs", \.restoreTabs)
        case .hideOnFocusLoss:
            return flag(setting, "hideOnFocusLoss", \.hideOnFocusLoss)
        case .edgeOnFocusLoss:
            return flag(setting, "edgeOnFocusLoss", \.edgeOnFocusLoss)
        }
    }

    /// The file's name of an event's choice: "soundNeedsYou" … (`SoundEvent`'s raw value with a capital).
    public static func soundName(_ event: SoundEvent) -> String { "sound" + event.rawValue.prefix(1).uppercased() + event.rawValue.dropFirst() }

    /// One event's choice: `{ "on": true, "sound": "Glass" }`; an empty sound is "None". A part the file leaves out stays as
    /// it is. A sound this Mac does not have keeps the current one, with a sentence, as a font does.
    @MainActor private static func sound(_ setting: SettingsChange.Setting, _ event: SoundEvent) -> TransferField {
        let path = SettingsModel.soundPath(event)
        func value(_ choice: EventSound) -> TransferValue { .object(["on": .flag(choice.isOn), "sound": .text(choice.name)]) }
        return TransferField(setting, soundName(event), read: { value($0[keyPath: path]) },
                             write: { m, v in
                                 guard case let .object(map) = v else { return }
                                 var choice = m[keyPath: path]
                                 if let on = map["on"]?.flag { choice.isOn = on }
                                 if let name = map["sound"]?.text { choice.name = name }
                                 m[keyPath: path] = choice
                             },
                             decode: { v, catalog in
                                 guard case let .object(map) = v else { return .damaged }
                                 var out: [String: TransferValue] = [:]
                                 if let on = map["on"] {
                                     guard on.flag != nil else { return .damaged }
                                     out["on"] = on
                                 }
                                 if let entry = map["sound"] {
                                     guard let name = entry.text?.trimmingCharacters(in: .whitespacesAndNewlines) else { return .damaged }
                                     let known = name.isEmpty || (catalog.sounds.isEmpty ? TransferText.isClean(name, limit: nameLimit) : catalog.sounds.contains(name))
                                     guard known else {
                                         // The switch still travels; only the sound stays as it is.
                                         let note = SettingsKitStrings.soundMissing(TransferText.clean(name))
                                         return out.isEmpty ? .kept(note) : .partly(.object(out), note)
                                     }
                                     out["sound"] = .text(name)
                                 }
                                 return .value(.object(out))
                             },
                             describe: { v, _ in
                                 guard case let .object(map) = v else { return "" }
                                 if map["on"]?.flag == false { return SettingsKitStrings.off }
                                 let name = map["sound"]?.text ?? ""
                                 return name.isEmpty ? SettingsKitStrings.noSound : name
                             })
    }

    /// Whole numbers without decimals, others with one place: "14", "14.5" ("14,5" in Turkish).
    static func short(_ v: Double) -> String { Readout.plain(v, decimals: v == v.rounded() ? 0 : 1) }

    @MainActor private static func number(_ setting: SettingsChange.Setting, _ name: String, _ path: ReferenceWritableKeyPath<SettingsModel, Double>,
                               _ range: ClosedRange<Double>, _ format: @escaping @MainActor (Double) -> String) -> TransferField {
        TransferField(setting, name, read: { .number($0[keyPath: path]) }, write: { m, v in v.number.map { m[keyPath: path] = $0 } },
                      decode: { v, _ in v.number.map { .value(.number(range.clamp($0))) } ?? .damaged },
                      describe: { v, _ in v.number.map(format) ?? "" })
    }

    @MainActor private static func flag(_ setting: SettingsChange.Setting, _ name: String, _ path: ReferenceWritableKeyPath<SettingsModel, Bool>) -> TransferField {
        TransferField(setting, name, read: { .flag($0[keyPath: path]) }, write: { m, v in v.flag.map { m[keyPath: path] = $0 } },
                      decode: { v, _ in v.flag.map { .value(.flag($0)) } ?? .damaged },
                      describe: { v, _ in v.flag == true ? SettingsKitStrings.on : SettingsKitStrings.off })
    }

    @MainActor private static func choice<C: Labelled>(_ setting: SettingsChange.Setting, _ name: String, _ path: ReferenceWritableKeyPath<SettingsModel, C>) -> TransferField {
        TransferField(setting, name, read: { .text($0[keyPath: path].rawValue) },
                      write: { m, v in v.text.flatMap(C.init(rawValue:)).map { m[keyPath: path] = $0 } },
                      decode: { v, _ in
                          guard let raw = v.text else { return .damaged }
                          guard C(rawValue: raw) != nil else { return .kept(SettingsKitStrings.choiceMissing(SettingsKitStrings.title(of: setting), TransferText.clean(raw))) }
                          return .value(.text(raw))
                      },
                      describe: { v, _ in v.text.flatMap(C.init(rawValue:))?.label ?? "" })
    }

    @MainActor private static func sizes(_ setting: SettingsChange.Setting) -> TransferField {
        func value(_ preset: PanelPreset, _ size: SettingsSize) -> TransferValue {
            let own: [String: TransferValue] = preset == .free ? ["place": .number(size.place), "drop": .number(size.drop)] : [:]
            return .object(own.merging(["width": .number(size.width), "height": .number(size.height)]) { $1 })
        }
        func read(_ m: SettingsModel) -> TransferValue {
            // A free panel only once there was one; it alone has a place.
            .object(Dictionary(uniqueKeysWithValues: PanelPreset.allCases.compactMap { preset in
                guard let size = m.sizes[preset] ?? SettingsModel.defaultSizes[preset] else { return nil }
                return (preset.rawValue, value(preset, size))
            }))
        }
        return TransferField(setting, "sizes", read: read,
                             write: { m, v in
                                 guard case let .object(map) = v else { return }
                                 var sizes = m.sizes
                                 // What is written is whole: without a free panel there was none ("Geri al").
                                 if map[PanelPreset.free.rawValue] == nil { sizes[.free] = nil }
                                 for preset in PanelPreset.allCases {
                                     guard case let .object(size)? = map[preset.rawValue], let w = size["width"]?.number, let h = size["height"]?.number else { continue }
                                     let place = size["place"]?.number ?? PanelSize.centred, drop = size["drop"]?.number ?? 0
                                     sizes[preset] = preset.placed(SettingsSize(width: w, height: h, place: place, drop: drop)).clamped
                                 }
                                 m.sizes = sizes
                             },
                             decode: { v, _ in
                                 // Whatever the file leaves out stays (`take`).
                                 guard case let .object(map) = v else { return .damaged }
                                 var out: [String: TransferValue] = [:]
                                 for preset in PanelPreset.allCases {
                                     guard let entry = map[preset.rawValue] else { continue }
                                     guard case let .object(size) = entry, let w = size["width"]?.number, let h = size["height"]?.number else { return .damaged }
                                     var clamped = SettingsSize(width: w, height: h)
                                     if preset == .free {
                                         guard let place = size["place"]?.number, let drop = size["drop"]?.number else { return .damaged }
                                         (clamped.place, clamped.drop) = (place, drop)
                                     }
                                     out[preset.rawValue] = value(preset, clamped.clamped)
                                 }
                                 return .value(.object(out))
                             },
                             describe: { v, _ in
                                 guard case let .object(map) = v else { return "" }
                                 // A file's first free panel comes from nothing.
                                 if map.isEmpty { return "–" }
                                 return PanelPreset.allCases.compactMap { preset in
                                     guard case let .object(size)? = map[preset.rawValue], let w = size["width"]?.number, let h = size["height"]?.number else { return nil }
                                     let words = "\(preset.label) \(Readout.plain(w.rounded()))×\(Readout.plain(h.rounded()))"
                                     // Where it stands: 0 % is the left and the top.
                                     guard let place = size["place"]?.number, let drop = size["drop"]?.number else { return words }
                                     return "\(words) ↔ \(Readout.percent(place)) ↕ \(Readout.percent(drop))"
                                 }.joined(separator: ", ")
                             })
    }

    private static let modifierNames: [(HotKeyCombo.Modifiers, String)] = [(.control, "control"), (.option, "option"), (.shift, "shift"), (.command, "command")]

    @MainActor private static func hotKey(_ setting: SettingsChange.Setting) -> TransferField {
        func value(_ combo: HotKeyCombo) -> TransferValue {
            .object(["keyCode": .number(Double(combo.keyCode)), "modifiers": .list(modifierNames.filter { combo.modifiers.contains($0.0) }.map { .text($0.1) })])
        }
        return TransferField(setting, "hotKey", read: { value($0.hotKey) },
                             write: { m, v in combo(v).map { m.hotKey = $0 } },
                             decode: { v, _ in
                                 guard case let .object(map) = v, let code = map["keyCode"]?.number, code == code.rounded(),
                                       case let .list(names) = map["modifiers"] ?? .list([]) else { return .damaged }
                                 var modifiers: HotKeyCombo.Modifiers = []
                                 for name in names {
                                     guard let known = modifierNames.first(where: { $0.1 == name.text })?.0 else { return .damaged }
                                     modifiers.insert(known)
                                 }
                                 guard (0 ... 0x7F).contains(code) else { return .kept(SettingsKitStrings.keyInvalid) }
                                 let combo = HotKeyCombo(keyCode: Int(code), modifiers: modifiers)
                                 switch combo.problem {
                                 case nil: break
                                 // A bare modifier or Escape: there is no key to name ("#56").
                                 case .notAKey: return .kept(SettingsKitStrings.keyInvalid)
                                 case .needsModifier: return .kept(SettingsKitStrings.keyNeedsModifier(combo.label))
                                 }
                                 return .value(value(combo))
                             },
                             describe: { v, _ in combo(v)?.label ?? "" },
                             export: { m in
                                 guard case var .object(map) = value(m.hotKey) else { return .null }
                                 map["label"] = .text(m.hotKey.label)
                                 return .object(map)
                             })
    }

    static func combo(_ v: TransferValue) -> HotKeyCombo? {
        guard case let .object(map) = v, let code = map["keyCode"]?.number, case let .list(names)? = map["modifiers"] else { return nil }
        var modifiers: HotKeyCombo.Modifiers = []
        for name in names { if let m = modifierNames.first(where: { $0.1 == name.text })?.0 { modifiers.insert(m) } }
        return HotKeyCombo(keyCode: Int(code), modifiers: modifiers)
    }
}

/// A choice with raw values that are stable in the file, and a label in the language shown.
protocol Labelled: RawRepresentable<String>, Sendable {
    var label: String { get }
}

extension SettingsBackdrop: Labelled {}
extension PanelPreset: Labelled {}
extension SettingsMascotPlace: Labelled {}
extension SettingsMascotEnergy: Labelled {}
extension SettingsTabTitle: Labelled {}
extension MenuBarDisplay: Labelled {}
extension SwitchStrategy: Labelled {
    public var label: String {
        switch self {
        case .priority: AccountStrings.byPriority
        case .mostRoom: AccountStrings.mostRoom
        }
    }
}
extension SmartHoverHints: Labelled {}
extension SmartFolderAction: Labelled {}
extension SettingsAgentsTab: Labelled {}

extension TransferValue {
    var text: String? { if case let .text(s) = self { s } else { nil } }
    var number: Double? { if case let .number(n) = self { n } else { nil } }
    var flag: Bool? { if case let .flag(b) = self { b } else { nil } }
}
