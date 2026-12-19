import Foundation
import Security

/// The login keychain through Security.framework. Items Zembil creates trust Zembil's code signature, so it reads
/// them without asking; with the Apple Development signature of `bundle.sh` that holds across rebuilds.
public struct SystemKeychain: KeychainStore {
    public init() {}

    private func base(_ service: String, _ account: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account]
    }

    public func read(service: String, account: String) throws -> Data? {
        var query = base(service, account)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var out: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &out)
        if status == errSecItemNotFound { return nil }
        try Self.check(status)
        return out as? Data
    }

    public func write(_ data: Data, service: String, account: String) throws {
        let update = SecItemUpdate(base(service, account) as CFDictionary, [kSecValueData: data] as CFDictionary)
        if update != errSecItemNotFound { return try Self.check(update) }
        var add = base(service, account)
        add[kSecValueData] = data
        add[kSecAttrLabel] = service
        try Self.check(SecItemAdd(add as CFDictionary, nil))
    }

    public func delete(service: String, account: String) throws {
        let status = SecItemDelete(base(service, account) as CFDictionary)
        if status == errSecItemNotFound { return }
        try Self.check(status)
    }

    static func check(_ status: OSStatus) throws {
        switch status {
        case errSecSuccess: return
        case errSecInteractionNotAllowed, errSecNotAvailable, errSecNoSuchKeychain: throw KeychainError.interactionNotAllowed
        case errSecAuthFailed, errSecUserCanceled: throw KeychainError.denied
        default: throw KeychainError.failed(status)
        }
    }
}
