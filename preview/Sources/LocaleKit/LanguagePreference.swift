import Foundation
import Observation

/// "System" or one language of `AppLanguages.all`.
public enum LanguageChoice: Hashable, Sendable {
    case system
    case language(String)

    /// The value of the app's `AppleLanguages` override; nil follows the system.
    public var override: [String]? {
        switch self {
        case .system: nil
        case let .language(code): [code]
        }
    }

    /// The same choice with the shipped language's own code ("TR" and "pt_br" become "tr" and "pt-BR"); nil for a
    /// language Zembil does not ship.
    public var canonical: LanguageChoice? {
        switch self {
        case .system: .system
        case let .language(code): AppLanguages.find(code).map { .language($0.code) }
        }
    }

    /// Read back from an override. A language Zembil does not ship counts as "System".
    public init(override: [String]?) {
        guard let first = override?.first, let language = AppLanguages.find(first) else {
            self = .system
            return
        }
        self = .language(language.code)
    }
}

/// Where the choice lives. The app's own `AppleLanguages`, so that the system's bundle lookup applies it at launch.
public protocol LanguageStore: AnyObject {
    /// The app's override; nil when there is none.
    func readOverride() -> [String]?
    func writeOverride(_ languages: [String]?)
    /// The user's languages for every app, without the app's override.
    func systemLanguages() -> [String]
}

/// Keeps the choice in memory: agent runs, demos and tests never write the owner's preferences.
public final class MemoryLanguageStore: LanguageStore {
    public var stored: [String]?
    public var system: [String]

    public init(stored: [String]? = nil, system: [String] = ["en"]) {
        self.stored = stored
        self.system = system
    }

    /// In memory, with the Mac's own language list: what "System" means for an agent run or a demo, whatever
    /// `-AppleLanguages` the run was started with.
    public static func mac() -> MemoryLanguageStore { MemoryLanguageStore(system: PreferencesLanguageStore.macLanguages()) }

    public func readOverride() -> [String]? { stored }
    public func writeOverride(_ languages: [String]?) { stored = languages }
    public func systemLanguages() -> [String] { system }
}

/// `AppleLanguages` in one application's preferences domain, read and written alone (no fallback to the global domain).
public final class PreferencesLanguageStore: LanguageStore {
    private let application: CFString
    private static var key: CFString { "AppleLanguages" as CFString }

    /// The running app's own domain.
    public static func app() -> PreferencesLanguageStore { PreferencesLanguageStore(application: kCFPreferencesCurrentApplication) }

    public init(application: CFString) {
        self.application = application
    }

    public func readOverride() -> [String]? {
        CFPreferencesCopyValue(Self.key, application, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String]
    }

    public func writeOverride(_ languages: [String]?) {
        CFPreferencesSetValue(Self.key, languages as CFArray?, application, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        CFPreferencesSynchronize(application, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    public func systemLanguages() -> [String] { Self.macLanguages() }

    /// The user's languages for every app: the global domain alone, without an app's override or the command line's
    /// `-AppleLanguages` (both of which `Locale.preferredLanguages` includes).
    public static func macLanguages() -> [String] {
        CFPreferencesCopyValue(key, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String] ?? Locale.preferredLanguages
    }
}

/// The language picker's model. A choice is stored at once and applies from the next launch: quitting Zembil would end
/// the user's shells, so it never restarts itself.
@MainActor
@Observable
public final class LanguagePreference {
    /// What is stored now.
    public private(set) var choice: LanguageChoice
    /// What was stored when Zembil opened, and so what it shows.
    public let launchChoice: LanguageChoice
    /// The language the system's own list picks.
    public let systemLanguage: AppLanguage
    /// The language Zembil shows in this run.
    public let running: AppLanguage

    @ObservationIgnored public var onChange: ((LanguageChoice) -> Void)?
    @ObservationIgnored private let store: any LanguageStore

    /// `running`: the language the bundle actually resolved (`Bundle.main.preferredLocalizations`); nil works it out
    /// from the stored choice and the system.
    public init(store: any LanguageStore, running: String? = nil) {
        self.store = store
        let stored = LanguageChoice(override: store.readOverride())
        choice = stored
        launchChoice = stored
        let system = AppLanguages.match(store.systemLanguages())
        systemLanguage = system
        self.running = running.flatMap(AppLanguages.find) ?? stored.language(system: system)
    }

    /// The language a choice means here.
    public func language(of choice: LanguageChoice) -> AppLanguage { choice.language(system: systemLanguage) }

    /// The stored choice shows another language than this run does. Choosing "System" while the system's language is
    /// the one shown changes nothing to see, so it says nothing.
    public var takesEffectNextLaunch: Bool { language(of: choice) != running }

    /// A code Zembil does not ship is ignored; any other spelling of a shipped one is stored as its own code.
    public func choose(_ wanted: LanguageChoice) {
        guard let next = wanted.canonical, next != choice else { return }
        choice = next
        // Told twice, as `SettingsModel` does: observation speaks before the value is stored.
        _$observationRegistrar.withMutation(of: self, keyPath: \.choice) {}
        store.writeOverride(next.override)
        onChange?(next)
    }
}

extension LanguageChoice {
    func language(system: AppLanguage) -> AppLanguage {
        switch self {
        case .system: system
        case let .language(code): AppLanguages.find(code) ?? system
        }
    }
}
