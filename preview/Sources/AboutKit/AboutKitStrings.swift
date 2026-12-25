// Every word the about page shows. English source, translations in Resources/Localizable.xcstrings (docs/v2/i18n.md).
// Names stay as they are and are not here: Zembil, the developer's name, his works, the packages and their hosts.

import Foundation
import LocaleKit

enum AboutKitStrings {
    /// `.module`, the system picking the app's language; a test pins one with `LanguageScope.$code.withValue("tr") { … }`
    /// (LocaleKit) and reads that language's part of the catalog, as every module's strings do.
    static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: the hero

    static var tagline: String {
        String(localized: "Sent down from the sky in a basket.", bundle: bundle,
               comment: "About page, under the name Zembil (Turkish for a basket on a rope). Plays on the Turkish saying for something heaven-sent that came down in a basket; keep it short, one line.")
    }

    static var summary: String {
        String(localized: "The terminal that drops down from the top of the screen at a keystroke.", bundle: bundle,
               comment: "About page, under the tagline: what Zembil is. One sentence.")
    }

    // MARK: the version chip

    static var developmentBuild: String {
        String(localized: "Development build", bundle: bundle,
               comment: "About page, version chip of a build that is not an app bundle (no version number). Short.")
    }

    static func version(_ short: String, build: String) -> String {
        String(localized: "Version \(short) (\(build))", bundle: bundle,
               comment: "About page, version chip. First argument: the version (0.2); second: the build number (2). Short.")
    }

    static func version(_ short: String) -> String {
        String(localized: "Version \(short)", bundle: bundle,
               comment: "About page, version chip without a build number. Argument: the version (1.0). Short.")
    }

    static func spokenVersion(_ short: String, build: String) -> String {
        String(localized: "Version \(short), build \(build)", bundle: bundle,
               comment: "VoiceOver name of the version chip on the about page. First argument: the version; second: the build number.")
    }

    static var developmentReport: String {
        String(localized: "Zembil (development build)", bundle: bundle,
               comment: "Copied to the clipboard from the version chip, for a bug report, when the build has no version number; ' · macOS 27.3' follows.")
    }

    static var copiesVersion: String {
        String(localized: "Copies the version details", bundle: bundle,
               comment: "VoiceOver help of the version chip on the about page: a click copies version, build and macOS version.")
    }

    static var copied: String {
        String(localized: "Copied", bundle: bundle,
               comment: "About page: shown in the version chip for a moment after a click copied the version, and announced by VoiceOver. Keep short, the chip is small.")
    }

    // MARK: the developer

    static var made: String {
        String(localized: "Not from the sky: made by hand.", bundle: bundle,
               comment: "About page, small line over the developer's name: the tagline's saying the other way round (the app was not heaven-sent, a person made it). Short, one line.")
    }

    static var developerRole: String {
        String(localized: "Software developer", bundle: bundle, comment: "About page, the developer's role under his name.")
    }

    static var otherWork: String {
        String(localized: "Other work", bundle: bundle,
               comment: "About page, caption over the developer's other projects (an app and a game). Short.")
    }

    static var developer: String {
        String(localized: "Developer", bundle: bundle, comment: "VoiceOver name of the card about the developer on the about page.")
    }

    static var archboardSummary: String {
        String(localized: "Cloud architecture diagrams", bundle: bundle,
               comment: "About page, what Archboard (the developer's other app) is, beside its name. Short.")
    }

    static var gameSummary: String {
        String(localized: "Mobile chemistry game", bundle: bundle,
               comment: "About page, what Kozmik Kimya (the developer's game for phones) is, beside its name. Short.")
    }

    // MARK: the project, once it is public

    static var sourceCode: String {
        String(localized: "Source code", bundle: bundle, comment: "About page, link to Zembil's source code on GitHub. Short, it sits on a small plate.")
    }

    static var spokenSourceCode: String {
        String(localized: "Source code, GitHub", bundle: bundle, comment: "VoiceOver name of the link to Zembil's source code on GitHub.")
    }

    static var ownLicence: String {
        String(localized: "Zembil’s code is licensed under Apache 2.0. Its name, icon and mascots are not covered by this license.", bundle: bundle,
               comment: "About page, under the thanks: the licence of Zembil's own code. 'Apache 2.0' is the licence's name and stays.")
    }

    // MARK: thanks

    static var thanks: String {
        String(localized: "Acknowledgments", bundle: bundle,
               comment: "About page, the line that opens the list of the work by others in Zembil, with their licences. Short, as macOS names it.")
    }

