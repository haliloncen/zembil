import Foundation
import IdentityKit
import os

/// Agent runs log everything to stdout for the scripts. The owner's runs log lifecycle lines to the unified log
/// only, and never what happens in a shell.
@MainActor
enum Log {
    static var toStdout = false
    private static let started = ContinuousClock.now
    /// Read them with `log show --predicate 'subsystem == "works.halil.zembil"'` (before 1.0.0: `works.halil.terminal.preview`).
    private static let logger = Logger(subsystem: ZembilIdentity.bundleID, category: "app")

    static func life(_ text: String) {
        if toStdout { line(text) } else { logger.notice("\(text, privacy: .public)") }
    }

    /// Commands, titles, agent messages.
    static func session(_ text: @autoclosure () -> String) {
        if toStdout { line(text()) }
    }

    private static func line(_ text: String) {
        let elapsed = (ContinuousClock.now - started) / .seconds(1)
        print(String(format: "[%8.3f] ", elapsed) + text)
    }
}
