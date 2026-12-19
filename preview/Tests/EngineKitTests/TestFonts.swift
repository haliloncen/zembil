// The test run's own fonts. ZEMBIL_TEST_FONTS=<folder> registers every font file in that folder for this process only
// (CTFontManagerRegisterFontsForURL, process scope), before any test asks for a family: CI points it at the
// checksum-pinned Fira Code it downloads (docs/ci.md, "Fira Code"). A font copied into ~/Library/Fonts reaches a process
// only through the user's font daemon (fontd), which a process may not reach or which may not have registered the file
// yet; a font registered for the process itself needs neither. Nothing changes outside this process. Without the
// variable the run sees the fonts installed for the user, as on a developer's Mac.
import CoreText
import Foundation

enum TestFonts {
    static let variable = "ZEMBIL_TEST_FONTS"

    /// The folder the variable names, or nil.
    static var folder: String? {
        guard let value = ProcessInfo.processInfo.environment[variable], !value.isEmpty else { return nil }
        return value
    }

    /// What was registered and what went wrong, once per process; empty when the variable is not set.
    static let registration: Registration = register()

    struct Registration: Sendable {
        var registered: [String] = []
        var failures: [String] = []
    }

    /// Registers the folder's fonts; `offeredHere` asks for this before it opens any family.
    static func register() -> Registration {
        guard let folder else { return Registration() }
        var result = Registration()
        let url = URL(fileURLWithPath: folder, isDirectory: true)
        let files: [URL]
        do {
            files = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
                .filter { ["ttf", "otf", "ttc"].contains($0.pathExtension.lowercased()) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        } catch {
            result.failures.append("\(folder): \(error.localizedDescription)")
            return result
        }
        if files.isEmpty { result.failures.append("\(folder) has no .ttf, .otf or .ttc file") }
        for file in files {
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(file as CFURL, .process, &error) {
                result.registered.append(file.lastPathComponent)
            } else {
                let code = error.map { CFErrorGetCode($0.takeRetainedValue()) } ?? 0
                // Already registered for this process: the font is there, which is what the run needs.
                if code == CTFontManagerError.alreadyRegistered.rawValue {
                    result.registered.append(file.lastPathComponent)
                } else {
                    result.failures.append("\(file.lastPathComponent): CTFontManager error \(code)")
                }
            }
        }
        return result
    }

    /// For a requirement's message: where the run's fonts come from.
    static var note: String {
        guard let folder else {
            return "installed fonts only (\(variable) is not set); CI registers its fonts with \(variable)=<folder>"
        }
        let registration = registration
        return "\(variable)=\(folder): registered \(registration.registered)"
            + (registration.failures.isEmpty ? "" : ", failed \(registration.failures)")
    }
}
