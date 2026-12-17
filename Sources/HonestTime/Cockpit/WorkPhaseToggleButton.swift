import SwiftUI

/// Starts or stops the work phase. Prominent while no phase is running, as starting is the call to action then.
/// Placed as the last toolbar item of every section, so it always sits at the trailing edge.
struct WorkPhaseToggleButton: View {
    let store: WorkPhaseStore

    var body: some View {
        if store.isRunning {
            Button {
                store.stopPhase()
            } label: {
                Label("Unterbrechen", systemImage: "pause.fill")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.glass)
            .help("Arbeitsphase unterbrechen")
        } else {
            Button {
                store.startPhase()
            } label: {
                Label("Fortsetzen", systemImage: "play.fill")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.glassProminent)
            .help("Arbeitsphase fortsetzen")
        }
    }
}
