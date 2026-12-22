import Foundation
import SideChannel
import Testing
import TestWaits
@testable import ToolKit

@Suite("What recognition costs")
struct CostTests {
    /// A long Claude Code session as events: titles, progress, reports, notifications, between commands of a shell.
    static func session(_ rounds: Int) -> [SideChannelEvent] {
        var events: [SideChannelEvent] = []
        for i in 0 ..< rounds {
            events.append(.semanticPrompt(.promptStart))
            events.append(.workingDirectory(host: nil, path: "/Users/me/web"))
            events.append(.semanticPrompt(.commandStart(commandLine: i % 3 == 0 ? "claude --continue" : i % 3 == 1 ? "cd api && pnpm --filter web test" : "kubectl --context prod get pods -n web")))
            for k in 0 ..< 20 {
                events.append(.title(k % 2 == 0 ? "✶ Reading the tests" : "✳ Reading the tests"))
                events.append(.progress(.indeterminate, percent: nil))
                events.append(.programStatus(ProgramStatusReport(state: k % 5 == 4 ? .blocked : .working, id: k % 3 == 0 ? "main/sub" : nil, app: "claude-code")))
            }
            events.append(.notification(title: "Claude Code", body: "Claude needs your permission to use Bash"))
            events.append(.progress(.remove, percent: nil))
            events.append(.semanticPrompt(.commandEnd(exitCode: 0)))
        }
        return events
    }

    @Test(.enabled(if: measuresSpeed)) func perEvent() {
        let events = Self.session(400)
        var sense = ToolSense()
        let clock = ContinuousClock()
        // Warm up, then measure.
        for e in events.prefix(200) { sense.handle(e) }
        let took = clock.measure { for e in events { sense.handle(e) } }
        let perEvent = took / events.count
        let micro = Double(perEvent.components.attoseconds) / 1e12 + Double(perEvent.components.seconds) * 1e6
        print("ToolSense: \(events.count) events, \(String(format: "%.2f", micro)) µs per event")
        // A side-channel event already costs the app far more (a strip refresh); this must stay well below it.
        #expect(micro < 25)
    }

    @Test(.enabled(if: measuresSpeed)) func perCommandLine() {
        let lines = CommandLineTests.samples.map(\.0), long = Self.longLine
        let clock = ContinuousClock()
        let took = clock.measure {
            for _ in 0 ..< 50 { for line in lines { _ = ToolRecognizer.match(commandLine: line) } }
        }
        let micro = Double((took / (50 * lines.count)).components.attoseconds) / 1e12
        print("ToolRecognizer: \(String(format: "%.2f", micro)) µs per command line")
        #expect(micro < 60)
        #expect(clock.measure { _ = ToolRecognizer.match(commandLine: long) } < .milliseconds(5))
    }

    private static let longLine = "pnpm test " + String(repeating: "--flag ", count: 5000)

    @Test func aLongLineIsCutAndStillKnown() {
        #expect(ToolRecognizer.match(commandLine: Self.longLine)?.label == "pnpm test")
    }
}

@Suite("Words")
struct WordsTests {
    @Test func sentencesUseTheCatalog() {
        let claude = ToolCatalog.tool(id: "claude-code")!
        let reading = { (a: ToolActivity) in ToolReading(match: ToolMatch(tool: claude), activity: a).sentence }
        #expect(reading(.working) == ToolKitStrings.agentWorking("Claude Code"))
        #expect(reading(.waiting) == ToolKitStrings.agentWaiting("Claude Code"))
        #expect(reading(.done) == ToolKitStrings.agentDone("Claude Code"))
        #expect(reading(.failed) == ToolKitStrings.agentFailed("Claude Code"))
        #expect(reading(.idle) == ToolKitStrings.agentReady("Claude Code"))
        // Whatever the language, the product's name stays as it is and the number is there.
        #expect(reading(.waiting).contains("Claude Code"))
        #expect(ToolKitStrings.passed(214).contains("214"))
        #expect(ToolKitStrings.passed(1234).contains(1234.formatted()))
    }
}
