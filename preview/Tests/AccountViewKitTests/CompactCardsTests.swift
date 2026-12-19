import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

// feat/v2-compact-cards (the owner, 2026-12-18): the priority list's cards read at a glance. At rest each is one line of
// the same height, in columns: handle, number, name, plan, the usage of its windows, a state mark only when it matters,
// the chevron. The chevron (or a click on the line, Space, Return) opens one card at a time downward for the rest.

/// Six made-up accounts, each a case of the one-line card: Work (active, both windows), Personal (near its weekly line),
/// Spare (5-hour only), Side (weekly only), Lab (at its 5-hour limit), Old laptop (needs sign-in). The clock stands at t0.
@MainActor
private func cardService(_ count: Int = 6) -> (AccountService, [AccountID]) {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-cards-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.test.cards", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"),
                                 clock: { t0 })
    let service = AccountService(environment: env)
    let all: [(String, String, Plan.Kind, Double?, Double?)] = [
        ("Work", "w@example.com", .max20x, 64, 41), ("Personal", "p@example.com", .pro, 12, 83), ("Spare", "s@example.com", .max5x, 37, nil),
        ("Side", "d@example.com", .team, nil, 63), ("Lab", "l@example.com", .pro, 100, 71), ("Old laptop", "o@example.com", .max5x, 20, 30),
    ]
    var state = AccountsState()
    state.settings.enabled = true
    state.settings.autoSwitch = true
    state.accounts = all.prefix(count).map { a in
        Account(id: AccountID(a.0.lowercased()), name: a.0, identity: AccountIdentity(email: a.1), plan: Plan(kind: a.2), needsSignIn: a.0 == "Old laptop")
    }
    service.setStateForTesting(state)
    for (account, a) in zip(state.accounts, all) {
        service.setUsageForTesting(account.id, UsageReading(fiveHour: a.3.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval($0 >= 100 ? 70 * 60 : 2 * 3600 + 50 * 60)) },
                                                            weekly: a.4.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval(3 * 86400)) },
                                                            fetchedAt: t0.addingTimeInterval(-180)))
    }
    service.setActiveForTesting(state.accounts[0].id)
    return (service, state.accounts.map(\.id))
}

@MainActor
private func cardPanel(_ service: AccountService, theme: AccountTheme = .dark, motion: Bool = true) -> AccountsPanelView {
    let view = AccountsPanelView(service: service, theme: theme)
    view.now = { t0 }
    view.stillGlass = true
    view.setDisplayOptions(contrast: false, transparency: false, motion: motion)
    view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
    view.layoutSubtreeIfNeeded()
    return view
}

/// Lays the panel out at its own height again (after a card opened or closed).
@MainActor
private func settle(_ view: AccountsPanelView) {
    view.frame.size.height = view.preferredHeight()
    view.layoutSubtreeIfNeeded()
}

@MainActor
private func key(_ code: UInt16, _ characters: String, repeat r: Bool = false) throws -> NSEvent {
    try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                  characters: characters, charactersIgnoringModifiers: characters, isARepeat: r, keyCode: code))
}

@Suite("Accounts: one-line cards", .serialized)
@MainActor
struct CompactCardsTests {
    // MARK: the line at rest

    /// Each card at rest is one line of the same height that says its place, its name, its plan, where it stands in each
    /// window it has, whether it is the active one, and a mark only for a state that matters. Nothing else shows.
    @Test func theCollapsedLineSaysWhatMattersPerState() throws {
        let (service, ids) = cardService()
        var state = service.state
        state.accounts[3].fetch.lastError = .rateLimited
        state.accounts[3].usage?.fetchedAt = t0.addingTimeInterval(-3600)
        service.setStateForTesting(state)
        let view = cardPanel(service)
        let rows = try ids.map { try #require(view.rowView($0)) }
        #expect(rows.allSatisfy { $0.preferredHeight == PanelRowView.collapsedHeight && $0.frame.height == PanelRowView.collapsedHeight && !$0.isExpanded })
        #expect(rows.map(\.grip.text) == ["1", "2", "3", "4", "5", "6"])
        #expect(rows.map(\.name.stringValue) == ["Work", "Personal", "Spare", "Side", "Lab", "Old laptop"])
        #expect(rows.map(\.planChip.text) == ["Max 20×", "Pro", "Max 5×", "Team", "Pro", "Max 5×"])
        // The usage: both windows, the 5 hours only, the week only (the missing one says "no limit", never 0 %).
        let five = AccountStrings.captionFiveHour, week = AccountStrings.captionWeek, none = AccountStrings.noLimitShort
        #expect(rows[0].usage.rowTexts == ["\(five) \(AccountFormat.percent(64))", "\(week) \(AccountFormat.percent(41))"])
        #expect(rows[2].usage.rowTexts == ["\(five) \(AccountFormat.percent(37))", "\(week) \(none)"])
        #expect(rows[3].usage.rowTexts == ["\(five) \(none)", "\(week) \(AccountFormat.percent(63))"])
        // The mark only where the state matters: near limit, at limit, an error, needs sign-in; none for active and standby.
        #expect(rows.map(\.row.state) == [.active, .nearLimit, .standby, .error(.rateLimited), .atLimit, .needsSignIn])
        #expect(rows.map(\.stateMark.isHidden) == [true, false, true, false, false, false])
        #expect(rows[1].stateMark.toolTip == AccountStrings.stateNearLimit && rows[5].stateMark.toolTip == AccountStrings.stateNeedsSignIn)
        // Tinted only near or at a line: the active account's calm windows are not, Personal's week is amber, Lab's 5 hours coral.
        #expect(rows[0].usage.colors().allSatisfy { $0 == nil })
        #expect(rows[1].usage.colors() == [nil, rows[1].style.warning] && rows[4].usage.colors() == [rows[4].style.coral, nil])
        // The active account: the accent number and the active rim; no word on the line, the word for VoiceOver.
        #expect(rows[0].grip.isActive && !rows[1].grip.isActive)
        #expect(rows[0].accessibilityLabel()?.contains(AccountStrings.active) == true && rows[1].accessibilityLabel()?.contains(AccountStrings.active) == false)
        // Nothing of the details at rest: no e-mail, no switch, no button, no reset time.
        for row in rows {
            #expect(row.details.isHidden && row.email.isHiddenOrHasHiddenAncestor && row.switchButton.isHiddenOrHasHiddenAncestor
                && row.rotation.isHiddenOrHasHiddenAncestor)
            let shown = labels(in: row).filter { !$0.isHiddenOrHasHiddenAncestor }.map(\.stringValue)
            #expect(!shown.contains { $0.contains("@") || $0.contains(AccountStrings.resetsIn("").trimmingCharacters(in: .whitespaces)) }, "\(shown)")
        }
        // A switch that runs is marked too.
        service.setActivityForTesting(.switching(ids[2]))
        view.refresh(animated: false)
        #expect(rows[2].row.state == .switching && !rows[2].stateMark.isHidden)
        service.setActivityForTesting(.idle)
        view.refresh(animated: false)
        #expect(rows[2].stateMark.isHidden)
        service.stop()
    }

