import AppKit

/// Deletes all data after confirmation. The safe choice ("Abbrechen") is the default button.
@MainActor
enum DataResetPanel {
    static func run(stores: AppStores) {
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "Alle Daten entfernen?"
        alert.informativeText = "Alle Arbeitsphasen, die gemessene Inaktivität, Arbeitslinks, Einstellungen und ein eigenes Menüleisten-Symbol werden unwiderruflich gelöscht. Tipp: Vorher exportieren."
        let deleteButton = alert.addButton(withTitle: "Alle Daten entfernen")
        deleteButton.hasDestructiveAction = true
        let cancelButton = alert.addButton(withTitle: "Abbrechen")
        deleteButton.keyEquivalent = ""
        cancelButton.keyEquivalent = "\r"

        guard alert.runModal() == .alertFirstButtonReturn else { return }
        stores.phases.reset()
        stores.inactivity.reset()
        stores.heartbeat.reset()
        stores.links.reset()
        CustomMenuBarIcon.delete()
        stores.settings.reset()
    }
}
