import AppKit
import AVFoundation
import UniformTypeIdentifiers

/// A film or a sound in the card, played by the app itself, with a bar that works although Zembil is never active
/// (`MediaBar`). It never starts by itself and never plays on unseen (`stopPlaying`). What AVFoundation cannot play goes
/// back to Quick Look (`onUnplayable`).
@MainActor
final class MediaBody: NSView, CardBody {
    let url: URL
    private(set) var file: MediaFile?
    private(set) var controls: MediaControls?
    let bar = MediaBar()
    private let screen = MediaScreen()
    private let cover = SoundCover()
    private var style: CardStyle
    private var watcher: FileWatcher?
    private var loading: Task<Void, Never>?
    private var pressed = false
    private let clock: MediaClock
    private let makePlayer: @MainActor (MediaFile) -> any MediaPlaying
    /// The file is read, also a newer one: its shape is known.
    var onLoaded: (() -> Void)?
    var onUnplayable: (() -> Void)?

    init(url: URL, style: CardStyle, clock: MediaClock = .system, makePlayer: @escaping @MainActor (MediaFile) -> any MediaPlaying = { SystemMediaPlayer($0) }) {
        self.url = url
        self.style = style
        self.clock = clock
        self.makePlayer = makePlayer
        super.init(frame: .zero)
        wantsLayer = true
        for v in [screen, cover, bar] as [NSView] { addSubview(v) }
        cover.isHidden = !isSound
        cover.show(title: title, artwork: nil)
        bar.play.action = { [weak self] in self?.controls?.toggle() }
        bar.mute.action = { [weak self] in self?.controls?.toggleMute() }
        bar.track.onStep = { [weak self] in self?.controls?.step($0) }
        bar.track.onScrub = { [weak self] phase, fraction in
            guard let controls = self?.controls else { return }
            if phase == .began { controls.beginScrub() }
            controls.scrub(to: fraction)
            if phase == .ended { controls.endScrub() }
        }
        load()
        watcher = FileWatcher(url: url) { [weak self] in self?.load() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    // MARK: the file

    /// By the file's name until it is read.
    private var isSound: Bool {
        file.map { $0.size == nil } ?? (UTType(filenameExtension: url.pathExtension)?.conforms(to: .audio) == true)
    }
    private var title: String {
        let name = url.deletingPathExtension().lastPathComponent
        return file?.title ?? MediaFile.plain(name) ?? name
    }

    private func load() {
        loading?.cancel()
        loading = Task { [weak self, url] in
            let file = await MediaFile.load(url)
            guard !Task.isCancelled else { return }
            self?.take(file)
        }
    }

    /// The first time, or a newer file under the same name: it stays where it was if the place still exists, and plays on
    /// only if it was playing.
    private func take(_ new: MediaFile?) {
        guard let new else {
            // Deleted under the card: what is open still plays.
            if controls != nil, !FileManager.default.fileExists(atPath: url.path) { return }
            onUnplayable?()
            return
        }
        let old = controls
        let place = old.map(\.time).flatMap { $0 < new.duration ? $0 : nil } ?? 0
        let plays = old?.isPlaying ?? false
        old?.close()
        file = new
        let player = makePlayer(new)
        player.isMuted = old?.isMuted ?? false
        player.onFailure = { [weak self] in self?.onUnplayable?() }
        if place > 0 { player.seek(to: place) }
        let controls = MediaControls(player: player, fades: new.size != nil, clock: clock)
        controls.onChange = { [weak self] in self?.show() }
        controls.onBar = { [weak self] in self?.bar.setShown($0) }
        self.controls = controls
        bar.setShown(true)
        screen.show(new, player: (player as? SystemMediaPlayer)?.player, at: place)
        cover.isHidden = new.size != nil
        cover.show(title: title, artwork: new.artwork)
        if plays { controls.play() }
        show()
        onLoaded?()
    }

    private func show() {
        guard let controls else { return }
        bar.show(controls)
        screen.keepStill(at: controls.time)
    }

    /// The body's height at this width: the film's own shape, a low strip for a sound.
    func wantedHeight(width: CGFloat) -> CGFloat {
        if isSound { return SoundCover.height + MediaBar.height + 10 }
        guard let size = file?.size else { return width * 9 / 16 }
        return width * size.height / size.width
    }

    // MARK: CardBody

    func apply(_ style: CardStyle) {
        self.style = style
        bar.apply(style, still: screen.isStill)
        cover.apply(style)
    }

    func showStill(_ on: Bool) {
        screen.isStill = on
        bar.apply(style, still: on)
        if let controls { screen.keepStill(at: controls.time) }
    }

    var opensLater: Bool { true }
    var keysHint: String? { Strings.spacePlaysEscCloses }

    func take(key event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .shift, .option, .control]).isEmpty else { return false }
        // Held, a key that turns something over does it once; the arrows go on.
        switch event.keyCode {
        case 49: if !event.isARepeat { controls?.toggle() }
        case 123: controls?.step(-MediaControls.step)
        case 124: controls?.step(MediaControls.step)
        default:
            guard SmartCardPresenter.isKey(event, "m", code: 46, []) else { return false }
            if !event.isARepeat { controls?.toggleMute() }
        }
        return true
    }

