import Foundation

/// Tells when the file at a path changes, also when a program replaces it (write to a temporary file, then rename:
/// what most editors and Claude Code do). Watches the open file and, when that one is renamed or deleted, the path again.
@MainActor
public final class FileWatcher {
    private let url: URL
    private let onChange: @MainActor () -> Void
    private var source: (any DispatchSourceFileSystemObject)?
    private var pending: DispatchWorkItem?
    private var retries = 0

    public init(url: URL, onChange: @escaping @MainActor () -> Void) {
        self.url = url
        self.onChange = onChange
        arm()
    }

    isolated deinit { source?.cancel(); pending?.cancel() }

    private func arm() {
        source?.cancel()
        source = nil
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else {
            // Gone for the moment, or for good: look again, ever more slowly, for about a minute.
            guard retries < 12 else { return }
            retries += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + min(8, 0.05 * pow(2, Double(retries)))) { [weak self] in
                guard let self, self.source == nil else { return }
                self.arm()
                if self.source != nil { self.fire() }
            }
            return
        }
        retries = 0
        let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .extend, .rename, .delete, .revoke], queue: .main)
        s.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let s = self.source else { return }
                if !s.data.isDisjoint(with: [.rename, .delete, .revoke]) { self.arm() }
                self.fire()
            }
        }
        s.setCancelHandler { Darwin.close(fd) }
        s.resume()
        source = s
    }

    /// A program writes in several steps; tell once, 80 ms after the last one.
    private func fire() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.onChange() } }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }
}
