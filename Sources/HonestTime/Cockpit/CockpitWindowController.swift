import AppKit
import SwiftUI

/// Creates the cockpit window on first use and brings it to the front.
@MainActor
final class CockpitWindowController {
    private let stores: AppStores
    private let model = CockpitModel()
    private var window: NSWindow?
    private var dayChangeObserver: NSObjectProtocol?

    init(stores: AppStores) {
        self.stores = stores
        // Posted at midnight, or after wake-up if the day changed during sleep.
        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.model.dayInspector.followToday() }
        }
    }

    func show() {
        model.dayInspector.followToday()
        let window = window ?? makeWindow()
        self.window = window
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        // Since macOS 14 activation is cooperative: `activate()` is only a request the system may decline
        // while another app is active. Ordering the window front explicitly keeps it from opening behind others.
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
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
        // Open on the current Space instead of switching to the one where the window was last shown.
        window.collectionBehavior.insert(.moveToActiveSpace)
        window.setContentSize(NSSize(width: 900, height: 640))
        window.center()
        window.setFrameAutosaveName("Cockpit")
        return window
    }
}
