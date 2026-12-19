import AppKit

/// Stores and loads the user's own SVG for the menu bar.
/// The file is copied into the app's data folder, so it survives moving or deleting the original.
enum CustomMenuBarIcon {
    enum InstallError: LocalizedError {
        case notSVG
        case unreadable

        var errorDescription: String? {
            switch self {
            case .notSVG: "Bitte eine SVG-Datei wählen."
            case .unreadable: "Die Datei ist kein lesbares SVG-Bild."
            }
        }
    }

    static let defaultFileURL: URL = AppDirectories.applicationSupport
        .appending(path: "menu-bar-icon.svg", directoryHint: .notDirectory)

    /// Height of the icon in the menu bar, in points.
    static let height: CGFloat = 18
    /// Wide SVGs are limited to this width, in points; they then get less high, keeping their aspect ratio.
    static let maximumWidth: CGFloat = 36

    static func exists(at url: URL = defaultFileURL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    /// Validates the SVG and copies it to `destination`, replacing a previous one.
    static func install(from source: URL, to destination: URL = defaultFileURL) throws {
        guard source.pathExtension.lowercased() == "svg" else { throw InstallError.notSVG }
        guard let image = NSImage(contentsOf: source), image.isValid, image.size.width > 0, image.size.height > 0 else {
            throw InstallError.unreadable
        }
        // Read first, then replace atomically: the previous icon survives a failed copy, and choosing the
        // stored file itself does not delete it.
        let data = try Data(contentsOf: source)
        try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: destination, options: .atomic)
    }

    static func delete(at url: URL = defaultFileURL) {
        try? FileManager.default.removeItem(at: url)
    }

    /// The stored SVG scaled to menu bar height as template image, or `nil` if missing or unreadable.
    static func load(from url: URL = defaultFileURL) -> NSImage? {
        guard let image = NSImage(contentsOf: url), image.isValid, image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        let aspectRatio = image.size.width / image.size.height
        let width = min(height * aspectRatio, maximumWidth)
        image.size = NSSize(width: width, height: width / aspectRatio)
        image.isTemplate = true
        return image
    }
}
