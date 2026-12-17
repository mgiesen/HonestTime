import AppKit
import UniformTypeIdentifiers

/// Lets the user pick an SVG for the menu bar and activates it.
@MainActor
enum CustomIconPanel {
    static func run(settings: AppSettings) {
        let panel = NSOpenPanel()
        panel.title = "SVG für die Menüleiste wählen"
        panel.allowedContentTypes = [.svg]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try CustomMenuBarIcon.install(from: url)
            settings.customIconDidChange()
            settings.setMenuBarIcon(.custom)
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
