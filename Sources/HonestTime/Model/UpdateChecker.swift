import Foundation
import Observation

/// Knows whether a newer release than the running version exists on GitHub.
/// Checks at launch and then once a day; nothing is downloaded or installed.
/// The user can switch it off; then no request is made, so the app stays completely offline.
@MainActor
@Observable
final class UpdateChecker {
    enum Status: Equatable {
        /// Not checked yet.
        case unknown
        case upToDate
        case available(version: String)
        case failed
    }

    /// Time between two automatic checks.
    static let checkInterval: TimeInterval = 24 * 60 * 60
    /// Time until the next automatic check after a failed one, e.g. without network right after login.
    static let retryInterval: TimeInterval = 60 * 60
    /// Shortest time between two checks at all, so opening the "Über" section repeatedly stays cheap.
    static let minimumInterval: TimeInterval = 60

    private(set) var status: Status = .unknown

    @ObservationIgnored private let isEnabled: () -> Bool
    @ObservationIgnored private let currentVersion: AppVersion?
    /// Tag of the latest release, or `nil` if none has been published.
    @ObservationIgnored private let fetchLatestTag: @Sendable () async throws -> String?
    @ObservationIgnored private var lastAttempt: Date?
    @ObservationIgnored private var lastAttemptFailed = false

    init(
        isEnabled: @escaping () -> Bool,
        currentVersion: AppVersion? = AppInfo.version.flatMap(AppVersion.init),
        fetchLatestTag: @escaping @Sendable () async throws -> String? = GitHubReleases.latestTag
    ) {
        self.isEnabled = isEnabled
        self.currentVersion = currentVersion
        self.fetchLatestTag = fetchLatestTag
    }

    /// Call periodically (e.g. every second); starts a check only when one is due.
    /// - Parameter interval: Overrides the time that must have passed since the last check.
    func checkIfDue(now: Date = Date(), interval: TimeInterval? = nil) {
        guard isEnabled() else {
            forget()
            return
        }
        guard isCheckDue(at: now, interval: interval) else { return }
        // Set before the task runs, so further calls in the meantime do not start a second check.
        lastAttempt = now
        Task { await check(now: now) }
    }

    func isCheckDue(at now: Date, interval: TimeInterval? = nil) -> Bool {
        guard let lastAttempt else { return true }
        let required = interval ?? (lastAttemptFailed ? Self.retryInterval : Self.checkInterval)
        return now.timeIntervalSince(lastAttempt) >= required
    }

    func check(now: Date = Date()) async {
        guard isEnabled() else {
            forget()
            return
        }
        lastAttempt = now
        do {
            let latestTag = try await fetchLatestTag()
            // Switched off while the request was running: its answer is not wanted any more.
            guard isEnabled() else { return }
            lastAttemptFailed = false
            status = Self.status(latestTag: latestTag, currentVersion: currentVersion)
        } catch {
            guard isEnabled() else { return }
            lastAttemptFailed = true
            // An update found earlier is still there when a later check fails.
            if case .available = status { return }
            status = .failed
        }
    }

    /// Switched off: no hint is shown any more, and switching on again checks right away.
    private func forget() {
        lastAttempt = nil
        lastAttemptFailed = false
        if status != .unknown {
            status = .unknown
        }
    }

    static func status(latestTag: String?, currentVersion: AppVersion?) -> Status {
        guard let latestTag else { return .upToDate }
        guard let latest = AppVersion(latestTag), let currentVersion else { return .failed }
        return latest > currentVersion ? .available(version: latest.description) : .upToDate
    }
}
