import Foundation
@testable import SideChannel
import Testing

private func bytes(_ string: String) -> [UInt8] { Array(string.utf8) }
private let esc = "\u{1B}"
private let st = "\u{1B}\\"
private let bel = "\u{07}"

/// Feeds `input` in pieces of `chunk` bytes (1 = byte by byte).
private func scanChunked(_ input: [UInt8], chunk: Int, minimal: Bool = false) -> ([SideChannelEvent], [UInt8]) {
    var scanner = SideChannelScanner(minimalStatusReply: minimal)
    var events: [SideChannelEvent] = []
    var replies: [UInt8] = []
    var start = 0
    while start < input.count {
        let end = min(input.count, start + chunk)
        Array(input[start ..< end]).withUnsafeBytes { scanner.scan($0, events: &events, replies: &replies) }
        start = end
    }
    return (events, replies)
}

@Suite("OSC 7501 scanning")
struct ProgramStatusScanTests {
    // Spec example: terraform waiting for approval (ST terminator).
    @Test func specTerraformExampleWithST() {
        let input = bytes("\(esc)]7501;state=blocked:kind=permission:app=terraform:msg=QXBwbHkgMyB0byBhZGQsIDEgdG8gY2hhbmdlLCAwIHRvIGRlc3Ryb3k/\(st)")
        var scanner = SideChannelScanner()
        let (events, replies) = scanner.scan(input)
        #expect(replies.isEmpty)
        #expect(events == [.programStatus(ProgramStatusReport(
            state: .blocked, kind: .permission, app: "terraform",
            message: "Apply 3 to add, 1 to change, 0 to destroy?"
        ))])
    }

    @Test func belTerminator() {
        var scanner = SideChannelScanner()
        let (events, _) = scanner.scan(bytes("\(esc)]7501;state=working:app=claude-code\(bel)"))
        #expect(events == [.programStatus(ProgramStatusReport(state: .working, app: "claude-code"))])
    }

    @Test(arguments: [1, 2, 3, 5, 7, 64])
    func splitAcrossReads(chunk: Int) {
        let input = bytes("text\(esc)]7501;state=done:app=brew:msg=VXBncmFkZWQgMTIgcGFja2FnZXM=\(st)more\(esc)]7501;?\(bel)tail")
        let (events, replies) = scanChunked(input, chunk: chunk)
        #expect(events == [
            .programStatus(ProgramStatusReport(state: .done, app: "brew", message: "Upgraded 12 packages")),
            .programStatusQuery(.bel),
        ])
        #expect(replies == ProgramStatus.queryReply(terminator: .bel))
    }

    @Test func queryRepliesWithSameTerminator() {
        var scanner = SideChannelScanner()
        let st1 = scanner.scan(bytes("\(esc)]7501;?\(st)"))
        #expect(st1.events == [.programStatusQuery(.st)])
        #expect(String(decoding: st1.replies, as: UTF8.self)
            == "\(esc)]7501;?:states=idle,working,done,blocked,error:kinds=permission,question,auth\(st)")
        let bel1 = scanner.scan(bytes("\(esc)]7501;?\(bel)"))
        #expect(bel1.events == [.programStatusQuery(.bel)])
        #expect(bel1.replies.last == 0x07)
    }

    @Test func minimalReply() {
        var scanner = SideChannelScanner(minimalStatusReply: true)
        let result = scanner.scan(bytes("\(esc)]7501;?\(st)"))
        #expect(String(decoding: result.replies, as: UTF8.self) == "\(esc)]7501;?\(st)")
    }

    @Test func overlongIsRejectedAndScannerRecovers() {
        let msg = String(repeating: "A", count: 5000)
        let input = bytes("\(esc)]7501;state=working:msg=\(msg)\(st)\(esc)]7501;state=idle\(st)")
        let (events, _) = scanChunked(input, chunk: 1000)
        #expect(events == [
            .programStatusRejected(.sequenceTooLong),
            .programStatus(ProgramStatusReport(state: .idle)),
        ])
    }

    @Test func overlongOtherOSCIsDroppedWithBoundedMemory() {
        // A 1 MB OSC 52 (clipboard) must not be buffered; following sequences still parse.
        let big = String(repeating: "Q", count: 1 << 20)
        let input = bytes("\(esc)]52;c;\(big)\(bel)\(esc)]133;A\(st)")
        let (events, _) = scanChunked(input, chunk: 65536)
        #expect(events == [.semanticPrompt(.promptStart)])
    }

    @Test func limitBoundaryIsExactly4096Bytes() {
        // ESC ] "7501;state=idle:x=" + pad + ESC \  == 4096 bytes is accepted; 4097 is not.
        let prefix = "7501;state=idle:x="
        let pad = 4096 - 2 - prefix.utf8.count - 2
        var scanner = SideChannelScanner()
        let ok = scanner.scan(bytes("\(esc)]\(prefix)\(String(repeating: "a", count: pad))\(st)"))
        #expect(ok.events == [.programStatus(ProgramStatusReport(state: .idle))])
        let tooLong = scanner.scan(bytes("\(esc)]\(prefix)\(String(repeating: "a", count: pad + 1))\(st)"))
        #expect(tooLong.events == [.programStatusRejected(.sequenceTooLong)])
    }
}

