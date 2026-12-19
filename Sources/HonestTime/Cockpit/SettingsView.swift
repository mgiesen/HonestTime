import AppKit
import SwiftUI

/// User settings: weekly working time, menu bar icon, inactivity detection, work links, update hints and data export.
struct SettingsView: View {
    let stores: AppStores

    private var settings: AppSettings { stores.settings }
    private var linkStore: WorkLinkStore { stores.links }

    private var thresholdMinutes: Int { Int(InactivityPromptController.threshold / 60) }

    private func setStartsAtLogin(_ enabled: Bool) {
        do {
            try stores.loginItem.setEnabled(enabled)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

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
                Toggle(
                    "Beim Anmelden starten",
                    isOn: Binding(get: { stores.loginItem.isEnabled }, set: { setStartsAtLogin($0) })
                )
                if stores.loginItem.requiresApproval {
                    HStack {
                        Label("Muss in den Systemeinstellungen erlaubt werden.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Anmeldeobjekte öffnen …") {
                            stores.loginItem.openSystemSettings()
                        }
                    }
                }
            } header: {
                Text("Start")
            } footer: {
                Text("HonestTime startet automatisch nach dem Anmelden am Mac. Am zuverlässigsten, wenn die App im Programme-Ordner liegt.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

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
                Toggle(
                    "Auf neue Versionen hinweisen",
                    isOn: Binding(get: { settings.checksForUpdates }, set: { settings.setChecksForUpdates($0) })
                )
            } header: {
                Text("Updates")
            } footer: {
                Text("HonestTime fragt beim Start und danach einmal täglich bei GitHub nach der neuesten Version; dabei werden keine Daten übertragen. Ausgeschaltet stellt HonestTime keine Netzwerkverbindung her.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    Button("Alle Daten exportieren …") {
                        DataExportPanel.run(stores: stores)
                    }
                    Spacer()
                    Button("Alle Daten entfernen …", role: .destructive) {
                        DataResetPanel.run(stores: stores)
                    }
                    .foregroundStyle(.red)
                }
            } header: {
                Text("Daten")
            } footer: {
                Text("Export: alle Arbeitsphasen und die gemessene Inaktivität als Excel-Datei (.xlsx). Entfernen: setzt HonestTime vollständig zurück, nach Rückfrage.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Einstellungen")
        // The user may change login items in System Settings meanwhile.
        .onAppear { stores.loginItem.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            stores.loginItem.refresh()
        }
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
        HStack(spacing: 16) {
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
            // Long addresses end with "…" instead of being cut off right at the trash button.
            .lineLimit(1)
            .truncationMode(.tail)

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