    static func thanksDetail(_ packages: String) -> String {
        String(localized: "\(packages) and the theme authors", bundle: bundle,
               comment: "About page, under Acknowledgments. Argument: the names of the packages, comma-separated (Ghostty, libghostty-spm, DisplayLink); the theme authors are the people who made the colour themes.")
    }

    static var engineRole: String {
        String(localized: "The terminal’s engine: libghostty", bundle: bundle,
               comment: "About page, acknowledgments: what Ghostty does in Zembil. libghostty is a library's name. Short, one line beside the name.")
    }

    static var wrapperRole: String {
        String(localized: "The package that brings libghostty to Swift", bundle: bundle,
               comment: "About page, acknowledgments: what libghostty-spm does. libghostty and Swift are names. Short, one line beside the name.")
    }

    static var displayLinkRole: String {
        String(localized: "Drawing in step with the display’s refresh", bundle: bundle,
               comment: "About page, acknowledgments: what DisplayLink does (draws each frame when the screen refreshes). Short, one line beside the name.")
    }

    static var highlightRole: String {
        String(localized: "Syntax colors on the smart card", bundle: bundle,
               comment: "About page, acknowledgments: what SwiftHighlight does in Zembil (colours the code on the card that shows a file). Short, one line beside the name.")
    }
    static var markdownRole: String {
        String(localized: "Markdown on the smart card", bundle: bundle,
               comment: "About page, acknowledgments: what swift-cmark does in Zembil (reads Markdown files for the card that shows a file). Short, one line beside the name.")
    }

    static var updaterRole: String {
        String(localized: "Updates inside the app", bundle: bundle,
               comment: "About page, acknowledgments: what Sparkle does in Zembil (finds, downloads and installs new versions). Short, one line beside the name.")
    }

    static var themesRole: String {
        String(localized: "The themes’ colors", bundle: bundle,
               comment: "About page, acknowledgments: what iTerm2-Color-Schemes gives Zembil (the colours of its themes). Short, one line beside the name.")
    }

    static func themeRole(_ theme: String) -> String {
        String(localized: "Colors of the \(theme) theme", bundle: bundle,
               comment: "About page, acknowledgments: what one theme's project gives Zembil. Argument: the theme's name (SynthWave ’84). Short, one line beside the name.")
    }

    static func credit(_ name: String, role: String, licence: String, holder: String) -> String {
        String(localized: "\(name), \(role), \(licence) license, \(holder)", bundle: bundle,
               comment: "VoiceOver name of a row in the acknowledgments. Arguments: the work's name (Ghostty), what it does here, the licence's name (MIT, Apache 2.0), the copyright line (© 2024 Mitchell Hashimoto).")
    }

    static var showsLicence: String {
        String(localized: "Shows the license text", bundle: bundle, comment: "VoiceOver help of a row in the acknowledgments: a click opens the licence text under it.")
    }

    // MARK: the page

    static var aboutZembil: String {
        String(localized: "About Zembil", bundle: bundle, comment: "VoiceOver name of the about page, as the menu item that opens it.")
    }

    // MARK: updates (docs/v2/updates.md)

    static var checkForUpdates: String {
        String(localized: "Check for Updates…", bundle: bundle,
               comment: "About page, button under the version chip: looks for a newer Zembil now (Sparkle's window shows what it finds). As macOS apps name it.")
    }

    static var checking: String {
        String(localized: "Checking…", bundle: bundle, comment: "About page, the update button while a check runs. Short.")
    }

    static var restartNow: String {
        String(localized: "Restart Now", bundle: bundle,
               comment: "About page, the update button when an update was downloaded: installs it now and opens Zembil again. Short.")
    }

    static func installsOnQuit(_ version: String) -> String {
        String(localized: "Zembil \(version) installs when you quit", bundle: bundle,
               comment: "About page, beside the Restart Now button: an update was downloaded and is installed when Zembil quits. Argument: its version (0.3). Short, one line.")
    }

    static var notCheckedYet: String {
        String(localized: "Not checked yet", bundle: bundle, comment: "About page, beside Check for Updates…: no check has been made yet. Short.")
    }

    static func lastChecked(_ when: String) -> String {
        String(localized: "Checked \(when)", bundle: bundle,
               comment: "About page, beside Check for Updates…: when Zembil last looked for an update. Argument: a relative time from the system (3 min. ago, yesterday). Short.")
    }

    static var automaticUpdates: String {
        String(localized: "Download and install automatically", bundle: bundle,
               comment: "About page, a switch under the update button: updates are downloaded in the background and installed when Zembil quits. Short, one line.")
    }
}