@Suite("OSC 7501 report rules")
struct ProgramStatusParseTests {
    private func parse(_ payload: String) -> Result<ProgramStatusReport, ProgramStatusRejection> {
        let body = Array(payload.utf8)
        return ProgramStatus.parse(payload: body[...], sequenceLength: body.count + 9)
    }

    @Test func malformedPairsSkippedUnknownKeysIgnoredLastWins() {
        let result = parse("state=working:junk:=x:Foo=1:future=yes:app=a:app=b: progress = 40 ")
        #expect(result == .success(ProgramStatusReport(state: .working, progress: 40, app: "b")))
    }

    @Test func stateRequiredAndKnown() {
        #expect(parse("app=x") == .failure(.missingState))
        #expect(parse("state=sleeping") == .failure(.unknownState))
    }

    @Test func kindOnlyWithBlockedAndUnknownKindAbsent() {
        #expect(parse("state=working:kind=permission") == .success(ProgramStatusReport(state: .working)))
        #expect(parse("state=blocked:kind=vote") == .success(ProgramStatusReport(state: .blocked)))
        #expect(parse("state=blocked:kind=question") == .success(ProgramStatusReport(state: .blocked, kind: .question)))
    }

    @Test func progressRules() {
        #expect(parse("state=done:progress=50") == .success(ProgramStatusReport(state: .done)))
        #expect(parse("state=working:progress=101") == .success(ProgramStatusReport(state: .working)))
        #expect(parse("state=working:progress=-1") == .success(ProgramStatusReport(state: .working)))
        #expect(parse("state=blocked:progress=0") == .success(ProgramStatusReport(state: .blocked, progress: 0)))
    }

    @Test func idGrammarAndLimits() {
        #expect(parse("state=working:id=build/test") == .success(ProgramStatusReport(state: .working, id: "build/test")))
        #expect(parse("state=working:id=a//b") == .failure(.invalidID))
        #expect(parse("state=working:id=") == .failure(.invalidID))
        #expect(parse("state=working:id=\(String(repeating: "x", count: 33))") == .failure(.idTooLong))
        #expect(parse("state=working:id=a/b/c/d/e/f/g/h/i") == .failure(.idTooLong))
    }

    @Test func appRules() {
        #expect(parse("state=idle:app=\(String(repeating: "x", count: 33))") == .failure(.appTooLong))
        #expect(parse("state=idle:app=a,b") == .success(ProgramStatusReport(state: .idle))) // outside set: absent
    }

    @Test func keyLengthLimit() {
        #expect(parse("state=idle:\(String(repeating: "k", count: 17))=1") == .failure(.keyTooLong))
    }

    @Test func base64Rules() {
        // "a\nb" contains a control character: the whole report is refused.
        let newline = Data("a\nb".utf8).base64EncodedString()
        #expect(parse("state=done:msg=\(newline)") == .failure(.controlCharacter))
        // C1 control U+0085.
        let c1 = Data("x\u{85}y".utf8).base64EncodedString()
        #expect(parse("state=done:msg=\(c1)") == .failure(.controlCharacter))
        // Not base64 ("-" and "_" are in the value set but not in standard base64).
        #expect(parse("state=done:msg=ab-_") == .failure(.invalidBase64))
        // Padding optional.
        #expect(parse("state=done:title=SGk") == .success(ProgramStatusReport(state: .done, title: "Hi")))
        // Bidi override is accepted but disarmed.
        let rlo = Data("a\u{202E}b".utf8).base64EncodedString()
        #expect(parse("state=done:msg=\(rlo)") == .success(ProgramStatusReport(state: .done, message: "ab")))
    }

