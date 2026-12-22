import Foundation

/// How long a test waits for something it expects. The waits end as soon as it is there, so the length costs nothing: it is
/// for a slow, busy machine and catches only what hangs, never what is slow.
public let patience: Double = 60

/// A wait's limit: `patience`, and at least 500 looks. Where the main thread is busy with other work a look comes seldom, and
/// the minute alone could be over before the thing waited for had its turn.
public struct Patience {
    private let end = ProcessInfo.processInfo.systemUptime + patience
    private var looks = 0

    public init() {}

    /// Asked once before each look.
    public mutating func isOver() -> Bool {
        looks += 1
        return looks > 500 && ProcessInfo.processInfo.systemUptime > end
    }
}

/// Waits until `isSo`, at most as long as `Patience`; the caller's `#expect` judges. A fixed sleep is only for what must not
/// come.
public func until(isolation: isolated (any Actor)? = #isolation, _ isSo: () -> Bool) async {
    var limit = Patience()
    while !isSo(), !limit.isOver() {
        guard (try? await Task.sleep(for: .milliseconds(10))) != nil else { return }
    }
}

/// The same for a test that is not `async`: the main run loop turns meanwhile.
@MainActor public func runLoopUntil(_ isSo: () -> Bool) {
    var limit = Patience()
    while !isSo(), !limit.isOver() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
}

/// Tests that measure how fast the code is run only when asked for, on the Mac they are meant for: scripts/test.sh --mac.
/// Anywhere else they would measure the machine. `@Test(.enabled(if: measuresSpeed))`.
public let measuresSpeed = ProcessInfo.processInfo.environment["ZEMBIL_SPEED"] != nil
