import SwiftUI

struct DaySummaryTiles: View {
    let store: WorkPhaseStore
    let inactivityLog: InactivityLog
    let target: WorkTarget
    let day: Date
    let now: Date

    var body: some View {
        let interval = Calendar.current.interval(of: .day, containing: day)
        let total = store.totalDuration(in: interval, at: now)
        let inactive = inactivityLog.inactiveDuration(during: store.phases(on: day), in: interval, at: now)
        let targetDuration = target.duration(in: interval)
        TileGrid {
            StatTile(
                title: "Gesamt",
                systemImage: "clock",
                value: DurationFormat.clock(total),
                details: [DurationFormat.achievement(total, of: targetDuration)],
                progress: target.progress(of: total, in: interval)
            )
            StatTile(
                title: "Längste Phase",
                systemImage: "timer",
                value: DurationFormat.clock(store.longestPhaseDuration(in: interval, at: now))
            )
            StatTile(title: "Arbeitsphasen", systemImage: "list.bullet", value: "\(store.phases(on: day).count)")
            StatTile(
                title: "Inaktiv",
                systemImage: "moon.zzz",
                value: DurationFormat.percent(inactive, of: total),
                details: [DurationFormat.compactClock(inactive)],
                tint: .orange
            )
        }
    }
}
