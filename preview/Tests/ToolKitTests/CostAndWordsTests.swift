import Foundation
import SideChannel
import Testing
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

    @Test func perEvent() {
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

    @Test func perCommandLine() {
        let lines = CommandLineTests.samples.map(\.0)
        let clock = ContinuousClock()
        var found = 0
        let took = clock.measure {
            for _ in 0 ..< 50 { for line in lines where ToolRecognizer.match(commandLine: line) != nil { found += 1 } }
        }
        let micro = Double((took / (50 * lines.count)).components.attoseconds) / 1e12
        print("ToolRecognizer: \(String(format: "%.2f", micro)) µs per command line")
        #expect(found == 50 * lines.count)
        #expect(micro < 60)
    }

    @Test func perTab() {
        // What a tab holds: a few words of state, no history.
        print("ToolSense: \(MemoryLayout<ToolSense>.size) bytes per pane")
        #expect(MemoryLayout<ToolSense>.size < 512)
    }

    @Test func longLinesAreCut() {
        let line = "pnpm test " + String(repeating: "--flag ", count: 5000)
        let clock = ContinuousClock()
        var match: ToolMatch?
        let took = clock.measure { match = ToolRecognizer.match(commandLine: line) }
        #expect(match?.label == "pnpm test")
        #expect(took < .milliseconds(5))
    }
}

@Suite("Words")
struct WordsTests {
    /// The catalog in the sources: every key has English and Turkish, plurals as plural variations.
    private func catalog() throws -> [String: Any] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources/ToolKit/Resources/Localizable.xcstrings").standardized
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        return json?["strings"] as? [String: Any] ?? [:]
    }

    @Test func everyStringHasTurkish() throws {
        let strings = try catalog()
        #expect(strings.count == 19)
        for (key, value) in strings {
            let loc = (value as? [String: Any])?["localizations"] as? [String: Any]
            #expect(loc?["en"] != nil, "\(key)")
            #expect(loc?["tr"] != nil, "\(key)")
            if key.contains("%lld") {
                let plural = ((loc?["tr"] as? [String: Any])?["variations"] as? [String: Any])?["plural"] as? [String: Any]
                #expect(plural?["one"] != nil && plural?["other"] != nil, "\(key)")
            }
            #expect((value as? [String: Any])?["comment"] != nil, "\(key)")
        }
    }

    @Test func turkishFromTheBuiltBundle() throws {
        let path = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj"))
        let tr = try #require(Bundle(path: path))
        #expect(tr.localizedString(forKey: "%@ is waiting for you", value: nil, table: nil) == "%@ seni bekliyor")
        #expect(tr.localizedString(forKey: "done", value: nil, table: nil) == "bitti")
        // What an agent waits for, in the words the island used before ToolKit.
        #expect(tr.localizedString(forKey: "%@ needs approval", value: nil, table: nil) == "%@ onay bekliyor")
        #expect(tr.localizedString(forKey: "%@ has a question", value: nil, table: nil) == "%@ soru soruyor")
        #expect(tr.localizedString(forKey: "%@ needs you to sign in", value: nil, table: nil) == "%@ giriş bekliyor")
        #expect(tr.localizedString(forKey: "needs approval", value: nil, table: nil) == "onay bekliyor")
        let format = tr.localizedString(forKey: "%lld passed", value: nil, table: nil)
        #expect(String.localizedStringWithFormat(format, 214) == "214 geçti")
    }

    @Test func englishFromTheBuiltBundle() throws {
        let path = try #require(Bundle.module.path(forResource: "en", ofType: "lproj"))
        let en = try #require(Bundle(path: path))
        for (key, text) in [("%@ is working", "%@ is working"), ("%@ is waiting for you", "%@ is waiting for you"), ("ready", "ready")] {
            #expect(en.localizedString(forKey: key, value: nil, table: nil) == text)
        }
        #expect(String.localizedStringWithFormat(en.localizedString(forKey: "%lld failed", value: nil, table: nil), 3) == "3 failed")
    }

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
