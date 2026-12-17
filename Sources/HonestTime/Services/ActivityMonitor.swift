import CoreGraphics
import Foundation

/// Samples the system's input idle time and records inactivity in the `InactivityLog`.
/// Always active, independent of work phases and settings.
@MainActor
final class ActivityMonitor {
    private let log: InactivityLog

    /// Last observed moment with input. Also covers system sleep: after wake the input timestamp
    /// jumps forward, while this still holds the moment before sleep.
    private var lastObservedInput: Date?

    init(log: InactivityLog) {
        self.log = log
    }

    /// Call periodically (e.g. every second).
    /// - Returns: The moment of the last input before this sample, i.e. the start of the current
    ///   or just ended inactivity.
    func sample(now: Date = Date()) -> Date {
        var latestInput = now.addingTimeInterval(-Self.secondsSinceLastInput())
        let previousInput = lastObservedInput ?? latestInput
        // Ignore sub-second jitter of the idle counter.
        if abs(latestInput.timeIntervalSince(previousInput)) < 1 {
            latestInput = previousInput
        }
        lastObservedInput = latestInput

        if latestInput.timeIntervalSince(previousInput) >= InactivityLog.blockLength {
            log.record(from: previousInput, to: latestInput)
        }
        let isInactive = now.timeIntervalSince(latestInput) >= InactivityLog.blockLength
        log.setOngoing(since: isInactive ? latestInput : nil)

        return previousInput
    }

    /// Seconds since the last keyboard, mouse or trackpad input. Needs no special permission.
    private static func secondsSinceLastInput() -> TimeInterval {
        // `~0` is `kCGAnyInputEventType`.
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput)
    }
}
