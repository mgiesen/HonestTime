import Foundation
import Observation

/// A continuous period without keyboard, mouse or trackpad input (including system sleep).
struct InactivityPeriod: Codable, Equatable {
    var start: Date
    var end: Date
}

/// Permanent, non-editable record of all inactivity periods of at least one block length.
/// It is independent of work phases; counting against work time happens on read.
@MainActor
@Observable
final class InactivityLog {
    /// Inactivity is counted in full blocks of this length ("sliding": 13 min inactivity count as 10 min).
    static let blockLength: TimeInterval = 5 * 60

    private(set) var periods: [InactivityPeriod] = []
    /// Start of the inactivity that is still ongoing, once it has reached one block length.
    private(set) var ongoingSince: Date?

    @ObservationIgnored private let file: JSONFile<[InactivityPeriod]>

    nonisolated static let defaultFileURL: URL = AppDirectories.applicationSupport
        .appending(path: "inactivity.json", directoryHint: .notDirectory)

    init(fileURL: URL = InactivityLog.defaultFileURL) {
        file = JSONFile(url: fileURL, category: "InactivityLog")
        periods = file.load() ?? []
    }

    // MARK: - Recording (only via ActivityMonitor)

    func record(from start: Date, to end: Date) {
        guard end.timeIntervalSince(start) >= Self.blockLength else { return }
        periods.append(InactivityPeriod(start: start, end: end))
        file.save(periods)
    }

    func setOngoing(since start: Date?) {
        guard ongoingSince != start else { return }
        ongoingSince = start
    }

    /// Deletes all measured inactivity, including the file. Only used by "delete all data", never selectively.
    func reset() {
        periods = []
        ongoingSince = nil
        file.delete()
    }

    // MARK: - Counting

    /// Counted inactive time within the given phases, limited to `interval`.
    func inactiveDuration(during phases: [WorkPhase], in interval: DateInterval, at now: Date) -> TimeInterval {
        countedPieces(during: phases, in: interval, at: now).reduce(0) { $0 + $1.duration }
    }

    func inactiveDuration(during phase: WorkPhase, at now: Date) -> TimeInterval {
        inactiveDuration(during: [phase], in: DateInterval(start: .distantPast, end: .distantFuture), at: now)
    }

    /// The counted parts of inactivity inside work phases: each overlap of an inactivity period with a phase,
    /// shortened to full blocks and starting at the beginning of the overlap.
    func countedPieces(during phases: [WorkPhase], in interval: DateInterval, at now: Date) -> [DateInterval] {
        var candidates = periods.filter { $0.end > interval.start && $0.start < interval.end }
        if let ongoingSince {
            candidates.append(InactivityPeriod(start: ongoingSince, end: now))
        }

        var pieces: [DateInterval] = []
        for phase in phases {
            let phaseStart = max(phase.start, interval.start)
            let phaseEnd = min(phase.end ?? now, interval.end)
            guard phaseEnd > phaseStart else { continue }

            for period in candidates {
                let overlapStart = max(period.start, phaseStart)
                let overlapEnd = min(period.end, phaseEnd)
                let overlap = overlapEnd.timeIntervalSince(overlapStart)
                guard overlap >= Self.blockLength else { continue }
                let counted = (overlap / Self.blockLength).rounded(.down) * Self.blockLength
                pieces.append(DateInterval(start: overlapStart, duration: counted))
            }
        }
        return pieces
    }
}
