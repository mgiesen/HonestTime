import Foundation
import Testing
@testable import HonestTime

@MainActor
struct DataExportTests {
    @Test func excelSerialDates() {
        let gmt = TimeZone(identifier: "GMT")!
        #expect(XLSXWriter.serial(Date(timeIntervalSince1970: 0), timeZone: gmt) == 25_569)
        #expect(XLSXWriter.serial(Date(timeIntervalSince1970: 43_200), timeZone: gmt) == 25_569.5)
    }

    @Test func suggestedFileNameUsesTheLocalDate() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = berlin
        // Half past midnight in Berlin is still the day before in GMT.
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 0, minute: 30)))
        #expect(DataExport.suggestedFileName(now: now, timeZone: berlin) == "HonestTime-Export-2026-12-17.xlsx")
    }

    @Test func columnNames() {
        #expect(XLSXWriter.columnName(0) == "A")
        #expect(XLSXWriter.columnName(25) == "Z")
        #expect(XLSXWriter.columnName(26) == "AA")
    }

    @Test func exportContainsAllSheetsAndRows() throws {
        let stores = AppStores(
            phases: WorkPhaseStore(fileURL: temporaryFileURL()),
            inactivity: InactivityLog(fileURL: temporaryFileURL()),
            links: WorkLinkStore(defaults: UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!),
            settings: AppSettings(defaults: UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!),
            heartbeat: Heartbeat(fileURL: temporaryFileURL())
        )
        stores.phases.startPhase(at: date(dayOffset: -1, 8))
        stores.phases.stopPhase(at: date(dayOffset: -1, 12))
        stores.phases.startPhase(at: date(dayOffset: -1, 13))
        stores.inactivity.record(from: date(dayOffset: -1, 9), to: date(dayOffset: -1, 9, 13))

        let exportURL = temporaryFileURL("export.xlsx")
        try FileManager.default.createDirectory(at: exportURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try DataExport.write(stores: stores, to: exportURL, now: date(dayOffset: -1, 14))

        let files = try unzip(exportURL)
        let workbook = try #require(files["xl/workbook.xml"])
        #expect(workbook.contains("Arbeitsphasen") && workbook.contains("Inaktivität") && workbook.contains("Info"))

        let phases = try #require(files["xl/worksheets/sheet1.xml"])
        #expect(phases.components(separatedBy: "<row ").count - 1 == 3, "header + 2 phases")
        #expect(phases.contains("läuft"), "running phase is marked")
        #expect(phases.contains("<v>\(10.0 * 60 / 86_400)</v>"), "10 min counted inactivity in the first phase")

        let inactivity = try #require(files["xl/worksheets/sheet2.xml"])
        #expect(inactivity.components(separatedBy: "<row ").count - 1 == 2, "header + 1 period")
    }

    /// Extracts the archive with the system's `ditto` and returns all XML parts by path.
    private func unzip(_ archive: URL) throws -> [String: String] {
        let target = temporaryFileURL("unzipped")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", archive.path, target.path]
        try process.run()
        process.waitUntilExit()

        // Resolve symlinks on both sides: the temporary directory lives under /var, which is /private/var.
        let root = target.resolvingSymlinksInPath().path
        var files: [String: String] = [:]
        let enumerator = FileManager.default.enumerator(at: target, includingPropertiesForKeys: nil)
        while let url = enumerator?.nextObject() as? URL {
            guard let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
            files[String(url.resolvingSymlinksInPath().path.dropFirst(root.count + 1))] = content
        }
        return files
    }
}
