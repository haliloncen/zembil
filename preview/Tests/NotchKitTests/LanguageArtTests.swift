import AppKit
import LocaleKit
import Testing
@testable import NotchKit

/// The capsule in English, Turkish and a pseudo language 40 % longer than English, drawn without a window (`CapsuleSheet`):
/// the agent's headline closing into the mascot, and a command's clock growing past the hour ("59:59" → "1 hr").
///
///     python3 scripts/l10n-pseudo.py --out /tmp/pseudo
///     ZEMBIL_L10N_ART=/tmp/art ZEMBIL_L10N_PSEUDO=/tmp/pseudo swift test --filter NotchKitTests.LanguageArt
@MainActor @Suite struct LanguageArt {
    nonisolated private static let env = ProcessInfo.processInfo.environment

    @Test(.enabled(if: env["ZEMBIL_L10N_ART"] != nil)) func capsule() throws {
        let out = URL(fileURLWithPath: Self.env["ZEMBIL_L10N_ART"]!)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        // `ZEMBIL_L10N_LANGS=en,tr,de,ru` picks the languages; en and tr without it.
        let codes = Self.env["ZEMBIL_L10N_LANGS"].map { $0.split(separator: ",").map(String.init) } ?? ["en", "tr"]
        var languages: [(String, String, URL?)] = codes.map { ($0, $0, nil) }
        if let pseudo = Self.env["ZEMBIL_L10N_PSEUDO"] { languages.append(("pseudo", "en", URL(fileURLWithPath: pseudo))) }
        for (name, code, folder) in languages {
            try LanguageScope.$folder.withValue(folder) {
                try LanguageScope.$code.withValue(code) {
                    for (kind, image) in [("close", CapsuleSheet.film("close", frames: 6)), ("hour", CapsuleSheet.times([(3_590, 3_599), (3_599, 3_600), (3_845, 3_845), (36_000, 36_000)]))] {
                        let cg = try #require(image)
                        let data = try #require(NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]))
                        try data.write(to: out.appendingPathComponent("notchkit-\(kind)-\(name).png"))
                    }
                }
            }
        }
    }
}