    func pointerMoved() { controls?.stir() }
    func stopPlaying() { controls?.stop() }

    /// The player and its layer go with this view, once the card has faded.
    func close() {
        loading?.cancel()
        loading = nil
        watcher = nil
        controls?.close()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stopPlaying() }
    }

    // MARK: the pointer

    /// A click on the picture plays or pauses.
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let hit = super.hitTest(point) else { return nil }
        return hit === bar || hit.isDescendant(of: bar) ? hit : self
    }
    override func mouseDown(with _: NSEvent) { pressed = true }
    override func mouseUp(with event: NSEvent) {
        guard pressed else { return }
        pressed = false
        if bounds.contains(convert(event.locationInWindow, from: nil)) { controls?.toggle() }
    }

    override func layout() {
        super.layout()
        screen.frame = bounds
        cover.frame = CGRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - MediaBar.height - 10))
        bar.frame = CGRect(x: 10, y: bounds.height - 10 - MediaBar.height, width: max(0, bounds.width - 20), height: MediaBar.height)
    }
}

/// The film's picture: the player's layer over a still one, which shows the first picture at once and stands in where
/// nothing reaches the screen (a player's layer draws nothing in a picture made without one).
@MainActor
private final class MediaScreen: NSView {
    private let still = CALayer(), film = AVPlayerLayer()
    private var file: MediaFile?
    private var drawing: Task<Void, Never>?
    private var drawn: Double?
    private var readiness: NSKeyValueObservation?
    var isStill = false { didSet { settle() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for l in [still, film] {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "contents": NSNull(), "hidden": NSNull()]
            layer?.addSublayer(l)
        }
        still.contentsGravity = .resizeAspect
        film.videoGravity = .resizeAspect
        readiness = film.observe(\.isReadyForDisplay) { [weak self] _, _ in Task { @MainActor in self?.settle() } }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    isolated deinit { drawing?.cancel() }

    func show(_ file: MediaFile, player: AVPlayer?, at time: Double) {
        self.file = file
        film.player = file.size == nil ? nil : player
        drawing?.cancel()
        drawing = nil
        drawn = nil
        draw(time)
        settle()
    }

    /// Without a screen the still picture follows the time.
    func keepStill(at time: Double) {
        if isStill, drawing == nil, abs((drawn ?? -1) - time) > 0.05 { draw(time) }
    }

    private func draw(_ time: Double) {
        guard let file, file.size != nil else { return }
        drawing = Task { [weak self] in
            let image = await file.frame(at: time)
            guard !Task.isCancelled, let self else { return }
            drawing = nil
            drawn = time
            if let image { still.contents = image }
        }
    }

    private func settle() {
        still.isHidden = film.isReadyForDisplay && !isStill
        film.isHidden = isStill
    }

    override func layout() {
        super.layout()
        still.frame = bounds
        film.frame = bounds
    }
}

/// A sound's artwork, or a note where it has none, and its title.
@MainActor
private final class SoundCover: NSView {
    static let height: CGFloat = 98
    private static let tile: CGFloat = 72
    private let art = NSImageView()
    private let title = NSTextField(labelWithString: "")
    private var artwork: CGImage?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        art.wantsLayer = true
        art.layer?.cornerRadius = 12
        art.layer?.cornerCurve = .continuous
        art.layer?.masksToBounds = true
        art.setAccessibilityElement(false)
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.lineBreakMode = .byTruncatingTail
        title.maximumNumberOfLines = 2
        title.cell?.wraps = true
        title.cell?.truncatesLastVisibleLine = true
        addSubview(art)
        addSubview(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func show(title text: String, artwork: CGImage?) {
        title.stringValue = text
        self.artwork = artwork
        needsLayout = true
    }

    func apply(_ style: CardStyle) {
        title.textColor = style.label
        art.layer?.backgroundColor = style.fill.cgColor
        note = NSImage(systemSymbolName: "music.note", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 28, weight: .medium))?.tinted(style.mint)
        needsLayout = true
    }
    private var note: NSImage?

    override func layout() {
        super.layout()
        art.image = artwork.map { NSImage(cgImage: $0, size: .zero) } ?? note
        art.imageScaling = artwork == nil ? .scaleNone : .scaleProportionallyUpOrDown
        let y = (bounds.height - Self.tile) / 2 + 4
        art.frame = CGRect(x: 14, y: y, width: Self.tile, height: Self.tile)
        let x = art.frame.maxX + 14, w = max(0, bounds.width - x - 16)
        let h = min(Self.tile, ceil(title.sizeThatFits(NSSize(width: w, height: Self.tile)).height))
        title.frame = CGRect(x: x, y: y + (Self.tile - h) / 2, width: w, height: h)
    }
}
