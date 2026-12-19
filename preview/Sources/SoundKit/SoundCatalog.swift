import Foundation

/// The sounds one can choose from, by name: the Mac's own (/System/Library/Sounds) and the user's (~/Library/Sounds and
/// /Library/Sounds), as `NSSound(named:)` finds them. Nothing is copied or read beyond the folders' listings.
public struct SoundCatalog: Equatable, Sendable {
    /// macOS's sounds, sorted.
    public var system: [String]
    /// The user's own, sorted; a name that is also a system sound is listed here only (`NSSound(named:)` looks in the
    /// user's folders first, so that is the one that plays).
    public var user: [String]

    public init(system: [String], user: [String]) {
        self.system = system
        self.user = user
    }

    public static let empty = SoundCatalog(system: [], user: [])

    /// A name longer than this is no file name a Mac gives a sound; it is skipped (and refused from a settings file).
    public static let longestName = 100

    /// Kinds of file `NSSound` plays.
    static let extensions: Set<String> = ["aiff", "aif", "aifc", "wav", "caf", "mp3", "m4a", "snd", "au"]

    // Folders of the system. l10n-scan: off
    public static let systemFolders = [URL(fileURLWithPath: "/System/Library/Sounds", isDirectory: true)]
    public static var userFolders: [URL] {
        [FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Sounds", isDirectory: true),
         URL(fileURLWithPath: "/Library/Sounds", isDirectory: true)]
    }
    // l10n-scan: on

    /// Lists the folders (names only; a file's kind is asked, its content never read). Folders that do not exist count as
    /// empty.
    public static func scan(system systemFolders: [URL] = Self.systemFolders, user userFolders: [URL] = Self.userFolders) -> SoundCatalog {
        let user = names(in: userFolders)
        let system = names(in: systemFolders).subtracting(user)
        return SoundCatalog(system: sorted(system), user: sorted(user))
    }

    private static func names(in folders: [URL]) -> Set<String> {
        var out = Set<String>()
        for folder in folders {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
            for file in files where extensions.contains(file.pathExtension.lowercased()) {
                // A file, or a link to one: a folder named like a sound, or a link to nothing, plays nothing.
                var isFolder: ObjCBool = false
                guard FileManager.default.fileExists(atPath: file.path, isDirectory: &isFolder), !isFolder.boolValue else { continue }
                let name = file.deletingPathExtension().lastPathComponent
                // A name with control characters or a page of text is no sound anyone chose.
                guard !name.isEmpty, name.count <= longestName, !name.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else { continue }
                out.insert(name)
            }
        }
        return out
    }

    private static func sorted(_ names: Set<String>) -> [String] {
        names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    public var all: [String] { user + system }

    public func contains(_ name: String) -> Bool { user.contains(name) || system.contains(name) }

    /// Which group a name is in; nil when this Mac does not have it.
    public func group(of name: String) -> Group? {
        if user.contains(name) { return .user }
        if system.contains(name) { return .system }
        return nil
    }

    public enum Group: Sendable { case system, user }
}