    /// An account not read yet says "–" in both rows over an empty track (nothing is known to be missing); one without
    /// any limit says "no limit" in both, never a figure.
    @Test func unreadAndLimitlessAccounts() throws {
        let (service, ids) = cardService(3)
        service.setUsageForTesting(ids[1], nil)
        service.setUsageForTesting(ids[2], UsageReading(fiveHour: nil, weekly: nil, fetchedAt: t0))
        let view = cardPanel(service)
        let unread = try #require(view.rowView(ids[1])), none = try #require(view.rowView(ids[2]))
        #expect(unread.usage.rowTexts == ["\(AccountStrings.captionFiveHour) –", "\(AccountStrings.captionWeek) –"])
        #expect(none.usage.rowTexts == ["\(AccountStrings.captionFiveHour) \(AccountStrings.noLimitShort)", "\(AccountStrings.captionWeek) \(AccountStrings.noLimitShort)"])
        #expect(!showsZeroPercent(view.describe()))
        // The check sees a zero, and only a zero, in each way of writing it.
        for (code, zero, ninety) in [("en", "5h 0% wk", "5 h 90% · 100%"), ("tr", "5sa %0 hf", "5 sa %90 · %100"), ("de", "5 Std. 0\u{00A0}% W", "90\u{00A0}% · 100\u{00A0}%")] {
            LanguageScope.$code.withValue(code) {
                #expect(showsZeroPercent(zero), "\(code)")
                #expect(!showsZeroPercent(ninety), "\(code)")
            }
        }
        #expect(none.accessibilityLabel()?.contains(AccountStrings.noFiveHourLimit) == true && none.accessibilityLabel()?.contains(AccountStrings.noWeeklyLimit) == true)
        service.stop()
    }

    // MARK: columns

