import Foundation
import Testing
@testable import HonestTime

@MainActor
struct InactivityLogTests {
    private let phase = WorkPhase(start: date(dayOffset: -1, 8), end: date(dayOffset: -1, 12))
    private let anyTime = DateInterval(start: .distantPast, end: .distantFuture)

    @Test func periodsShorterThanOneBlockAreNotRecorded() {
        let log = InactivityLog(fileURL: temporaryFileURL())
        log.record(from: date(dayOffset: -1, 10), to: date(dayOffset: -1, 10, 4))
        #expect(log.periods.isEmpty)
    }

    @Test func inactivityCountsInFullBlocks() {
        let log = InactivityLog(fileURL: temporaryFileURL())
        log.record(from: date(dayOffset: -1, 9), to: date(dayOffset: -1, 9, 13))
        #expect(log.inactiveDuration(during: phase, at: Date()) == 10 * 60)
    }

    @Test func onlyTheOverlapWithAPhaseCounts() {
        let log = InactivityLog(fileURL: temporaryFileURL())
        log.record(from: date(dayOffset: -1, 11, 58), to: date(dayOffset: -1, 12, 30))
        log.record(from: date(dayOffset: -1, 13), to: date(dayOffset: -1, 13, 20))
        #expect(log.inactiveDuration(during: [phase], in: anyTime, at: Date()) == 0)
    }

    @Test func ongoingInactivityIsCounted() {
        let log = InactivityLog(fileURL: temporaryFileURL())
        let running = WorkPhase(start: date(dayOffset: -1, 8))
        log.setOngoing(since: date(dayOffset: -1, 9))
        #expect(log.inactiveDuration(during: running, at: date(dayOffset: -1, 9, 7)) == 5 * 60)
    }

    @Test func periodsArePersisted() {
        let url = temporaryFileURL()
        InactivityLog(fileURL: url).record(from: date(dayOffset: -1, 9), to: date(dayOffset: -1, 9, 30))
        #expect(InactivityLog(fileURL: url).periods.count == 1)
    }
}
