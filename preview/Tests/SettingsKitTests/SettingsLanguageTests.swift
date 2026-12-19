import AppKit
import LocaleKit
import LoginItemKit
import SmartKit
import SwiftUI
import Testing
@testable import SettingsKit

/// The language picker in General (feat/v2-l10n, one glass pop-up since feat/v2-langpicker): System and the twenty
/// languages in a list that hangs from the button, stored for the next launch. Since feat/v2-settings-window it is tried
/// in the settings window's General section (the panel's surface is retired); its room is `SettingsWindowSectionsTests`'
/// `generalFitsTheFirstSize`.
@MainActor @Suite struct SettingsLanguageTests {
    static func settle(_ view: NSView) {
        for _ in 0 ..< 4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    /// General in the settings window, in a window that is never shown, at the size the window opens at (or `size`).
    static func general(_ preference: LanguagePreference, size: CGSize = SettingsWindowMetrics.defaultSize, theme: String = ThemeCatalog.defaultID,
                        configure: (inout SettingsContext) -> Void = { _ in }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: [])
        context.language = preference
        configure(&context)
        let model = SettingsModel()
        model.themeID = theme
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = .general
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        settle(view)
        return (view, window)
    }

    static func button(_ view: SettingsWindowView) throws -> PointerSurfaceView {
        try #require(view.focusOrder().first { $0.accessibilityLabel() == LocaleKitStrings.language })
    }

    /// Opens the list as VoiceOver's press does.
    @discardableResult
    static func open(_ view: SettingsWindowView) throws -> PointerSurfaceView {
        if view.openListForTesting() == nil {
            #expect(try button(view).accessibilityPerformPress())
            settle(view)
        }
        return try #require(view.openListForTesting())
    }

    private func choose(_ label: String, in view: SettingsWindowView) throws {
        let list = try Self.open(view)
        let choices = try #require(list.accessibilityChildren() as? [NSAccessibilityElement])
        let choice = try #require(choices.first { $0.accessibilityLabel() == label })
        #expect(choice.accessibilityPerformPress())
        Self.settle(view)
    }

    @Test(.turkish) func systemComesFirstThenTheTwentyByTheirOwnNames() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["tr-TR"]), running: "tr")
        let (view, _) = Self.general(preference)
        let button = try Self.button(view)
        #expect(button.accessibilityRole() == .popUpButton)
        #expect(button.accessibilityValue() as? String == LocaleKitStrings.systemFollowing("Türkçe"))
        #expect(!button.isAccessibilityExpanded())
        #expect(view.openListForTesting() == nil)

        let list = try Self.open(view)
        #expect(try Self.button(view).isAccessibilityExpanded())
        #expect(list.accessibilityRole() == .list)
        #expect(list.accessibilityLabel() == LocaleKitStrings.language)
        let choices = list.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        #expect(choices.map { $0.accessibilityLabel() ?? "" } == [LocaleKitStrings.systemFollowing("Türkçe")] + AppLanguages.all.map(\.nativeName))
        // The chosen one says so; each language also gives its name in the language shown, after a pause.
        #expect(choices.map { $0.accessibilityValue() as? Int } == [1] + Array(repeating: 0, count: 20))
        #expect(choices[3].accessibilityHelp() == "Almanca")
        #expect(choices[2].accessibilityHelp() == nil, "Türkçe needs no second name in Turkish")
    }

    @Test func aChoiceIsStoredAndWaitsForTheNextLaunch() throws {
        let store = MemoryLanguageStore(system: ["tr-TR"])
        let preference = LanguagePreference(store: store, running: "tr")
        let (view, _) = Self.general(preference)
        let frames = view.framesForTesting()

        try choose("Deutsch", in: view)
        #expect(store.stored == ["de"])
        #expect(preference.takesEffectNextLaunch)
        // Choosing closes the list.
        #expect(view.openListForTesting() == nil && view.popUpSummary == "closed")
        // The sentence goes under the button; the button and the switch beside it stay where they were.
        let after = view.framesForTesting()
        for label in [LocaleKitStrings.language, SettingsKitStrings.openAtLogin] {
            #expect(after[label] == frames[label], "\(label)")
        }
        #expect(try Self.button(view).accessibilityValue() as? String == "Deutsch")

        // Back to what runs now: the sentence goes.
        try choose("Türkçe", in: view)
        #expect(store.stored == ["tr"])
        #expect(!preference.takesEffectNextLaunch)
        try choose(LocaleKitStrings.systemFollowing("Türkçe"), in: view)
        #expect(store.stored == nil)
    }

    /// No name is cut in any of the twenty languages the settings may be shown in: each title keeps its full size, and
    /// the name on the right fits beside it at full size or at most 15 % smaller. The button holds the longest choice.
    @Test func noNameIsCut() {
        let room = PopUpMetrics.room(width: SurfaceMetrics.contentWidth)
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let preference = LanguagePreference(store: MemoryLanguageStore(system: ["pt-BR"]), running: code)
                let items = LanguageRow.items(preference)
                #expect(items.count == 21)
                for item in items {
                    let (title, trailing) = PopUpMetrics.wanted(item)
                    let between = item.trailing == nil ? 0 : PopUpMetrics.between
                    #expect(title + between + 0.85 * trailing <= room, "\(code): \(item.title) · \(item.trailing ?? "") needs \(title)+\(trailing) of \(room)")
                }
                // The button: 12 pt each side, the chevron and 8 pt before it.
                let widest = items.map { PopUpMetrics.wanted($0).title }.max() ?? 0
                #expect(widest + 24 + 8 + 10 <= SurfaceMetrics.contentWidth, "\(code): \(widest)")
            }
        }
    }

    /// General is the last of the settings; About, which sets nothing, comes after it.
    @Test func generalIsTheLastSection() {
        #expect(SettingsWindowSection.allCases.suffix(2) == [.general, .about])
        #expect(SettingsWindowSection.general.title == LocaleKitStrings.general)
    }

    /// Names from the system, in the language shown, with a capital: "Almanca", "Allemand", "Немецкий".
    @Test func secondNamesComeFromTheSystemWithACapital() throws {
        let german = try #require(AppLanguages.find("de"))
        #expect(LanguageNames.shown(german, in: Locale(identifier: "tr")) == "Almanca")
        #expect(LanguageNames.shown(german, in: Locale(identifier: "fr")) == "Allemand")
        #expect(LanguageNames.shown(german, in: Locale(identifier: "ru")) == "Немецкий")
        #expect(LanguageNames.shown(german, in: Locale(identifier: "de")) == nil)
        let english = try #require(AppLanguages.find("en"))
        #expect(LanguageNames.shown(english, in: Locale(identifier: "tr")) == "İngilizce")
        #expect(LanguageNames.shown(english, in: Locale(identifier: "en_GB")) == nil)
    }
}

/// Editors for the smart row, without asking the Mac which are installed.
enum SmartEditors {
    static var all: [(Editor, URL)] { EditorCatalog.known.map { ($0, URL(filePath: "/Applications/\($0.name).app")) } }
}
