import Observation
import SwiftUI

/// UI state of the cockpit window.
@MainActor
@Observable
final class CockpitModel {
    enum Section: String, CaseIterable, Identifiable, Hashable {
        case overview
        case settings
        case about

        var id: Self { self }

        var title: String {
            switch self {
            case .overview: "Übersicht"
            case .settings: "Einstellungen"
            case .about: "Über"
            }
        }

        var systemImage: String {
            switch self {
            case .overview: "chart.bar.xaxis"
            case .settings: "gearshape"
            case .about: "info.circle"
            }
        }
    }

    /// Never `nil`: a click into empty sidebar space must not deselect the current section.
    var selectedSection: Section = .overview
    var columnVisibility: NavigationSplitViewVisibility = .all
    let dayInspector = DayInspectorModel()

    func toggleSidebar() {
        withAnimation {
            columnVisibility = columnVisibility == .detailOnly ? .all : .detailOnly
        }
    }
}
