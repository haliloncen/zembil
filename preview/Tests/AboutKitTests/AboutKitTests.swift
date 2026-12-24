import AppKit
import Foundation
import LocaleKit
import NotchKit
import Testing
@testable import AboutKit

/// The package root, from this file: Tests/AboutKitTests/…
private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// The page's words in one language, whatever language runs the tests.
private func inTurkish<T>(_ body: () throws -> T) rethrows -> T { try LanguageScope.$code.withValue("tr", operation: body) }
private func inEnglish<T>(_ body: () throws -> T) rethrows -> T { try LanguageScope.$code.withValue("en", operation: body) }

@Suite("About: version text")
struct AboutVersionTests {
    let os = OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0)

    @Test func fromTheBundle() {
        let v = AboutVersion(info: ["CFBundleShortVersionString": "0.2", "CFBundleVersion": "2"], os: os, osBuild: "26C62")
        inTurkish {
            #expect(v.label == "Sürüm 0.2 (2)")
            #expect(v.spoken == "Sürüm 0.2, derleme 2")
            #expect(v.report == "Zembil 0.2 (2) · macOS 27.3 (26C62)")
        }
        inEnglish {
            #expect(v.label == "Version 0.2 (2)")
            #expect(v.spoken == "Version 0.2, build 2")
            #expect(v.report == "Zembil 0.2 (2) · macOS 27.3 (26C62)")
            // Without a build number there are no empty brackets.
            #expect(AboutVersion(info: ["CFBundleShortVersionString": "1.0"], os: os, osBuild: "X").label == "Version 1.0")
        }
    }

    @Test func withoutABundle() {
        let v = AboutVersion(info: ["CFBundleShortVersionString": "  "], os: OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 1), osBuild: nil)
        #expect(v.short == nil)
        inTurkish {
            #expect(v.label == "Geliştirme sürümü")
            #expect(v.report == "Zembil (geliştirme sürümü) · macOS 27.3.1")
        }
        inEnglish {
            #expect(v.label == "Development build")
            #expect(v.report == "Zembil (development build) · macOS 27.3.1")
        }
    }
}

@Suite("About: what the page says")
struct AboutContentTests {
    /// No e-mail address anywhere, and nothing is reached over plain HTTP.
    @Test func itShowsNoMailAddressAndEveryLinkIsHttps() {
        for c in [inTurkish { AboutContent.standard(isPublic: true) }, inEnglish { AboutContent.standard(isPublic: true) }] {
            let words = [c.tagline, c.summary, c.made, c.developer.role, c.ownLicence ?? ""] + c.developer.works.map(\.summary) + c.allLinks.map(\.title)
            #expect(!words.contains { $0.contains("@") || $0.contains("mailto") })
            for link in c.allLinks { #expect(link.url.scheme == "https", "\(link.url)") }
        }
    }
}

@Suite("About: thanks and licences")
struct AboutCreditTests {
    struct Pin: Decodable { var identity: String; var location: String }
    struct Resolved: Decodable { var pins: [Pin] }

    /// Every package the app resolves is thanked.
    @Test func everyResolvedPackageIsThanked() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("Package.resolved"))
        let pins = try JSONDecoder().decode(Resolved.self, from: data).pins
        #expect(!pins.isEmpty)
        let thanked = Set(AboutCredit.all.compactMap(\.package))
        for pin in pins { #expect(thanked.contains(pin.identity), "\(pin.identity) (\(pin.location)) has no entry in AboutCredit.all") }
        // And nothing is thanked for a package that is not there.
        #expect(thanked.isSubset(of: Set(pins.map(\.identity))))
    }

    /// Licence and holder come from the files, and every file is in the bundle.
    @Test func noticesAreReadFromTheFiles() throws {
        let expected: [String: (String, String)] = [
            "Ghostty": ("MIT", "© 2024 Mitchell Hashimoto, Ghostty contributors"),
            "libghostty-spm": ("MIT", "© 2026 @Lakr233"),
            "DisplayLink": ("MIT", "© 2024 Lakr Aream"),
            "SwiftHighlight": ("MIT", "© 2026 CreatureSurvive"),
            "swift-cmark": ("BSD 2-Clause", "© 2014, John MacFarlane"),
            "Sparkle": ("MIT", "© 2006-2013 Andy Matuschak"),
            "iTerm2-Color-Schemes": ("MIT", "© 2011-present Mark Badolato"),
            "SynthWave ’84": ("MIT", "© Robb Owen"),
        ]
        #expect(Set(expected.keys) == Set(AboutCredit.all.map(\.name)))
        for credit in AboutCredit.all {
            let notice = try #require(credit.notice, "no licence text for \(credit.name)")
            #expect(notice.licence == expected[credit.name]?.0, "\(credit.name)")
            #expect(notice.holder == expected[credit.name]?.1, "\(credit.name)")
        }
    }