    /// The list reads like a table: every card's number, name, plan, usage (its bars and its figures), state mark and
    /// chevron stand at the same places; the name column is as wide as the longest name, a name too long for it ends in
    /// "…" and never runs into the plan.
    @Test(arguments: ["en", "tr", "de"]) func theColumnsLineUpFromCardToCard(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = cardService()
            let view = cardPanel(service)
            let rows = try ids.map { try #require(view.rowView($0)) }
            func same(_ values: [CGFloat], _ what: String) { #expect(Set(values.map { ($0 * 2).rounded() }).count == 1, "\(code) \(what): \(values)") }
            same(rows.map { $0.grip.frame.midX }, "number")
            same(rows.map { $0.name.frame.minX }, "name")
            same(rows.map { $0.planChip.frame.minX }, "plan")
            same(rows.map { $0.usage.frame.minX }, "usage")
            same(rows.map { $0.usage.convert(NSPoint(x: $0.usage.columnsForTesting.bar, y: 0), to: $0).x }, "bars")
            same(rows.map { $0.usage.convert(NSPoint(x: $0.usage.columnsForTesting.figure, y: 0), to: $0).x }, "figures")
            same(rows.map { $0.stateMark.frame.minX }, "state mark")
            same(rows.map { $0.chevron.frame.minX }, "chevron")
            same(rows.map { $0.frame.minX }, "card")
            // The name column fits the longest name ("Old laptop") here.
            #expect(rows.allSatisfy { $0.name.frame.width + 1 >= $0.name.fittingWidth })
            #expect(rows.allSatisfy { $0.name.frame.maxX < $0.planChip.frame.minX && $0.planChip.frame.maxX < $0.usage.frame.minX })
            #expect(rows.allSatisfy { $0.usage.frame.maxX <= $0.stateMark.frame.minX && $0.stateMark.frame.maxX <= $0.chevron.frame.minX
                && $0.chevron.frame.maxX <= $0.bounds.width })

            // A long name is cut at the column's end; the plan and the usage stay where they were.
            let before = (rows[0].planChip.frame.minX, rows[0].usage.frame.minX)
            service.rename(ids[1], to: "A rather long account name that does not fit")
            view.refresh(animated: false)
            view.layoutSubtreeIfNeeded()
            let long = rows[1]
            #expect(long.name.frame.width < long.name.fittingWidth && long.name.lineBreakMode == .byTruncatingTail)
            #expect(long.name.frame.maxX < long.planChip.frame.minX && long.planChip.frame.maxX < long.usage.frame.minX)
            #expect(rows[0].usage.frame.minX == before.1 && rows[0].planChip.frame.minX >= before.0)
            same(rows.map { $0.planChip.frame.minX }, "plan with a long name")
            #expect(long.planChip.frame.width + 0.5 >= long.planChip.intrinsicContentSize.width, "the plan chip stays whole")
            service.stop()
        }
    }

    // MARK: opening

    /// The chevron opens a card downward; it shows when it was read, the e-mail, each window with used and left and its
    /// reset, the state in words, "Use in auto-switch" and Switch. One card at a time: opening one closes the other; the
    /// same card again closes it. The choice stays while the panel shows (a refresh, the minute) and is gone on opening.
    @Test func expandCollapseAndOneAtATime() throws {
        let (service, ids) = cardService()
        let view = cardPanel(service)
        let personal = try #require(view.rowView(ids[1])), lab = try #require(view.rowView(ids[4]))
        let closedHeight = view.preferredHeight()
        _ = personal.chevron.accessibilityPerformPress()
        settle(view)
        #expect(view.expandedID == ids[1] && personal.isExpanded && personal.chevron.isOpen)
        #expect(personal.frame.height == personal.expandedHeight && personal.expandedHeight > PanelRowView.collapsedHeight + 100)
        #expect(view.preferredHeight() == closedHeight + personal.expandedHeight - PanelRowView.collapsedHeight)
        // Every other card stays one line.
        #expect(ids.filter { $0 != ids[1] }.allSatisfy { view.rowView($0)?.frame.height == PanelRowView.collapsedHeight })
        // The details.
        #expect(!personal.details.isHidden && personal.email.stringValue == "p@example.com" && !personal.email.isHiddenOrHasHiddenAncestor)
        #expect(personal.lastRead.stringValue == AccountStrings.updatedAgo(AccountFormat.duration(180)))
        let meters = personal.meters
        #expect(meters[0].amount.stringValue == AccountStrings.usedAndLeft(AccountFormat.percent(12), AccountFormat.percent(88)))
        #expect(meters[1].amount.stringValue == AccountStrings.usedAndLeft(AccountFormat.percent(83), AccountFormat.percent(17)))
        let reset = t0.addingTimeInterval(2 * 3600 + 50 * 60)
        #expect(meters[0].caption.stringValue == AccountStrings.resetsIn(AccountFormat.duration(2 * 3600 + 50 * 60)) + " · " + AccountFormat.time(reset, now: t0))
        #expect(!personal.stateLine.isHidden && personal.stateLine.stringValue == AccountStrings.stateNearLimit)
        #expect(!personal.rotation.isHiddenOrHasHiddenAncestor && personal.rotationLabel.stringValue == AccountStrings.useInAutoSwitch)
        #expect(!personal.switchButton.isHiddenOrHasHiddenAncestor && personal.switchButton.text == AccountStrings.switchTo)
        // The cards under it moved down by what it grew.
        let spare = try #require(view.rowView(ids[2]))
        #expect(spare.frame.minY == personal.frame.maxY + AccountsPanelView.rowGap)

        // Opening another closes it.
        _ = lab.chevron.accessibilityPerformPress()
        settle(view)
        #expect(view.expandedID == ids[4] && lab.isExpanded && !personal.isExpanded && personal.frame.height == PanelRowView.collapsedHeight)
        // At the limit: "back in" and the time it comes back.
        #expect(lab.meters[0].caption.stringValue.hasPrefix(AccountStrings.backIn(AccountFormat.duration(70 * 60))))
        #expect(lab.stateLine.stringValue == AccountStrings.stateAtLimit)
        // The same chevron again closes it; the panel is as short as before.
        _ = lab.chevron.accessibilityPerformPress()
        settle(view)
        #expect(view.expandedID == nil && !lab.isExpanded && view.preferredHeight() == closedHeight)

        // Remembered while the panel shows: a refresh and the minute keep the open card.
        view.setExpanded(ids[5], animated: false)
        view.refresh(animated: false)
        view.tickForTesting()
        let old = try #require(view.rowView(ids[5]))
        #expect(view.expandedID == ids[5] && old.isExpanded)
        // Needs sign-in: its button says so; the active account has no Switch.
        #expect(old.switchButton.text == AccountStrings.signInAgain && old.stateLine.stringValue == AccountStrings.stateNeedsSignIn)
        view.setExpanded(ids[0], animated: false)
        #expect(try #require(view.rowView(ids[0])).switchButton.isHidden && !old.isExpanded)
        // An account that goes away takes its open card with it.
        var state = service.state
        state.accounts.removeAll { $0.id == ids[0] }
        service.setStateForTesting(state)
        view.refresh(animated: false)
        #expect(view.expandedID == nil)
        service.stop()
    }

    /// A click on a card's line opens it (and again closes it); a click on the words "Use in auto-switch" flips the switch;
    /// a drag is never a click.
    @Test func aClickOnTheLineOpensTheCard() throws {
        let (service, ids) = cardService(3)
        let view = cardPanel(service)
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 900), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.contentView = nil; window.close() }
        window.contentView = view
        settle(view)
        let card = try #require(view.rowView(ids[1]))
        func click(_ point: NSPoint, move: CGFloat = 0) {
            let at = card.convert(point, to: nil)
            func event(_ type: NSEvent.EventType, _ dy: CGFloat) -> NSEvent {
                NSEvent.mouseEvent(with: type, location: NSPoint(x: at.x, y: at.y - dy), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                   context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            }
            card.mouseDown(with: event(.leftMouseDown, 0))
            if move > 0 { for step in 1 ... 4 { card.mouseDragged(with: event(.leftMouseDragged, move * CGFloat(step) / 4)) } }
            card.mouseUp(with: event(.leftMouseUp, move))
        }
        click(NSPoint(x: 120, y: 20))
        #expect(view.expandedID == ids[1])
        settle(view)
        let before = try #require(service.state.account(ids[1])).inRotation
        click(NSPoint(x: card.rotationLabel.convert(card.rotationLabel.bounds, to: card).midX, y: card.rotationLabel.convert(card.rotationLabel.bounds, to: card).midY))
        #expect(try #require(service.state.account(ids[1])).inRotation == !before && view.expandedID == ids[1])
        click(NSPoint(x: 120, y: 20))
        #expect(view.expandedID == nil)
        settle(view)
        // A small drag that lands in the same place neither moves nor opens it.
        click(NSPoint(x: 120, y: 20), move: 6)
        #expect(view.expandedID == nil && service.accounts.map(\.id) == ids)
        service.stop()
    }

    /// Reduce Motion: the card opens without movement, its details fade in briefly; without it, a spring opens it from the
    /// top. Either way the end is the same.
    @Test(arguments: [true, false]) func openingFollowsReduceMotion(reduced: Bool) async throws {
        let (service, ids) = cardService(3)
        let view = cardPanel(service, motion: reduced)
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 900), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.contentView = nil; window.close() }
        window.contentView = view
        settle(view)
        let card = try #require(view.rowView(ids[1])), under = try #require(view.rowView(ids[2]))
        view.toggleExpanded(ids[1])
        settle(view)
        let springs = (card.layer?.sublayers ?? []).flatMap { $0.animationKeys() ?? [] } + (under.layer?.animationKeys() ?? [])
        if reduced {
            #expect(!springs.contains("bounds") && !springs.contains("position") && !springs.contains("slide"), "\(springs)")
            #expect(card.details.layer?.animation(forKey: "opacity") != nil, "a short fade")
        } else {
            #expect(springs.contains("bounds") && under.layer?.animation(forKey: "slide") != nil, "\(springs)")
        }
        try await Task.sleep(for: .milliseconds(700))
        #expect(card.isExpanded && !card.details.isHidden && card.details.layer?.opacity == 1)
        view.toggleExpanded(ids[1])
        settle(view)
        try await Task.sleep(for: .milliseconds(700))
        #expect(!card.isExpanded && card.details.isHidden)
        service.stop()
    }

    /// The panel opens with every card closed, whatever was open when it closed.
    @Test func thePanelOpensWithEveryCardClosed() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.clickItem()
        let view = rig.panel.view
        view.setExpanded(AccountID("personal"), animated: false)
        #expect(view.expandedID == AccountID("personal"))
        rig.clickItem()
        #expect(!rig.isOpen)
        rig.clickItem()
        #expect(rig.isOpen && view.expandedID == nil && view.rowView(AccountID("personal"))?.isExpanded == false)
    }

    // MARK: carrying

    /// An open card closes while it is carried, the numbers follow the places live, and where it lands it opens again.
    @Test func carryingAnOpenCard() throws {
        let (service, ids) = cardService(4)
        let view = cardPanel(service)
        view.setExpanded(ids[2], animated: false)
        settle(view)
        let spare = try #require(view.rowView(ids[2]))
        #expect(view.holdForTesting(ids[2], at: 0))
        #expect(!spare.isExpanded && spare.preferredHeight == PanelRowView.collapsedHeight && view.expandedID == nil)
        // Live numbers: Spare would be first, the others one lower; the service has not moved anything yet.
        #expect(ids.map { view.rowView($0)?.shownPriority } == [2, 3, 1, 4])
        #expect(service.accounts.map(\.id) == ids)
        view.releaseForTesting()
        #expect(service.accounts.map(\.id) == [ids[2], ids[0], ids[1], ids[3]])
        #expect([ids[2], ids[0], ids[1], ids[3]].map { view.rowView($0)?.shownPriority } == [1, 2, 3, 4])
        #expect(view.expandedID == ids[2] && spare.isExpanded)
        // A collapsed card carried past an open one: the open one stays open, and the slots count its height.
        #expect(view.carryForTesting(ids[3], to: 0))
        #expect(service.accounts.map(\.id) == [ids[3], ids[2], ids[0], ids[1]] && view.expandedID == ids[2])
        settle(view)
        let rows = service.accounts.compactMap { view.rowView($0.id) }
        for (a, b) in zip(rows, rows.dropFirst()) { #expect(b.frame.minY == a.frame.maxY + AccountsPanelView.rowGap) }
        service.stop()
    }

    /// A real drag (mouse down, moved, up) on an open card closes it while moving and reorders.
    @Test func aRealDragOnAnOpenCard() throws {
        let (service, ids) = cardService(3)
        let view = cardPanel(service)
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 900), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.contentView = nil; window.close() }
        window.contentView = view
        view.setExpanded(ids[0], animated: false)
        settle(view)
        let card = try #require(view.rowView(ids[0]))
        let start = card.convert(NSPoint(x: card.bounds.midX, y: 20), to: nil)
        func event(_ type: NSEvent.EventType, _ dy: CGFloat) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: NSPoint(x: start.x, y: start.y - dy), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        card.mouseDown(with: event(.leftMouseDown, 0))
        card.mouseDragged(with: event(.leftMouseDragged, 10))
        #expect(!card.isExpanded && card.frame.height == PanelRowView.collapsedHeight, "closed while carried")
        for step in 2 ... 10 { card.mouseDragged(with: event(.leftMouseDragged, CGFloat(step) * 12)) }
        #expect(view.rowView(ids[1])?.shownPriority == 1 && card.shownPriority == 3)
        card.mouseUp(with: event(.leftMouseUp, 120))
        #expect(service.accounts.map(\.id) == [ids[1], ids[2], ids[0]] && view.expandedID == ids[0])
        service.stop()
    }

    // MARK: keyboard

    /// ↓ and ↑ move between the cards (from none: the first; the panel's own ↓ when nothing has the focus), Space and
    /// Return open and close the card with the focus (once per press), → opens, ← closes. The card shows the ring.
    @Test func theKeyboardMovesBetweenCardsAndOpensThem() throws {
        let (service, ids) = cardService(4)
        let view = cardPanel(service)
        let panel = HangingPanel(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 900), styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.mayBecomeKey = false
        defer { panel.contentView = nil; panel.close() }
        panel.contentView = view
        panel.onArrow = { view.moveKeyFocus(by: $0) }
        settle(view)
        let rows = try ids.map { try #require(view.rowView($0)) }
        #expect(panel.firstResponder === panel)
        // Nothing has the focus: the panel's ↓ gives it to the first card, with the ring.
        panel.keyDown(with: try key(125, "\u{F701}"))
        #expect(panel.firstResponder === rows[0] && rows[0].showsFocusRing && rows[0].focusRingMaskBounds != .zero)
        rows[0].keyDown(with: try key(125, "\u{F701}"))
        #expect(panel.firstResponder === rows[1] && rows[1].showsFocusRing && !rows[0].showsFocusRing)
        rows[1].keyDown(with: try key(125, "\u{F701}"))
        rows[2].keyDown(with: try key(126, "\u{F700}"))
        #expect(panel.firstResponder === rows[1])
        // Space opens, a held Space does nothing more, Return closes.
        rows[1].keyDown(with: try key(49, " "))
        rows[1].keyDown(with: try key(49, " ", repeat: true))
        #expect(view.expandedID == ids[1])
        rows[1].keyDown(with: try key(36, "\r"))
        #expect(view.expandedID == nil)
        // → opens, → again keeps it open, ← closes.
        rows[1].keyDown(with: try key(124, "\u{F703}"))
        rows[1].keyDown(with: try key(124, "\u{F703}"))
        #expect(view.expandedID == ids[1])
        rows[1].keyDown(with: try key(123, "\u{F702}"))
        #expect(view.expandedID == nil)
        // At the ends it stays; ↑ from nothing goes to the last card.
        for _ in 0 ..< 5 { (panel.firstResponder as? NSView)?.keyDown(with: try key(125, "\u{F701}")) }
        #expect(panel.firstResponder === rows[3])
        panel.makeFirstResponder(nil)
        panel.keyDown(with: try key(126, "\u{F700}"))
        #expect(panel.firstResponder === rows[3])
        service.stop()
    }

    // MARK: VoiceOver

    /// The card says its place, name, plan, whether it is active, each window (or that it has no such limit) and a state
    /// that matters; open, also its e-mail and when it was read. The chevron is a disclosure triangle, "Details", whose
    /// value and expanded state follow the card; pressing it opens and closes. Move up and Move down stay.
    @Test func voiceOverSaysTheCardAndItsDisclosure() throws {
        let (service, ids) = cardService()
        let view = cardPanel(service)
        let work = try #require(view.rowView(ids[0])), spare = try #require(view.rowView(ids[2])), lab = try #require(view.rowView(ids[4]))
        let p = AccountFormat.percent
        #expect(work.accessibilityLabel() == [AccountStrings.priorityNumber(1), "Work", "Max 20×", AccountStrings.active, "\(AccountStrings.fiveHours) \(p(64))",
                                             "\(AccountStrings.week) \(p(41))"].joined(separator: ", "))
        #expect(spare.accessibilityLabel() == [AccountStrings.priorityNumber(3), "Spare", "Max 5×", "\(AccountStrings.fiveHours) \(p(37))",
                                              AccountStrings.noWeeklyLimit].joined(separator: ", "))
        #expect(lab.accessibilityLabel()?.hasSuffix(AccountStrings.stateAtLimit) == true)
        #expect(work.accessibilityLabel()?.contains("w@example.com") == false)
        #expect(work.accessibilityRole() == .group && work.isAccessibilityExpanded() == false)
        let chevron = spare.chevron
        #expect(chevron.accessibilityRole() == .disclosureTriangle && chevron.accessibilityLabel() == AccountStrings.details)
        #expect(chevron.accessibilityValue() as? Int == 0 && !chevron.isAccessibilityExpanded())
        #expect(chevron.accessibilityPerformPress())
        #expect(chevron.accessibilityValue() as? Int == 1 && chevron.isAccessibilityExpanded() && spare.isAccessibilityExpanded())
        #expect(spare.accessibilityLabel()?.hasSuffix(["s@example.com", AccountStrings.updatedAgo(AccountFormat.duration(180))].joined(separator: ", ")) == true)
        #expect(chevron.accessibilityPerformPress())
        #expect(chevron.accessibilityValue() as? Int == 0 && !spare.isAccessibilityExpanded())
        #expect(try #require(spare.accessibilityCustomActions()).map(\.name) == [AccountStrings.moveUp, AccountStrings.moveDown])
        // The parts of the line are not elements of their own: the card says them once.
        #expect(!spare.usage.isAccessibilityElement() && !spare.stateMark.isAccessibilityElement() && !spare.handle.isAccessibilityElement())
        service.stop()
    }

    /// In Turkish the words are the catalog's.
    @Test func theNewWordsInTurkish() {
        LanguageScope.$code.withValue("tr") {
            #expect(AccountStrings.details == "Ayrıntılar")
            #expect(AccountStrings.usedAndLeft("%42", "%58") == "%42 kullanıldı · %58 kaldı")
            #expect(AccountStrings.captionFiveHour == "5sa")
        }
        #expect(AccountStrings.usedAndLeft("42%", "58%") == "42% used · 58% left" && AccountStrings.details == "Details")
    }

    /// The open card's button (Switch, Sign in again) never takes a line of its own while it fits beside "Use in
    /// auto-switch" or beside the state it answers (in English, Turkish and German it always does); it is whole and stays
    /// clear of the words beside it.
    @Test(arguments: AppLanguages.codes) func theButtonSharesARow(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = cardService()
            let view = cardPanel(service)
            for id in ids.dropFirst() {
                view.setExpanded(id, animated: false)
                settle(view)
                let card = try #require(view.rowView(id))
                let button = card.switchButton.frame
                #expect(!card.switchButton.isHidden && button.width + 0.5 >= card.switchButton.intrinsicContentSize.width, "\(code) \(id)")
                let besideRotation = abs(button.midY - card.rotationLabel.frame.midY) < 1
                let besideState = !card.stateLine.isHidden && abs(button.midY - card.stateLine.frame.midY) < 1
                if !besideRotation && !besideState {
                    // A line of its own only when neither row has room: es, pt-BR, uk say "Use in auto-switch" at length.
                    let inner = card.bounds.width - 12 - PanelRowView.nameX
                    #expect(!["en", "tr", "de"].contains(code), "\(code) \(id): \(button)")
                    #expect(36 + card.rotationLabel.fittingWidth + 12 + button.width > inner, "\(code) \(id)")
                    #expect(card.stateLine.isHidden || 19 + card.stateLine.fittingWidth + 12 + button.width > inner, "\(code) \(id)")
                    #expect(button.minY >= card.rotationLabel.frame.maxY, "\(code) \(id)")
                }
                if besideRotation { #expect(card.rotationLabel.frame.maxX < button.minX, "\(code) \(id)") }
                if besideState { #expect(card.stateLine.frame.maxX < button.minX, "\(code) \(id)") }
                #expect(button.maxY <= card.details.bounds.height - 8, "\(code) \(id)")
            }
            service.stop()
        }
    }

    // MARK: heights

    /// The accounts page with 2, 4 and 6 accounts, all closed: each card one 40 pt line, so the list is 46 pt per account,
    /// and with six it fits the 929 pt a 14-inch MacBook leaves in every shipped language (before: 976 pt in English).
    /// With four accounts one open card fits too.
    @Test(arguments: AppLanguages.codes) func heightsWithTwoFourAndSixAccounts(code: String) {
        LanguageScope.$code.withValue(code) {
            let room: CGFloat = 945 - 16
            var heights: [Int: CGFloat] = [:]
            for n in [2, 4, 6] {
                let (service, ids) = cardService(n)
                let view = cardPanel(service)
                heights[n] = view.preferredHeight()
                let rows = ids.compactMap { view.rowView($0) }
                #expect(rows.count == n && rows.allSatisfy { $0.frame.height == PanelRowView.collapsedHeight })
                let list = (rows.last?.frame.maxY ?? 0) - (rows.first?.frame.minY ?? 0)
                #expect(list == CGFloat(n) * PanelRowView.collapsedHeight + CGFloat(n - 1) * AccountsPanelView.rowGap)
                if n == 4 {
                    let open = ids.map { id -> CGFloat in
                        view.setExpanded(id, animated: false)
                        return view.preferredHeight()
                    }.max() ?? 0
                    #expect(open <= room, "\(code) four accounts with one open: \(open)")
                }
                service.stop()
            }
            let six = heights[6] ?? .infinity
            #expect(six <= room, "\(code) six accounts: \(heights)")
        }
    }
}

