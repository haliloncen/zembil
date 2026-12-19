import CoreGraphics
import Foundation
import Testing
@testable import SplitKit

private let a = PaneID("a"), b = PaneID("b"), c = PaneID("c"), d = PaneID("d")
private let box = CGRect(x: 0, y: 0, width: 1200, height: 800)
private let least = CGSize(width: 200, height: 100)

private func make(_ steps: (PaneID, DropTarget)...) -> SplitTree {
    var tree = SplitTree(a)
    for (pane, target) in steps { tree.insert(pane, at: target) }
    return tree
}

/// a on the left; b over c on the right
private var trio: SplitTree { make((b, .pane(a, .right)), (c, .pane(b, .bottom))) }

private func zones(_ tree: SplitTree, _ area: CGRect = box, _ minimum: CGSize = least) -> DropZones { DropZones(tree: tree, area: area, minimum: minimum) }

/// Asserts the Turkish words of the drop preview, so it runs in Turkish; `DropLabelEnglishTests` checks the English ones.
@Suite(.language("tr")) struct DropZoneTests {
    @Test(arguments: [(CGPoint(x: 60, y: 400), PaneEdge.left), (CGPoint(x: 540, y: 400), .right), (CGPoint(x: 300, y: 60), .top), (CGPoint(x: 300, y: 740), .bottom)])
    func theNearestEdgeOfThePaneCounts(_ point: CGPoint, _ edge: PaneEdge) {
        #expect(zones(trio).target(at: point) == .pane(a, edge))
    }

    @Test func theZonesMeetOnTheDiagonals() {
        // Pane a is 600 x 800: the same share from the left and from the top lies on the diagonal.
        let zones = zones(trio)
        #expect(zones.target(at: CGPoint(x: 100, y: 180)) == .pane(a, .left))
        #expect(zones.target(at: CGPoint(x: 160, y: 130)) == .pane(a, .top))
    }

    @Test(arguments: [(CGPoint(x: 5, y: 400), PaneEdge.left), (CGPoint(x: 1195, y: 600), .right), (CGPoint(x: 300, y: 3), .top), (CGPoint(x: 900, y: 797), .bottom)])
    func theOuterBandMeansTheWholeTab(_ point: CGPoint, _ edge: PaneEdge) {
        #expect(zones(trio).target(at: point) == .root(edge))
    }

    @Test func aSinglePaneHasNoOuterBand() {
        #expect(zones(SplitTree(a)).target(at: CGPoint(x: 3, y: 400)) == .pane(a, .left))
    }

    @Test func outsideThereIsNothing() {
        #expect(zones(trio).target(at: CGPoint(x: -1, y: 10)) == nil)
        #expect(zones(trio).target(at: CGPoint(x: 600, y: 801)) == nil)
    }

    @Test func theCentreSwapsOnlyForAPaneOfThisTab() {
        let centre = CGPoint(x: 900, y: 200)
        #expect(zones(trio).target(at: centre, moving: a) == .swap(b))
        if case .pane(b, _)? = zones(trio).target(at: centre) {} else { Issue.record("a tab over the centre splits") }
    }

    @Test func aPaneCannotLandOnItself() {
        #expect(zones(trio).target(at: CGPoint(x: 300, y: 400), moving: a) == nil)
    }

    @Test func whatChangesNothingIsNotOffered() {
        // b already sits to the right of a, and c below b.
        let pair = make((b, .pane(a, .right)))
        #expect(zones(pair).target(at: CGPoint(x: 560, y: 400), moving: b) != .pane(a, .right))
        #expect(zones(pair).target(at: CGPoint(x: 1195, y: 400), moving: b) == nil)
        #expect(zones(trio).target(at: CGPoint(x: 900, y: 370), moving: c) != .pane(b, .bottom))
    }

    @Test func withoutRoomTheOtherDirectionIsOffered() {
        // Two minimal widths do not fit into 300 pt, two minimal heights do.
        let narrow = CGRect(x: 0, y: 0, width: 300, height: 800)
        let target = zones(SplitTree(a), narrow).target(at: CGPoint(x: 5, y: 300))
        #expect(target == .pane(a, .top))
        #expect(zones(SplitTree(a), CGRect(x: 0, y: 0, width: 300, height: 150)).target(at: CGPoint(x: 5, y: 60)) == nil)
    }

    @Test func theShownTargetHoldsOnAtABorder() {
        let zones = zones(trio)
        // Just past the diagonal: without a history it is the top, with the left one shown it stays.
        let point = CGPoint(x: 126, y: 160)
        #expect(zones.target(at: point) == .pane(a, .top))
        #expect(zones.target(at: point, current: .pane(a, .left)) == .pane(a, .left))
        #expect(zones.target(at: CGPoint(x: 30, y: 400)) == .pane(a, .left))
        #expect(zones.target(at: CGPoint(x: 30, y: 400), current: .root(.left)) == .root(.left))
    }

    @Test func thePreviewOfAnOutsiderIsItsTile() throws {
        #expect(zones(trio).preview(of: .pane(b, .right)) == CGRect(x: 900, y: 0, width: 300, height: 400))
        let whole = try #require(zones(trio).preview(of: .root(.right)))
        #expect(abs(whole.width - 400) < 0.01 && whole.maxX == 1200 && whole.height == 800)
    }

    @Test func thePreviewOfAMovedPaneIsWhereThePointerIs() {
        // Without a everything closes up to the left; the preview stays on b as it is now.
        let preview = zones(trio).preview(of: .pane(b, .right), moving: a)
        #expect(preview == CGRect(x: 900, y: 0, width: 300, height: 400))
        #expect(zones(trio).preview(of: .pane(c, .top), moving: a) == CGRect(x: 600, y: 400, width: 600, height: 200))
        #expect(zones(trio).preview(of: .swap(c), moving: a) == CGRect(x: 600, y: 400, width: 600, height: 400))
    }

    @Test func everyOfferedTargetWorksAndIsUnderThePointer() {
        var random = SeededGenerator(state: 7)
        for _ in 0 ..< 60 {
            var tree = SplitTree(a)
            for index in 0 ..< Int.random(in: 1 ... 6, using: &random) {
                let place = tree.panes.randomElement(using: &random)!
                tree.insert(PaneID("p\(index)"), at: .pane(place, PaneEdge.allCases.randomElement(using: &random)!))
            }
            let zones = zones(tree, box, CGSize(width: 60, height: 40))
            for _ in 0 ..< 40 {
                let point = CGPoint(x: .random(in: 0 ..< 1200, using: &random), y: .random(in: 0 ..< 800, using: &random))
                let moving = Bool.random(using: &random) ? tree.panes.randomElement(using: &random)! : nil
                guard let target = zones.target(at: point, moving: moving) else { continue }
                #expect(zones.result(of: target, moving: moving) != nil)
                let preview = zones.preview(of: target, moving: moving)
                #expect(preview.map { !$0.isEmpty && box.insetBy(dx: -0.01, dy: -0.01).contains($0) } == true)
            }
        }
    }

    @Test func theLabelsAreTurkish() {
        #expect(DropTarget.pane(a, .right).label() == "Sağa böl")
        #expect(DropTarget.pane(a, .top).label() == "Üste böl")
        #expect(DropTarget.root(.top).label() == "En üste böl")
        #expect(DropTarget.root(.left).label(moving: true) == "En sola taşı")
        #expect(DropTarget.swap(a).label(moving: true) == "Yer değiştir")
    }
}

