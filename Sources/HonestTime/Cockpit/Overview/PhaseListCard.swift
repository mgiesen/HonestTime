import SwiftUI

/// The selected day's work phases. View-only by default; "Bearbeiten" enables editing and deleting.
struct PhaseListCard: View {
    let store: WorkPhaseStore
    let inactivityLog: InactivityLog
    let inspector: DayInspectorModel

    var body: some View {
        let phases = store.phases(on: inspector.selectedDay)
        if !phases.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    CardHeading("Arbeitsphasen")
                    Spacer()
                    if inspector.isEditingPhases {
                        Button("Fertig") {
                            inspector.toggleEditingPhases()
                        }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                    } else {
                        Button("Bearbeiten") {
                            inspector.toggleEditingPhases()
                        }
                        .help("Arbeitsphasen dieses Tages bearbeiten oder löschen")
                    }
                }
                .padding(.bottom, 8)

                ForEach(phases) { phase in
                    if phase.id != phases.first?.id {
                        Divider()
                    }
                    WorkPhaseRow(
                        phase: phase,
                        store: store,
                        inactivityLog: inactivityLog,
                        isEditing: inspector.isEditingPhases,
                        onDelete: {
                            store.deletePhase(id: phase.id)
                            if store.phases(on: inspector.selectedDay).isEmpty {
                                inspector.endEditingPhases()
                            }
                        }
                    )
                    .padding(.vertical, 6)
                }
            }
            .card()
        }
    }
}

struct WorkPhaseRow: View {
    let phase: WorkPhase
    let store: WorkPhaseStore
    let inactivityLog: InactivityLog
    let isEditing: Bool
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Capsule()
                .fill(phase.isRunning ? Color.green : Color.accentColor)
                .frame(width: 4, height: 22)

            if isEditing {
                editableTimes
            } else {
                readOnlyTimes
            }

            Spacer()

            if phase.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    durations(at: context.date)
                }
            } else {
                durations(at: Date())
            }

            if isEditing {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Arbeitsphase löschen")
            }
        }
        .frame(minHeight: 24)
    }

    private var readOnlyTimes: some View {
        HStack(spacing: 6) {
            Text(phase.start.formatted(date: .omitted, time: .shortened))
            Text("–")
                .foregroundStyle(.secondary)
            if let end = phase.end {
                Text(end.formatted(date: .omitted, time: .shortened))
            } else {
                Text("läuft")
                    .foregroundStyle(.green)
            }
        }
        .monospacedDigit()
    }

    private var editableTimes: some View {
        HStack(spacing: 10) {
            DatePicker(
                "Beginn",
                selection: Binding(get: { phase.start }, set: { store.updateStart(of: phase.id, to: $0) }),
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()

            Text("–")
                .foregroundStyle(.secondary)

            if let end = phase.end {
                DatePicker(
                    "Ende",
                    selection: Binding(get: { end }, set: { store.updateEnd(of: phase.id, to: $0) }),
                    displayedComponents: .hourAndMinute
                )
                .labelsHidden()
            } else {
                Text("läuft")
                    .foregroundStyle(.green)
            }
        }
    }

    private func durations(at now: Date) -> some View {
        let inactive = inactivityLog.inactiveDuration(during: phase, at: now)
        return HStack(spacing: 12) {
            if inactive > 0 {
                Label(DurationFormat.clock(inactive), systemImage: "moon.zzz")
                    .foregroundStyle(.orange)
                    .help("Davon inaktiv")
            }
            Text(DurationFormat.clock(phase.duration(at: now)))
        }
        .monospacedDigit()
    }
}
