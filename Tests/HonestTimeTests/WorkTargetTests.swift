import Foundation
import Testing
@testable import HonestTime

struct WorkTargetTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return calendar
    }()

    private func interval(_ component: Calendar.Component, _ year: Int, _ month: Int, _ day: Int) -> DateInterval {
        calendar.interval(of: component, containing: calendar.date(from: DateComponents(year: year, month: month, day: day))!)
    }

    private var target: WorkTarget { WorkTarget(weeklyHours: 40, calendar: calendar) }

    @Test func dailyTargetIsAFifthOfTheWeek() {
        #expect(WorkTarget(weeklyHours: 38.5).dailyDuration == 7.7 * 3600)
    }

    @Test func weekdayWeekendWeekAndMonth() {
        #expect(target.duration(in: interval(.day, 2026, 12, 17)) == 8 * 3600)
        #expect(target.duration(in: interval(.day, 2026, 12, 19)) == 0)
        #expect(target.duration(in: interval(.weekOfYear, 2026, 12, 17)) == 40 * 3600)
        #expect(target.duration(in: interval(.month, 2026, 12, 17)) == 23 * 8 * 3600)
    }

    @Test func progressIsNilWithoutTarget() {
        #expect(target.progress(of: 3600, in: interval(.day, 2026, 12, 19)) == nil)
        #expect(target.progress(of: 4 * 3600, in: interval(.day, 2026, 12, 17)) == 0.5)
    }
}
