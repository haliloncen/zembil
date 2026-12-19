import AppKit
import LocaleKit
import SwiftUI

/// The language picker: one glass pop-up (`GlassPopUp`) that shows the choice, "System · Türkçe" or the language in its
/// own name, and opens a list of "System" and the twenty languages, each in its own name with its name in the language
/// the app is shown in on the right. A choice is stored at once and shows from the next launch; nothing here quits or
/// restarts.
struct LanguageRow: View {
    @Environment(\.look) private var look
    var preference: LanguagePreference

    static var choices: [LanguageChoice] { [.system] + AppLanguages.all.map { .language($0.code) } }

    private var selected: Int { Self.choices.firstIndex(of: preference.choice) ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A plain caption like every other one: no icon, no count.
            Caption(text: LocaleKitStrings.language).padding(.bottom, 8)
            GlassPopUp(title: LocaleKitStrings.language, items: Self.items(preference), selected: selected) { index in
                choose(Self.choices[index])
            }
            // In the settings window's General the switch beside it stands on the button's line.
            .alignmentGuide(.firstControl) { $0[VerticalAlignment.center] }
            if preference.takesEffectNextLaunch {
                Text(LocaleKitStrings.nextLaunch)
                    .font(.system(size: 12))
                    .foregroundStyle(look.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .transition(.opacity)
            }
        }
        .animation(look.fade, value: preference.takesEffectNextLaunch)
    }

    /// The rows of the list, in `choices`' order.
    static func items(_ preference: LanguagePreference) -> [PopUpItem] {
        choices.map { choice in
            switch choice {
            case .system:
                let following = preference.systemLanguage.nativeName
                return PopUpItem(title: LocaleKitStrings.system, inline: following, voice: LocaleKitStrings.systemFollowing(following),
                                 keys: [LocaleKitStrings.system], endsGroup: true)
            case let .language(code):
                let language = AppLanguages.find(code) ?? AppLanguages.english
                let shown = LanguageNames.shown(language)
                return PopUpItem(title: language.nativeName, trailing: shown, voice: language.nativeName, locale: language.code,
                                 keys: [language.nativeName, shown ?? "", language.englishName].filter { !$0.isEmpty })
            }
        }
    }

    private func choose(_ choice: LanguageChoice) {
        guard choice != preference.choice else { return }
        preference.choose(choice)
        if preference.takesEffectNextLaunch {
            AccessibilityNotification.Announcement(LocaleKitStrings.nextLaunch).post()
        }
    }
}

/// A language's name in the language the settings are shown in ("Almanca" for Deutsch in Turkish), from the system's
/// own names, with a capital first letter as a name standing alone takes. Not translated by us: Foundation knows them.
enum LanguageNames {
    /// nil when it is the language's own name already (English in English).
    static func shown(_ language: AppLanguage, in locale: Locale = SettingsKitStrings.locale) -> String? {
        guard let name = locale.localizedString(forIdentifier: language.code), !name.isEmpty else { return nil }
        let capital = name.prefix(1).uppercased(with: locale) + name.dropFirst()
        return TypeSelect.fold(capital) == TypeSelect.fold(language.nativeName) ? nil : capital
    }
}
