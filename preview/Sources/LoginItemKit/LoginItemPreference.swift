import Foundation
import Observation

/// The "Open at login" switch's model: the system's status, read when asked (the settings open, Genel appears, the app
/// becomes active), never a stored flag, so that a login item removed in System Settings turns the switch off. Turning
/// the switch registers or unregisters at once; a call that leaves the system elsewhere than asked shows one short line.
@MainActor
@Observable
public final class LoginItemPreference {
    /// The last turn of the switch did not reach the system.
    public enum Problem: String, Equatable, Sendable {
        case couldNotTurnOn, couldNotTurnOff
    }

    /// As last read from the system.
    public private(set) var status: LoginItemStatus
    /// Set by a turn of the switch that the system did not follow; cleared by the next turn, or when a later reading
    /// finds the state the user asked for.
    public private(set) var problem: Problem?

    /// Every reading and every turn, with the status after it: the app keeps its note of who registered (`LoginItemLedger`).
    @ObservationIgnored public var onChange: ((LoginItemStatus) -> Void)?
    /// For the log: what a turn of the switch got from the system when it threw.
    @ObservationIgnored public var onFailure: ((any Error) -> Void)?
    @ObservationIgnored public let service: any LoginItemService
    /// How often `followApproval` reads the status while it waits for approval. A reading costs about a millisecond.
    @ObservationIgnored public var approvalPoll: Duration = .seconds(1.5)

    public init(service: any LoginItemService) {
        self.service = service
        status = service.status
    }

    /// The switch: on while Zembil is registered, also while it waits for approval.
    public var isOn: Bool { status.isOn }
    /// The line and the "Open Login Items…" button.
    public var needsApproval: Bool { status == .requiresApproval }

    /// Reads the system's status again.
    public func refresh() {
        let now = service.status
        if now != status {
            status = now
            // Told twice, as `SettingsModel` does: observation speaks before the value is stored.
            _$observationRegistrar.withMutation(of: self, keyPath: \.status) {}
        }
        // Whatever went wrong before, the system now is where the user wanted it.
        if let problem, (problem == .couldNotTurnOn) == now.isOn { set(problem: nil) }
        onChange?(now)
    }

    /// The user turned the switch. Errors the system gives on the way to the state asked for (already registered,
    /// already gone, waiting for approval) are not shown: the status read afterwards decides.
    public func turn(_ on: Bool) {
        set(problem: nil)
        do {
            if on { try service.register() } else { try service.unregister() }
        } catch {
            onFailure?(error)
        }
        let now = service.status
        if now != status {
            status = now
            _$observationRegistrar.withMutation(of: self, keyPath: \.status) {}
        }
        if now.isOn != on { set(problem: on ? .couldNotTurnOn : .couldNotTurnOff) }
        onChange?(now)
    }

    /// "Open Login Items…": System Settings at General → Login Items. Only from the user's click.
    public func openSystemSettings() { service.openSystemSettings() }

    /// While the row is in view and the system waits for approval. The user answers in System Settings, and Zembil's
    /// non-activating panel may stay in view above it the whole time: no app becomes active, no window becomes key, so
    /// nothing tells Zembil. Reads the status every `approvalPoll` and returns once it no longer waits for approval, once
    /// `inView` says the row is gone (the settings closed), or when the task is cancelled (Genel went away).
    public func followApproval(while inView: () -> Bool = { true }) async {
        while needsApproval {
            do { try await Task.sleep(for: approvalPoll) } catch { return }
            guard inView() else { return }
            refresh()
        }
    }

    private func set(problem new: Problem?) {
        guard new != problem else { return }
        problem = new
        _$observationRegistrar.withMutation(of: self, keyPath: \.problem) {}
    }
}
