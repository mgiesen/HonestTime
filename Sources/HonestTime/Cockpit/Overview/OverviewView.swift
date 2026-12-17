import SwiftUI

/// Overview: totals for today, this week and this month, followed by the day-by-day inspection
/// (week chart with day navigation, day summary, timeline and editable phase list).
struct OverviewView: View {
    let store: WorkPhaseStore
    let inactivityLog: InactivityLog
    let settings: AppSettings
    let inspector: DayInspectorModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(alignment: .leading, spacing: 16) {
                        PeriodTiles(store: store, target: settings.workTarget, now: context.date)

                        Text(inspector.selectedDay.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.largeTitle.weight(.semibold))
                            .padding(.top, 12)

                        WeekChartCard(store: store, inspector: inspector, target: settings.workTarget, now: context.date)
                        DaySummaryTiles(
                            store: store,
                            inactivityLog: inactivityLog,
                            target: settings.workTarget,
                            day: inspector.selectedDay,
                            now: context.date
                        )
                        DayTimelineCard(store: store, inactivityLog: inactivityLog, day: inspector.selectedDay, now: context.date)
                    }
                }

                PhaseListCard(store: store, inactivityLog: inactivityLog, inspector: inspector)
            }
            .padding(20)
        }
        .navigationTitle("Übersicht")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                WorkPhaseToggleButton(store: store)
            }
        }
    }
}
