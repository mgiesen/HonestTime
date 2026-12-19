import Foundation
import Observation

/// Holds all work phases, persists them as JSON and provides aggregations.
/// Invariant: at most one phase is running at a time.
@MainActor
@Observable
final class WorkPhaseStore {
    private(set) var phases: [WorkPhase] = []

    @ObservationIgnored private let file: JSONFile<[WorkPhase]>

    private var calendar: Calendar { .current }

    nonisolated static let defaultFileURL: URL = AppDirectories.applicationSupport
        .appending(path: "work-phases.json", directoryHint: .notDirectory)

    init(fileURL: URL = WorkPhaseStore.defaultFileURL) {
        file = JSONFile(url: fileURL, category: "WorkPhaseStore")
        phases = file.load() ?? []
    }

    // MARK: - State

    var isRunning: Bool { phases.contains(where: \.isRunning) }

    // MARK: - Start / stop

    func startPhase(at now: Date = Date()) {
        guard !isRunning else { return }
        phases.append(WorkPhase(start: now))
        save()
    }

    func stopPhase(at now: Date = Date()) {
        guard let index = phases.firstIndex(where: \.isRunning) else { return }
        phases[index].end = max(now, phases[index].start)
        save()
    }

    func togglePhase(at now: Date = Date()) {
        if isRunning {
            stopPhase(at: now)
        } else {
            startPhase(at: now)
        }
    }

    /// Ends the running phase at an earlier moment, e.g. at the start of a detected interruption.
    /// Only the running stretch is touched: the running phase plus the phases it was split from at midnight.
    func endRunningPhase(retroactivelyAt date: Date) {
        guard let running = phases.first(where: \.isRunning) else { return }

        var stretchIDs: Set<WorkPhase.ID> = [running.id]
        var stretchStart = running.start
        while let previous = phases.first(where: { $0.end == stretchStart && !stretchIDs.contains($0.id) }) {
            stretchIDs.insert(previous.id)
            stretchStart = previous.start
        }

        phases.removeAll { stretchIDs.contains($0.id) && $0.start >= date }
        for index in phases.indices where stretchIDs.contains(phases[index].id) && (phases[index].end ?? .distantFuture) > date {
            phases[index].end = date
        }
        save()
    }

    /// Splits a running phase at every midnight it has crossed, so that each phase belongs to exactly one day.
    func splitRunningPhaseAtMidnight(now: Date = Date()) {
        guard let index = phases.firstIndex(where: \.isRunning) else { return }
        let startOfToday = calendar.startOfDay(for: now)
        guard phases[index].start < startOfToday else { return }

        var boundary = calendar.nextMidnight(after: phases[index].start)
        phases[index].end = boundary
        while boundary < startOfToday {
            let next = calendar.nextMidnight(after: boundary)
            phases.append(WorkPhase(start: boundary, end: next))
            boundary = next
        }
        phases.append(WorkPhase(start: startOfToday))
        save()
    }

    // MARK: - Editing

    // The time pickers edit the time of day only, so both updates take just the time of day of `date`.
    // They keep three rules: start ≤ end ≤ now, a phase stays within the day it starts on, and an edge is
    // not moved across a neighbouring phase, because overlapping phases would count the same time twice.

    func updateStart(of id: WorkPhase.ID, to date: Date, now: Date = Date()) {
        guard let index = phases.firstIndex(where: { $0.id == id }) else { return }
        let phase = phases[index]
        let previousEnd = phases.filter { $0.id != id }.compactMap(\.end).filter { $0 <= phase.start }.max()
        let start = timeOfDay(of: date, onDayOf: phase.start)
        phases[index].start = min(max(start, previousEnd ?? .distantPast), phase.end ?? now)
        save()
    }

    /// `00:00` means the end of the phase's day. The picker's own date is no help there: it is the date of
    /// the previous end, which already is the following day for a phase that was split at midnight.
    func updateEnd(of id: WorkPhase.ID, to date: Date, now: Date = Date()) {
        guard let index = phases.firstIndex(where: { $0.id == id }), let currentEnd = phases[index].end else { return }
        let phase = phases[index]
        let endOfDay = calendar.nextMidnight(after: phase.start)
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let isMidnight = time.hour == 0 && time.minute == 0
        let startsAtMidnight = phase.start == calendar.startOfDay(for: phase.start)
        let end = isMidnight && !startsAtMidnight ? endOfDay : timeOfDay(of: date, onDayOf: phase.start)
        let nextStart = phases.filter { $0.id != id && $0.start >= currentEnd }.map(\.start).min()
        phases[index].end = max(min(end, endOfDay, nextStart ?? .distantFuture, now), phase.start)
        save()
    }

    private func timeOfDay(of date: Date, onDayOf day: Date) -> Date {
        let time = calendar.dateComponents([.hour, .minute, .second], from: date)
        return calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: time.second ?? 0, of: day) ?? date
    }

    func deletePhase(id: WorkPhase.ID) {
        phases.removeAll { $0.id == id }
        save()
    }

    // MARK: - Aggregation

    func totalDuration(in interval: DateInterval, at now: Date) -> TimeInterval {
        phases.reduce(0) { $0 + $1.duration(within: interval, at: now) }
    }

    func longestPhaseDuration(in interval: DateInterval, at now: Date) -> TimeInterval {
        phases.map { $0.duration(within: interval, at: now) }.max() ?? 0
    }

    /// Phases that started on the given day, in chronological order.
    func phases(on day: Date) -> [WorkPhase] {
        phases
            .filter { calendar.isDate($0.start, inSameDayAs: day) }
            .sorted { $0.start < $1.start }
    }

    // MARK: - Persistence

    /// Deletes all work phases, including the file.
    func reset() {
        phases = []
        file.delete()
    }

    private func save() {
        file.save(phases)
    }
}
