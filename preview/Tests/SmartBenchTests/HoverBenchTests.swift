// Hints on hover (feat/v2-smart-hints) on the bench: the same six programs, the same script with two rests of the pointer
// over each point. A hint is visual only, so with hints on, every byte the program gets is today's.
import AppKit
import Foundation
import SmartBench
import SmartKit
import Testing

@Suite("Harm-free bench: hints on hover", .serialized)
@MainActor
struct HoverBenchTests {
    /// Steps in which no key is down and ⌘ plays no part: nothing but a hint may happen there, and never a pointer change.
    static let plainSteps = ["start", "move", "rest", "click", "double-click", "drag", "clear", "right-click", "wheel", "rest-cmd", "leave"]

    @Test(arguments: BenchScenario.all.filter(\.available).map(\.name))
    func hintsChangeNoByte(_ name: String) throws {
        let scenario = try #require(BenchScenario.all.first { $0.name == name })
        let base = try #require(Baseline.run(name))
        let targets = try #require(Expected.targets[name])
        let workspace = try BenchWorkspace.make()

        // Today's view with the rests: a rest is only time, so without its rest steps the run is the recording.
        let today = try Bench.run(scenario, variant: "today", workspace: workspace, rests: true)
        #expect(Bench.differences(base, Bench.withoutRests(today)) == [])
        let found = scenario.points.filter { point in !today.steps.contains { $0.name == "\(point.name).missing" } }
        #expect(today.steps.filter { $0.name.hasSuffix(".rest") || $0.name.hasSuffix(".rest-cmd") }.count == 2 * found.count)

        // Hints on: every step equals today's, the rests too; only ⌘ gestures on a verified target are taken, as before.
        let on = try Bench.runSmart(scenario, enabled: true, workspace: workspace, hints: .underlineAndTip, rests: true)
        #expect(Bench.smartDifferences(today, on, targets: targets) == [])
        func actions(_ step: String) -> [String] { on.steps.first { $0.name == step }?.actions ?? [] }
        func isHint(_ action: String) -> Bool { action.hasPrefix("hinted ") || action.hasPrefix("tip ") }

        // The pointer: in every step without ⌘ exactly as with hints off (the arrow back after a ⌘ gesture's hand included).
        // ⌘ steps are left out: there the mark comes after a short wait, the same with hints on and off, and a live program's
        // settling may end on either side of it.
        let plainOn = try Bench.runSmart(scenario, enabled: true, workspace: workspace, hints: .off, rests: true)
        #expect(Bench.smartDifferences(today, plainOn, targets: targets) == [])
        func cursors(_ run: BenchRun) -> [String] {
            run.steps.filter { Self.plainSteps.contains(String($0.name.split(separator: ".").last ?? "")) }
                .map { "\($0.name): " + $0.actions.filter { $0.hasPrefix("cursor ") }.joined(separator: ",") }
        }
        #expect(cursors(on) == cursors(plainOn))

        for point in found.map(\.name) {
            for plain in Self.plainSteps {
                // The arrow that comes back after a ⌘ gesture's hand is that gesture's, and the same with hints off.
                let other = actions("\(point).\(plain)").filter { !isHint($0) && $0 != "cursor arrow" }
                #expect(other.isEmpty, "\(point).\(plain): \(other)")
                #expect(!actions("\(point).\(plain)").contains("cursor hand"), "\(point).\(plain)")
            }
            // Resting on a verified target underlines it and the tip says what ⌘-click does; elsewhere nothing shows.
            let rest = actions("\(point).rest")
            #expect(rest.contains { $0.hasPrefix("hinted ") } == targets.contains(point), "\(point).rest: \(rest)")
            // The tip the first time; later points of a kind already opened with ⌘-click in this run get none (the ledger's
            // rule, HoverHintTests), so only the first point is asked.
            if !targets.contains(point) || point == scenario.points.first?.name {
                #expect(rest.contains { $0.hasPrefix("tip ") } == targets.contains(point), "\(point).rest: \(rest)")
            }
            // A click takes it away at once (the press is the program's as ever).
            #expect(!actions("\(point).click").contains(where: isHint), "\(point).click")
            guard targets.contains(point) else { continue }
            // ⌘ over the hint: the tip goes at once; the underline stays for ⌘'s short wait, then it is today's mark.
            let pressed = actions("\(point).cmd-press")
            #expect(!pressed.contains { $0.hasPrefix("tip ") }, "\(point).cmd-press: \(pressed)")
            #expect(pressed.contains { $0.hasPrefix("marked ") || $0.hasPrefix("hinted ") }, "\(point).cmd-press: \(pressed)")
        }

        // Switched off, the hints setting changes nothing: today's view, with the rests.
        let off = try Bench.runSmart(scenario, enabled: false, workspace: workspace, hints: .underlineAndTip, rests: true)
        #expect(Bench.differences(today, off) == [])
        #expect(off.steps.filter { !$0.actions.isEmpty }.map(\.name) == [])
    }
}
