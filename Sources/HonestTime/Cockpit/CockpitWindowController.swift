import AppKit
import SwiftUI

/// Creates the cockpit window on first use and brings it to the front.
@MainActor
final class CockpitWindowController {
    private let stores: AppStores
    private let model = CockpitModel()
    private var window: NSWindow?

    init(stores: AppStores) {
        self.stores = stores
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let hostingController = NSHostingController(
            rootView: CockpitView(stores: stores, model: model)
        )
        hostingController.sizingOptions = .minSize
        // Lets SwiftUI `.toolbar` and `.navigationTitle` drive the AppKit window.
        hostingController.sceneBridgingOptions = [.toolbars, .title]

        let window = NSWindow(contentViewController: hostingController)
        // SwiftUI bridges the navigation title only on changes; without an initial title AppKit shows "Untitled".
        window.title = model.selectedSection.title
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 900, height: 640))
        window.center()
        window.setFrameAutosaveName("Cockpit")
        return window
    }
}
