import Foundation

/// The app's data stores, created once at launch and shared by the menu bar and the window.
@MainActor
final class AppStores {
    let phases: WorkPhaseStore
    let inactivity: InactivityLog
    let links: WorkLinkStore
    let settings: AppSettings
    let heartbeat: Heartbeat
    let loginItem: LoginItem
    let updates: UpdateChecker

    init(
        phases: WorkPhaseStore = WorkPhaseStore(),
        inactivity: InactivityLog = InactivityLog(),
        links: WorkLinkStore = WorkLinkStore(),
        settings: AppSettings = AppSettings(),
        heartbeat: Heartbeat = Heartbeat(),
        loginItem: LoginItem = LoginItem(),
        updates: UpdateChecker? = nil
    ) {
        self.phases = phases
        self.inactivity = inactivity
        self.links = links
        self.settings = settings
        self.heartbeat = heartbeat
        self.loginItem = loginItem
        self.updates = updates ?? UpdateChecker(isEnabled: { settings.checksForUpdates })
    }
}