    /// The copies in AboutKit/Licenses are the files of the packages, word for word (when the packages are checked out).
    @Test func copiesMatchThePackages() throws {
        let licences = root.appendingPathComponent("Sources/AboutKit/Licenses")
        let sources: [String: String] = [
            "ghostty": ".build/artifacts/libghostty-spm/libghostty/GhosttyKit.xcframework/macos-arm64_x86_64/Headers/Licenses/ghostty/LICENSE",
            "libghostty-spm": ".build/checkouts/libghostty-spm/LICENSE",
            "displaylink": ".build/checkouts/DisplayLink/LICENSE",
            "swifthighlight": ".build/checkouts/SwiftHighlight/LICENSE",
            "swift-cmark": ".build/checkouts/swift-cmark/COPYING",
            "sparkle": ".build/checkouts/Sparkle/LICENSE",
            "themes": "Resources/LICENSE-themes",
        ]
        #expect(Set(sources.keys) == Set(AboutCredit.all.map(\.file)))
        var compared = 0
        for (file, source) in sources {
            let copy = try Data(contentsOf: licences.appendingPathComponent("\(file).txt"))
            guard let original = try? Data(contentsOf: root.appendingPathComponent(source)) else { continue }
            #expect(copy == original, "Licenses/\(file).txt differs from \(source)")
            compared += 1
        }
        // Resources/LICENSE-themes is always there; the others after `swift build`.
        #expect(compared >= 1)
        // The wrapper the app compiles from libghostty-spm carries the same licence.
        let wrapper = try Data(contentsOf: root.appendingPathComponent("Sources/GhosttyTerminalFixed/LICENSE-libghostty-spm"))
        #expect(wrapper == (try Data(contentsOf: licences.appendingPathComponent("libghostty-spm.txt"))))
    }

    @Test func licenceParagraphsAreReflowed() {
        let text = "MIT License\n\nCopyright (c) 2024 A\n\nPermission is hereby granted,\nfree of charge.\n"
        #expect(AboutCredit.reflow(text) == "MIT License\n\nCopyright (c) 2024 A\n\nPermission is hereby granted, free of charge.")
        // Nothing of a real licence is lost: the same words in the same order.
        for credit in AboutCredit.all {
            let words = { (s: String) in s.split(whereSeparator: \.isWhitespace) }
            #expect(words(AboutCredit.reflow(credit.text ?? "")) == words(credit.text ?? ""))
        }
    }

    /// A file that holds two works shows each its own part: the themes' file holds iTerm2-Color-Schemes and, after a line
    /// of dashes, SynthWave ’84.
    @Test func eachWorkShowsItsOwnPartOfTheFile() throws {
        let iterm = try #require(AboutCredit.all.first { $0.name == "iTerm2-Color-Schemes" }?.shownText)
        let synth = try #require(AboutCredit.all.first { $0.name == "SynthWave ’84" }?.shownText)
        #expect(iterm.contains("Mark Badolato") && iterm.contains("Permission is hereby granted"))
        #expect(!iterm.contains("SynthWave") && !iterm.contains("----"))
        #expect(synth.contains("SynthWave ’84 colours") && synth.contains("Robb Owen"))
        #expect(!synth.contains("Badolato") && !synth.contains("----"))
        // Between them nothing of the file is lost but the line of dashes.
        let file = try #require(AboutCredit.all.first { $0.name == "SynthWave ’84" }?.text)
        let words = { (s: String) in s.split(whereSeparator: \.isWhitespace).map(String.init) }
        #expect(words(iterm) + words(synth) == words(file).filter { $0 != "----" })
        // A file of one work is shown whole.
        let ghostty = try #require(AboutCredit.all.first { $0.name == "Ghostty" })
        #expect(ghostty.shownText == AboutCredit.reflow(ghostty.text ?? ""))
    }
}

@MainActor
@Suite("About: what falls out of the basket")
struct AboutTreatTests {
    @Test func itBouncesOnTheNameAndFallsOffItsEnd() {
        let path = AboutView.fall(start: CGPoint(x: 280, y: 140), floor: 180, from: 160, to: 400, vx: 80, until: 620)
        #expect(path.duration <= 1.85)
        #expect(path.points.count == path.times.count)
        #expect(zip(path.times, path.times.dropFirst()).allSatisfy { $0.0 < $0.1 })
        // It lands on the line of the capitals at least once (its middle one radius above).
        #expect(path.points.contains { abs($0.y - 171) < 0.01 })
        // Never inside the letters while it is above them.
        #expect(!path.points.contains { $0.x > 160 && $0.x < 400 && $0.y > 171.01 })
        // And it leaves: past the end of the name and down.
        let last = path.points.last!
        #expect(last.x > 400 || last.y > 600)
    }
}

