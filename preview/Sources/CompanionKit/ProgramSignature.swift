import Foundation
import Security

/// Which program a message came from, by the code signature of the running process that sent it.
public struct ProgramSignature: @unchecked Sendable {
    // The code signing requirement language, not words. l10n-scan: off
    /// The key in a companion app's Info.plist (`true`): without it no app of the same developer is answered. The signature
    /// seals the file, so nobody but the developer can put the key there. (An entitlement of our own would say it better, but
    /// macOS 27 does not start a program with one that Apple does not know.)
    public static let mark = "ZembilCompanion"

    let requirement: SecRequirement

    /// Nil when `text` is not a requirement.
    public init?(_ text: String) {
        var made: SecRequirement?
        guard SecRequirementCreateWithString(text as CFString, [], &made) == errSecSuccess, let made else { return nil }
        requirement = made
    }

    private static func released(by team: String) -> String {
        "anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"\(team)\""
    }

    /// An app of this program's own developer that carries the mark. Nil unless this program is a released
    /// Zembil itself: any other build answers nobody.
    public static func companion() -> ProgramSignature? {
        var code: SecCode?
        guard let team = ownTeam(), let zembil = zembil(), SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCheckValidity(code, [], zembil.requirement) == errSecSuccess else { return nil }
        return ProgramSignature(companionRule(team: team))
    }

    /// Zembil itself, as the companion app sees it: released by the same developer as the program that asks.
    public static func zembil() -> ProgramSignature? {
        ownTeam().flatMap { ProgramSignature(zembilRule(team: $0)) }
    }

    static func companionRule(team: String) -> String { "\(released(by: team)) and \(marked)" }
    /// The mark, and no leave to load code of others.
    static let marked = "info[\(mark)] exists and !entitlement[\"com.apple.security.cs.disable-library-validation\"] exists"
        + " and !entitlement[\"com.apple.security.cs.allow-dyld-environment-variables\"] exists"
    static func zembilRule(team: String) -> String { "\(released(by: team)) and identifier \"works.halil.zembil\"" }
    // l10n-scan: on

    /// This program can still be checked by others: its files are the ones it was started from. Not so when the app was
    /// replaced on disk meanwhile (`brew upgrade`, a copy by hand).
    static func isWhole() -> Bool {
        var code: SecCode?
        return SecCodeCopySelf([], &code) == errSecSuccess && code.map { SecCodeCheckValidity($0, [], nil) } == errSecSuccess
    }

    static func ownTeam() -> String? {
        var code: SecCode?, still: SecStaticCode?, info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code, SecCodeCopyStaticCode(code, [], &still) == errSecSuccess, let still,
              SecCodeCopySigningInformation(still, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess else { return nil }
        let team = (info as? [CFString: Any])?[kSecCodeInfoTeamIdentifier] as? String
        // It goes into the requirement's text.
        return team.flatMap { $0.count == 10 && $0.allSatisfy { $0.isASCII && ($0.isNumber || $0.isUppercase) } ? $0 : nil }
    }

    /// The process that sent the message still runs the same program, that program satisfies the requirement, and nobody else's
    /// code can be put into it: it runs with the hardened runtime, is not being debugged and may not be. That last part is
    /// the system's word: with System Integrity Protection turned off, macOS lets the user's programs load code into any other.
    func holds(for sender: Sender) -> Bool {
        var code: SecCode?, info: CFDictionary?
        guard SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributeAudit: sender.data] as CFDictionary, [], &code) == errSecSuccess, let code,
              SecCodeCheckValidity(code, [], requirement) == errSecSuccess,
              // The status is the running process's; the call takes it under the type of its parent class.
              SecCodeCopySigningInformation(unsafeBitCast(code, to: SecStaticCode.self), SecCSFlags(rawValue: kSecCSDynamicInformation), &info) == errSecSuccess,
              let status = (info as? [CFString: Any])?[kSecCodeInfoStatus] as? UInt32 else { return false }
        let valid: UInt32 = 0x1, mayBeDebugged: UInt32 = 0x4, hardened: UInt32 = 0x10000, wasDebugged: UInt32 = 0x1000_0000 // CS_… of <kern/cs_blobs.h>
        return status & (valid | hardened) == valid | hardened && status & (mayBeDebugged | wasDebugged) == 0
    }
}
