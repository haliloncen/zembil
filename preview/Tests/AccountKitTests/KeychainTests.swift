import Foundation
import Testing
@testable import AccountKit

/// The real login keychain, with a service name made for this run (`works.halil.zembil.test.<uuid>`) that the test
/// creates and deletes itself. No other item is read or written. A locked keychain makes the test say so and stop.
@Suite("Accounts: the real keychain, test items only", .serialized)
struct RealKeychainTests {
    static func service() -> String { "works.halil.zembil.test.\(UUID().uuidString.lowercased())" }

    func roundTrip(_ store: any KeychainStore, name: String) throws {
        let service = Self.service()
        #expect(service.hasPrefix("works.halil.zembil.test."))
        defer { try? store.delete(service: service, account: "zembil-test") }
        do {
            #expect(try store.read(service: service, account: "zembil-test") == nil)
            try store.write(Data(#"{"claudeAiOauth":{"accessToken":"fake-1"}}"#.utf8), service: service, account: "zembil-test")
        } catch KeychainError.interactionNotAllowed {
            Issue.record("\(name): the login keychain is locked; nothing was tested")
            return
        }
        #expect(try store.read(service: service, account: "zembil-test") == Data(#"{"claudeAiOauth":{"accessToken":"fake-1"}}"#.utf8))
        // Replaced in place.
        try store.write(Data(#"{"claudeAiOauth":{"accessToken":"fake-2"}}"#.utf8), service: service, account: "zembil-test")
        #expect(try store.read(service: service, account: "zembil-test") == Data(#"{"claudeAiOauth":{"accessToken":"fake-2"}}"#.utf8))
        try store.delete(service: service, account: "zembil-test")
        #expect(try store.read(service: service, account: "zembil-test") == nil)
        // Deleting what is gone is fine.
        try store.delete(service: service, account: "zembil-test")
    }

    @Test func securityFramework() throws {
        try roundTrip(SystemKeychain(), name: "Security.framework")
    }

    @Test func securityTool() throws {
        try roundTrip(SecurityToolKeychain(), name: "security tool")
    }

    /// A login too long for the tool's input line goes on its command line instead, and arrives whole.
    @Test func securityToolWithALongValue() throws {
        let store = SecurityToolKeychain(), service = Self.service()
        defer { try? store.delete(service: service, account: "zembil-test") }
        let long = Data(("{\"claudeAiOauth\":{\"accessToken\":\"" + String(repeating: "x", count: 3000) + "\"}}").utf8)
        do { try store.write(long, service: service, account: "zembil-test") } catch KeychainError.interactionNotAllowed {
            Issue.record("the login keychain is locked; nothing was tested")
            return
        }
        #expect(try store.read(service: service, account: "zembil-test") == long)
    }

    @Test func quoting() {
        #expect(SecurityToolKeychain.quote("Claude Code-credentials") == "\"Claude Code-credentials\"")
        #expect(SecurityToolKeychain.quote(#"a"b\c"#) == #""a\"b\\c""#)
    }
}