@Suite struct MovedPaneTests {
    @Test func insertingAndClosingMovesNobody() {
        var more = trio
        more.insert(d, at: .pane(c, .left))
        #expect(more.movedPanes(since: trio).isEmpty)
        #expect(trio.movedPanes(since: more).isEmpty)
    }

    @Test func sizesAndFocusMoveNobody() {
        var other = trio
        other.setRatio(0.7, at: .root)
        other.focus(a)
        #expect(other.movedPanes(since: trio).isEmpty)
    }

    @Test func aMovedPaneIsTheOnlyOne() {
        var other = trio
        other.move(c, to: .pane(a, .left))
        #expect(other.movedPanes(since: trio) == [c])
    }

    @Test func aSwapMovesBoth() {
        var tree = make((b, .pane(a, .right)), (c, .pane(b, .bottom)), (d, .pane(c, .right)))
        let before = tree
        tree.swap(a, d)
        #expect(tree.movedPanes(since: before) == [a, d])
    }

    @Test func whatArrivesTogetherGrowsFromOneEdge() {
        var tree = SplitTree(a)
        var tab = SplitTree(b)
        tab.insert(c, at: .pane(b, .bottom))
        tree.insert(tab, at: .pane(a, .left))
        let groups = tree.root.groups(of: [b, c])
        #expect(groups.count == 1)
        #expect(groups.first?.edge == .left)
        #expect(Set(groups.first?.node.panes ?? []) == [b, c])
        #expect(groups.first?.sibling.panes == [a])
    }
}

