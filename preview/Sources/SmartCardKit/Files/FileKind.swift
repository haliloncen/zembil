import Darwin
import Foundation
import UniformTypeIdentifiers

/// What the card shows for a target, decided from the file system alone (stat, the type of the name, the first bytes).
enum CardKind: Equatable, Sendable {
    /// Text that fits the editor: our code view.
    case code
    /// Text above `TextFile.editLimit`: a part of it, read-only.
    case bigText
    /// Quick Look: pictures, and whatever else the system can show.
    case image, other
    /// PDFKit (`PDFBody`), AVFoundation (`MediaBody`): their controls work in the card.
    case pdf, media
    /// Rendered by default (a page of ours in `PageBody`, our table), our code view as "Source". Markdown above
    /// `MarkdownPage.limit` is text.
    case markdown, table
    /// HTML: the page itself (`PageBody`), our code view as "Source".
    case page
    case folder
    /// An app or another bundle: shown, never opened.
    case package
    case web
    case missing
    case unreadable

    var isText: Bool { self == .code || hasSource }
    /// Has a rendered view and a source view.
    var hasSource: Bool { self == .markdown || self == .table || self == .page }
}

/// The facts about a target the card's header and the list need.
struct FileFacts: Equatable, Sendable {
    var kind: CardKind
    var size: Int
    var modified: Date?
    var isRecent: Bool

    /// Modified within this many seconds: "Just changed" in the list.
    static let recentSeconds: TimeInterval = 600
    static let pageExtensions: Set<String> = ["html", "htm", "xhtml"]

    static func look(_ url: URL, now: Date = Date()) -> FileFacts {
        if url.scheme == "http" || url.scheme == "https" { return FileFacts(kind: .web, size: 0, modified: nil, isRecent: false) }
        var info = stat()
        guard stat(url.path, &info) == 0 else {
            let kind: CardKind = errno == EACCES || errno == EPERM ? .unreadable : .missing
            return FileFacts(kind: kind, size: 0, modified: nil, isRecent: false)
        }
        let modified = Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec) + TimeInterval(info.st_mtimespec.tv_nsec) / 1e9)
        let recent = now.timeIntervalSince(modified) < recentSeconds && now.timeIntervalSince(modified) > -60
        let size = Int(info.st_size)
        func facts(_ kind: CardKind) -> FileFacts { FileFacts(kind: kind, size: size, modified: modified, isRecent: recent) }
        let type = UTType(filenameExtension: url.pathExtension.lowercased())
        if info.st_mode & S_IFMT == S_IFDIR {
            let package = (try? url.resourceValues(forKeys: [.isPackageKey]))?.isPackage ?? false
            return facts(package || type?.conforms(to: .package) == true ? .package : .folder)
        }
        guard info.st_mode & S_IFMT == S_IFREG else { return facts(.other) }
        guard access(url.path, R_OK) == 0 else { return facts(.unreadable) }
        if let type {
            if type.conforms(to: .pdf) { return facts(.pdf) }
            if type.conforms(to: .image) { return facts(.image) }
            if type.identifier == "net.daringfireball.markdown" || ["md", "markdown", "mdown", "mkd"].contains(url.pathExtension.lowercased()) {
                return facts(size > TextFile.editLimit ? .bigText : size > MarkdownPage.limit ? .code : .markdown)
            }
            if type.conforms(to: .commaSeparatedText) || type.conforms(to: .tabSeparatedText) { return facts(.table) }
        }
        // .ts is also the type of MPEG transport streams: the bytes decide what is text.
        if looksLikeText(url) {
            if pageExtensions.contains(url.pathExtension.lowercased()) { return facts(.page) }
            return facts(size > TextFile.editLimit ? .bigText : .code)
        }
        if let type, type.conforms(to: .audiovisualContent) { return facts(.media) }
        return facts(.other)
    }

    /// No zero byte in the first 8 KB, and those bytes decode (UTF-8, UTF-16 with its mark, or the old Turkish code page).
    static func looksLikeText(_ url: URL) -> Bool {
        guard let handle = FileHandle(forReadingAtPath: url.path) else { return false }
        defer { try? handle.close() }
        let head = (try? handle.read(upToCount: 8192)) ?? Data()
        if head.isEmpty { return true }
        if head.starts(with: [0xFF, 0xFE]) || head.starts(with: [0xFE, 0xFF]) { return true }
        if head.contains(0) { return false }
        // The last character may be cut in two by the 8 KB limit.
        for cut in 0 ..< 4 where head.count > cut {
            if String(validating: head.dropLast(cut), as: UTF8.self) != nil { return true }
        }
        return String(data: head, encoding: .windowsCP1254) != nil && head.filter { $0 < 0x20 && $0 != 9 && $0 != 10 && $0 != 13 && $0 != 27 && $0 != 12 }.isEmpty
    }
}

/// One entry of a folder card.
struct FolderEntry: Equatable, Sendable {
    var name: String
    var isFolder: Bool
    var size: Int
    var modified: Date

    /// The newest `limit` entries, newest first, and how many there are in all. Hidden ones are left out, as in Finder.
    static func list(_ url: URL, limit: Int) -> (entries: [FolderEntry], total: Int)? {
        let keys: [URLResourceKey] = [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey]
        guard let all = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { return nil }
        let entries = all.map { u -> FolderEntry in
            let v = try? u.resourceValues(forKeys: Set(keys))
            return FolderEntry(name: u.lastPathComponent, isFolder: v?.isDirectory ?? false, size: v?.fileSize ?? 0, modified: v?.contentModificationDate ?? .distantPast)
        }
        let newest = entries.sorted { $0.modified != $1.modified ? $0.modified > $1.modified : $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return (Array(newest.prefix(limit)), entries.count)
    }
}
