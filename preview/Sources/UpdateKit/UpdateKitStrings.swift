// Every word of the updater's own (the island's notice, the menu, the restart question). English source, translations in
// Resources/Localizable.xcstrings (docs/v2/i18n.md). Sparkle's window speaks its own catalog.

import Foundation
import LocaleKit

public enum UpdateKitStrings {
    static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: the island's notice (the island caps the headline at 48 characters and the line under it at 32)

    public static func ready(_ version: String) -> String {
        String(localized: "Zembil \(version) is ready", bundle: bundle,
               comment: "Notch island, title of a calm notice: an update was downloaded in the background. Argument: its version (0.3). At most 40 characters.")
    }

    public static var updated: String {
        String(localized: "Zembil updated", bundle: bundle,
               comment: "Notch island, title of a calm notice on the first launch after an update was installed; the line under it is the version. At most 40 characters.")
    }

    public static var installsOnQuit: String {
        String(localized: "It installs when you quit.", bundle: bundle,
               comment: "Notch island, the line under 'Zembil 0.3 is ready': the update is installed when Zembil quits. At most 32 characters.")
    }

    public static var newerFollows: String {
        String(localized: "A newer build comes after it.", bundle: bundle,
               comment: "Notch island, development builds only, the line under 'Zembil 0.3 (202612181430) is ready': a newer build was published while this one waits for the quit; it is fetched after the restart. 'Build' as in a developer's build. At most 32 characters.")
    }

    public static func available(_ version: String) -> String {
        String(localized: "Zembil \(version) is available", bundle: bundle,
               comment: "Notch island, title of a calm notice when automatic installing is off: a newer version was found. Argument: its version (0.3). At most 40 characters.")
    }

    public static var installWhenYouLike: String {
        String(localized: "Install it when you like.", bundle: bundle,
               comment: "Notch island, the line under 'Zembil 0.3 is available' (automatic installing is off). At most 32 characters.")
    }

    public static var restartNow: String {
        String(localized: "Restart Now", bundle: bundle,
               comment: "Notch island, pill of the update notice: installs the downloaded update now and opens Zembil again. At most 16 characters.")
    }

    public static var releaseNotes: String {
        String(localized: "Release Notes", bundle: bundle, comment: "Notch island, pill of the update notice: shows what is new. At most 16 characters.")
    }

    public static var viewUpdate: String {
        String(localized: "View Update", bundle: bundle,
               comment: "Notch island, pill of the notice of an update that was found but not downloaded: opens the update window. At most 16 characters.")
    }

    public static var later: String {
        String(localized: "Later", bundle: bundle, comment: "Notch island, pill of the update notice: puts the notice away. At most 16 characters.")
    }

    // MARK: the menu bar item's menu

    public static var checkForUpdates: String {
        String(localized: "Check for Updates…", bundle: bundle, comment: "Menu bar item's menu: looks for a newer Zembil now. As macOS apps name it.")
    }

    public static func restartToInstall(_ version: String) -> String {
        String(localized: "Restart to Install Zembil \(version)", bundle: bundle,
               comment: "Menu bar item's menu, while an update waits for the quit: installs it now. Argument: its version (0.3).")
    }

    // MARK: Restart Now while commands run (the quit question's title comes first: "2 commands are running")

    public static var restartStopsThem: String {
        String(localized: "Restarting to install the update stops them.", bundle: bundle,
               comment: "Text of the question before Restart Now when commands run in Zembil's tabs; its title says how many run.")
    }

    public static var restartAnyway: String {
        String(localized: "Restart Anyway", bundle: bundle, comment: "Button of the question before Restart Now when commands run: restarts and stops them.")
    }
}
