import Foundation

/// Symbol shown in the menu bar next to today's work time.
enum MenuBarIcon: String, CaseIterable, Identifiable {
    case briefcase
    case stopwatch
    /// A user-provided SVG, see `CustomMenuBarIcon`.
    case custom

    static let `default`: MenuBarIcon = .briefcase

    var id: Self { self }

    var title: String {
        switch self {
        case .briefcase: "Aktenkoffer"
        case .stopwatch: "Stoppuhr"
        case .custom: "Eigenes SVG"
        }
    }

    /// SF Symbol for the built-in icons.
    var systemSymbolName: String? {
        switch self {
        case .briefcase: "briefcase"
        case .stopwatch: "stopwatch"
        case .custom: nil
        }
    }
}
