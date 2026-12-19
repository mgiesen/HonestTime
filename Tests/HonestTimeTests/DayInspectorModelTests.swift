import Foundation
import Testing
@testable import HonestTime

@MainActor
struct DayInspectorModelTests {
    @Test func selectionOfTodayMovesOnWithTheDay() {
        let model = DayInspectorModel(now: date(dayOffset: -1, 12))
        model.followToday(now: date(12))
        #expect(model.selectedDay == date(0))
        #expect(model.isTodaySelected(now: date(12)))
    }

    @Test func explicitlySelectedPastDayStays() {
        let model = DayInspectorModel(now: date(dayOffset: -1, 12))
        model.select(date(dayOffset: -3, 9), now: date(dayOffset: -1, 12))
        model.followToday(now: date(12))
        #expect(model.selectedDay == date(dayOffset: -3, 0))
    }

    @Test func selectionDoesNotMoveWhilePhasesAreBeingEdited() {
        let model = DayInspectorModel(now: date(dayOffset: -1, 12))
        model.toggleEditingPhases()
        model.followToday(now: date(12))
        #expect(model.selectedDay == date(dayOffset: -1, 0))

        model.toggleEditingPhases()
        model.followToday(now: date(12))
        #expect(model.selectedDay == date(0))
    }

    @Test func selectionMovesOnAgainAfterEditingEnded() {
        let model = DayInspectorModel(now: date(dayOffset: -1, 12))
        model.toggleEditingPhases()
        model.endEditingPhases()
        model.followToday(now: date(12))
        #expect(!model.isEditingPhases)
        #expect(model.selectedDay == date(0))
    }

    @Test func futureDaysCannotBeSelected() {
        let model = DayInspectorModel(now: date(12))
        model.select(date(dayOffset: 1, 9), now: date(12))
        #expect(model.selectedDay == date(0))
    }
}
