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
    /// Whether the selection was "today" when it was made. It then moves on with the calendar day; the app
    /// runs for days, and the selection would otherwise stay on the day of the launch.
    @ObservationIgnored private var followsToday = true

    private var calendar: Calendar { .current }

    init(now: Date = Date()) {
        selectedDay = Calendar.current.startOfDay(for: now)
    }

    func isTodaySelected(now: Date = Date()) -> Bool {
        calendar.isDate(selectedDay, inSameDayAs: now)
    }

    func select(_ date: Date, now: Date = Date()) {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        guard day <= today else { return }
        if day != selectedDay {
            isEditingPhases = false
        }
        selectedDay = day
        followsToday = day == today
    }

    /// Moves a selection of "today" on to the current day, unless its phases are being edited right now.
    /// Call when the day changes and when the window is shown.
    func followToday(now: Date = Date()) {
        if followsToday && !isEditingPhases {
            select(now, now: now)
        }
    }

    func toggleEditingPhases() {
        isEditingPhases.toggle()
    }

    /// Call when the day's last phase was deleted: the list and its "Fertig" button are gone then, and a
    /// hidden edit mode would keep the selection from following today.
    func endEditingPhases() {
        isEditingPhases = false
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
