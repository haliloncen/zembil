import AppKit
import Testing
@testable import NotchKit

/// pack6 puts the active Claude account (feat/v2-accounts) under the island's hover list: a line about no tab, hosted by
/// the island, in the notch's card and in the capsule's card alike, with room of its own and a click of its own.
@MainActor @Suite(.serialized) struct ListFootTests {
    private static func busy(_ count: Int) -> NotchModel {
        var m = NotchModel()
        for i in 1 ... count {
            m.apply(state: .busy, tab: "\(i)", name: "tab \(i)", text: "make", progress: nil, what: "make", started: 0, mark: nil, now: 0)
        }
        return m
    }

    private static func presenter(plain: Bool) -> IslandPresenter {
        let screen = plain ? CGRect(x: -40000, y: 0, width: 1920, height: 1080) : CGRect(x: -40000, y: 0, width: 1512, height: 982)
        let bar: CGFloat = plain ? 30 : 37
        let visible = CGRect(x: screen.minX, y: 0, width: screen.width, height: screen.height - bar)
        let geometry = plain
            ? ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 0, left: nil, right: nil)
            : ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 32,
                                  left: CGRect(x: screen.minX, y: screen.maxY - 32, width: 664, height: 32),
                                  right: CGRect(x: screen.minX + 664 + 185, y: screen.maxY - 32, width: 663, height: 32))
        let p: IslandPresenter = plain ? CapsulePresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
            : IslandPresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
        p.offscreen = true
        p.setHoverForTesting(true)
        return p
    }

    private static func views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(views) }

    /// The card grows by the line's height and no more; the rows of the tabs stay where they were; the line lies inside the
    /// card below the last row, and a click on it says where it is.
    @Test func theFootHasItsOwnRoomInBothCards() throws {
        for plain in [false, true] {
            for count in [1, 3] {
                let note: Comment = "\(plain ? "capsule" : "notch") \(count)"
                let p = Self.presenter(plain: plain)
                defer { p.tearDown() }
                p.update(IslandScene(model: Self.busy(count), details: true), animated: false)
                #expect(p.view == .list, note)
                let bare = p.layout
                // Rows lie in the card's flipped content view (y down); the window itself grows with the card.
                let rowsBefore = Self.views(p.root).compactMap { $0 as? ListRowView }.map(\.frame)
                #expect(rowsBefore.count == count, note)

                let foot = NSView(frame: .zero)
                foot.setAccessibilityLabel("Work · 5 h 64%")
                var clicked: [CGRect] = []
                p.onFoot = { clicked.append($0) }
                p.update(IslandScene(model: Self.busy(count), details: true, foot: foot), animated: false)
                #expect(p.view == .list, note)
                #expect(p.layout.height - bare.height == NotchIsland.listFootHeight, note)
                #expect(p.layout.width == bare.width, note)

                let rows = Self.views(p.root).compactMap { $0 as? ListRowView }
                #expect(rows.count == count + 1, note)
                let row = try #require(foot.superview as? ListRowView, note)
                #expect(Array(rows.map(\.frame).prefix(count)) == rowsBefore, note)
                // Below every tab's row, as wide as they are, inside the card.
                let frame = row.frame
                for other in rows where other !== row {
                    #expect(frame.minY >= other.frame.maxY - 0.5 && frame.width == other.frame.width && frame.minX == other.frame.minX, note)
                }
                let card = try #require(row.superview, note)
                #expect(card.isFlipped && frame.maxY <= card.bounds.height + 0.5, "\(note) \(frame) in \(card.bounds)")
                #expect(frame.height == NotchIsland.listFootHeight, note)
                #expect(foot.frame.minX >= 0 && foot.frame.maxX <= row.bounds.width && foot.frame.height > 0, note)
                #expect(row.accessibilityLabel() == "Work · 5 h 64%", note)
                row.action?()
                #expect(clicked.count == 1, note)

                // Gone again: the card is as it was.
                p.update(IslandScene(model: Self.busy(count), details: true), animated: false)
                #expect(p.layout == bare, note)
            }
        }
    }

    /// Without a list (nothing runs) the line has nowhere to be: hovering the notch stays the small nudge.
    @Test func withoutWorkThereIsNoCardForTheFoot() {
        let p = Self.presenter(plain: false)
        defer { p.tearDown() }
        let foot = NSView(frame: .zero)
        p.update(IslandScene(model: NotchModel(), details: true, foot: foot), animated: false)
        #expect(p.view == .nudge)
        #expect(foot.superview == nil)
    }
}