    @Test func titleAndMessageLimits() {
        let longTitle = Data(String(repeating: "t", count: 193).utf8).base64EncodedString()
        #expect(parse("state=done:title=\(longTitle)") == .failure(.titleTooLong))
        let encodedTooLong = String(repeating: "A", count: 2736)
        #expect(parse("state=done:msg=\(encodedTooLong)") == .failure(.messageTooLong))
    }
}

@Suite("Record store lifetimes")
struct ProgramStatusStoreTests {
    private func report(_ payload: String) -> ProgramStatusReport {
        var scanner = SideChannelScanner()
        let events = scanner.scan(Array("\u{1B}]7501;\(payload)\u{1B}\\".utf8)).events
        guard case let .programStatus(report) = events.first else {
            Issue.record("not a report: \(events)")
            return ProgramStatusReport(state: .idle)
        }
        return report
    }

    // Spec example "One program" (brew).
    @Test func specBrewExample() {
        var store = ProgramStatusStore()
        store.apply(report("state=working:app=brew:msg=SW5zdGFsbGluZyB1cGRhdGVz"))
        #expect(store.root?.message == "Installing updates")
        store.apply(report("state=blocked:kind=auth:app=brew:msg=UGFzc3dvcmQgcmVxdWlyZWQgdG8gaW5zdGFsbCB1cGRhdGVz"))
        #expect(store.root?.kind == .auth)
        #expect(store.root?.message == "Password required to install updates")
        store.apply(report("state=working:app=brew:msg=SW5zdGFsbGluZyB1cGRhdGVz"))
        #expect(store.root?.kind == nil) // replaced whole
        store.apply(report("state=done:app=brew:msg=VXBncmFkZWQgMTIgcGFja2FnZXM="))
        store.promptStarted()
        #expect(store.root?.state == .done) // done survives the next prompt
        #expect(store.root?.message == "Upgraded 12 packages")
    }

    // Spec example "Several records" (deploy).
    @Test func specDeployExample() {
        var store = ProgramStatusStore()
        store.apply(report("state=working:app=deploy:msg=RGVwbG95aW5nIHYyLjQuMQ=="))
        store.apply(report("state=working:id=us-east:title=VVMgRWFzdA==:progress=40:msg=UHVzaGluZyBpbWFnZQ=="))
        store.apply(report("state=blocked:kind=permission:id=eu-west:title=RVUgV2VzdA==:msg=QXBwcm92ZSBkZXBsb3kgdG8gZXUtd2VzdCAocHJvZHVjdGlvbik/"))
        #expect(store.records["eu-west"]?.report.message == "Approve deploy to eu-west (production)?")
        #expect(store.records["us-east"]?.report.progress == 40)
        #expect(store.effectiveApp(for: "eu-west") == "deploy") // inherited from root
        #expect(store.root?.state == .working)
        store.apply(report("state=done:id=us-east:title=VVMgRWFzdA==:msg=SGVhbHRoeQ=="))
        store.apply(report("state=clear:id=us-east"))
        store.apply(report("state=clear:id=eu-west"))
        #expect(store.records.count == 1)
        store.apply(report("state=done:app=deploy:msg=RGVwbG95ZWQgdG8gMyByZWdpb25z"))
        #expect(store.root?.message == "Deployed to 3 regions")
    }

    @Test func clearRemovesChildrenAndNoIDClearsAll() {
        var store = ProgramStatusStore()
        store.apply(report("state=working:id=build"))
        store.apply(report("state=working:id=build/test"))
        store.apply(report("state=working:id=builder"))
        store.apply(report("state=clear:id=build"))
        #expect(Set(store.records.keys) == ["builder"])
        store.apply(report("state=clear"))
        #expect(store.records.isEmpty)
    }

    @Test func promptAndExitDropTransientOnly() {
        var store = ProgramStatusStore()
        store.apply(report("state=working:id=a"))
        store.apply(report("state=blocked:id=b"))
        store.apply(report("state=error:id=c"))
        store.apply(report("state=idle:id=d"))
        store.processExited()
        #expect(Set(store.records.keys) == ["c", "d"])
    }

    @Test func evictsLeastRecentlyUpdatedAtCapacity() {
        var store = ProgramStatusStore()
        for index in 0 ..< ProgramStatusStore.capacity {
            store.apply(ProgramStatusReport(state: .idle, id: "r\(index)"))
        }
        store.apply(ProgramStatusReport(state: .idle, id: "r0")) // refresh r0, r1 is now oldest
        store.apply(ProgramStatusReport(state: .idle, id: "new"))
        #expect(store.records.count == ProgramStatusStore.capacity)
        #expect(store.records["r1"] == nil)
        #expect(store.records["r0"] != nil)
    }
}

