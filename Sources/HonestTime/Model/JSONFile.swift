import Foundation
import OSLog

enum AppDirectories {
    /// `~/Library/Application Support/HonestTime`
    static let applicationSupport: URL = URL.applicationSupportDirectory
        .appending(path: "HonestTime", directoryHint: .isDirectory)
}

/// Reads and writes a `Codable` value as human-readable JSON.
/// An unreadable file is moved aside instead of being overwritten by the next save.
struct JSONFile<Value: Codable> {
    let url: URL
    private let logger: Logger

    init(url: URL, category: String) {
        self.url = url
        self.logger = Logger(subsystem: "HonestTime", category: category)
    }

    func load() -> Value? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(Value.self, from: Data(contentsOf: url))
        } catch {
            logger.error("Failed to load \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
            moveAside()
            return nil
        }
    }

    func save(_ value: Value) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(value).write(to: url, options: .atomic)
        } catch {
            logger.error("Failed to save \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Removes the file; a missing file is fine.
    func delete() {
        try? FileManager.default.removeItem(at: url)
    }

    private func moveAside() {
        let timestamp = Int(Date().timeIntervalSince1970)
        let backupURL = url.deletingPathExtension().appendingPathExtension("unreadable-\(timestamp).json")
        try? FileManager.default.moveItem(at: url, to: backupURL)
    }
}