@Suite struct GlideTests {
    @Test func itArrivesAndRests() {
        var glide = Glide(0, response: 0.34, damping: 0.86)
        glide.animate(to: 600)
        var time = 0.0
        while glide.step(1 / 120), time < 3 { time += 1 / 120 }
        #expect(glide.value == 600)
        #expect(glide.velocity == 0)
        #expect(time < 0.8)
        let rests = glide.step(1 / 120) == false
        #expect(rests)
    }

    @Test func aNewTargetKeepsTheSpeed() {
        var glide = Glide(0)
        glide.animate(to: 500)
        for _ in 0 ..< 8 { glide.step(1 / 120) }
        let value = glide.value, speed = glide.velocity
        glide.animate(to: 0)
        #expect(glide.value == value)
        #expect(glide.velocity == speed)
        #expect(speed > 0)
    }

    @Test func halfTheFramesGoTheSameWay() {
        var fast = Glide(0), slow = Glide(0)
        fast.animate(to: 400)
        slow.animate(to: 400)
        for _ in 0 ..< 20 { fast.step(1 / 120) }
        for _ in 0 ..< 10 { slow.step(1 / 60) }
        #expect(abs(fast.value - slow.value) < 3)
    }

    /// Tiles that touch at the beginning and at the end touch in every frame between, also when the target changes.
    @Test func tilesNeverPartOnTheWay() throws {
        var tree = trio
        let before = tree.layout(in: box).tiles
        var edges = before.mapValues { GlideRect($0) }
        tree.insert(d, at: .pane(b, .left))
        var after = tree.layout(in: box).tiles
        edges[d] = try #require(edges[b]).sliver(at: .left)
        for (pane, tile) in after { edges[pane]?.animate(to: tile, response: 0.34, damping: 0.86) }
        for frame in 0 ..< 90 {
            if frame == 12 {
                tree.equalize()
                after = tree.layout(in: box).tiles
                for (pane, tile) in after { edges[pane]?.animate(to: tile) }
            }
            for pane in edges.keys { edges[pane]?.step(1 / 120) }
            let covered = edges.values.map { $0.rect.width * $0.rect.height }.reduce(0, +)
            #expect(abs(covered - box.width * box.height) < 0.5, "frame \(frame)")
        }
        for (pane, tile) in after { #expect(edges[pane]?.rect == tile) }
    }

    @Test func whatLeadsComesFirst() {
        var plate = GlideRect(CGRect(x: 0, y: 0, width: 300, height: 400))
        plate.flow(to: CGRect(x: 900, y: 0, width: 300, height: 400), leading: 0.24, trailing: 0.38, damping: 0.9)
        for _ in 0 ..< 8 { plate.step(1 / 120) }
        #expect(plate.rect.width > 330)
        for _ in 0 ..< 200 { plate.step(1 / 120) }
        #expect(plate.rect == CGRect(x: 900, y: 0, width: 300, height: 400))
    }

    @Test func roundedTilesGoOnTouching() {
        let left = CGRect(x: 0, y: 0, width: 333.37, height: 500), right = CGRect(x: 333.37, y: 0, width: 400.2, height: 500)
        for scale in [1.0, 2.0] { #expect(left.aligned(to: scale).maxX == right.aligned(to: scale).minX) }
    }
}

@Suite(.language("en")) struct DropLabelEnglishTests {
    @Test func everyPlaceSaysOneWholePhrase() {
        let a = PaneID("a")
        #expect(DropTarget.pane(a, .right).label() == "Split Right")
        #expect(DropTarget.pane(a, .top).label(moving: true) == "Move Up")
        #expect(DropTarget.root(.top).label() == "Split at Very Top")
        #expect(DropTarget.root(.left).label(moving: true) == "Move to Far Left")
        #expect(DropTarget.swap(a).label(moving: true) == "Swap Places")
        #expect(SplitPreset.leftAnd2.title == "Left half, 2 on the right")
    }
}
