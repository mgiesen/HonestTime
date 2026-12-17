import SwiftUI

/// User settings: weekly working time, menu bar icon, inactivity detection, work links and data export.
struct SettingsView: View {
    let stores: AppStores

    private var settings: AppSettings { stores.settings }
    private var linkStore: WorkLinkStore { stores.links }

    private var thresholdMinutes: Int { Int(InactivityPromptController.threshold / 60) }

    /// Choosing "Eigenes SVG" without a stored SVG asks for a file first; cancelling keeps the current icon.
    private var iconSelection: Binding<MenuBarIcon> {
        Binding(
            get: { settings.menuBarIcon },
            set: { icon in
                if icon == .custom && !CustomMenuBarIcon.exists() {
                    // Leave the picker's update cycle before running the modal panel.
                    Task { @MainActor in CustomIconPanel.run(settings: settings) }
                } else {
                    settings.setMenuBarIcon(icon)
                }
            }
        )
    }

    var body: some View {
        Form {
            Section {
                Stepper(
                    value: Binding(get: { settings.weeklyWorkHours }, set: { settings.setWeeklyWorkHours($0) }),
                    in: AppSettings.weeklyWorkHoursRange,
                    step: 0.5
                ) {
                    LabeledContent("Wochenarbeitszeit") {
                        Text("\(settings.weeklyWorkHours.formatted(.number.precision(.fractionLength(0...1)))) h")
                            .monospacedDigit()
                    }
                }
            } header: {
                Text("Arbeitszeit")
            } footer: {
                Text("Die tägliche Arbeitszeit ergibt sich aus der Wochenarbeitszeit verteilt auf fünf Arbeitstage. Sie dient als Soll in der Übersicht.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker("Symbol", selection: iconSelection) {
                    ForEach(MenuBarIcon.allCases) { icon in
                        if let symbolName = icon.systemSymbolName {
                            Label(icon.title, systemImage: symbolName).tag(icon)
                        } else {
                            Text(icon.title).tag(icon)
                        }
                    }
                }
                Toggle(
                    "Sekunden anzeigen",
                    isOn: Binding(get: { settings.showsSecondsInMenuBar }, set: { settings.setShowsSecondsInMenuBar($0) })
                )
                if settings.menuBarIcon == .custom {
                    HStack(spacing: 10) {
                        if let image = CustomMenuBarIcon.load() {
                            Image(nsImage: image)
                                .renderingMode(.template)
                                .id(settings.customIconRevision)
                        }
                        Text("Eigenes SVG")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Andere SVG wählen …") {
                            CustomIconPanel.run(settings: settings)
                        }
                    }
                }
            } header: {
                Text("Menüleiste")
            } footer: {
                Text("Ohne Sekunden wird die Zeit in der Menüleiste auf Minuten gerundet. Eigenes SVG: einfarbig schwarz auf transparentem Hintergrund, ideal 18 × 18 Punkte, einfache Pfade. Aktenkoffer oder Stoppuhr wählen, um zum Standard zurückzukehren.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(
                    "Unterbrechungen automatisch erkennen",
                    isOn: Binding(get: { settings.detectsInactivity }, set: { settings.setDetectsInactivity($0) })
                )
            } header: {
                Text("Inaktivität")
            } footer: {
                Text("Gibt es während einer Arbeitsphase \(thresholdMinutes) Minuten lang keine Eingabe am Mac, fragt HonestTime nach, ob die Arbeitsphase ab der letzten Eingabe unterbrochen war.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(linkStore.links) { link in
                    WorkLinkRow(link: link, store: linkStore)
                }
                Button("Link hinzufügen") {
                    linkStore.addLink()
                }
            } header: {
                Text("Arbeitslinks")
            } footer: {
                Text("Links mit Bezeichnung und Adresse erscheinen im Menü der Menüleiste und öffnen sich im Standardbrowser.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button("Alle Daten exportieren …") {
                    DataExportPanel.run(stores: stores)
                }
            } header: {
                Text("Daten")
            } footer: {
                Text("Exportiert alle Arbeitsphasen und die gemessene Inaktivität als Excel-Datei (.xlsx) zur eigenen Auswertung.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Einstellungen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                WorkPhaseToggleButton(store: stores.phases)
            }
        }
    }
}

private struct WorkLinkRow: View {
    let link: WorkLink
    let store: WorkLinkStore

    var body: some View {
        HStack {
            TextField(
                "Bezeichnung",
                text: Binding(get: { link.label }, set: { store.updateLabel(of: link.id, to: $0) }),
                prompt: Text("Bezeichnung, z. B. Intranet")
            )
            .labelsHidden()

            TextField(
                "Adresse",
                text: Binding(get: { link.address }, set: { store.updateAddress(of: link.id, to: $0) }),
                prompt: Text("https://…")
            )
            .labelsHidden()

            Button {
                store.deleteLink(id: link.id)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("Link löschen")
        }
    }
}
