import Foundation
import Observation

/// UI state of the day inspection in the overview: which day is shown and whether its phases are being edited.
@MainActor
@Observable
final class DayInspectorModel {
    /// Start of the selected day. Never in the future.
    private(set) var selectedDay: Date
    /// Work phases are view-only unless editing was switched on explicitly.
    private(set) var isEditingPhases = false

    private var calendar: Calendar { .current }

    init() {
        selectedDay = Calendar.current.startOfDay(for: Date())
    }

    var isTodaySelected: Bool { calendar.isDateInToday(selectedDay) }

    func select(_ date: Date) {
        let day = calendar.startOfDay(for: date)
        guard day <= calendar.startOfDay(for: Date()) else { return }
        if day != selectedDay {
            isEditingPhases = false
        }
        selectedDay = day
    }

    func toggleEditingPhases() {
        isEditingPhases.toggle()
    }

    func showPreviousDay() {
        guard let day = calendar.date(byAdding: .day, value: -1, to: selectedDay) else { return }
        select(day)
    }

    func showNextDay() {
        guard let day = calendar.date(byAdding: .day, value: 1, to: selectedDay) else { return }
        select(day)
    }

    func showToday() {
        select(Date())
    }
}
