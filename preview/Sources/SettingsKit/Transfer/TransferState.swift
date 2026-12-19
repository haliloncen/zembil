import AppKit
import HotKeyKit
import Observation
import SwiftUI
import UniformTypeIdentifiers

/// What the foot of the surface shows: the quiet row, a file about to be applied, the result with "Geri al", or one
/// sentence. Everything a settings file does to the model goes through here.
@MainActor
@Observable
final class TransferState {
    enum Phase: Equatable {
        case idle
        /// A file was read; nothing has changed yet.
        case preview(SettingsImport, file: String)
        case applied(Applied)
        case message(String, isProblem: Bool)
    }

    /// After "Uygula": how many settings changed, what stayed, and while it may still be taken back, how.
    struct Applied: Equatable {
        var count: Int
        var remarks: [String]
        /// nil when nothing changed, or once it can no longer be taken back.
        var undo: Undo?
        /// What a "Dışa aktar" meanwhile came to (true: written); the card and its "Geri al" stay.
        var exported: Bool?
    }

    /// What "Geri al" puts back: the value before the file, for the settings the file changed, and only while they still
    /// hold what the file wrote. A setting moved by hand since then stays as it is.
    struct Undo: Equatable {
        var before: SettingsSnapshot
        /// The model's values right after "Uygula", for the settings that changed.
        var written: [SettingsChange.Setting: TransferValue]

        func restored(over now: SettingsSnapshot) -> SettingsSnapshot {
            var target = now
            for (setting, wrote) in written {
                guard let old = before.values[setting], let current = now.values[setting] else { continue }
                // Of the three sizes, each on its own.
                if setting == .size, case let .object(w) = wrote, case let .object(o) = old, case var .object(c) = current {
                    for (key, value) in w where c[key] == value { c[key] = o[key] }
                    target.values[setting] = .object(c)
                } else if current == wrote {
                    target.values[setting] = old
                }
            }
            return target
        }
    }

    private(set) var phase = Phase.idle {
        // Told twice, see `SettingsModel.changed`.
        didSet { if phase != oldValue { _$observationRegistrar.withMutation(of: self, keyPath: \.phase) {} } }
    }

    /// A file is being dragged over the surface.
    var isDropTarget = false

    /// A file's changes are shown and wait for Apply or Cancel.
    var isPreview: Bool { if case .preview = phase { true } else { false } }

    /// How long "Geri al" stays, and a plain sentence.
    static let undoSeconds = 20.0, messageSeconds = 6.0

    @ObservationIgnored let model: SettingsModel
    @ObservationIgnored var context: SettingsContext
    /// How changes move on the surface; nil without motion.
    @ObservationIgnored var animation: Animation? = .spring(response: 0.30, dampingFraction: 0.84)
    @ObservationIgnored private var expiry: Task<Void, Never>?

    init(model: SettingsModel, context: SettingsContext) {
        self.model = model
        self.context = context
    }

    private var catalog: TransferCatalog { TransferCatalog(fontFamilies: context.fontFamilies, mascots: context.mascots, sounds: context.sounds.all) }

    // MARK: export

    /// The system's save panel, or the app's version of it.
    func chooseExport() {
        let pick = context.chooseExportFile ?? SystemFilePanels.save
        pick(SettingsTransfer.suggestedName()) { [weak self] url in
            guard let self, let url else { return }
            export(to: url)
        }
    }

    @discardableResult
    func export(to url: URL) -> Bool {
        let written = (try? SettingsTransfer.export(model, appVersion: context.appVersion).write(to: url, options: .atomic)) != nil
        // Saving right after "Uygula" is a backup, not a reason to lose "Geri al": the card stays, with its time.
        if case var .applied(done) = phase, done.undo != nil {
            done.exported = written
            withAnimation(animation) { phase = .applied(done) }
        } else {
            show(.message(written ? SettingsKitStrings.saved : SettingsKitStrings.notWritten, isProblem: !written), for: Self.messageSeconds)
        }
        return written
    }

    // MARK: import

    func chooseImport() {
        let pick = context.chooseImportFile ?? SystemFilePanels.open
        pick { [weak self] url in
            guard let self, let url else { return }
            read(url)
        }
    }

    /// Reads the file and shows what it would change. Nothing changes yet.
    func read(_ url: URL) {
        switch SettingsTransfer.read(url, into: model, catalog: catalog) {
        case let .failure(failure):
            show(.message(failure.message, isProblem: true), for: Self.messageSeconds)
        case let .success(file) where file.changesNothing:
            // Whole sentences one after the other.
            let sentences = [SettingsKitStrings.changesNothing] + file.remarks
            show(.message(sentences.joined(separator: " "), isProblem: false), for: Self.messageSeconds + 2)
        case let .success(file):
            let name = TransferText.clean(url.deletingPathExtension().lastPathComponent, limit: TransferText.nameLimit)
            show(.preview(file, file: name.isEmpty ? TransferText.clean(url.lastPathComponent, limit: TransferText.nameLimit) : name), for: nil)
        }
    }

