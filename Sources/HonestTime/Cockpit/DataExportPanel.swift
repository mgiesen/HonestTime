import AppKit
import UniformTypeIdentifiers

/// Asks for a destination via the save panel, writes the export and reveals it in Finder.
@MainActor
enum DataExportPanel {
    static func run(stores: AppStores) {
        let panel = NSSavePanel()
        panel.title = "Daten exportieren"
        panel.allowedContentTypes = [UTType(filenameExtension: "xlsx") ?? .data]
        panel.nameFieldStringValue = DataExport.suggestedFileName()
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try DataExport.write(stores: stores, to: url)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
