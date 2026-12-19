import Foundation
import Testing
@testable import HonestTime

@MainActor
struct HeartbeatTests {
    private let base = date(dayOffset: -1, 10)

    @Test func firstLaunchHasNoOutage() {
        #expect(Heartbeat(fileURL: temporaryFileURL()).tick(now: base) == nil)
    }

    @Test func regularAndSlightlyDelayedTicksAreNoOutage() {
        let heartbeat = Heartbeat(fileURL: temporaryFileURL())
        _ = heartbeat.tick(now: base)
        #expect(heartbeat.tick(now: base.addingTimeInterval(1)) == nil)
        #expect(heartbeat.tick(now: base.addingTimeInterval(1 + Heartbeat.outageThreshold)) == nil)
    }

    @Test func gapAfterRestartReturnsTheLastTick() {
        let url = temporaryFileURL()
        _ = Heartbeat(fileURL: url).tick(now: base)

        let afterCrash = Heartbeat(fileURL: url)
        #expect(afterCrash.tick(now: base.addingTimeInterval(3600)) == base)
        #expect(afterCrash.tick(now: base.addingTimeInterval(3601)) == nil, "reported only once")
    }

    @Test func sleepWithinTheSameProcessIsNoOutage() {
        let heartbeat = Heartbeat(fileURL: temporaryFileURL())
        _ = heartbeat.tick(now: base)
        heartbeat.systemWillSleep(at: base.addingTimeInterval(1))
        #expect(heartbeat.tick(now: base.addingTimeInterval(3600)) == nil)
    }

    @Test func ticksBetweenSleepAnnouncementAndWakeUpKeepTheSleepMarked() {
        let heartbeat = Heartbeat(fileURL: temporaryFileURL())
        _ = heartbeat.tick(now: base)
        heartbeat.systemWillSleep(at: base.addingTimeInterval(1))
        // The Mac takes a moment to actually sleep; the timer still fires.
        #expect(heartbeat.tick(now: base.addingTimeInterval(2)) == nil)
        // First tick after wake-up, before the wake-up notification arrives.
        #expect(heartbeat.tick(now: base.addingTimeInterval(3600)) == nil)
        heartbeat.systemDidWake()
        #expect(heartbeat.tick(now: base.addingTimeInterval(3601)) == nil)
        #expect(
            heartbeat.tick(now: base.addingTimeInterval(3602 + Heartbeat.outageThreshold)) == base.addingTimeInterval(3601),
            "a later gap without sleep is an outage again"
        )
    }

    @Test func wakeUpNotificationBeforeTheFirstTickIsNoOutage() {
        let heartbeat = Heartbeat(fileURL: temporaryFileURL())
        _ = heartbeat.tick(now: base)
        heartbeat.systemWillSleep(at: base.addingTimeInterval(1))
        heartbeat.systemDidWake()
        #expect(heartbeat.tick(now: base.addingTimeInterval(3600)) == nil)
    }

    @Test func restartAfterSleepIsAnOutage() {
        let url = temporaryFileURL()
        let heartbeat = Heartbeat(fileURL: url)
        _ = heartbeat.tick(now: base)
        heartbeat.systemWillSleep(at: base.addingTimeInterval(1))

        let afterPowerLoss = Heartbeat(fileURL: url)
        #expect(afterPowerLoss.tick(now: base.addingTimeInterval(3600)) == base.addingTimeInterval(1))
    }

    @Test func openPhaseEndsAtLastTickEvenAcrossMidnight() {
        let store = WorkPhaseStore(fileURL: temporaryFileURL())
        let heartbeatURL = temporaryFileURL()
        store.startPhase(at: date(dayOffset: -1, 16))
        _ = Heartbeat(fileURL: heartbeatURL).tick(now: date(dayOffset: -1, 17))

        // Next launch today: the app's tick order is heartbeat first, then the midnight split.
        if let outageStart = Heartbeat(fileURL: heartbeatURL).tick(now: date(9)) {
            store.endRunningPhase(retroactivelyAt: outageStart)
        }
        store.splitRunningPhaseAtMidnight(now: date(9))

        #expect(!store.isRunning)
        #expect(store.phases.count == 1)
        #expect(store.phases[0].end == date(dayOffset: -1, 17))
    }
}