    func cancel() {
        guard case .preview = phase else { return }
        show(.idle, for: nil)
    }

    /// Everything at once. The global key is taken only if the system gives it to us; otherwise the old one stays.
    func apply() {
        guard case let .preview(file, _) = phase else { return }
        let now = SettingsSnapshot(model)
        // Only what the file changes: whatever was moved since it was read stays.
        var target = now
        for change in file.changes { target.values[change.setting] = file.value(of: change.setting, over: now) }
        var remarks = file.remarks
        if let new = target.values[.hotKey], new != now.values[.hotKey], let combo = SettingsTransfer.combo(new), context.registerHotKey(combo) != nil {
            target.values[.hotKey] = now.values[.hotKey]
            remarks.insert(SettingsKitStrings.keyNotTaken(combo.label, kept: model.hotKey.label), at: 0)
        }
        withAnimation(animation) { SettingsTransfer.write(target, over: now, to: model) }
        // Counted from what the model holds now: a setting already moved to the file's value by hand is no change.
        let after = SettingsSnapshot(model)
        let written = after.values.filter { now.values[$0.key] != $0.value }
        let undo = written.isEmpty ? nil : Undo(before: now, written: written)
        show(.applied(Applied(count: written.count, remarks: remarks, undo: undo)), for: Self.undoSeconds)
    }

    /// Back to the values before the file, for what the file changed and has not been moved since.
    func undo() {
        guard case let .applied(done) = phase, let undo = done.undo else { return }
        let now = SettingsSnapshot(model)
        var target = undo.restored(over: now)
        var problem: String?
        if let old = target.values[.hotKey], old != now.values[.hotKey], let combo = SettingsTransfer.combo(old), context.registerHotKey(combo) != nil {
            target.values[.hotKey] = now.values[.hotKey]
            problem = SettingsKitStrings.keyNotRestored(combo.label, kept: model.hotKey.label)
        }
        let changes = target != now
        withAnimation(animation) { SettingsTransfer.write(target, over: now, to: model) }
        show(.message(problem ?? (changes ? SettingsKitStrings.restored : SettingsKitStrings.nothingChanged), isProblem: problem != nil), for: Self.messageSeconds)
    }

    /// The surface has closed: a file waiting for "Uygula" is let go, as "Vazgeç" would, and a sentence is over. A
    /// "Geri al" keeps its time.
    func surfaceClosed() {
        switch phase {
        case .preview, .message: show(.idle, for: nil)
        case .idle, .applied: break
        }
    }

    /// A file dropped on the surface. Only the first one counts.
    func drop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.canLoadObject(ofClass: URL.self) }) else { return false }
        _ = provider.loadObject(ofClass: URL.self) { [weak self] url, _ in
            guard let url, url.isFileURL else { return }
            Task { @MainActor in self?.read(url) }
        }
        return true
    }

    // MARK: -

    private func show(_ next: Phase, for seconds: Double?) {
        expiry?.cancel()
        expiry = nil
        withAnimation(animation) { phase = next }
        guard let seconds else { return }
        // One wait, not a timer: nothing ticks while the sentence stands.
        expiry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            withAnimation(animation) { phase = .idle }
        }
    }

    /// One line for tests and the control channel; its own words are not UI. l10n-scan: off
    var summary: String {
        switch phase {
        case .idle: "idle"
        case let .preview(file, name):
            "preview \(name): " + file.changes.map { "\($0.title) \($0.from) → \($0.to)" }.joined(separator: "; ")
                + (file.remarks.isEmpty ? "" : " | " + file.remarks.joined(separator: " "))
        case let .applied(done):
            "applied \(done.count)\(done.undo == nil ? "" : " undo")" + (done.exported.map { $0 ? " exported" : " export failed" } ?? "")
                + (done.remarks.isEmpty ? "" : " | " + done.remarks.joined(separator: " "))
        case let .message(text, problem): (problem ? "problem " : "message ") + text
        }
    }
    // l10n-scan: on
}

extension SettingsTransfer {
    /// Writes what differs, in the order of the table, through the model's own setters: the app hears every change as
    /// if a control had made it, applies it with its usual transitions and stores it.
    @MainActor
    static func write(_ target: SettingsSnapshot, over current: SettingsSnapshot, to model: SettingsModel) {
        for field in fields {
            guard let value = target.values[field.setting], value != current.values[field.setting] else { continue }
            field.write(model, value)
        }
    }
}

/// The plain system panels, for hosts that do not bring their own (`SettingsContext.chooseExportFile`).
@MainActor
enum SystemFilePanels {
    static func save(_ name: String, _ done: @escaping @MainActor (URL?) -> Void) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        panel.begin { response in MainActor.assumeIsolated { done(response == .OK ? panel.url : nil) } }
    }

    static func open(_ done: @escaping @MainActor (URL?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.begin { response in MainActor.assumeIsolated { done(response == .OK ? panel.url : nil) } }
    }
}
