import AppKit
import SwiftUI

/// "Über" section: app icon, name, version, update status and a link to the source code on GitHub.
struct AboutView: View {
    let phaseStore: WorkPhaseStore
    let updates: UpdateChecker

    /// Champagne gold of the app icon.
    private static let accent = Color(red: 0.85, green: 0.70, blue: 0.42)

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 14) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 148, height: 148)
                        .accessibilityHidden(true)

                    VStack(spacing: 6) {
                        Text(AppInfo.name)
                            .font(.system(size: 34, weight: .semibold))
                        Text(AppInfo.versionText)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        updateStatus
                    }

                    Text(AppInfo.tagline)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Link(destination: AppInfo.repositoryURL) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left.forwardslash.chevron.right")
                            .foregroundStyle(Self.accent)
                        Text(AppInfo.repositoryDisplayName)
                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    .font(.body.weight(.medium))
                    .padding(.horizontal, 6)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .help(AppInfo.repositoryURL.absoluteString)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 48)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Über")
        // The automatic check runs once a day; whoever looks here gets a fresh answer.
        .onAppear { updates.checkIfDue(interval: UpdateChecker.minimumInterval) }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                WorkPhaseToggleButton(store: phaseStore)
            }
        }
    }

    @ViewBuilder private var updateStatus: some View {
        switch updates.status {
        case .unknown:
            EmptyView()
        case .upToDate:
            Text("HonestTime ist aktuell.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .failed:
            Text("Die Suche nach Updates ist gerade nicht möglich.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .available(let version):
            VStack(spacing: 8) {
                Label("Version \(version) ist verfügbar", systemImage: "arrow.down.circle.fill")
                    .font(.callout.weight(.medium))
                Link("Release-Übersicht öffnen", destination: AppInfo.releasesURL)
                    .buttonStyle(.borderedProminent)
                    .help(AppInfo.releasesURL.absoluteString)
            }
            .padding(.top, 8)
        }
    }
}
