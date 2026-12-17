import Foundation

/// Target working time derived from the weekly working hours.
/// The week has five workdays; weekend days (per the user's locale) have no target. Public holidays are not considered.
struct WorkTarget {
    static let workdaysPerWeek = 5.0

    let weeklyHours: Double
    var calendar: Calendar = .current

    /// Target for one workday.
    var dailyDuration: TimeInterval {
        weeklyHours * 3600 / Self.workdaysPerWeek
    }

    /// Share of the target reached (1 = 100 %), or `nil` if the interval has no target (e.g. weekend).
    func progress(of worked: TimeInterval, in interval: DateInterval) -> Double? {
        let target = duration(in: interval)
        return target > 0 ? worked / target : nil
    }

    /// Target for all workdays that start within `interval`.
    func duration(in interval: DateInterval) -> TimeInterval {
        var total: TimeInterval = 0
        var day = calendar.startOfDay(for: interval.start)
        while day < interval.end {
            if day >= interval.start && !calendar.isDateInWeekend(day) {
                total += dailyDuration
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return total
    }
}
