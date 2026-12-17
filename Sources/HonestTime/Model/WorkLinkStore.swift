import Foundation
import Observation
import OSLog

/// Holds the user's work links and persists them in `UserDefaults`.
@MainActor
@Observable
final class WorkLinkStore {
    private(set) var links: [WorkLink] = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let logger = Logger(subsystem: "HonestTime", category: "WorkLinkStore")
    private static let defaultsKey = "workLinks"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func addLink() {
        links.append(WorkLink())
        save()
    }

    func updateLabel(of id: WorkLink.ID, to label: String) {
        guard let index = links.firstIndex(where: { $0.id == id }) else { return }
        links[index].label = label
        save()
    }

    func updateAddress(of id: WorkLink.ID, to address: String) {
        guard let index = links.firstIndex(where: { $0.id == id }) else { return }
        links[index].address = address
        save()
    }

    func deleteLink(id: WorkLink.ID) {
        links.removeAll { $0.id == id }
        save()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = defaults.data(forKey: Self.defaultsKey) else { return }
        do {
            links = try JSONDecoder().decode([WorkLink].self, from: data)
        } catch {
            logger.error("Failed to load work links: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func save() {
        do {
            defaults.set(try JSONEncoder().encode(links), forKey: Self.defaultsKey)
        } catch {
            logger.error("Failed to save work links: \(error.localizedDescription, privacy: .public)")
        }
    }
}
