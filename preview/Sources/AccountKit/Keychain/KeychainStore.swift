import Foundation
import Synchronization

/// Generic passwords by service and account name. Three implementations: `SystemKeychain` (Security.framework, for
/// Zembil's own items), `SecurityToolKeychain` (`/usr/bin/security`, for Claude Code's item, whose access list trusts
/// that tool) and `MemoryKeychain` (tests and demos).
public protocol KeychainStore: Sendable {
    /// Nil when there is no such item.
    func read(service: String, account: String) throws -> Data?
    /// Creates the item or replaces its data in place (the item's access list stays as it is).
    func write(_ data: Data, service: String, account: String) throws
    /// A missing item is not an error.
    func delete(service: String, account: String) throws
}

public enum KeychainError: Error, Equatable, Sendable {
    /// The keychain is locked or asked for a decision nobody can give now.
    case interactionNotAllowed
    /// The user or the access list said no.
    case denied
    case timedOut
    /// Any other status (Security.framework `OSStatus` or the tool's exit code).
    case failed(Int32)
}

/// Keeps items in memory. Can be told to fail, to test what callers do then.
public final class MemoryKeychain: KeychainStore, Sendable {
    public struct Key: Hashable, Sendable {
        public var service: String
        public var account: String
    }

    private struct Box: Sendable {
        var items: [Key: Data] = [:]
        var failReads: KeychainError?
        var failWrites: KeychainError?
        var writes = 0
        var reads = 0
    }

    private let box = Mutex(Box())

    public init(_ items: [Key: Data] = [:]) { box.withLock { $0.items = items } }

    public func read(service: String, account: String) throws -> Data? {
        try box.withLock { b in
            b.reads += 1
            if let e = b.failReads { throw e }
            return b.items[Key(service: service, account: account)]
        }
    }

    public func write(_ data: Data, service: String, account: String) throws {
        try box.withLock { b in
            if let e = b.failWrites { throw e }
            b.items[Key(service: service, account: account)] = data
            b.writes += 1
        }
    }

    public func delete(service: String, account: String) throws {
        try box.withLock { b in
            if let e = b.failWrites { throw e }
            b.items[Key(service: service, account: account)] = nil
        }
    }

    public func failReads(_ error: KeychainError?) { box.withLock { $0.failReads = error } }
    public func failWrites(_ error: KeychainError?) { box.withLock { $0.failWrites = error } }
    public var writeCount: Int { box.withLock { $0.writes } }
    public var readCount: Int { box.withLock { $0.reads } }
    public var keys: [Key] { box.withLock { Array($0.items.keys) } }
    public func value(service: String, account: String) -> Data? { box.withLock { $0.items[Key(service: service, account: account)] } }
}
