import Foundation

/// Exports the complete data (work phases, measured inactivity, settings relevant for evaluation)
/// as an Excel workbook for manual analysis.
@MainActor
enum DataExport {
    static func write(stores: AppStores, to url: URL, now: Date = Date()) throws {
        try XLSXWriter.write(spreadsheet(stores: stores, now: now), to: url)
    }

    /// Named after the local date; the ISO 8601 format style alone would use the date in GMT.
    static func suggestedFileName(now: Date = Date(), timeZone: TimeZone = .current) -> String {
        let day = Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day().format(now)
        return "HonestTime-Export-\(day).xlsx"
    }

    static func spreadsheet(stores: AppStores, now: Date) -> Spreadsheet {
        Spreadsheet(sheets: [
            workPhasesSheet(stores: stores, now: now),
            inactivitySheet(log: stores.inactivity),
            infoSheet(settings: stores.settings, now: now),
        ])
    }

    private static func workPhasesSheet(stores: AppStores, now: Date) -> Spreadsheet.Sheet {
        let rows: [[Spreadsheet.Cell]] = stores.phases.phases
            .sorted { $0.start < $1.start }
            .map { phase in
                [
                    .date(phase.start),
                    .time(phase.start),
                    phase.end.map { .time($0) } ?? .text("läuft"),
                    .duration(phase.duration(at: now)),
                    .duration(stores.inactivity.inactiveDuration(during: phase, at: now)),
                ]
            }
        return Spreadsheet.Sheet(
            name: "Arbeitsphasen",
            columns: [
                .init(title: "Datum", width: 16),
                .init(title: "Beginn", width: 12),
                .init(title: "Ende", width: 12),
                .init(title: "Dauer", width: 12),
                .init(title: "Davon inaktiv", width: 18),
            ],
            rows: rows
        )
    }

    private static func inactivitySheet(log: InactivityLog) -> Spreadsheet.Sheet {
        let rows: [[Spreadsheet.Cell]] = log.periods
            .sorted { $0.start < $1.start }
            .map { period in
                [.dateTime(period.start), .dateTime(period.end), .duration(period.end.timeIntervalSince(period.start))]
            }
        return Spreadsheet.Sheet(
            name: "Inaktivität",
            columns: [
                .init(title: "Beginn", width: 22),
                .init(title: "Ende", width: 22),
                .init(title: "Dauer", width: 12),
            ],
            rows: rows
        )
    }

    private static func infoSheet(settings: AppSettings, now: Date) -> Spreadsheet.Sheet {
        let blockMinutes = Int(InactivityLog.blockLength / 60)
        return Spreadsheet.Sheet(
            name: "Info",
            columns: [.init(title: "Angabe", width: 28), .init(title: "Wert", width: 70)],
            rows: [
                [.text("Exportiert am"), .dateTime(now)],
                [.text("Wochenarbeitszeit (h)"), .number(settings.weeklyWorkHours)],
                [.text("Tägliches Soll (Mo–Fr)"), .duration(settings.workTarget.dailyDuration)],
                [.text("Arbeitsphasen"), .text("Eine Zeile je Arbeitsphase. Eine laufende Phase hat als Ende „läuft“, ihre Dauer gilt bis zum Export.")],
                [.text("Davon inaktiv"), .text("Inaktivität innerhalb der Phase, gezählt in vollen \(blockMinutes)-Minuten-Blöcken.")],
                [.text("Inaktivität"), .text("Alle gemessenen Zeiträume ohne Eingabe ab \(blockMinutes) Minuten, auch außerhalb von Arbeitsphasen (ungerundet).")],
            ]
        )
    }
}