/// The page in a window that is never shown, with what the shipped app shows.
@MainActor
private func pageInWindow(width: CGFloat = 560, height: CGFloat = 700, opening: AboutView.Opening, reduceMotion: Bool = false,
                          theme: AboutTheme = .dark) -> (NSWindow, AboutView) {
    let page = AboutView(content: .standard(), version: AboutVersion(short: "1.0.0", build: "2", system: "macOS 27.3"), theme: theme)
    page.reduceMotionOverride = reduceMotion
    page.opening = opening
    page.frame = CGRect(x: 0, y: 0, width: width, height: height)
    let window = NSWindow(contentRect: page.frame, styleMask: .borderless, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    window.contentView = page
    page.layoutSubtreeIfNeeded()
    return (window, page)
}

@MainActor
@Suite("About: the opening")
struct AboutOpeningTests {
    /// The name, the tagline and the sentence have layers of their own, so the opening can move them.
    @Test func theNameComesOutOfTheBasketAndTheLinesRise() throws {
        let (window, page) = pageInWindow(opening: .full)
        defer { window.contentView = nil }
        let name = try #require(page.hero.wordmark.layer)
        #expect(name.animation(forKey: "open.fade") != nil)
        let move = try #require(name.animation(forKey: "open.move") as? CABasicAnimation)
        // It starts small, its middle on the basket's middle.
        let from = try #require((move.fromValue as? NSValue)?.caTransform3DValue)
        #expect(abs(from.m11 - 0.3) < 0.001 && abs(from.m22 - 0.3) < 0.001)
        let f = page.hero.wordmark.frame, basket = page.hero.convert(page.hero.basket.bodyCenter, from: page.hero.basket)
        let middle = CGPoint(x: f.minX + from.m11 * f.width / 2 + from.m41, y: f.minY + from.m22 * f.height / 2 + from.m42)
        #expect(abs(middle.x - basket.x) < 0.5 && abs(middle.y - basket.y) < 0.5, "\(middle) vs \(basket)")
        for line in [page.hero.tagline, page.hero.summary] {
            let layer = try #require(line.layer)
            #expect(layer.animation(forKey: "open.fade") != nil && layer.animation(forKey: "open.move") != nil)
        }
        #expect(page.openingStart != nil)
    }

    @Test func reduceMotionOpensStill() throws {
        let (window, page) = pageInWindow(opening: .full, reduceMotion: true)
        defer { window.contentView = nil }
        #expect(page.hero.wordmark.layer?.animationKeys() == nil)
        #expect(page.figures.allSatisfy { $0.alphaValue == 1 })
    }

    /// The text of a licence fades in when its row opens.
    @Test func aLicenceFadesIn() throws {
        let (window, page) = pageInWindow(opening: .still)
        defer { window.contentView = nil }
        page.setThanks(open: true)
        page.list.toggle(0)
        let text = try #require(page.list.texts[0].layer)
        #expect(text.animation(forKey: "in") != nil)
        #expect(!page.list.texts[0].isHidden)
    }
}

@MainActor
@Suite("About: the basket under Reduce Motion")
struct AboutReduceMotionTests {
    @Test func aClickOnTheBasketOnlyBlinksInsteadOfTuggingAtItsRope() throws {
        for (reduced, gesture) in [(true, "blink"), (false, "nudge")] {
            let page = AboutView(content: .standard(), theme: .dark)
            page.reduceMotionOverride = reduced
            var seen: [String] = []
            let basket = try #require(page.figure(.zembil))
            basket.onGesture = { seen.append($0) }
            #expect(page.pressForTesting("basket"))
            #expect(seen == [gesture])
        }
    }
}

/// A part of the card, for a message.
@MainActor
private func said(_ v: NSView) -> String {
    let what = (v as? Label).map { "“\($0.stringValue)”" } ?? (v as? LinkControl).map { "link \($0.link.title)" } ?? "\(type(of: v))"
    return "\(what) \(v.frame)"
}

@MainActor
@Suite("About: a narrow panel")
struct AboutNarrowTests {
    /// From the widest page down to a panel at its narrowest on a small screen: no two lines of the card on each other,
    /// nothing cut short, and the cat clear of the version chip and of the line beside it.
    @Test(arguments: [560.0, 520, 500, 468, 440, 420, 400, 380, 360, 340, 320, 300])
    func theCardKeepsItsLinesApart(width: Double) throws {
        let (window, page) = pageInWindow(width: CGFloat(width), height: 900, opening: .still)
        defer { window.contentView = nil }
        let card = page.card
        let parts: [NSView] = [card.made, card.name, card.role, card.caption] + card.links + card.works.flatMap { [$0.name, $0.summary] + $0.links }
        for part in parts {
            #expect(part.frame.minX >= 0 && part.frame.maxX <= card.bounds.width + 0.5, "\(said(part)) leaves the card at \(width)")
            #expect(part.frame.maxY <= card.bounds.height - 6, "\(said(part)) below the card at \(width)")
            if let label = part as? Label {
                // Every line of it is there: the text needs no more height than it was given.
                #expect(label.fit(width: label.frame.width).height <= label.frame.height + 0.5, "“\(label.stringValue)” is cut at \(width)")
                #expect(label.fit().width <= label.frame.width + 0.5 || label.fit(width: label.frame.width).height > label.fit().height,
                        "“\(label.stringValue)” is cut at \(width)")
            }
        }
        for (i, a) in parts.enumerated() {
            for b in parts[(i + 1)...] {
                // Frames may touch by a point (the role sits a point into the name's line).
                #expect(!a.frame.insetBy(dx: 1, dy: 1).intersects(b.frame.insetBy(dx: 1, dy: 1)), "\(said(a)) and \(said(b)) overlap at \(width)")
            }
        }
        if !page.cat.isHidden {
            let cat = page.convert(page.cat.bodyFrame, from: page.cat)
            let chip = page.convert(page.hero.chip.bounds, from: page.hero.chip)
            #expect(!cat.intersects(chip.insetBy(dx: -6, dy: 0)), "the cat on the chip at \(width)")
            let made = page.convert(card.made.bounds, from: card.made)
            #expect(!cat.intersects(made), "the cat on the line over the name at \(width)")
        }
        // The thanks line is never wider than the page; on a narrow one the detail goes under the title, taller.
        #expect(page.thanks.frame.width <= CGFloat(width) - 48)
        #expect(page.thanks.isOneLine(width: page.thanks.frame.width) == (page.thanks.frame.height == 28))
        #expect(page.list.frame.minY >= page.thanks.frame.maxY)
        // The page asks for the height its card needs.
        #expect(page.preferredSize(width: CGFloat(width)).height >= card.frame.maxY + 14 + 28)
    }

    /// Down to the narrowest panel of the owner's own display the line over the name stays on one line: the cat moves over.
    /// In Turkish and in English.
    @Test(arguments: ["tr", "en"]) func theLineOverTheNameStaysWholeAt468(language: String) {
        LanguageScope.$code.withValue(language) {
            let (window, page) = pageInWindow(width: 468, opening: .still)
            defer { window.contentView = nil }
            #expect(!page.cat.isHidden)
            #expect(page.card.made.frame.height == page.card.made.fit().height)
        }
    }
}

