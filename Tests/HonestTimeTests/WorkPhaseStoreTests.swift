import Foundation
import Testing
@testable import HonestTime

@MainActor
struct WorkPhaseStoreTests {
    @Test func startAndStopCreateOneClosedPhase() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(dayOffset: -1, 8))
        #expect(store.isRunning)
        store.stopPhase(at: date(dayOffset: -1, 10))
        #expect(!store.isRunning)
        #expect(store.phases.count == 1)
        #expect(store.phases[0].duration(at: Date()) == 2 * 3600)
    }

    @Test func onlyOnePhaseRunsAtATime() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(8))
        store.startPhase(at: date(9))
        #expect(store.phases.count == 1)
    }

    @Test func runningPhaseIsSplitAtEveryMidnight() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(dayOffset: -2, 22))
        store.splitRunningPhaseAtMidnight(now: date(10))

        let phases = store.phases.sorted { $0.start < $1.start }
        #expect(phases.count == 3)
        #expect(phases[0].end == date(dayOffset: -1, 0))
        #expect(phases[1].start == date(dayOffset: -1, 0) && phases[1].end == date(0))
        #expect(phases[2].start == date(0) && phases[2].isRunning)
    }

    @Test func retroactiveEndTouchesOnlyTheRunningStretch() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(dayOffset: -3, 8))
        store.stopPhase(at: date(dayOffset: -3, 9))
        store.startPhase(at: date(dayOffset: -2, 22))
        store.splitRunningPhaseAtMidnight(now: date(10))

        store.endRunningPhase(retroactivelyAt: date(dayOffset: -1, 23, 30))

        let phases = store.phases.sorted { $0.start < $1.start }
        #expect(!store.isRunning)
        #expect(phases.count == 3)
        #expect(phases[0].end == date(dayOffset: -3, 9), "older, unrelated phase is untouched")
        #expect(phases[2].end == date(dayOffset: -1, 23, 30))
    }

    @Test func editingKeepsStartBeforeEnd() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(dayOffset: -1, 8))
        store.stopPhase(at: date(dayOffset: -1, 10))
        let id = store.phases[0].id

        store.updateStart(of: id, to: date(dayOffset: -1, 11))
        #expect(store.phases[0].start == date(dayOffset: -1, 10))

        store.updateEnd(of: id, to: date(dayOffset: -1, 7))
        #expect(store.phases[0].end == store.phases[0].start)
    }

    @Test func phasesArePersistedAndReloaded() {
        let url = temporaryFileURL()
        let store = WorkPhaseStore(fileURL: url)
        store.startPhase(at: date(dayOffset: -1, 8))
        store.stopPhase(at: date(dayOffset: -1, 9))

        let reloaded = WorkPhaseStore(fileURL: url)
        #expect(reloaded.phases == store.phases)
    }

    @Test func unreadableFileIsMovedAsideNotOverwritten() throws {
        let url = temporaryFileURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)

        let store = WorkPhaseStore(fileURL: url)
        #expect(store.phases.isEmpty)
        let backups = try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path)
            .filter { $0.contains("unreadable") }
        #expect(backups.count == 1)
    }

    @Test func totalsAreClippedToTheInterval() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        store.startPhase(at: date(dayOffset: -1, 8))
        store.stopPhase(at: date(dayOffset: -1, 12))
        let interval = DateInterval(start: date(dayOffset: -1, 10), end: date(dayOffset: -1, 11))
        #expect(store.totalDuration(in: interval, at: Date()) == 3600)
    }
}
