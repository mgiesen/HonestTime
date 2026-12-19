import AppKit

/// Owns the menu bar item.
/// The title shows today's total work time. A click opens the menu, an option-click starts or stops a work phase.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let contextMenu = NSMenu()
    private let phaseStore: WorkPhaseStore
    private let linkStore: WorkLinkStore
    private let settings: AppSettings
    private let heartbeat: Heartbeat
    private let updateChecker: UpdateChecker
    private var sleepObservers: [NSObjectProtocol] = []
    private let cockpitWindowController: CockpitWindowController
    private let inactivityPromptController: InactivityPromptController
    private let activityMonitor: ActivityMonitor

    private var refreshTimer: Timer?
    /// Icon choice and SVG revision currently shown, to reload the image only when it changes.
    private var appliedIconSignature: String?

    init(stores: AppStores) {
        self.phaseStore = stores.phases
        self.linkStore = stores.links
        self.settings = stores.settings
        self.heartbeat = stores.heartbeat
        self.updateChecker = stores.updates
        self.activityMonitor = ActivityMonitor(log: stores.inactivity)
        self.cockpitWindowController = CockpitWindowController(stores: stores)
        self.inactivityPromptController = InactivityPromptController(
            phaseStore: stores.phases,
            settings: stores.settings,
            statusItem: statusItem
        )
        super.init()
        configureButton()
        contextMenu.autoenablesItems = false
        contextMenu.delegate = self
        observeSystemSleep()
        startRefreshTimer()
        refresh()
    }

    // MARK: - Setup

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        button.target = self
        button.action = #selector(handleClick(_:))
        // React on mouse down like system menu bar items, so the menu appears without delay.
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
    }

    private func startRefreshTimer() {
        // Runs permanently: the title also has to reset at midnight while no phase is running.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        // `.common` keeps the display updating while the menu is open.
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    private func observeSystemSleep() {
        let center = NSWorkspace.shared.notificationCenter
        sleepObservers = [
            center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.heartbeat.systemWillSleep() }
            },
            center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.heartbeat.systemDidWake() }
            },
        ]
    }

    private func rebuildContextMenu() {
        contextMenu.removeAllItems()

        let resumeItem = makeItem("Arbeitsphase fortsetzen", action: #selector(resumeWorkPhase))
        resumeItem.isEnabled = !phaseStore.isRunning
        contextMenu.addItem(resumeItem)

        let pauseItem = makeItem("Arbeitsphase unterbrechen", action: #selector(pauseWorkPhase))
        pauseItem.isEnabled = phaseStore.isRunning
        contextMenu.addItem(pauseItem)

        contextMenu.addItem(.separator())

        let links = linkStore.links.filter(\.isComplete)
        if !links.isEmpty {
            for link in links {
                let linkItem = makeItem(link.label, action: #selector(openLink(_:)))
                linkItem.representedObject = link.url
                contextMenu.addItem(linkItem)
            }
            contextMenu.addItem(.separator())
        }

        contextMenu.addItem(makeItem("HonestTime öffnen", action: #selector(showCockpit)))
        if case .available(let version) = updateChecker.status {
            contextMenu.addItem(makeItem("Update auf Version \(version) verfügbar …", action: #selector(openReleases)))
        }

        contextMenu.addItem(.separator())
        let quitItem = makeItem("HonestTime beenden", action: #selector(confirmQuit))
        quitItem.keyEquivalent = "q"
        contextMenu.addItem(quitItem)
    }

    private func makeItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    // MARK: - Click handling

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .leftMouseDown && event.modifierFlags.contains(.option) {
            phaseStore.togglePhase()
            refresh()
        } else {
            showContextMenu()
        }
    }

    private func showContextMenu() {
        rebuildContextMenu()
        // Assigning the menu temporarily lets the system position and highlight it natively.
        statusItem.menu = contextMenu
        statusItem.button?.performClick(nil)
    }

    // MARK: - NSMenuDelegate

    func menuDidClose(_ menu: NSMenu) {
        // Detach again so the next click reaches `handleClick(_:)`.
        statusItem.menu = nil
    }

    // MARK: - Actions

    @objc private func resumeWorkPhase() {
        phaseStore.startPhase()
        refresh()
    }

    @objc private func pauseWorkPhase() {
        phaseStore.stopPhase()
        refresh()
    }

    @objc private func openLink(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSWorkspace.shared.open(url)
    }

    /// Quits after confirmation. A running phase is stopped first; otherwise it would stay open
    /// and the time until the next launch would count as work.
    @objc private func confirmQuit() {
        let alert = NSAlert()
        alert.messageText = "HonestTime beenden?"
        alert.informativeText = phaseStore.isRunning
            ? "Die laufende Arbeitsphase wird jetzt beendet. Zeiterfassung und Inaktivitätsmessung ruhen, bis HonestTime wieder gestartet wird."
            : "Zeiterfassung und Inaktivitätsmessung ruhen, bis HonestTime wieder gestartet wird."
        let quitButton = alert.addButton(withTitle: "Beenden")
        quitButton.hasDestructiveAction = true
        let cancelButton = alert.addButton(withTitle: "Abbrechen")
        // Return must not quit by accident: the safe choice is the default button.
        quitButton.keyEquivalent = ""
        cancelButton.keyEquivalent = "\r"

        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        phaseStore.stopPhase()
        NSApp.terminate(nil)
    }

    @objc private func showCockpit() {
        cockpitWindowController.show()
    }

    @objc private func openReleases() {
        NSWorkspace.shared.open(AppInfo.releasesURL)
    }

    // MARK: - Display

    private func updateIcon() {
        let signature = "\(settings.menuBarIcon.rawValue)-\(settings.customIconRevision)"
        guard signature != appliedIconSignature else { return }
        appliedIconSignature = signature
        statusItem.button?.image = Self.image(for: settings.menuBarIcon)
    }

    /// The chosen icon; falls back to the default if the custom SVG is missing or unreadable.
    private static func image(for icon: MenuBarIcon) -> NSImage? {
        if icon == .custom, let customImage = CustomMenuBarIcon.load() {
            return customImage
        }
        let symbolName = icon.systemSymbolName ?? MenuBarIcon.default.systemSymbolName ?? "briefcase"
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "HonestTime")
        image?.isTemplate = true
        return image
    }

    private func refresh() {
        let now = Date()
        // First: after a crash, shutdown or power loss the open phase ends at the last recorded tick.
        if let outageStart = heartbeat.tick(now: now) {
            phaseStore.endRunningPhase(retroactivelyAt: outageStart)
        }
        phaseStore.splitRunningPhaseAtMidnight(now: now)
        let inactiveSince = activityMonitor.sample(now: now)
        inactivityPromptController.check(now: now, inactiveSince: inactiveSince)
        updateIcon()
        let today = Calendar.current.interval(of: .day, containing: now)
        let total = phaseStore.totalDuration(in: today, at: now)
        statusItem.button?.title = " " + (settings.showsSecondsInMenuBar
            ? DurationFormat.clock(total)
            : DurationFormat.compactClock(total))
        updateChecker.checkIfDue(now: now)
    }
}
