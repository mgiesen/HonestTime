import Foundation
import Testing
@testable import HonestTime

@MainActor
struct ResetTests {
    private func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!
    }

    @Test func defaultLinkIsAddedOnceAndStaysDeleted() throws {
        let defaults = freshDefaults()
        let store = WorkLinkStore(defaults: defaults)
        let link = try #require(store.links.first)
        #expect(store.links.count == 1)
        #expect(link.address == "https://github.com/mgiesen/HonestTime")

        store.deleteLink(id: link.id)
        #expect(WorkLinkStore(defaults: defaults).links.isEmpty, "deleted default does not come back")
    }

    @Test func resetRestoresTheDefaultLink() {
        let defaults = freshDefaults()
        let store = WorkLinkStore(defaults: defaults)
        store.deleteLink(id: store.links[0].id)
        store.addLink()

        store.reset()
        #expect(store.links.map(\.label) == ["Über"])
        #expect(WorkLinkStore(defaults: defaults).links.count == 1)
    }

    @Test func storesAreEmptyAfterResetAlsoOnDisk() {
        let phasesURL = temporaryFileURL()
        let inactivityURL = temporaryFileURL()
        let heartbeatURL = temporaryFileURL()

        let phases = WorkPhaseStore(fileURL: phasesURL)
        phases.startPhase(at: date(dayOffset: -1, 8))
        let inactivity = InactivityLog(fileURL: inactivityURL)
        inactivity.record(from: date(dayOffset: -1, 9), to: date(dayOffset: -1, 9, 30))
        let heartbeat = Heartbeat(fileURL: heartbeatURL)
        _ = heartbeat.tick(now: date(dayOffset: -1, 10))

        phases.reset()
        inactivity.reset()
        heartbeat.reset()

        #expect(phases.phases.isEmpty && !phases.isRunning)
        #expect(WorkPhaseStore(fileURL: phasesURL).phases.isEmpty)
        #expect(InactivityLog(fileURL: inactivityURL).periods.isEmpty)
        #expect(Heartbeat(fileURL: heartbeatURL).tick(now: Date()) == nil, "no outage after reset")
    }

    @Test func settingsResetRestoresDefaults() {
        let defaults = freshDefaults()
        let settings = AppSettings(defaults: defaults)
        settings.setWeeklyWorkHours(30)
        settings.setMenuBarIcon(.stopwatch)
        settings.setShowsSecondsInMenuBar(true)
        settings.setDetectsInactivity(true)
        settings.setChecksForUpdates(false)
        #expect(!AppSettings(defaults: defaults).checksForUpdates, "switching off is remembered")

        settings.reset()
        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.weeklyWorkHours == 40)
        #expect(reloaded.menuBarIcon == .briefcase)
        #expect(!reloaded.showsSecondsInMenuBar && !reloaded.detectsInactivity)
        #expect(reloaded.checksForUpdates, "hints about new versions are on by default")
    }
}
