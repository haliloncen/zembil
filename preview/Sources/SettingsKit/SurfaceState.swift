import AppKit
import Observation
import SwiftUI

/// The column the settings' rows were first laid out in (the panel's surface, design B: 372 pt with 16 pt each side;
/// retired with feat/v2-settings-window). Pieces that keep that width as their least, or measure against it, still say
/// so: the language button, the mascots, the backdrop swatches, the foot's card.
enum SurfaceMetrics {
    static let width: CGFloat = 372
    static let padding: CGFloat = 16
    static let header: CGFloat = 54
    static var contentWidth: CGFloat { width - 2 * padding }
}

/// What the AppKit side and the SwiftUI side of the settings window share (`SettingsWindowView` and its controls): where
/// an open list may hang, who holds the keys, the accessibility overrides. Its name is the surface's, which it served first.
@MainActor
@Observable
final class SurfaceState {
    /// What the pane has room for.
    var available = CGSize(width: SurfaceMetrics.width, height: .infinity)
    /// false once the view has left its window: whatever was being recorded or typed is over.
    var isShown = false
    /// Controls that want every key right now.
    @ObservationIgnored var keyHolders = 0
    var reduceMotion: Bool?
    var increaseContrast: Bool?
    var reduceTransparency: Bool?
    /// The list a pop-up control has open (`GlassPopUp`), drawn over the whole window by `PopUpLayer`; nil while none is.
    var popUp: PopUpSession? {
        // Told twice, see `SettingsModel.changed`.
        didSet {
            guard popUp !== oldValue else { return }
            // However it went (a choice, Escape, the window closing), the list that was open is over.
            oldValue?.end()
            _$observationRegistrar.withMutation(of: self, keyPath: \.popUp) {}
            onPopUp?(popUp != nil)
        }
    }
    /// The window's size as `PopUpLayer` measured it: where an open list may hang.
    var room: CGSize = .zero
    @ObservationIgnored var onPopUp: ((Bool) -> Void)?
    @ObservationIgnored var onClose: (() -> Void)?
    /// Where the words that are not a control stand (`tellsWhere`), from the window's top left; for the tests' budgets
    /// (VoiceOver's tree of a window that is never shown is empty).
    @ObservationIgnored var textFrames: [String: CGRect] = [:]
}

extension View {
    /// Tells the window where these words stand (`SurfaceState.textFrames`): a note or a sentence the tests hold to the
    /// pane's column, as they hold the controls. nil: it does not.
    func tellsWhere(_ words: String?) -> some View { modifier(TextPlace(words: words)) }
}

private struct TextPlace: ViewModifier {
    @Environment(\.surface) private var surface
    var words: String?

    /// With the words: new ones can be as wide as the old ones, and take their place in the list too.
    private struct Place: Equatable {
        var words: String?
        var frame: CGRect
    }

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: Place.self) { [words] in Place(words: words, frame: $0.frame(in: .named(PopUpLayer.space))) } action: { old, new in
                if let gone = old.words, gone != new.words { surface?.textFrames[gone] = nil }
                if let words = new.words { surface?.textFrames[words] = new.frame }
            }
            .onDisappear { if let words { surface?.textFrames[words] = nil } }
    }
}

final class FirstMouseHostingView<Root: View>: NSHostingView<Root> {
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
}
