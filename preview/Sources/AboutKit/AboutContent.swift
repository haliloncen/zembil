import Foundation

/// The one switch for what exists only once the source is public: the project's own links and the words on Zembil's licence.
public enum AboutRelease {
    public static let isPublic = true
}

/// A place on the web, as the page names it.
public struct AboutLink: Equatable, Sendable {
    public var title: String
    public var url: URL
    /// What VoiceOver says; the title when it reads well on its own.
    public var spoken: String

    public init(_ title: String, _ address: String, spoken: String? = nil) {
        self.title = title
        url = URL(string: address)!
        self.spoken = spoken ?? title
    }
}

public struct AboutWork: Equatable, Sendable {
    public var name: String
    public var summary: String
    public var links: [AboutLink]
}

public struct AboutPerson: Equatable, Sendable {
    public var name: String
    public var role: String
    /// Two letters for the portrait while there is no picture.
    public var monogram: String
    public var links: [AboutLink]
    public var works: [AboutWork]
}

/// Everything the page says. Pure, so the switch and the texts can be tested without a window.
public struct AboutContent: Equatable, Sendable {
    // The app's name stays in every language. l10n-scan: off
    public var name = "Zembil"
    // l10n-scan: on
    public var tagline = AboutKitStrings.tagline
    public var summary = AboutKitStrings.summary
    /// Over the developer's name: the saying, the other way round.
    public var made = AboutKitStrings.made
    public var developer: AboutPerson
    /// Empty while the source is not public.
    public var projectLinks: [AboutLink]
    /// nil while the source is not public.
    public var ownLicence: String?
    public var credits: [AboutCredit]

    public static func standard(isPublic: Bool = AboutRelease.isPublic) -> AboutContent {
        // Names, hosts and the stores stay as they are; what is said about them is localised. l10n-scan: off
        AboutContent(
            developer: AboutPerson(
                name: "Halil Öncen", role: AboutKitStrings.developerRole, monogram: "HÖ",
                links: [AboutLink("halil.works", "https://halil.works"),
                        AboutLink("github.com/haliloncen", "https://github.com/haliloncen", spoken: "GitHub: haliloncen")],
                works: [
                    AboutWork(name: "Archboard", summary: AboutKitStrings.archboardSummary,
                              links: [AboutLink("getarchboard.app", "https://getarchboard.app")]),
                    AboutWork(name: "Kozmik Kimya", summary: AboutKitStrings.gameSummary,
                              links: [AboutLink("App Store", "https://apps.apple.com/app/id6838306845", spoken: "Kozmik Kimya, App Store"),
                                      AboutLink("Google Play", "https://play.google.com/store/apps/details?id=app.cosmicchemistry", spoken: "Kozmik Kimya, Google Play")]),
                ]),
            projectLinks: isPublic ? [AboutLink("zembil.halil.works", "https://zembil.halil.works"),
                                      AboutLink(AboutKitStrings.sourceCode, "https://github.com/haliloncen/zembil", spoken: AboutKitStrings.spokenSourceCode)] : [],
            ownLicence: isPublic ? AboutKitStrings.ownLicence : nil,
            credits: AboutCredit.all)
        // l10n-scan: on
    }

    /// Every link on the page, in reading order.
    public var allLinks: [AboutLink] {
        projectLinks + developer.links + developer.works.flatMap(\.links) + credits.map(\.link)
    }
}

/// The version of this copy, for the page and for bug reports.
public struct AboutVersion: Equatable, Sendable {
    /// `CFBundleShortVersionString` and `CFBundleVersion`; nil in a build that is not an app bundle.
    public var short: String?
    public var build: String?
    /// "macOS 27.3 (26C62)".
    public var system: String

    public init(short: String?, build: String?, system: String) {
        self.short = short
        self.build = build
        self.system = system
    }

    public init(info: [String: Any], os: OperatingSystemVersion, osBuild: String?) {
        func text(_ key: String) -> String? { (info[key] as? String).flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 } }
        let number = os.patchVersion == 0 ? "\(os.majorVersion).\(os.minorVersion)" : "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        self.init(short: text("CFBundleShortVersionString"), build: text("CFBundleVersion"),
                  system: "macOS \(number)" + (osBuild.map { " (\($0))" } ?? ""))
    }

    public static var current: AboutVersion {
        AboutVersion(info: Bundle.main.infoDictionary ?? [:], os: ProcessInfo.processInfo.operatingSystemVersion, osBuild: osBuild())
    }

    /// What the chip says.
    public var label: String {
        guard let short else { return AboutKitStrings.developmentBuild }
        return build.map { AboutKitStrings.version(short, build: $0) } ?? AboutKitStrings.version(short)
    }

    /// What VoiceOver says.
    public var spoken: String {
        guard let short else { return AboutKitStrings.developmentBuild }
        return build.map { AboutKitStrings.spokenVersion(short, build: $0) } ?? AboutKitStrings.version(short)
    }

    /// What a click copies.
    public var report: String {
        // The name and the numbers, as the app reports itself; only the words around them are localised. l10n-scan: off
        let own = short.map { s in build.map { "Zembil \(s) (\($0))" } ?? "Zembil \(s)" } ?? AboutKitStrings.developmentReport
        // l10n-scan: on
        return "\(own) · \(system)"
    }

    static func osBuild() -> String? {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 1 else { return nil }
        var bytes = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.osversion", &bytes, &size, nil, 0) == 0 else { return nil }
        return bytes.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
    }
}
