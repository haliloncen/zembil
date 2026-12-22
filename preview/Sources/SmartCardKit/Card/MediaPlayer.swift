import AVFoundation
import ImageIO
import SideChannel

/// What plays a film or a sound: AVFoundation in the app, a fake in tests. Times in seconds.
@MainActor
protocol MediaPlaying: AnyObject {
    /// Where it is, or where the seek on its way will be.
    var time: Double { get }
    var duration: Double { get }
    var isPlaying: Bool { get }
    var isMuted: Bool { get set }
    func play()
    func pause()
    func seek(to time: Double)
    /// `onTick` about every `interval` seconds of playing; nil: none. Nothing else of the player runs on a timer.
    func tick(every interval: Double?)
    var onTick: (() -> Void)? { get set }
    /// Played to its end.
    var onEnd: (() -> Void)? { get set }
    /// Started or stopped by something other than us (the system took the sound output away).
    var onChange: (() -> Void)? { get set }
    /// It cannot go on (a file that turned out broken).
    var onFailure: (() -> Void)? { get set }
    /// Stops for good and lets the observers go.
    func close()
}

/// AVPlayer, in the app's own process: a film plays and its controls answer in a panel that is never active, where
/// Quick Look's, in a process of their own, do not (2026-12-21).
@MainActor
final class SystemMediaPlayer: MediaPlaying {
    let player: AVPlayer
    let duration: Double
    var onTick: (() -> Void)?
    var onEnd: (() -> Void)?
    var onChange: (() -> Void)?
    var onFailure: (() -> Void)?
    private var ticker: Any?
    private var notes: [any NSObjectProtocol] = []
    private var watches: [NSKeyValueObservation] = []
    /// One seek at a time: while dragging, the newest place waits for the picture before it.
    private var seeking: Double?, waiting: Double?

    init(_ file: MediaFile) {
        duration = file.duration
        let item = AVPlayerItem(asset: file.asset)
        player = AVPlayer(playerItem: item)
        player.actionAtItemEnd = .pause
        player.automaticallyWaitsToMinimizeStalling = false
        player.allowsExternalPlayback = false
        let center = NotificationCenter.default
        notes = [
            center.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onEnd?() }
            },
            center.addObserver(forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onFailure?() }
            },
        ]
        // Both report on any thread.
        watches = [
            player.observe(\.rate) { [weak self] _, _ in Task { @MainActor in self?.onChange?() } },
            item.observe(\.status) { [weak self] item, _ in
                guard item.status == .failed else { return }
                Task { @MainActor in self?.onFailure?() }
            },
        ]
    }

    var time: Double {
        if let place = waiting ?? seeking { return place }
        let t = player.currentTime().seconds
        return t.isFinite ? min(duration, max(0, t)) : 0
    }
    var isPlaying: Bool { player.rate != 0 }
    var isMuted: Bool {
        get { player.isMuted }
        set { player.isMuted = newValue }
    }

    func play() { player.play() }
    func pause() { player.pause() }

    func seek(to time: Double) {
        guard seeking == nil else { waiting = time; return }
        seeking = time
        player.seek(to: CMTime(seconds: time, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.seeking = nil
                if let next = self.waiting {
                    self.waiting = nil
                    self.seek(to: next)
                }
            }
        }
    }

    func tick(every interval: Double?) {
        if let ticker { player.removeTimeObserver(ticker) }
        ticker = interval.map { interval in
            player.addPeriodicTimeObserver(forInterval: CMTime(seconds: interval, preferredTimescale: 600), queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onTick?() }
            }
        }
    }

    func close() {
        player.pause()
        tick(every: nil)
        watches.forEach { $0.invalidate() }
        watches = []
        notes.forEach(NotificationCenter.default.removeObserver)
        notes = []
        onTick = nil
        onEnd = nil
        onChange = nil
        onFailure = nil
    }
}

/// A film or a sound as AVFoundation reads it. Everything here runs off the main thread.
struct MediaFile: Sendable {
    let asset: AVURLAsset
    let duration: Double
    /// The picture as it is shown (a phone's upright film too); nil for a sound.
    let size: CGSize?
    let title: String?
    let artwork: CGImage?

    /// Ten years. A header can name a length that no clock can write.
    private static let longest: Double = 315_360_000

    /// Nil for what AVFoundation cannot play (mkv, webm, avi, a broken file): Quick Look shows it then.
    @concurrent
    static func load(_ url: URL) async -> MediaFile? {
        // A file that names others (a reference movie, a playlist) opens none of them, here or on the net.
        let asset = AVURLAsset(url: url, options: [AVURLAssetReferenceRestrictionsKey: AVAssetReferenceRestrictions.forbidAll.rawValue])
        guard let (playable, length, tracks) = try? await asset.load(.isPlayable, .duration, .tracks), playable,
              length.seconds > 0, length.seconds < longest else { return nil }
        var size: CGSize?
        for track in tracks where track.mediaType == .video {
            guard let (natural, transform, decodes) = try? await track.load(.naturalSize, .preferredTransform, .isDecodable), decodes else { continue }
            let shown = CGRect(origin: .zero, size: natural).applying(transform)
            if shown.width >= 1, shown.height >= 1 { size = shown.size; break }
        }
        let hasSound = tracks.contains { $0.mediaType == .audio }
        // A film whose picture cannot be decoded is Quick Look's too, not a black card with a sound.
        guard size != nil || hasSound && !tracks.contains(where: { $0.mediaType == .video }) else { return nil }
        guard size == nil else { return MediaFile(asset: asset, duration: length.seconds, size: size, title: nil, artwork: nil) }
        let facts = await (try? asset.load(.commonMetadata)) ?? []
        let title = try? await AVMetadataItem.metadataItems(from: facts, filteredByIdentifier: .commonIdentifierTitle).first?.load(.stringValue)
        let cover = try? await AVMetadataItem.metadataItems(from: facts, filteredByIdentifier: .commonIdentifierArtwork).first?.load(.dataValue)
        return MediaFile(asset: asset, duration: length.seconds, size: nil, title: title.flatMap(plain), artwork: cover.flatMap(small))
    }

    /// A title comes from the file: plain text, no control or direction characters, not endless.
    static func plain(_ text: String) -> String? {
        let clean = String(SideChannelText.sanitize(text).trimmingCharacters(in: .whitespaces).prefix(200))
        return clean.isEmpty ? nil : clean
    }

    private static func small(_ data: Data) -> CGImage? {
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 256]
        return CGImageSourceCreateWithData(data as CFData, nil).flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, options as CFDictionary) }
    }

    /// The picture at `time`: shown at once while the player gets ready, and in pictures made without a screen.
    @concurrent
    func frame(at time: Double) async -> CGImage? {
        guard size != nil else { return nil }
        let maker = AVAssetImageGenerator(asset: asset)
        maker.appliesPreferredTrackTransform = true
        maker.maximumSize = CGSize(width: 1600, height: 1600)
        maker.requestedTimeToleranceBefore = CMTime(seconds: 0.1, preferredTimescale: 600)
        maker.requestedTimeToleranceAfter = .zero
        let place = CMTime(seconds: max(0, min(time, duration - 0.05)), preferredTimescale: 600)
        if let exact = try? await maker.image(at: place).image { return exact }
        // Some films begin a moment after zero: the nearest picture.
        maker.requestedTimeToleranceBefore = .positiveInfinity
        maker.requestedTimeToleranceAfter = .positiveInfinity
        return try? await maker.image(at: place).image
    }
}
