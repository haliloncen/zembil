import LocaleKit
import Testing

/// Runs a test, or every test of a suite, in one language: the words come from that language's catalogs and the numbers
/// are written its way (`LanguageScope`). For tests that assert the words of a language (docs/v2/i18n.md).
struct InLanguage: TestTrait, SuiteTrait, TestScoping {
    let code: String
    var isRecursive: Bool { true }

    func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        try await LanguageScope.$code.withValue(code) { try await function() }
    }
}

extension Trait where Self == InLanguage {
    static func language(_ code: String) -> Self { InLanguage(code: code) }
}
