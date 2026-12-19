import Foundation

@inline(__always)
func terminalRunOnMain(_ operation: @escaping @MainActor () -> Void) {
    if Thread.isMainThread {
        MainActor.assumeIsolated { operation() }
        return
    }
    terminalRunOnMainNextTurn(operation)
}

/// Always defers to the next main-queue turn so layout-driven `@Published` updates
/// land outside SwiftUI's active view-update pass while preserving FIFO order.
@inline(__always)
func terminalRunOnMainNextTurn(_ operation: @escaping @MainActor () -> Void) {
    DispatchQueue.main.async {
        MainActor.assumeIsolated { operation() }
    }
}

/// mac-terminal patch (image paste): runs `operation` on the main run loop's next pass, in its common modes. Unlike a
/// main-queue block it also runs in a run loop nested inside a main-queue block (a menu's tracking loop, a modal, a test
/// on the main actor), so the work never waits for whatever started that loop to return.
func terminalRunOnMainRunLoopNextPass(_ operation: @escaping @MainActor () -> Void) {
    let main = CFRunLoopGetMain()
    CFRunLoopPerformBlock(main, CFRunLoopMode.commonModes.rawValue) { MainActor.assumeIsolated { operation() } }
    CFRunLoopWakeUp(main)
}
