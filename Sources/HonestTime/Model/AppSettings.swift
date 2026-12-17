import Foundation
import Observation

/// Simple user preferences, persisted in `UserDefaults`.
@MainActor
@Observable
final class AppSettings {
    static let weeklyWorkHoursRange: ClosedRange<Double> = 1...80
    private static let defaultWeeklyWorkHours = 40.0

    /// When enabled, a running work phase is checked for inactivity (see `InactivityPromptController`).
    private(set) var detectsInactivity: Bool
    /// Contractual weekly working time in hours; the daily target is derived from it (see `WorkTarget`).
    private(set) var weeklyWorkHours: Double
    private(set) var menuBarIcon: MenuBarIcon
    /// Menu bar time as `HH:MM:SS` instead of `HH:MM`.
    private(set) var showsSecondsInMenuBar: Bool
    /// Incremented whenever the custom SVG is replaced, so views and the menu bar reload it. Not persisted.
    private(set) var customIconRevision = 0

    @ObservationIgnored private let defaults: UserDefaults
    private static let detectsInactivityKey = "detectsInactivity"
    private static let weeklyWorkHoursKey = "weeklyWorkHours"
    private static let menuBarIconKey = "menuBarIcon"
    private static let showsSecondsInMenuBarKey = "showsSecondsInMenuBar"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        detectsInactivity = defaults.bool(forKey: Self.detectsInactivityKey)
        weeklyWorkHours = defaults.object(forKey: Self.weeklyWorkHoursKey) as? Double ?? Self.defaultWeeklyWorkHours
        menuBarIcon = defaults.string(forKey: Self.menuBarIconKey).flatMap(MenuBarIcon.init(rawValue:)) ?? .default
        showsSecondsInMenuBar = defaults.bool(forKey: Self.showsSecondsInMenuBarKey)
    }

    var workTarget: WorkTarget {
        WorkTarget(weeklyHours: weeklyWorkHours)
    }

    func setDetectsInactivity(_ value: Bool) {
        detectsInactivity = value
        defaults.set(value, forKey: Self.detectsInactivityKey)
    }

    func setMenuBarIcon(_ icon: MenuBarIcon) {
        menuBarIcon = icon
        defaults.set(icon.rawValue, forKey: Self.menuBarIconKey)
    }

    func setShowsSecondsInMenuBar(_ value: Bool) {
        showsSecondsInMenuBar = value
        defaults.set(value, forKey: Self.showsSecondsInMenuBarKey)
    }

    func customIconDidChange() {
        customIconRevision += 1
    }

    func setWeeklyWorkHours(_ value: Double) {
        let clamped = min(max(value, Self.weeklyWorkHoursRange.lowerBound), Self.weeklyWorkHoursRange.upperBound)
        weeklyWorkHours = clamped
        defaults.set(clamped, forKey: Self.weeklyWorkHoursKey)
    }
}