/// A borderless window far off every screen holding the panel (pointer events need one).
@MainActor
private func cardWindow(_ view: AccountsPanelView) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 1000), styleMask: [.borderless],
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = view
    return window
}

/// Tab in a panel, as AppKit hands it over.
@MainActor
private func tab(_ window: NSWindow) throws -> NSEvent {
    try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                  characters: "\t", charactersIgnoringModifiers: "\t", isARepeat: false, keyCode: 48))
}

// The checker's findings on feat/v2-compact-cards (2026-12-18): an open card carried by its details, Tab, the panel's
// height when a card closes, long names and plans, and VoiceOver inside a card.
@Suite("Accounts: one-line cards, the checker's findings", .serialized)
@MainActor
struct CompactCardsCheckTests {
    // MARK: carrying an open card by its details

    /// An open card taken by its details (under its line) closes to its line under the pointer: the line follows the
    /// pointer and the card lands at the place the pointer is over, not where its tall self was (the checker: the line
    /// floated 150 pt above the pointer and landed two or three places higher).
    @Test func anOpenCardTakenByItsDetailsStaysUnderThePointer() throws {
        let (service, ids) = cardService(4)
        let view = cardPanel(service)
        let window = cardWindow(view)
        defer { window.contentView = nil; window.close() }
        view.setExpanded(ids[0], animated: false)
        settle(view)
        let card = try #require(view.rowView(ids[0]))
        let top = card.frame.minY, grabIn = card.frame.height - 30
        #expect(grabIn > PanelRowView.collapsedHeight + 100, "taken well inside the details")
        let start = card.convert(NSPoint(x: card.bounds.midX, y: grabIn), to: nil)
        func event(_ type: NSEvent.EventType, _ dy: CGFloat) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: NSPoint(x: start.x, y: start.y - dy), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        // To the middle of the second place's line (the list of closed cards: 40 pt lines, 6 pt apart).
        let slot = PanelRowView.collapsedHeight + AccountsPanelView.rowGap
        let dy = (top + slot + PanelRowView.collapsedHeight / 2) - (top + grabIn)
        card.mouseDown(with: event(.leftMouseDown, 0))
        for step in 1 ... 6 {
            card.mouseDragged(with: event(.leftMouseDragged, dy * CGFloat(step) / 6))
            let pointer = try #require(card.superview).convert(event(.leftMouseDragged, dy * CGFloat(step) / 6).locationInWindow, from: nil)
            #expect(card.frame.height == PanelRowView.collapsedHeight && card.frame.contains(pointer), "step \(step): \(card.frame) \(pointer)")
            #expect(abs(card.frame.midY - pointer.y) < 0.5, "held by the middle of its line")
        }
        // The numbers say the place under the pointer while it is carried.
        #expect(card.shownPriority == 2 && view.rowView(ids[1])?.shownPriority == 1)
        card.mouseUp(with: event(.leftMouseUp, dy))
        #expect(service.accounts.map(\.id) == [ids[1], ids[0], ids[2], ids[3]] && view.expandedID == ids[0])

        // Down from the details of an open card in the middle: to the last place's line.
        settle(view)
        let personal = try #require(view.rowView(ids[1]))
        view.setExpanded(ids[1], animated: false)
        settle(view)
        let top2 = personal.frame.minY, grab2 = personal.frame.height - 20
        let start2 = personal.convert(NSPoint(x: personal.bounds.midX, y: grab2), to: nil)
        func event2(_ type: NSEvent.EventType, _ dy: CGFloat) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: NSPoint(x: start2.x, y: start2.y - dy), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        // Personal is first now; the last place's line, closed, is 3 places under the list's top.
        let dy2 = (top2 + 3 * slot + PanelRowView.collapsedHeight / 2) - (top2 + grab2)
        personal.mouseDown(with: event2(.leftMouseDown, 0))
        for step in 1 ... 5 { personal.mouseDragged(with: event2(.leftMouseDragged, dy2 * CGFloat(step) / 5)) }
        let pointer2 = try #require(personal.superview).convert(event2(.leftMouseDragged, dy2).locationInWindow, from: nil)
        #expect(personal.frame.contains(pointer2), "\(personal.frame) \(pointer2)")
        personal.mouseUp(with: event2(.leftMouseUp, dy2))
        #expect(service.accounts.map(\.id) == [ids[0], ids[2], ids[3], ids[1]] && view.expandedID == ids[1])
        service.stop()
    }

