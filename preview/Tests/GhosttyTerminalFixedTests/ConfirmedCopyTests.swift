// A copy the host was asked about: only the text it was shown reaches the pasteboard (PATCHES.md, 12).
import AppKit
import GhosttyKit
@testable import GhosttyTerminalFixed
import Testing
import TestWaits

@MainActor @Suite struct ConfirmedCopyTests {
    final class Host: TerminalSurfaceClipboardConfirmationDelegate {
        var asked: [String] = []
        var answer = true
        func terminalDidRequestClipboardConfirmation(_ request: TerminalClipboardConfirmationRequest) {
            asked.append(request.contents)
            request.respond(allow: answer)
        }
    }

    @Test(arguments: [true, false]) func onlyTheShownTextIsCopied(_ answer: Bool) async {
        let board = NSPasteboard(name: NSPasteboard.Name("works.halil.zembil.test.confirm.\(UUID().uuidString)"))
        defer { board.releaseGlobally() }
        board.clearContents()
        board.setString("the user's", forType: .string)
        let host = Host(), bridge = TerminalCallbackBridge(delegate: host)
        host.answer = answer
        bridge.pasteboard = board
        let before = board.changeCount
        let contents = [TerminalClipboardContent(mime: "text/html", data: Data("<b>other</b>".utf8)), TerminalClipboardContent(mime: "text/plain", data: Data("shown".utf8))]
        withClipboardCompletePayload(contents: contents, available: [], confirmed: false, remember: false) { payload in
            terminalControllerWriteClipboardCallback(userdata: Unmanaged.passUnretained(bridge).toOpaque(), clipboard: GHOSTTY_CLIPBOARD_STANDARD,
                                                     contents: payload.pointee.contents!, contentsLen: payload.pointee.contents_len, confirm: true)
        }
        await until { !host.asked.isEmpty }
        #expect(host.asked == ["shown"])
        #expect(board.string(forType: .string) == (answer ? "shown" : "the user's"))
        #expect(!(board.types ?? []).contains(NSPasteboard.PasteboardType("text/html")))
        if !answer { #expect(board.changeCount == before) }
    }
}
