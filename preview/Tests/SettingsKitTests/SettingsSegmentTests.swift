import AppKit
import LocaleKit
import Testing
@testable import SettingsKit

/// `LensSegments` gives each choice its label's width plus an even share of the rest (`SegmentFit`): with five sections
/// in the surface's header, equal slots of about 60 pt cut "Görünüm" under the lens's rim. The header went with the
/// surface (feat/v2-settings-window: the sections are the window's sidebar, whose names `SettingsWindowTests`'
/// `everySidebarNameFits` keeps whole); the segments stay in the sections (placement, tab titles, the menu bar's figure).
@MainActor @Suite(.turkish) struct SettingsSegmentTests {
    /// The sections' names as the catalogs have them, in Turkish and in English (General's is LocaleKit's; `LanguageScope`
    /// sets both modules' language).
    @Test func theTurkishLabelsAreTheCatalogs() {
        let five: [SettingsWindowSection] = [.appearance, .panel, .shortcuts, .notch, .general]
        #expect(five.map(\.title) == ["Görünüm", "Panel", "Kısayol", "Çentik", "Genel"])
        #expect(LanguageScope.$code.withValue("en") { five.map(\.title) } == ["Appearance", "Panel", "Shortcuts", "Notch", "General"])
    }

    @Test func aShortLabelKeepsAUsableSlot() {
        // Japanese-like: one label of two characters between long ones.
        let fit = SegmentFit(labels: [120, 12, 110], width: 280)
        #expect(fit.width(1) >= SegmentFit.leastLabel * fit.scale + 2 * SegmentFit.margin - 0.01)
        #expect(abs(fit.maxX(2) + SegmentFit.inset - 280) < 0.01)
    }

    @Test func labelsAreEvenlySpaced() {
        let labels: [CGFloat] = [56, 33, 43, 39, 35]
        let fit = SegmentFit(labels: labels, width: 308)
        #expect(fit.scale == 1)
        let gaps = (0 ..< labels.count - 1).map { i in (fit.midX(i + 1) - labels[i + 1] / 2) - (fit.midX(i) + labels[i] / 2) }
        #expect(gaps.allSatisfy { abs($0 - gaps[0]) < 0.01 }, "\(gaps)")
        // The ends keep half a gap to the well, as the lens's own inset adds to it.
        let start = fit.midX(0) - labels[0] / 2 - SegmentFit.inset
        let end = 308 - SegmentFit.inset - (fit.midX(4) + labels[4] / 2)
        #expect(abs(start * 2 - gaps[0]) < 0.01 && abs(end * 2 - gaps[0]) < 0.01)
    }

    @Test func equalLabelsGetEqualSlotsAsBefore() {
        let fit = SegmentFit(labels: [40, 40, 40], width: 306)
        #expect((0 ..< 3).allSatisfy { abs(fit.width($0) - 100) < 0.01 })
        #expect(fit.minX(0) == 3 && abs(fit.maxX(2) - 303) < 0.01)
        let blank = SegmentFit(labels: [0, 0], width: 106)
        #expect(blank.width(0) == 50 && blank.width(1) == 50)
    }

    @Test func labelsThatDoNotFitShrinkTogetherThenShareInProportion() {
        // "Erscheinungsbild", "Tastenkürzel"…: the type goes no smaller than `smallest`, and every label still has room.
        let long: [CGFloat] = [104, 33, 77, 37, 60]
        let fit = SegmentFit(labels: long, width: 308)
        #expect(fit.scale == SegmentFit.smallest)
        for i in long.indices { #expect(long[i] * fit.scale < fit.width(i)) }
        #expect(abs(fit.maxX(4) - 305) < 0.01)
        // Far too long: the slots share the room in proportion; nothing overlaps or leaves the well.
        let huge = SegmentFit(labels: [300, 100], width: 308)
        #expect(huge.scale == SegmentFit.smallest)
        #expect(abs(huge.width(0) - 3 * huge.width(1)) < 0.01 && abs(huge.maxX(1) - 305) < 0.01)
    }

    @Test func pointsFindTheirSlotAndTheLensWidthFollowsBetweenSlots() {
        let fit = SegmentFit(labels: [56, 33, 43], width: 200)
        for i in 0 ..< 3 {
            #expect(fit.slot(at: fit.midX(i)) == i)
            #expect(fit.slot(at: fit.minX(i) + 0.1) == i)
            #expect(abs(fit.width(around: fit.midX(i)) - fit.width(i)) < 0.001)
        }
        #expect(fit.slot(at: -40) == 0 && fit.slot(at: 900) == 2)
        #expect(fit.slot(at: fit.maxX(0)) == 1)
        let halfway = (fit.midX(0) + fit.midX(1)) / 2
        #expect(abs(fit.width(around: halfway) - (fit.width(0) + fit.width(1)) / 2) < 0.01)
        #expect(fit.width(around: -40) == fit.width(0) && fit.width(around: 900) == fit.width(2))
        let one = SegmentFit(labels: [50], width: 100)
        #expect(one.slot(at: 99) == 0 && one.width(around: 10) == one.width(0))
    }
}