    /// The anchor: a card taken by its line keeps the pointer where it took it; one taken under its line is held by the
    /// middle of the line.
    @Test func theCarryIsAnchoredOnTheLine() {
        #expect(AccountsPanelView.reanchor(start: 100, grab: 130) == 100)
        #expect(AccountsPanelView.reanchor(start: 100, grab: 140) == 100)
        #expect(AccountsPanelView.reanchor(start: 100, grab: 272) == 272 - PanelRowView.collapsedHeight / 2)
    }

    // MARK: Tab

    /// Tab reaches every card in the order they show (Full Keyboard Access off, the macOS default), and still does after
    /// a carry, Move up / Move down and an account that comes; an open card's switch and button come right after it.
    @Test func tabReachesEveryCardInTheirOrder() throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        var state = rig.service.state
        state.accounts.append(Account(id: AccountID("spare"), name: "Spare", identity: AccountIdentity(email: "s@example.com")))
        state.accounts.append(Account(id: AccountID("side"), name: "Side", identity: AccountIdentity(email: "d@example.com")))
        rig.service.setStateForTesting(state)
        rig.clickItem()
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        let view = rig.panel.view
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        func walk() throws -> [NSResponder] {
            window.makeFirstResponder(nil)
            var seen: [NSResponder] = []
            for _ in 0 ..< 60 {
                window.keyDown(with: try tab(window))
                guard let r = window.firstResponder, r !== window else { break }
                if let first = seen.first, r === first { break }
                seen.append(r)
            }
            return seen
        }
        func cards() throws -> [String] { try walk().compactMap { ($0 as? PanelRowView)?.row.card.name } }
        func names() -> [String] { rig.service.accounts.map(\.name) }
        #expect(try cards() == names() && names() == ["Work", "Personal", "Spare", "Side"])
        let side = try #require(view.rowView(AccountID("side")))
        window.makeFirstResponder(nil)
        for _ in 0 ..< 60 where window.firstResponder !== side { window.keyDown(with: try tab(window)) }
        #expect(window.firstResponder === side && side.showsFocusRing, "the ring, as Tab brought it")

