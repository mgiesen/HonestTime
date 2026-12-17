import Foundation

/// A fresh, empty file URL in a temporary directory for each test.
func temporaryFileURL(_ name: String = "data.json") -> URL {
    FileManager.default.temporaryDirectory
        .appending(path: "HonestTimeTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        .appending(path: name, directoryHint: .notDirectory)
}

/// Local date at `hour:minute` on the day `dayOffset` days from the start of today.
func date(dayOffset: Int = 0, _ hour: Int, _ minute: Int = 0) -> Date {
    let calendar = Calendar.current
    let day = calendar.date(byAdding: .day, value: dayOffset, to: calendar.startOfDay(for: Date()))!
    return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
}
