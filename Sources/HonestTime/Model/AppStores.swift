import Foundation

/// The app's data stores, created once at launch and shared by the menu bar and the window.
@MainActor
final class AppStores {
    let phases: WorkPhaseStore
    let inactivity: InactivityLog
    let links: WorkLinkStore
    let settings: AppSettings
    let heartbeat: Heartbeat

    init(
        phases: WorkPhaseStore = WorkPhaseStore(),
        inactivity: InactivityLog = InactivityLog(),
        links: WorkLinkStore = WorkLinkStore(),
        settings: AppSettings = AppSettings(),
        heartbeat: Heartbeat = Heartbeat()
    ) {
        self.phases = phases
        self.inactivity = inactivity
        self.links = links
        self.settings = settings
        self.heartbeat = heartbeat
    }
}
