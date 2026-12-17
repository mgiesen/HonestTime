import Testing
@testable import HonestTime

struct DurationFormatTests {
    @Test func clockShowsSeconds() {
        #expect(DurationFormat.clock(3 * 3600 + 7 * 60 + 9) == "03:07:09")
        #expect(DurationFormat.clock(184 * 3600) == "184:00:00")
    }

    @Test func compactClockRoundsToMinutes() {
        #expect(DurationFormat.compactClock(2 * 60 + 29) == "00:02")
        #expect(DurationFormat.compactClock(2 * 60 + 30) == "00:03")
    }

    @Test func percentAndAchievement() {
        #expect(DurationFormat.percent(1, of: 0) == "– %")
        #expect(DurationFormat.percent(30, of: 40) == "75 %")
        #expect(DurationFormat.achievement(30 * 3600, of: 40 * 3600) == "75 % von 40:00 Soll")
        #expect(DurationFormat.achievement(3600, of: 0) == "Kein Soll")
    }
}
