import Foundation

enum DurationFormat {
    /// Formats a duration as `HH:MM:SS`; hours may exceed two digits. Used in the app window.
    static func clock(_ interval: TimeInterval) -> String {
        let totalSeconds = Int(max(0, interval))
        return String(format: "%02d:%02d:%02d", totalSeconds / 3600, (totalSeconds % 3600) / 60, totalSeconds % 60)
    }

    /// Formats a duration as `HH:MM`, rounded to the nearest minute. Used in the menu bar (default) and for inactivity in tiles.
    static func compactClock(_ interval: TimeInterval) -> String {
        let totalMinutes = Int((max(0, interval) / 60).rounded())
        return String(format: "%02d:%02d", totalMinutes / 60, totalMinutes % 60)
    }

    /// Share of `part` in `total` as rounded percentage, e.g. `8 %`; `– %` when `total` is zero.
    static func percent(_ part: TimeInterval, of total: TimeInterval) -> String {
        guard total > 0 else { return "– %" }
        return "\(Int((part / total * 100).rounded())) %"
    }

    /// Target achievement, e.g. `87 % von 40:00 Soll`; `Kein Soll` when there is no target.
    static func achievement(_ worked: TimeInterval, of target: TimeInterval) -> String {
        guard target > 0 else { return "Kein Soll" }
        return "\(percent(worked, of: target)) von \(compactClock(target)) Soll"
    }
}
