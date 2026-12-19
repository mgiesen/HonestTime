import SwiftUI

/// Root view of the cockpit window: sidebar navigation with one detail view per section.
/// Note: SwiftUI's `@State` is unavailable with the Command Line Tools, so all state lives in observable models.
/// The window-level toolbar item keeps the toolbar present in every section. Without it the bridged toolbar
/// disappears in sections without own items, the title bar changes height and the window buttons jump.
struct CockpitView: View {
    let stores: AppStores
    @Bindable var model: CockpitModel

    var body: some View {
        NavigationSplitView(columnVisibility: $model.columnVisibility) {
            List(CockpitModel.Section.allCases, selection: sidebarSelection) { section in
                Label(section.title, systemImage: section.systemImage)
                    .tag(section)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 280)
        } detail: {
            switch model.selectedSection {
            case .overview:
                OverviewView(
                    store: stores.phases,
                    inactivityLog: stores.inactivity,
                    settings: stores.settings,
                    inspector: model.dayInspector
                )
            case .settings:
                SettingsView(stores: stores)
            case .about:
                AboutView(phaseStore: stores.phases, updates: stores.updates)
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    model.toggleSidebar()
                } label: {
                    Label("Seitenleiste", systemImage: "sidebar.left")
                }
                .help("Seitenleiste ein- oder ausblenden")
            }
        }
        .frame(minWidth: 780, minHeight: 540)
    }

    /// The sidebar list reports `nil` when clicking into empty space; that is ignored.
    private var sidebarSelection: Binding<CockpitModel.Section?> {
        Binding(
            get: { model.selectedSection },
            set: { section in
                if let section {
                    model.selectedSection = section
                }
            }
        )
    }
}
