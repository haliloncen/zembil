import Foundation
import ServiceManagement

/// What the system says about Zembil as a login item: `SMAppService.Status` in our own words, so that nothing outside
/// this target needs ServiceManagement.
public enum LoginItemStatus: String, CaseIterable, Sendable {
    /// Zembil opens at login.
    case enabled
    /// Not a login item any more: turned off here, or removed in System Settings → General → Login Items.
    case notRegistered
    /// Registered, but the user has to allow it in System Settings before it opens at login.
    case requiresApproval
    /// Not a login item, and never was: what the system says of a main app that has never been registered (measured on
    /// macOS 27 for an ad-hoc and an Apple Development signed app, also after `lsregister`; docs/v2/settings.md). The
    /// documentation's "could not find the service" reads like an error, but for `SMAppService.mainApp` it is the new
    /// user's state. Off, like `notRegistered`.
    case notFound

    /// What the switch shows: on while Zembil is registered, also while it waits for approval (turning it off then
    /// unregisters, as the user expects from a switch that is on).
    public var isOn: Bool { self == .enabled || self == .requiresApproval }

    init(_ status: SMAppService.Status) {
        switch status {
        case .enabled: self = .enabled
        case .requiresApproval: self = .requiresApproval
        case .notFound: self = .notFound
        case .notRegistered: self = .notRegistered
        @unknown default: self = .notFound
        }
    }
}

/// The one door to the login item. The app passes `SystemLoginItemService` (SMAppService.mainApp); tests, demos and
/// agent runs pass `MemoryLoginItemService`, so that nothing but the user's own Zembil ever adds a login item to a Mac.
/// `LoginItemServices.forLaunch` makes that choice and a test pins it.
@MainActor
public protocol LoginItemService: AnyObject {
    /// Whether this is the system's login item (`SystemLoginItemService`); false for every other, the default. Only beside
    /// the system's item does the app keep its note of who had it on (`LoginItemLedger.forApp`).
    var isSystem: Bool { get }
    /// Read from the system each time; nothing is kept.
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    /// System Settings → General → Login Items. Only on the user's click.
    func openSystemSettings()
}

extension LoginItemService {
    public var isSystem: Bool { false }
}

/// Zembil itself as a login item, through the public ServiceManagement API (`SMAppService.mainApp`, macOS 13). The
/// system keeps the record (Background Task Management): the item is the app's bundle identifier with its location and
/// its signing team, so the app replaced at the same place (`guncelle.sh`) stays the same item; see docs/v2/settings.md.
/// Nothing is asked of the system before a method is called.
@MainActor
public final class SystemLoginItemService: LoginItemService {
    fileprivate init() {}

    public var isSystem: Bool { true }

    public var status: LoginItemStatus { LoginItemStatus(SMAppService.mainApp.status) }

    public func register() throws { try SMAppService.mainApp.register() }

    public func unregister() throws { try SMAppService.mainApp.unregister() }

    public func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}

/// A login item that lives in memory: what tests, demos and agent runs use. It never talks to the system. A test (or
/// `ctl … loginitem`) can make the next call fail, or have a registration wait for approval, as the system can.
@MainActor
public final class MemoryLoginItemService: LoginItemService {
    public struct Failure: Error, Equatable, Sendable {
        public var code: Int
        public init(code: Int) { self.code = code }
    }

    public var status: LoginItemStatus
    /// What `register()` leaves: `.enabled`, or `.requiresApproval` as when the user has to allow it first.
    public var registersAs: LoginItemStatus = .enabled
    /// The next `register()` or `unregister()` throws this and changes nothing.
    public var failNext: Failure?
    public private(set) var registerCalls = 0
    public private(set) var unregisterCalls = 0
    public private(set) var openCalls = 0

    public init(status: LoginItemStatus = .notRegistered) {
        self.status = status
    }

    public func register() throws {
        registerCalls += 1
        if let failure = failNext {
            failNext = nil
            throw failure
        }
        status = registersAs
    }

    public func unregister() throws {
        unregisterCalls += 1
        if let failure = failNext {
            failNext = nil
            throw failure
        }
        status = .notRegistered
    }

    public func openSystemSettings() { openCalls += 1 }
}

/// Which service a launch gets.
public enum LoginItemServices {
    /// The arguments that mark an agent's run (main.swift): no global key, settings in memory, the control channel.
    // Command-line flags, not words. l10n-scan: off
    public static let agentFlags = ["--no-hotkey", "--ctl-target"]
    // l10n-scan: on

    /// The system's login item only for the user's own Zembil: an app bundle (`….app`) started without an agent's flag.
    /// Agent runs, `swift run`, demos and test runners get one in memory, whatever they do with it.
    @MainActor public static func forLaunch(arguments: [String] = CommandLine.arguments, bundlePath: String = Bundle.main.bundlePath) -> any LoginItemService {
        usesSystem(arguments: arguments, bundlePath: bundlePath) ? SystemLoginItemService() : MemoryLoginItemService()
    }

    public static func usesSystem(arguments: [String], bundlePath: String) -> Bool {
        let isAgent = arguments.dropFirst().contains { agentFlags.contains($0) }
        return !isAgent && URL(fileURLWithPath: bundlePath).pathExtension == "app"
    }
}
