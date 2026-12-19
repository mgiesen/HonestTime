import Foundation

/// Persists a timestamp on every app tick to detect outages: crash, forced quit, shutdown, power loss.
/// After an outage the time since the last tick must not count as work, so an open phase is ended there.
@MainActor
final class Heartbeat {
    /// A gap between ticks longer than this counts as outage. Ticks are nominally 1 s apart, but macOS may
    /// delay timers of background apps (App Nap, timer coalescing) by several seconds.
    static let outageThreshold: TimeInterval = 60

    struct State: Codable, Equatable {
        var lastTick: Date
        /// Set when the system goes to sleep; ticks stop then without an outage.
        var isAsleep: Bool
    }

    private(set) var state: State?
    private let file: JSONFile<State>
    /// Sleep only excuses a gap within the same process. A new process after "sleep" means the Mac
    /// restarted or lost power while asleep.
    private var hasTickedInThisProcess = false
    /// From the sleep announcement until the wake-up. Ticks can still arrive after the announcement (the Mac
    /// takes a moment to actually sleep) and before the wake-up notification; they must not unmark the sleep.
    private var isSleepAnnounced = false

    nonisolated static let defaultFileURL: URL = AppDirectories.applicationSupport
        .appending(path: "heartbeat.json", directoryHint: .notDirectory)

    init(fileURL: URL = Heartbeat.defaultFileURL) {
        file = JSONFile(url: fileURL, category: "Heartbeat")
        state = file.load()
    }

    /// Records a tick.
    /// - Returns: The last tick before an outage, or `nil` if there was none.
    func tick(now: Date = Date()) -> Date? {
        let outageStart = detectOutage(now: now)
        hasTickedInThisProcess = true
        record(State(lastTick: now, isAsleep: isSleepAnnounced))
        return outageStart
    }

    func systemWillSleep(at now: Date = Date()) {
        isSleepAnnounced = true
        record(State(lastTick: now, isAsleep: true))
    }

    /// The recorded state stays "asleep" until the next tick, which then sees the gap as sleep.
    func systemDidWake() {
        isSleepAnnounced = false
    }

    /// Forgets the last tick; the next tick starts fresh without outage.
    func reset() {
        state = nil
        file.delete()
    }

    private func detectOutage(now: Date) -> Date? {
        guard let state, now.timeIntervalSince(state.lastTick) > Self.outageThreshold else { return nil }
        if state.isAsleep && hasTickedInThisProcess {
            return nil
        }
        return state.lastTick
    }

    private func record(_ newState: State) {
        state = newState
        file.save(newState)
    }
}
