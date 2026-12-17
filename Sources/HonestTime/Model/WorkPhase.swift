import Foundation

/// A continuous period of work without interruption. An open phase (`end == nil`) is currently running.
struct WorkPhase: Codable, Identifiable, Equatable {
    let id: UUID
    var start: Date
    var end: Date?

    init(id: UUID = UUID(), start: Date, end: Date? = nil) {
        self.id = id
        self.start = start
        self.end = end
    }

    var isRunning: Bool { end == nil }

    func duration(at now: Date) -> TimeInterval {
        max(0, (end ?? now).timeIntervalSince(start))
    }

    /// Duration of the part of this phase that lies within `interval`.
    func duration(within interval: DateInterval, at now: Date) -> TimeInterval {
        let clippedStart = max(start, interval.start)
        let clippedEnd = min(end ?? now, interval.end)
        return max(0, clippedEnd.timeIntervalSince(clippedStart))
    }
}

