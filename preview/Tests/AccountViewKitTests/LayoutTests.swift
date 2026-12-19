import AccountKit
import AppKit
import Foundation
import Testing
@testable import AccountViewKit

/// Light theme from the first frame, the empty-state drawing, notes and buttons that fit, live accessibility settings.
@Suite("Accounts view: layout and look", .serialized)
@MainActor
struct LayoutTests {
    /// Built as the app builds it (no fixed accessibility options), a light section is light everywhere: the banner's
    /// words were white on a pale plate before.
    @Test func aFreshLightSectionIsLightEverywhere() throws {
        let (service, work, personal) = demoService()
        service.setActiveForTesting(work)
        service.setNoticeForTesting(.switched(from: work, to: personal, trigger: .manual))
        let section = AccountsSectionView(service: service, theme: .light)
        section.frame = NSRect(x: 0, y: 0, width: 380, height: 500)
        #expect(section.describe().contains("banner: \(AccountStrings.switched("Personal"))"))
        #expect(!section.style.dark && !section.banner.style.dark && !section.emptyArt.style.dark)
        let words = try #require(section.banner.titleColorForTesting?.usingColorSpace(.sRGB))
        #expect(words.whiteComponentOrBrightness < 0.3, "banner words must be dark on light")
        // And the other way round.
        section.theme = .dark
        let dark = try #require(section.banner.titleColorForTesting?.usingColorSpace(.sRGB))
        #expect(dark.whiteComponentOrBrightness > 0.7)
    }

    /// The drawing is two people (a head over solid shoulders), not two faces; the arrow's head lies along the curve.
    @Test func theEmptyMarkDrawsPeopleAndATrueArrow() throws {
        let mark = EmptyMark(style: AccountStyle(theme: .light, increasedContrast: false, reducedTransparency: false, reducedMotion: true))
        mark.frame = NSRect(x: 0, y: 0, width: 64, height: 48)
        let g = EmptyMark.geometry(in: mark.bounds)
        // The arrow lands just above the second disc, pointing down into it.
        #expect(g.end.y < g.right.minY && g.direction.dy > 0.5)
        let (a, b) = EmptyMark.head(g)
        func angle(_ p: CGPoint) -> CGFloat {
            let v = CGVector(dx: g.end.x - p.x, dy: g.end.y - p.y), len = hypot(v.dx, v.dy)
            return acos((v.dx * g.direction.dx + v.dy * g.direction.dy) / len)
        }
        #expect(abs(angle(a) - angle(b)) < 0.01, "wings symmetric around the tangent")
        #expect(angle(a) > 0.3 && angle(a) < 0.8)
        // Pixels: the middle of the shoulders is filled (a frown left it empty), the gap between head and shoulders is not.
        let rep = try #require(mark.bitmapImageRepForCachingDisplay(in: mark.bounds))
        mark.cacheDisplay(in: mark.bounds, to: rep)
        let scale = CGFloat(rep.pixelsWide) / mark.bounds.width
        func alpha(_ x: CGFloat, _ y: CGFloat) -> CGFloat { rep.colorAt(x: Int(x * scale), y: Int(y * scale))?.alphaComponent ?? 0 }
        let disc = g.left
        #expect(alpha(disc.midX, disc.minY + 23) > 0.6)
        #expect(alpha(disc.midX, disc.minY + 10) > 0.6)
        #expect(alpha(disc.midX, disc.minY + 16) < alpha(disc.midX, disc.minY + 23) - 0.3)
    }

