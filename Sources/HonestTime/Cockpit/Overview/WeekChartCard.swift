import Charts
import SwiftUI

/// Daily totals of the selected day's week. Day navigation sits in the card header; clicking a bar selects that day.
struct WeekChartCard: View {
    let store: WorkPhaseStore
    let inspector: DayInspectorModel
    let target: WorkTarget
    let now: Date

    private var calendar: Calendar { .current }

    var body: some View {
        let week = Calendar.current.interval(of: .weekOfYear, containing: inspector.selectedDay)
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
        let weekNumber = calendar.component(.weekOfYear, from: inspector.selectedDay)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                CardHeading("Kalenderwoche \(weekNumber)")
                Text("Gesamt \(DurationFormat.clock(store.totalDuration(in: week, at: now)))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Spacer()
                DayNavigationControls(inspector: inspector, now: now)
            }

            Chart {
                ForEach(days, id: \.self) { day in
                    let hours = store.totalDuration(in: Calendar.current.interval(of: .day, containing: day), at: now) / 3600
                    let isSelected = calendar.isDate(day, inSameDayAs: inspector.selectedDay)
                    BarMark(
                        x: .value("Tag", day, unit: .day),
                        y: .value("Stunden", hours)
                    )
                    .foregroundStyle(isSelected ? Color.accentColor : Color.accentColor.opacity(0.3))
                    .cornerRadius(6)
                }

                RuleMark(y: .value("Soll", target.dailyDuration / 3600))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .leading) {
                        Text("Soll \(DurationFormat.compactClock(target.dailyDuration))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let hours = value.as(Double.self) {
                            Text("\(Int(hours)) h")
                        }
                    }
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let plotFrame = proxy.plotFrame else { return }
                            let x = location.x - geometry[plotFrame].origin.x
                            if let date: Date = proxy.value(atX: x) {
                                inspector.select(date)
                            }
                        }
                }
            }
            .frame(height: 150)
        }
        .card()
    }
}

/// Previous day, today, next day.
struct DayNavigationControls: View {
    let inspector: DayInspectorModel
    /// Passed in, so that the buttons are re-evaluated when the day changes.
    let now: Date

    var body: some View {
        ControlGroup {
            Button {
                inspector.showPreviousDay()
            } label: {
                Label("Vorheriger Tag", systemImage: "chevron.left")
            }
            .help("Vorheriger Tag")

            Button("Heute") {
                inspector.showToday()
            }
            .help("Zum heutigen Tag")
            .disabled(inspector.isTodaySelected(now: now))

            Button {
                inspector.showNextDay()
            } label: {
                Label("Nächster Tag", systemImage: "chevron.right")
            }
            .help("Nächster Tag")
            .disabled(inspector.isTodaySelected(now: now))
        }
        .labelStyle(.iconOnly)
        .fixedSize()
    }
}
