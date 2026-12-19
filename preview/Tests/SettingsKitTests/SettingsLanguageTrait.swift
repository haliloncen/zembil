import Foundation
import LocaleKit
import Testing
@testable import SettingsKit

/// Runs a test, or every test of a suite, with the settings in one of their own languages (docs/v2/i18n.md): the words
/// from that language's compiled strings, the numbers in its locale. A test that asserts Turkish words runs in Turkish;
/// without a trait the tests see what the test runner resolves (English: it is a bare executable). It is LocaleKit's
/// `LanguageScope`, so the words other modules give the settings (PanelKit's presets, HotKeyKit's keys, LocaleKit's
/// "General") are in the same language.
struct SpeaksTrait: TestTrait, SuiteTrait, TestScoping {
    let code: String

    var isRecursive: Bool { true }

    func provideScope(for _: Test, testCase _: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        _ = try #require(SettingsKitStrings.Language.shipped(code), "no \(code).lproj in SettingsKit's bundle")
        try await LanguageScope.$code.withValue(code) { try await function() }
    }
}

extension Trait where Self == SpeaksTrait {
    static var turkish: Self { SpeaksTrait(code: "tr") }
    static var english: Self { SpeaksTrait(code: "en") }
}
