import Foundation
import Testing
@testable import TourKit

@Suite("Tour: words")
struct TourStringsTests {
    /// The toggle task names the key the app gives it (the live setting, AppController.tourContext); without one, F1, the
    /// default since 2026-12-18 (docs/v2/hotkey.md).
    @Test func theToggleTaskNamesTheKeyItIsGiven() {
        #expect(TourContext().keyLabel == "F1")
        let plain = TourStrings.detail(.toggle, context: TourContext())
        #expect(plain.contains("F1") && !plain.contains("F2"))
        let f2 = TourStrings.detail(.toggle, context: TourContext(keyLabel: "F2"))
        #expect(f2.contains("F2") && !f2.contains("F1"))
        #expect(KeyCaps.tokens(keyLabel: "F1").contains("F1"))
        // No key while the global key is not Zembil's alone (the app passes the shown label, empty then): the menu instead.
        let noKey = TourStrings.detail(.toggle, context: TourContext(keyLabel: ""))
        #expect(!noKey.isEmpty && noKey != plain && !noKey.contains("F1") && !noKey.contains("  "))
        #expect(!KeyCaps.tokens(keyLabel: "").contains(""))
    }

    @Test func keyCapsFindTheKeys() {
        #expect(KeyCaps.tokens(keyLabel: "F2").first?.count == 2)
        let text = KeyCaps.text("Press ⌘T, or ⌘D. F2 too.", keys: KeyCaps.tokens(keyLabel: "F2"), font: .systemFont(ofSize: 12), color: .white, look: .dark)
        var attachments = 0
        text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in if value != nil { attachments += 1 } }
        #expect(attachments == 3)
        #expect(text.string.contains("Press "))
    }
}
