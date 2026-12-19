import Foundation
@testable import LocaleKit
import Testing

@MainActor
struct LanguagePreferenceTests {
    @Test func startsFromWhatIsStored() {
        let store = MemoryLanguageStore(stored: ["de"], system: ["tr-TR", "en-TR"])
        let preference = LanguagePreference(store: store)
        #expect(preference.choice == .language("de"))
        #expect(preference.launchChoice == .language("de"))
        #expect(preference.systemLanguage.code == "tr")
        #expect(preference.running.code == "de")
        #expect(!preference.takesEffectNextLaunch)
    }

    @Test func aChoiceIsStoredAtOnceAndWaitsForTheNextLaunch() {
        let store = MemoryLanguageStore(system: ["tr-TR"])
        let preference = LanguagePreference(store: store)
        var heard: [LanguageChoice] = []
        preference.onChange = { heard.append($0) }
        #expect(preference.running.code == "tr")

        preference.choose(.language("ja"))
        #expect(store.stored == ["ja"])
        #expect(preference.choice == .language("ja"))
        #expect(preference.launchChoice == .system)
        #expect(preference.takesEffectNextLaunch)

        // Türkçe by name is what runs now: nothing to wait for.
        preference.choose(.language("tr"))
        #expect(store.stored == ["tr"])
        #expect(!preference.takesEffectNextLaunch)

        preference.choose(.system)
        #expect(store.stored == nil)
        #expect(!preference.takesEffectNextLaunch)

        // The same choice again is not a change.
        preference.choose(.system)
        #expect(heard == [.language("ja"), .language("tr"), .system])
    }

    @Test func aChoiceIsStoredByItsOwnCodeAndAnUnknownOneIsIgnored() {
        let store = MemoryLanguageStore(system: ["tr-TR"])
        let preference = LanguagePreference(store: store)
        var heard: [LanguageChoice] = []
        preference.onChange = { heard.append($0) }

        preference.choose(.language("TR"))
        #expect(preference.choice == .language("tr"))
        #expect(store.stored == ["tr"])
        preference.choose(.language("pt_br"))
        #expect(preference.choice == .language("pt-BR"))
        #expect(store.stored == ["pt-BR"])
        #expect(preference.takesEffectNextLaunch)

        // Not shipped: nothing is stored, and the ring stays where it is.
        preference.choose(.language("xx"))
        preference.choose(.language(""))
        #expect(preference.choice == .language("pt-BR"))
        #expect(store.stored == ["pt-BR"])
        // Another spelling of the stored language is not a change.
        preference.choose(.language("PT-br"))
        #expect(heard == [.language("tr"), .language("pt-BR")])

        #expect(LanguageChoice.language("zh_hant").canonical == .language("zh-Hant"))
        #expect(LanguageChoice.language("klingon").canonical == nil)
        #expect(LanguageChoice.system.canonical == .system)
    }

    @Test func runsThatKeepTheChoiceInMemoryReadTheMacsOwnList() {
        // `Locale.preferredLanguages` would carry a run's `-AppleLanguages`; "System" means the Mac's list.
        let store = MemoryLanguageStore.mac()
        #expect(store.system == PreferencesLanguageStore.macLanguages())
        #expect(!store.system.isEmpty)
        #expect(store.stored == nil)
        let preference = LanguagePreference(store: store)
        #expect(preference.systemLanguage == AppLanguages.match(PreferencesLanguageStore.macLanguages()))
    }

    @Test func theLanguageTheBundleResolvedWins() {
        // `-AppleLanguages (en)` on the command line: stored German, shown English.
        let preference = LanguagePreference(store: MemoryLanguageStore(stored: ["de"], system: ["tr"]), running: "en")
        #expect(preference.running.code == "en")
        #expect(preference.takesEffectNextLaunch)
        #expect(preference.language(of: .system).code == "tr")
    }

    @Test func theAppsOwnDomainIsWrittenAndLeftClean() throws {
        // A domain of the tests' own, never Zembil's: a plist in a folder of its own, gone when the test is over (a named
        // domain would leave an empty file in ~/Library/Preferences behind the preferences daemon's back).
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("localekit-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = PreferencesLanguageStore(application: folder.appendingPathComponent("prefs").path as CFString)
        defer {
            store.writeOverride(nil)
            try? FileManager.default.removeItem(at: folder)
        }
        #expect(store.readOverride() == nil)
        // The system's list is the global one, whatever the app's own says.
        let system = store.systemLanguages()
        #expect(!system.isEmpty)

        store.writeOverride(["ko"])
        #expect(store.readOverride() == ["ko"])
        #expect(store.systemLanguages() == system)
        let preference = LanguagePreference(store: store)
        #expect(preference.choice == .language("ko"))
        preference.choose(.system)
        #expect(store.readOverride() == nil)
    }
}