        // A carry.
        #expect(view.carryForTesting(AccountID("side"), to: 0))
        view.layoutSubtreeIfNeeded()
        #expect(try cards() == names() && names().first == "Side")
        // Move down (VoiceOver); the service tells the panel on its next turn, here at once.
        let work = try #require(view.rowView(AccountID("work")))
        let moveDown = try #require(work.accessibilityCustomActions()?.last?.handler)
        let moved = moveDown()
        #expect(moved)
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(try cards() == names() && names() == ["Side", "Personal", "Work", "Spare"])
        // An account that comes.
        var more = rig.service.state
        more.accounts.append(Account(id: AccountID("lab"), name: "Lab", identity: AccountIdentity(email: "l@example.com")))
        rig.service.setStateForTesting(more)
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(try cards() == names() && names().last == "Lab")
        // An open card: its switch and its button right after it, before the next card; a closed card's are skipped.
        view.setExpanded(AccountID("personal"), animated: false)
        view.layoutSubtreeIfNeeded()
        let personal = try #require(view.rowView(AccountID("personal")))
        let order = try walk()
        let at = try #require(order.firstIndex { $0 === personal })
        let inside = order[(at + 1)...].prefix { ($0 as? NSView)?.isDescendant(of: personal) == true }
        #expect(inside.contains { $0 === personal.rotation } && inside.contains { $0 === personal.switchButton }, "\(order.map { type(of: $0) })")
        #expect(!order.contains { ($0 as? NSView)?.isHiddenOrHasHiddenAncestor == true })
    }

    // MARK: the panel's height

    /// A card that closes: the panel keeps its height while what lies under the card springs up into place, then gets
    /// shorter (the checker: it got shorter at once and the bottom rows rose from under its edge). Taller is at once; a
    /// card opened again while it waits keeps it tall; with Reduce Motion shorter is at once too.
    @Test func thePanelGetsShorterWhenTheSpringsRest() async throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.panel.visibleFrame = { _ in NSRect(x: -31000, y: -2000, width: 4000, height: 4000) }
        rig.clickItem()
        let view = rig.panel.view
        view.setDisplayOptions(contrast: false, transparency: false, motion: false)
        let window = try #require(rig.panel.windowForTesting)
        // The page's own height may change while the test runs (the service reads, a banner comes): every height is the
        // page's at that moment.
        #expect(abs(window.frame.height - view.preferredHeight()) < 0.5)
        let personal = AccountID("personal")
        let before = view.preferredHeight()
        view.toggleExpanded(personal)
        #expect(view.preferredHeight() > before + 60 && abs(window.frame.height - view.preferredHeight()) < 0.5, "taller at once")
        try await Task.sleep(for: .milliseconds(700))
        let open = window.frame.height
        view.toggleExpanded(personal)
        #expect(view.preferredHeight() < open - 60)
        #expect(abs(window.frame.height - open) < 0.5 && rig.panel.isWaitingToShrink, "the old height while the rows rise")
        let wait = view.secondsUntilStill
        #expect(wait > 0.2 && wait < 0.7, "\(wait)")
        // The lowest row is inside the window all the while.
        let add = view.addButton
        for _ in 0 ..< 4 {
            try await Task.sleep(for: .milliseconds(80))
            // A view's layer stands at its frame's origin (anchor 0, 0; the page is flipped).
            let y = add.layer?.presentation()?.position.y ?? add.frame.minY
            #expect(y + add.frame.height <= window.frame.height + 0.5, "\(y) in \(window.frame.height)")
        }
        try await Task.sleep(for: .milliseconds(Int(wait * 1000) + 120))
        #expect(abs(window.frame.height - view.preferredHeight()) < 0.5 && !rig.panel.isWaitingToShrink, "\(window.frame.height) \(view.preferredHeight())")

        // Opened again while it waits: tall at once, the wait forgotten.
        view.toggleExpanded(personal)
        let tall = window.frame.height
        view.toggleExpanded(personal)
        #expect(rig.panel.isWaitingToShrink && abs(window.frame.height - tall) < 0.5)
        view.toggleExpanded(personal)
        #expect(!rig.panel.isWaitingToShrink && abs(window.frame.height - view.preferredHeight()) < 0.5)
        try await Task.sleep(for: .milliseconds(800))
        #expect(abs(window.frame.height - view.preferredHeight()) < 0.5 && view.expandedID == personal)

        // Reduce Motion: nothing moves, so shorter at once.
        view.setDisplayOptions(contrast: false, transparency: false, motion: true)
        let openRM = window.frame.height
        view.toggleExpanded(personal)
        #expect(!rig.panel.isWaitingToShrink && view.secondsUntilStill == 0)
        #expect(window.frame.height < openRM - 60 && abs(window.frame.height - view.preferredHeight()) < 0.5)
    }

    // MARK: names and plans

    /// A name the line cuts says itself whole: in its tooltip and first in the open card (before the e-mail). A name that
    /// fits has neither. Names have more room than before: with a Max 20× chip in the list "Work backup" fits.
    @Test(arguments: ["en", "tr", "de"]) func aCutNameIsSaidWhole(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = cardService()
            service.rename(ids[2], to: "Work backup")
            let view = cardPanel(service)
            let rows = try ids.map { try #require(view.rowView($0)) }
            #expect(rows.allSatisfy { !$0.nameIsCut && $0.name.toolTip == nil }, "\(code): \(rows.map { ($0.name.frame.width, $0.name.fittingWidth) })")
            let room = PanelRowView.columns(names: [500], plans: rows.map(\.planWidth), width: rows[0].bounds.width).name
            #expect(room >= 88, "\(code) the names' room beside a Max 20× chip: \(room)")
            let plain = rows[1].expandedHeight
            let whole = "Company work account (shared)"
            service.rename(ids[1], to: whole)
            view.refresh(animated: false)
            settle(view)
            let cut = rows[1]
            #expect(cut.nameIsCut && cut.name.toolTip == whole && rows[0].name.toolTip == nil)
            #expect(cut.accessibilityLabel()?.contains(whole) == true)
            #expect(cut.expandedHeight > plain + 12, "the open card has a line for the whole name")
            let workHeight = rows[0].expandedHeight
            view.setExpanded(ids[1], animated: false)
            settle(view)
            #expect(!cut.fullName.isHiddenOrHasHiddenAncestor && cut.fullName.stringValue == whole)
            #expect(cut.fullName.frame.width + 0.5 >= cut.fullName.fittingWidth, "whole on its line")
            #expect(cut.email.frame.minY >= cut.fullName.frame.maxY && cut.lastRead.frame.minY >= cut.fullName.frame.maxY)
            #expect(cut.describe().contains("▾ \(whole) · p@example.com"))
            // A card whose name fits opens without that line.
            view.setExpanded(ids[0], animated: false)
            settle(view)
            #expect(rows[0].fullName.isHiddenOrHasHiddenAncestor && rows[0].expandedHeight == workHeight)
            #expect(rows[0].email.frame.minY < 12)
            service.stop()
        }
    }

    /// A long plan name from the server ends in "…" at the plan column's cap: the chip never reaches the usage and the
    /// names keep their room; the tooltip and VoiceOver say it whole. Every plan Zembil names is whole in every language.
    @Test(arguments: ["en", "tr", "de"]) func aLongPlanNameIsCapped(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            for planName in ["Ultra", "Enterprise", "Claude Max 20x (annual)", "Claude Enterprise Premium Seat"] {
                let (service, ids) = cardService(3)
                var state = service.state
                state.accounts[0].plan = Plan(kind: .other, serverName: planName)
                service.setStateForTesting(state)
                let view = cardPanel(service)
                let rows = try ids.map { try #require(view.rowView($0)) }
                let row = rows[0]
                #expect(row.planChip.frame.width <= PanelRowView.planCap + 0.5)
                #expect(rows.allSatisfy { $0.planChip.frame.maxX + PanelRowView.usageGap <= $0.usage.frame.minX + 0.5 }, "\(code) \(planName)")
                #expect(rows.allSatisfy { $0.name.frame.width + 1 >= $0.name.fittingWidth }, "\(code) \(planName) names whole")
                let room = PanelRowView.columns(names: [500], plans: rows.map(\.planWidth), width: row.bounds.width).name
                #expect(room >= 75, "\(code) \(planName): the names keep \(room) pt")
                #expect(row.accessibilityLabel()?.contains(planName) == true)
                if row.planChip.intrinsicContentSize.width > PanelRowView.planCap {
                    #expect(row.planIsCut && row.planChip.toolTip == planName, "\(code) \(planName)")
                } else {
                    #expect(!row.planIsCut && row.planChip.toolTip == nil && row.planChip.frame.width + 0.5 >= row.planChip.intrinsicContentSize.width)
                }
                service.stop()
            }
        }
    }

    /// Every plan Zembil names is whole in every language (the cap is at least the widest of them), and the cap leaves
    /// the names room.
    @Test(arguments: AppLanguages.codes) func everyKnownPlanIsWhole(code: String) {
        LanguageScope.$code.withValue(code) {
            let chip = Chip(style: AccountStyle(theme: .dark, options: DisplayOptions()))
            let cap = PanelRowView.planCap
            for kind in Plan.Kind.allCases where kind != .other {
                chip.set(AccountStrings.plan(Plan(kind: kind)), tone: .quiet)
                #expect(chip.intrinsicContentSize.width <= cap && Chip.width(of: chip.text) == chip.intrinsicContentSize.width, "\(code) \(kind)")
            }
            #expect(cap <= 84, "\(code) cap \(cap)")
        }
    }

    // MARK: VoiceOver inside a card

    /// Inside a card VoiceOver finds the chevron and, open, each window (used, left, reset), the switch and the button,
    /// not the parts of the line again; VO-Space on the card opens and closes it.
    @Test func voiceOverInsideACard() throws {
        let (service, ids) = cardService()
        let view = cardPanel(service)
        let personal = try #require(view.rowView(ids[1]))
        func children() -> [NSObject] { (personal.accessibilityChildren() ?? []).compactMap { $0 as? NSObject } }
        #expect(children().count == 1 && children().first === personal.chevron)
        #expect(personal.accessibilityPerformPress())
        settle(view)
        #expect(view.expandedID == ids[1])
        let open = children()
        #expect(open.count == 5 && open[0] === personal.chevron && open[1] === personal.meters[0] && open[2] === personal.meters[1]
            && open[3] === personal.rotation && open[4] === personal.switchButton, "\(open.map { type(of: $0) })")
        let meter = personal.meters[0]
        #expect(meter.isAccessibilityElement() && meter.accessibilityRole() == .staticText && (meter.accessibilityChildren() ?? []).isEmpty)
        #expect(meter.accessibilityValue() as? String == [AccountStrings.fiveHours, AccountStrings.usedAndLeft(AccountFormat.percent(12), AccountFormat.percent(88)),
                                                          meter.caption.stringValue].joined(separator: ", "))
        #expect(!meter.caption.stringValue.isEmpty)
        // The active account has no Switch: not among its children.
        view.setExpanded(ids[0], animated: false)
        let work = try #require(view.rowView(ids[0]))
        #expect(!(work.accessibilityChildren() ?? []).contains { ($0 as? NSObject) === work.switchButton })
        #expect(work.accessibilityPerformPress())
        #expect(view.expandedID == nil)
        service.stop()
    }

    /// Reduce Motion: closing a card takes its details away at once (nothing moves, nothing is drawn over the card that
    /// takes its place); opening fades them in.
    @Test func reduceMotionClosesAtOnce() throws {
        let (service, ids) = cardService(3)
        let view = cardPanel(service, motion: true)
        let window = cardWindow(view)
        defer { window.contentView = nil; window.close() }
        settle(view)
        let card = try #require(view.rowView(ids[1]))
        view.toggleExpanded(ids[1])
        settle(view)
        #expect(card.details.layer?.animation(forKey: "opacity") != nil && !card.details.isHidden)
        view.toggleExpanded(ids[1])
        #expect(card.details.isHidden && card.details.layer?.opacity == 0 && card.details.layer?.animation(forKey: "opacity") == nil)
        service.stop()
    }

    // MARK: colours

    /// An old reading (older than the rules' "stale after") is dimmed on the line and VoiceOver says how old; a fresh one
    /// is not. The open card's bars take the line's colours: calm grey, amber near the line, coral at it.
    @Test(arguments: [AccountTheme.dark, .light]) func oldReadingsAndTheOpenCardsColours(theme: AccountTheme) throws {
        let (service, ids) = cardService()
        service.setUsageForTesting(ids[5], UsageReading(fiveHour: UsageWindow(percent: 20, resetsAt: nil), weekly: UsageWindow(percent: 30, resetsAt: nil),
                                                        fetchedAt: t0.addingTimeInterval(-3 * 3600)))
        let view = cardPanel(service, theme: theme)
        let rows = try ids.map { try #require(view.rowView($0)) }
        let s = rows[0].style
        #expect(rows[5].row.isStale && !rows[0].row.isStale)
        #expect(rows[5].usage.figureColors == [s.label3, s.label3])
        #expect(rows[0].usage.figureColors == [s.label2, s.label2])
        #expect(rows[5].accessibilityLabel()?.hasSuffix(rows[5].row.lastRead) == true && rows[0].accessibilityLabel()?.contains(rows[0].row.lastRead) == false)
        // Open: the bars as on the line.
        view.setExpanded(ids[1], animated: false)
        #expect(rows[1].meters[0].barColor == UsageCell.calmFill(s) && rows[1].meters[1].barColor == s.warning)
        #expect(rows[1].usage.colors() == [nil, s.warning])
        view.setExpanded(ids[4], animated: false)
        #expect(rows[4].meters[0].barColor == s.coral && rows[4].usage.colors()[0] == s.coral)
        #expect(rows[0].meters[0].barColor != s.accent)
        service.stop()
    }
}

