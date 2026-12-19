// Later work on the main thread through the run loop, in common modes: it also runs while a menu tracks, during a
// live resize, and inside a nested run loop (a test running on the main queue, a modal sheet), where blocks queued on
// DispatchQueue.main wait.
import Foundation

enum MainLoop {
    /// Runs `body` on the main thread soon; callable from any thread.
    static func perform(_ body: @escaping @Sendable @MainActor () -> Void) {
        let loop = CFRunLoopGetMain()
        CFRunLoopPerformBlock(loop, CFRunLoopMode.commonModes.rawValue) { MainActor.assumeIsolated { body() } }
        CFRunLoopWakeUp(loop)
    }

    /// A one-shot timer on the main run loop. Invalidate it to cancel.
    @MainActor @discardableResult
    static func after(_ seconds: TimeInterval, _ body: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: seconds, repeats: false) { _ in MainActor.assumeIsolated { body() } }
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }
}