@MainActor
@Suite("About: light themes")
struct AboutLightTests {
    /// The cream rope gets a dark edge on a light ground; on a dark one it needs none.
    @Test func theRopeHasAnEdgeOnLightGround() {
        let page = AboutView(content: .standard(), theme: .light)
        #expect(page.hero.basket.shadow != nil)
        // No warm light around the basket on a light ground: over the blue light it turned into a grey cloud.
        #expect(page.style.warm.allSatisfy { $0.alpha == 0 })
        page.theme = .dark
        #expect(page.hero.basket.shadow == nil)
    }
}

/// The update rows under the version chip (docs/v2/updates.md): only with an updater, the right action per control, and
/// every language inside the page down to a narrow panel.
@MainActor
@Suite("About: the update rows", .serialized)
struct AboutUpdateRowsTests {
    private let checked = Date(timeIntervalSince1970: 1_797_590_000)

    @Test func noUpdaterNoRows() {
        let (window, page) = pageInWindow(opening: .still)
        defer { window.contentView = nil }
        let bare = page.preferredSize(width: 560).height
        #expect(!page.pressForTesting("update"))
        #expect(!page.pressForTesting("automatic"))
        page.update = AboutUpdate(lastCheck: checked, checking: false, automatic: true, ready: nil)
        #expect(page.preferredSize(width: 560).height > bare)
        page.update = nil
        #expect(page.preferredSize(width: 560).height == bare)
    }

