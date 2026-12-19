import Foundation

/// A version made of dot-separated numbers, e.g. `0.1.0`. Release tags may carry a leading `v`.
struct AppVersion: Comparable, CustomStringConvertible {
    /// Without trailing zeros, so `1.0` equals `1.0.0`.
    private let components: [Int]
    /// The version as written, without the leading `v`.
    let description: String

    /// `nil` for anything but dot-separated numbers, e.g. `nightly` or `1.0-beta`.
    init?(_ string: String) {
        var text = Substring(string.trimmingCharacters(in: .whitespacesAndNewlines))
        if text.first == "v" || text.first == "V" {
            text = text.dropFirst()
        }
        var numbers: [Int] = []
        for part in text.split(separator: ".", omittingEmptySubsequences: false) {
            guard !part.isEmpty, part.utf8.allSatisfy({ (48...57).contains($0) }), let number = Int(part) else { return nil }
            numbers.append(number)
        }
        while numbers.count > 1, numbers.last == 0 {
            numbers.removeLast()
        }
        components = numbers
        description = String(text)
    }

    static func == (lhs: AppVersion, rhs: AppVersion) -> Bool {
        lhs.components == rhs.components
    }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        lhs.components.lexicographicallyPrecedes(rhs.components)
    }
}