@Suite("Other sequences")
struct OtherSequenceTests {
    @Test func semanticPrompts() {
        var scanner = SideChannelScanner()
        let input = "\(esc)]133;A\(st)$ \(esc)]133;B\(st)ls\r\n\(esc)]133;C\(bel)out\(esc)]133;D;2\(st)\(esc)]133;D\(st)\(esc)]133;A;cl=m\(st)"
        #expect(scanner.scan(bytes(input)).events == [
            .semanticPrompt(.promptStart),
            .semanticPrompt(.inputStart),
            .semanticPrompt(.commandStart(commandLine: nil)),
            .semanticPrompt(.commandEnd(exitCode: 2)),
            .semanticPrompt(.commandEnd(exitCode: nil)),
            .semanticPrompt(.promptStart),
        ])
    }

    @Test func commandLineDecodedAndStripped() {
        var scanner = SideChannelScanner()
        let events = scanner.scan(bytes("\(esc)]133;C;cmdline_url=sleep%206%3B%20echo%20%C5%9F%1B%5B2J\(st)\(esc)]133;C;cmdline_url=\(st)")).events
        #expect(events == [
            .semanticPrompt(.commandStart(commandLine: "sleep 6; echo ş[2J")),
            .semanticPrompt(.commandStart(commandLine: nil)),
        ])
    }

    @Test func workingDirectoryDecodedAndStripped() {
        var scanner = SideChannelScanner()
        let events = scanner.scan(bytes("\(esc)]7;file://mac.local/Users/h/a%20b/%C3%A7%0A%1Bx\(st)")).events
        #expect(events == [.workingDirectory(host: "mac.local", path: "/Users/h/a b/çx")])
    }

    @Test func progressNotificationsTitleBell() {
        var scanner = SideChannelScanner()
        let input = "\(esc)]9;4;1;42\(st)\(esc)]9;4;3\(bel)\(esc)]9;4;0\(st)\(esc)]9;Build done\(bel)"
            + "\(esc)]777;notify;Claude;Needs; you\(st)\(esc)]2;✳ Title\u{202E}\(bel)ding\(bel)"
        #expect(scanner.scan(bytes(input)).events == [
            .progress(.set, percent: 42),
            .progress(.indeterminate, percent: nil),
            .progress(.remove, percent: nil),
            .notification(title: nil, body: "Build done"),
            .notification(title: "Claude", body: "Needs; you"),
            .title("✳ Title"),
            .bell,
        ])
    }

    @Test func belInsideStringsIsNotABell() {
        var scanner = SideChannelScanner()
        // APC (kitty graphics style) and DCS containing BEL bytes, then a real BEL.
        let input = "\(esc)_Gf=100;\(bel)AAAA\(st)\(esc)Pq\(bel)\(st)\(bel)"
        #expect(scanner.scan(bytes(input)).events == [.bell])
    }

    @Test func belInCSIRings() {
        var scanner = SideChannelScanner()
        #expect(scanner.scan(bytes("\(esc)[1\(bel)m")).events == [.bell])
    }

    @Test func cancelAbortsOSC() {
        var scanner = SideChannelScanner()
        let input = "\(esc)]7501;state=working\u{18}\(esc)]7501;state=idle\(st)"
        #expect(scanner.scan(bytes(input)).events == [.programStatus(ProgramStatusReport(state: .idle))])
    }

    @Test func escInsideOSCEndsItAndStartsNewSequence() {
        var scanner = SideChannelScanner()
        // OSC 2 cut by "ESC [" (CSI): dispatched, then the following OSC still parses.
        let input = "\(esc)]2;hi\(esc)[0m\(esc)]133;A\(st)"
        #expect(scanner.scan(bytes(input)).events == [.title("hi"), .semanticPrompt(.promptStart)])
    }

    @Test func risIsReported() {
        var scanner = SideChannelScanner()
        #expect(scanner.scan(bytes("\(esc)c")).events == [.fullReset])
    }

    @Test func utf8ContinuationBytesAreNotC1() {
        // U+009D (0xC2 0x9D) must not be taken as an 8-bit OSC introducer.
        var scanner = SideChannelScanner()
        #expect(scanner.scan(bytes("a\u{9D}7501;?\(st)b")).events.isEmpty)
    }
}