    /// At every width a card can have, in the narrowest case of each state, nothing in the footer overlaps, nothing
    /// leaves the card, and a note is never cut: it moves to lines of its own and the card grows.
    @Test func notesAndButtonsFitAtEveryWidth() throws {
        let (service, work, personal) = demoService()
        var b = try #require(service.state.account(personal))
        b.usage = UsageReading(fiveHour: UsageWindow(percent: 12), weekly: UsageWindow(percent: 83), fetchedAt: t0.addingTimeInterval(-50 * 60))
        b.name = "A much longer account name"
        var signedOut = b
        signedOut.needsSignIn = true
        for width: CGFloat in [300, 320, 335, 380, 520] {
            for (account, remove) in [(b, false), (signedOut, false), (b, true)] {
                let model = AccountCardModel.make(account, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0)
                let card = AccountCardView(model: model, theme: .dark)
                if remove { card.askRemoveForTesting() }
                card.frame = NSRect(x: 0, y: 0, width: width, height: card.preferredHeight(width: width))
                card.layoutSubtreeIfNeeded()
                let frames = card.footerFramesForTesting
                for (i, f) in frames.enumerated() {
                    #expect(card.bounds.insetBy(dx: 1, dy: 1).contains(f), "outside at \(width): \(f)")
                    for g in frames.dropFirst(i + 1) { #expect(!f.insetBy(dx: 1, dy: 1).intersects(g), "overlap at \(width), remove \(remove)") }
                }
                let note = try #require(card.noteForTesting)
                if !note.ownLines {
                    let need = ceil(NSAttributedString(string: note.text, attributes: [.font: AccountStyle.detail]).size().width) + 5
                    let frame = try #require(card.noteFrameForTesting)
                    #expect(frame.width >= need - 0.5, "note cut at \(width): \(note.text)")
                }
                // The refused login's note does not repeat its button.
                if account.needsSignIn && !remove { #expect(note.text != AccountStrings.signInAgain && note.text == AccountStrings.needsSignIn) }
                if remove { #expect(note.text == AccountStrings.removeQuestion(account.name)) }
            }
        }
        // A question too long for the footer: on its own lines, and the card is taller than the usual one.
        let model = AccountCardModel.make(b, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0)
        let card = AccountCardView(model: model, theme: .light)
        card.askRemoveForTesting()
        card.frame = NSRect(x: 0, y: 0, width: 300, height: card.preferredHeight(width: 300))
        card.layoutSubtreeIfNeeded()
        #expect(card.noteForTesting?.ownLines == true)
        #expect(card.preferredHeight(width: 300) > AccountCardView.height)
    }

    /// The removal question makes the section give its card room, and Keep gives it back.
    @Test func theSectionMakesRoomForTheQuestion() throws {
        let (service, work, personal) = demoService()
        service.setActiveForTesting(work)
        let section = AccountsSectionView(service: service, theme: .dark)
        section.setDisplayOptions(contrast: nil, transparency: nil, motion: true)
        var heights: [CGFloat] = []
        section.onHeightChange = { heights.append($0) }
        section.frame = NSRect(x: 0, y: 0, width: 320, height: 800)
        section.refresh(animated: false)
        let before = section.preferredHeight(width: 320)
        let card = try #require(section.card(personal))
        card.askRemoveForTesting()
        #expect(section.preferredHeight(width: 320) > before)
        #expect(heights.last == section.preferredHeight(width: 320))
        #expect(card.frame.height == card.preferredHeight(width: card.frame.width))
    }

    /// The two buttons under the cards sit side by side when they fit and one above the other when they do not.
    @Test func theBottomButtonsNeverOverlap() {
        let (service, work, _) = demoService()
        service.setActiveForTesting(work)
        let section = AccountsSectionView(service: service, theme: .dark)
        for width: CGFloat in [220, 260, 300, 340, 680] {
            section.frame = NSRect(x: 0, y: 0, width: width, height: 900)
            section.layoutSubtreeIfNeeded()
            let (add, signIn) = section.bottomButtonFramesForTesting
            #expect(!add.insetBy(dx: 4, dy: 0).intersects(signIn.insetBy(dx: 4, dy: 0)), "at \(width)")
            #expect(signIn.maxX <= width + 4.5 && add.minX >= -4.5)
            #expect(max(add.maxY, signIn.maxY) <= section.preferredHeight(width: width))
        }
        section.frame = NSRect(x: 0, y: 0, width: 220, height: 900)
        section.layoutSubtreeIfNeeded()
        let (add, signIn) = section.bottomButtonFramesForTesting
        #expect(signIn.minY >= add.maxY)
    }

    /// Increase Contrast and friends changed while the views live: they follow without a new theme.
    @Test func displaySettingsAreFollowedLive() throws {
        let (service, work, personal) = demoService()
        service.setActiveForTesting(work)
        let section = AccountsSectionView(service: service, theme: .dark)
        section.systemOptions = { DisplayOptions(contrast: false, transparency: false, motion: false) }
        section.theme = .dark
        #expect(!section.style.increasedContrast)
        section.systemOptions = { DisplayOptions(contrast: true, transparency: true, motion: true) }
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: NSWorkspace.shared)
        #expect(section.style.increasedContrast && section.style.reducedTransparency && section.style.reducedMotion)
        let card = try #require(section.card(personal))
        #expect(card.style.increasedContrast && card.style.reducedMotion)
        // A value fixed from outside stays fixed.
        section.setDisplayOptions(contrast: false, transparency: nil, motion: nil)
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: NSWorkspace.shared)
        #expect(!section.style.increasedContrast && section.style.reducedTransparency)

        let line = AccountIslandLineView(theme: .dark)
        line.systemOptions = { DisplayOptions(contrast: false, transparency: false, motion: false) }
        line.apply(AccountIslandLine(name: "Work", percent: 40, text: "Work · 5 h 40%", warn: false), theme: .dark, animated: false)
        #expect(!line.style.increasedContrast)
        line.systemOptions = { DisplayOptions(contrast: true, transparency: false, motion: false) }
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: NSWorkspace.shared)
        #expect(line.style.increasedContrast)
    }