    @Test func eachControlSaysWhatItDoes() {
        let (window, page) = pageInWindow(opening: .still)
        defer { window.contentView = nil }
        var actions: [AboutUpdateAction] = []
        page.onUpdateAction = { actions.append($0) }
        page.update = AboutUpdate(lastCheck: checked, checking: false, automatic: true, ready: nil)
        #expect(page.pressForTesting("update"))
        #expect(page.pressForTesting("automatic"))
        // An update that waits for the quit: the button installs it now.
        page.update = AboutUpdate(lastCheck: checked, checking: false, automatic: false, ready: "0.3")
        #expect(page.pressForTesting("update"))
        #expect(page.pressForTesting("automatic"))
        #expect(actions == [.check, .automatic(false), .restart, .automatic(true)])
        // While Sparkle checks, the button does nothing.
        page.update = AboutUpdate(lastCheck: checked, checking: true, automatic: true, ready: nil)
        page.pressForTesting("update")
        #expect(actions.count == 4)
    }

    /// The shipped page is the public one (`AboutRelease.isPublic`, on since 1.0.0): the project's two links under the
    /// version and the sentence on Zembil's own licence under the thanks. In every language, from the widest page down to
    /// the narrowest panel, with an update that waits and without: the links lie side by side inside the hero, clear of the
    /// chip, the update rows and the card, each as wide as its words; the licence sentence lies inside the list, whole. The
    /// update rows lie inside the page, side by side or stacked, clear of the chip and of each other.
    @Test(arguments: [300, 360, 468, 560] as [CGFloat]) func everyLanguageFits(width: CGFloat) throws {
        #expect(AboutRelease.isPublic)
        for code in AppLanguages.all.map(\.code) {
            try LanguageScope.$code.withValue(code) {
                for update in [AboutUpdate(lastCheck: checked, checking: false, automatic: true, ready: "10.12"),
                               AboutUpdate(lastCheck: nil, checking: false, automatic: false, ready: nil)] {
                    let (window, page) = pageInWindow(width: width, height: 1600, opening: .still)
                    defer { window.contentView = nil }
                    // As the settings window's About section hosts it: the page grows with the open list.
                    page.hostedInPage = true
                    page.update = update
                    page.setThanks(open: true)
                    page.layoutSubtreeIfNeeded()
                    let note: Comment = "\(code) \(width) \(update.ready ?? "no update")"
                    let links = page.hero.projectLinks
                    #expect(links.map(\.link.url.absoluteString) == ["https://zembil.halil.works", "https://github.com/haliloncen/zembil"], note)
                    let frames = links.map { $0.convert($0.bounds, to: page) }
                    let hero = page.hero.convert(page.hero.bounds, to: page)
                    let chip = page.hero.chip.convert(page.hero.chip.bounds, to: page)
                    let updates = page.hero.updates
                    let rows = [updates.button, updates.note, updates.toggle].map { updates.convert($0.frame, to: page) }
                    if width >= 360 {
                        for f in rows { #expect(f.minX >= 0 && f.maxX <= width + 0.5 && !f.intersects(chip), note) }
                        #expect(!rows[0].intersects(rows[1]) && !rows[0].intersects(rows[2]) && !rows[1].intersects(rows[2]), note)
                        #expect(updates.note.fittingSize.width <= rows[1].width + 1 || rows[1].height > updates.note.fittingSize.height, note)
                    }
                    let others = rows + [chip, page.card.convert(page.card.bounds, to: page)]
                    for (link, f) in zip(links, frames) {
                        #expect(f.minX >= 0 && f.maxX <= width + 0.5, "\(link.link.title) leaves the page: \(note)")
                        #expect(f.minY >= hero.minY && f.maxY <= hero.maxY + 0.5, "\(link.link.title) leaves the hero: \(note)")
                        #expect(f.width + 0.5 >= link.fittingWidth, "\(link.link.title) is cut: \(note)")
                        for o in others { #expect(!f.intersects(o), "\(link.link.title) on \(o): \(note)") }
                    }
                    if frames.count == 2 { #expect(!frames[0].intersects(frames[1]), note) }
                    let own = try #require(page.list.own, note)
                    let ownFrame = own.convert(own.bounds, to: page.list)
                    #expect(ownFrame.minX >= 0 && ownFrame.maxX <= page.list.bounds.width + 0.5, note)
                    #expect(ownFrame.maxY <= page.list.bounds.height + 0.5, "the licence sentence below the list: \(note)")
                    #expect(own.fit(width: own.frame.width).height <= own.frame.height + 0.5, "the licence sentence is cut: \(note)")
                    #expect(own.stringValue.contains("Apache 2.0"), note)
                    #expect(page.preferredSize(width: width).height >= page.list.frame.maxY, "the page is shorter than its list: \(note)")
                }
            }
        }
    }
}
