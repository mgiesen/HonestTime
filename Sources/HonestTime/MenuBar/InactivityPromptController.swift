import AppKit
import SwiftUI

/// Detects inactivity during a running work phase and asks the user, via a popover at the menu bar item,
/// whether the phase should end retroactively at the moment of the last input.
@MainActor
final class InactivityPromptController {
    /// Inactivity after which an interruption is assumed.
    static let threshold: TimeInterval = 10 * 60

    private let phaseStore: WorkPhaseStore
    private let settings: AppSettings
    private let statusItem: NSStatusItem
    private let popover = NSPopover()

    /// Start of the suspected interruption while the prompt is shown.
    private var pendingInterruptionStart: Date?

    init(phaseStore: WorkPhaseStore, settings: AppSettings, statusItem: NSStatusItem) {
        self.phaseStore = phaseStore
        self.settings = settings
        self.statusItem = statusItem
        popover.behavior = .applicationDefined
    }

    /// Call periodically (e.g. every second).
    /// - Parameter inactiveSince: Last input before the current or just ended inactivity (from `ActivityMonitor`).
    func check(now: Date = Date(), inactiveSince: Date) {
        guard settings.detectsInactivity, phaseStore.isRunning else {
            dismiss()
            return
        }
        guard pendingInterruptionStart == nil else { return }

        if now.timeIntervalSince(inactiveSince) >= Self.threshold {
            showPrompt(interruptionStart: inactiveSince)
        }
    }

    // MARK: - Prompt

    private func showPrompt(interruptionStart: Date) {
        guard let button = statusItem.button else { return }
        pendingInterruptionStart = interruptionStart
        let hostingController = NSHostingController(
            rootView: InactivityPromptView(
                interruptionStart: interruptionStart,
                onConfirmInterruption: { [weak self] in self?.answer(wasInterrupted: true) },
                onRejectInterruption: { [weak self] in self?.answer(wasInterrupted: false) }
            )
        )
        // Without a known content size the popover is placed for a provisional height and ends up far below
        // the menu bar item (measured: 180 pt gap); reporting the SwiftUI size keeps it attached.
        hostingController.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hostingController
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func answer(wasInterrupted: Bool) {
        if wasInterrupted, let start = pendingInterruptionStart {
            phaseStore.endRunningPhase(retroactivelyAt: start)
        }
        dismiss()
    }

    private func dismiss() {
        guard pendingInterruptionStart != nil else { return }
        pendingInterruptionStart = nil
        popover.performClose(nil)
    }
}

private struct InactivityPromptView: View {
    let interruptionStart: Date
    let onConfirmInterruption: () -> Void
    let onRejectInterruption: () -> Void

    private var time: String { interruptionStart.formatted(date: .omitted, time: .shortened) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Arbeitsphase unterbrochen?")
                .font(.headline)
            Text("Seit \(time) Uhr gab es keine Eingabe am Mac. Wurde die Arbeitsphase ab \(time) Uhr unterbrochen?")
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Nein, weiterlaufen", action: onRejectInterruption)
                    .fixedSize()
                Button("Ja, beenden", action: onConfirmInterruption)
                    .keyboardShortcut(.defaultAction)
                    .fixedSize()
            }
        }
        .padding()
        .frame(width: 340)
    }
}
