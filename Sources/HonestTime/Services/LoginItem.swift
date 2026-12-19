import Observation
import ServiceManagement

/// "Start at login" via `SMAppService.mainApp`. The system is the source of truth: the status is read from it,
/// never stored, so it stays correct when the user changes it in System Settings.
@MainActor
@Observable
final class LoginItem {
    private(set) var status: SMAppService.Status

    init() {
        status = SMAppService.mainApp.status
    }

    var isEnabled: Bool { status == .enabled || status == .requiresApproval }
    /// Registered, but the user still has to allow it in System Settings → Login Items.
    var requiresApproval: Bool { status == .requiresApproval }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ enabled: Bool) throws {
        defer { refresh() }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
