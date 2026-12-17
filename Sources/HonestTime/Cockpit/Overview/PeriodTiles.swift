import SwiftUI

/// Worked time against the target for today, this week and this month, plus the longest uninterrupted phase.
struct PeriodTiles: View {
    let store: WorkPhaseStore
    let target: WorkTarget
    let now: Date

    var body: some View {
        TileGrid {
            periodTile("Heute", systemImage: "sun.max", component: .day)
            periodTile("Diese Woche", systemImage: "calendar", component: .weekOfYear)
            periodTile("Dieser Monat", systemImage: "calendar.badge.clock", component: .month)
        }
    }

    private func periodTile(_ title: String, systemImage: String, component: Calendar.Component) -> some View {
        let interval = Calendar.current.interval(of: component, containing: now)
        let total = store.totalDuration(in: interval, at: now)
        let targetDuration = target.duration(in: interval)
        let longest = store.longestPhaseDuration(in: interval, at: now)
        return StatTile(
            title: title,
            systemImage: systemImage,
            value: DurationFormat.clock(total),
            details: [
                DurationFormat.achievement(total, of: targetDuration),
                "Längste Arbeitsphase \(DurationFormat.clock(longest))",
            ],
            progress: target.progress(of: total, in: interval)
        )
    }
}

