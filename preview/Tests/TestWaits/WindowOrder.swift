import AppKit

/// Those of `windows` that are on the screen, front to back, once `isSo` is true of their order and stays true; else as they
/// were when the wait was over.
///
/// A new level or place reaches the window server some turns of the run loop later. Asked before that, AppKit answers with an
/// order that may never be seen, and windows just ordered in come one by one. So the server must have every level, both must
/// tell the same order, and a moment later it must still be so.
@MainActor public func lastingOrder(of windows: [NSWindow], _ isSo: ([NSWindow]) -> Bool) -> [NSWindow] {
    let shown = windows.filter(\.isVisible)
    func ours(_ numbers: [Int]) -> [NSWindow] { numbers.compactMap { number in shown.first { $0.windowNumber == number } } }
    var order: [NSWindow] = []
    func isThere() -> Bool {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        order = ours(list.compactMap { $0[kCGWindowNumber as String] as? Int })
        let layers = Dictionary(list.map { ($0[kCGWindowNumber as String] as? Int, $0[kCGWindowLayer as String] as? Int) }, uniquingKeysWith: { first, _ in first })
        return isSo(order) && shown.allSatisfy { layers[$0.windowNumber] == $0.level.rawValue }
            && order == ours(NSWindow.windowNumbers(options: [])?.map(\.intValue) ?? [])
    }
    runLoopUntil(isThere)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
    runLoopUntil(isThere)
    return order
}
