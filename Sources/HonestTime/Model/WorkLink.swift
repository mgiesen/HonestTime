import Foundation

/// A user-defined work-related link (e.g. intranet, SAP) shown in the menu bar menu.
struct WorkLink: Codable, Identifiable, Equatable {
    let id: UUID
    var label: String
    var address: String

    init(id: UUID = UUID(), label: String = "", address: String = "") {
        self.id = id
        self.label = label
        self.address = address
    }

    /// The address as URL. `https://` is assumed when no scheme is given.
    var url: URL? {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let withScheme = trimmed.contains("://") ? trimmed : "https://" + trimmed
        return URL(string: withScheme)
    }

    /// Only links with a label and a valid URL appear in the menu.
    var isComplete: Bool {
        !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && url != nil
    }
}