@MainActor
private func labels(in view: NSView) -> [Label] {
    view.subviews.flatMap { sub -> [Label] in (sub as? Label).map { [$0] } ?? [] + labels(in: sub) }
}

/// A nickname is given in the panel too (owner, 2026-12-18): the pencil in the open card or "Rename" on a right click turns
/// the card's name into a field; Return keeps it, Esc leaves it, an empty name goes back to the e-mail's part before "@".
/// The new name shows on the card and in the menu bar.
@MainActor
struct PanelRenameTests {
    @Test func aNicknameShowsOnTheCardAndInTheMenuBar() throws {
        let (service, ids) = cardService(3)
        let view = cardPanel(service)
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: 900), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.contentView = view
        let row = try #require(view.rowView(ids[0]))
        let click = try #require(NSEvent.mouseEvent(with: .rightMouseDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        #expect(row.menu(for: click)?.items.map(\.title) == [AccountStrings.rename])
        row.beginRename()
        #expect(row.isRenaming && row.nameField.stringValue == "Work" && row.name.isHidden)
        row.nameField.stringValue = "  İş hesabım "
        row.commitName()
        #expect(!row.isRenaming && !row.name.isHidden)
        #expect(service.accounts[0].name == "İş hesabım")
        view.refresh(animated: false)
        #expect(view.rowView(ids[0])?.name.stringValue == "İş hesabım")
        #expect(MenuBarContent.make(service, display: .automatic, showsName: true, now: t0).name == "İş hesabım")
        // Esc leaves the name as it was, and the field goes.
        row.beginRename()
        row.nameField.stringValue = "Something else"
        #expect(row.control(row.nameField, textView: NSTextView(), doCommandBy: #selector(NSResponder.cancelOperation(_:))))
        #expect(!row.isRenaming && service.accounts[0].name == "İş hesabım")
        // Empty: back to the e-mail's part before "@".
        row.beginRename()
        row.nameField.stringValue = "   "
        #expect(row.control(row.nameField, textView: NSTextView(), doCommandBy: #selector(NSResponder.insertNewline(_:))))
        #expect(service.accounts[0].name == Account.defaultName(for: "w@example.com"))
        service.stop()
    }

    @Test func thePencilSitsBesideTheEmailInTheOpenCard() throws {
        let (service, ids) = cardService(2)
        let view = cardPanel(service)
        view.setExpanded(ids[0], animated: false)
        settle(view)
        let row = try #require(view.rowView(ids[0]))
        row.layoutSubtreeIfNeeded()
        #expect(!row.renameButton.isHiddenOrHasHiddenAncestor)
        #expect(row.renameButton.frame.minX >= row.email.frame.maxX)
        #expect(row.renameButton.frame.maxX <= row.lastRead.frame.minX)
        #expect(row.renameButton.isIconOnly && row.renameButton.accessibilityLabel() == AccountStrings.rename)
        service.stop()
    }
}
