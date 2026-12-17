import Charts
import SwiftUI

struct DayTimelineCard: View {
    let store: WorkPhaseStore
    let inactivityLog: InactivityLog
    let day: Date
    let now: Date

    private var calendar: Calendar { .current }

    var body: some View {
        let phases = store.phases(on: day)
        let inactivePieces = inactivityLog.countedPieces(
            during: phases,
            in: Calendar.current.interval(of: .day, containing: day),
            at: now
        )
        VStack(alignment: .leading, spacing: 12) {
            CardHeading("Tagesverlauf")

            if phases.isEmpty {
                Text("Keine Arbeitsphasen an diesem Tag.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                Chart {
                    ForEach(phases) { phase in
                        BarMark(
                            xStart: .value("Beginn", phase.start),
                            xEnd: .value("Ende", phase.end ?? now),
                            y: .value("Tag", "Verlauf")
                        )
                        .foregroundStyle(by: .value("Art", "Arbeitsphase"))
                        .cornerRadius(4)
                    }
                    ForEach(inactivePieces, id: \.start) { piece in
                        BarMark(
                            xStart: .value("Beginn", piece.start),
                            xEnd: .value("Ende", piece.end),
                            y: .value("Tag", "Verlauf")
                        )
                        .foregroundStyle(by: .value("Art", "Inaktiv"))
                        .cornerRadius(4)
                    }
                }
                .chartForegroundStyleScale(["Arbeitsphase": Color.accentColor, "Inaktiv": Color.orange])
                .chartLegend(position: .bottom, alignment: .leading)
                .chartXScale(domain: visibleRange(for: phases))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 8)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.hour().minute())
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 90)
            }
        }
        .card()
    }

    /// Full hours around the day's phases, padded by one hour and clamped to the day.
    private func visibleRange(for phases: [WorkPhase]) -> ClosedRange<Date> {
        let dayInterval = Calendar.current.interval(of: .day, containing: day)
        let firstStart = phases.map(\.start).min() ?? dayInterval.start
        let lastEnd = phases.map { $0.end ?? now }.max() ?? dayInterval.end
        let lower = calendar.dateInterval(of: .hour, for: firstStart.addingTimeInterval(-3600))?.start ?? dayInterval.start
        let upper = calendar.dateInterval(of: .hour, for: lastEnd.addingTimeInterval(3600))?.end ?? dayInterval.end
        return max(lower, dayInterval.start)...min(upper, dayInterval.end)
    }
}