    @Test func whileClaudeSwapRunsTheCardsTogglesRestToo() throws {
        let (service, work, personal) = demoService(swapTool: true)
        service.setActiveForTesting(work)
        let section = AccountsSectionView(service: service, theme: .dark)
        section.frame = NSRect(x: 0, y: 0, width: 680, height: 500)
        #expect(section.card(personal)?.isRotationEnabledForTesting == false)
        #expect(section.card(work)?.isRotationEnabledForTesting == false)
        service.setSwapToolForTesting(false)
        section.refresh(animated: false)
        #expect(section.card(personal)?.isRotationEnabledForTesting == true)
    }

    @Test func withoutAccountsThereIsNoCountAndNoHole() {
        let (service, _, _) = demoService(accounts: false)
        let section = AccountsSectionView(service: service, theme: .dark)
        section.frame = NSRect(x: 0, y: 0, width: 680, height: 400)
        section.layoutSubtreeIfNeeded()
        #expect(section.describe().hasPrefix("\(AccountStrings.title) — \n"))
        #expect(!section.describe().contains(AccountStrings.accountCount(0)))
        // Art, title, two lines of text and the buttons; no room kept for the hidden Settings button.
        #expect(section.preferredHeight(width: 680) < 240)
        let (add, signIn) = section.bottomButtonFramesForTesting
        #expect(abs((add.minX + signIn.maxX) / 2 - 340) < 2, "centred under the text")
    }

    @Test func newWordsSpeakTurkish() throws {
        let tr = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(tr.localizedString(forKey: "In auto-switch", value: nil, table: nil) == "Otomatik geçişe dahil")
        #expect(tr.localizedString(forKey: "Keep", value: nil, table: nil) == "Vazgeç")
        #expect(tr.localizedString(forKey: "Signed out", value: nil, table: nil) == "Oturum kapandı")
        #expect(String(localized: "Switches at \("90%") of the 5-hour or \("95%") of the weekly limit", bundle: tr) == "Geçiş sınırı: 5 saatte 90%, haftada 95%")
    }
}

private extension NSColor {
    /// Brightness of a colour in sRGB, for "is it dark or light".
    var whiteComponentOrBrightness: CGFloat { (redComponent + greenComponent + blueComponent) / 3 }
}

/// A symbol without words (the panel's gear, the accounts section's rules button) sits in the middle of its round button:
/// it used to keep the room of the empty title, 3 pt left of the middle (owner, 2026-12-18).
@MainActor
struct IconOnlyButtonTests {
    @Test func theSymbolSitsInTheMiddle() {
        for symbol in ["gearshape", "slider.horizontal.3"] {
            for theme in [AccountTheme.light, .dark] {
                let b = PillButton("", symbol: symbol, kind: .plain, style: AccountStyle(theme: theme, increasedContrast: false, reducedTransparency: false, reducedMotion: true))
                #expect(b.isIconOnly)
                #expect(b.intrinsicContentSize == NSSize(width: 24, height: 24))
                b.frame = CGRect(origin: .zero, size: b.intrinsicContentSize)
                b.layout()
                let icon = b.subviews.compactMap { $0 as? NSImageView }.first
                #expect(icon != nil)
                if let icon {
                    #expect(abs(icon.frame.midX - b.bounds.midX) < 0.5, "\(symbol): \(icon.frame) in \(b.bounds)")
                    #expect(abs(icon.frame.midY - b.bounds.midY) < 0.5)
                }
            }
        }
        // With words the symbol still leads them.
        let worded = PillButton("Add", symbol: "plus", kind: .plain, style: AccountStyle(theme: .light, increasedContrast: false, reducedTransparency: false, reducedMotion: true))
        #expect(!worded.isIconOnly)
    }
}
