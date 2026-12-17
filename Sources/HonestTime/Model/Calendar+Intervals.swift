import Foundation

extension Calendar {
    /// The day, week, month … containing `date`. Falls back to an empty interval, which cannot happen for
    /// the components used in this app.
    func interval(of component: Component, containing date: Date) -> DateInterval {
        dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 0)
    }

    /// Midnight at the end of the day containing `date`.
    func nextMidnight(after date: Date) -> Date {
        let startOfDay = startOfDay(for: date)
        return self.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay.addingTimeInterval(86_400)
    }
}
