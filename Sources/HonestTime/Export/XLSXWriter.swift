import Foundation

/// A minimal spreadsheet description that `XLSXWriter` turns into an Excel file.
struct Spreadsheet {
    struct Column {
        let title: String
        let width: Double
    }

    enum Cell {
        case empty
        case text(String)
        case number(Double)
        /// Calendar date, formatted `dd.mm.yyyy`.
        case date(Date)
        /// Time of day, formatted `hh:mm:ss`.
        case time(Date)
        /// Date and time, formatted `dd.mm.yyyy hh:mm:ss`.
        case dateTime(Date)
        /// Duration, formatted `[h]:mm:ss`, so sums above 24 h stay correct in Excel.
        case duration(TimeInterval)
    }

    struct Sheet {
        let name: String
        let columns: [Column]
        let rows: [[Cell]]
    }

    let sheets: [Sheet]
}

/// Writes a `Spreadsheet` as Office Open XML (`.xlsx`) without third-party dependencies.
/// Dates and times are written as real Excel serial numbers in local time, so they can be used in formulas.
enum XLSXWriter {
    enum WriteError: LocalizedError {
        case zipFailed(status: Int32)

        var errorDescription: String? {
            switch self {
            case .zipFailed(let status): "Die Excel-Datei konnte nicht erstellt werden (ditto, Status \(status))."
            }
        }
    }

    static func write(_ spreadsheet: Spreadsheet, to url: URL, timeZone: TimeZone = .current) throws {
        let fileManager = FileManager.default
        let workDirectory = fileManager.temporaryDirectory
            .appending(path: "HonestTime-xlsx-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? fileManager.removeItem(at: workDirectory) }

        for (path, content) in package(for: spreadsheet, timeZone: timeZone) {
            let fileURL = workDirectory.appending(path: path, directoryHint: .notDirectory)
            try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(content.utf8).write(to: fileURL)
        }

        let archiveURL = workDirectory.appendingPathExtension("zip")
        defer { try? fileManager.removeItem(at: archiveURL) }
        try zip(directory: workDirectory, to: archiveURL)

        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
        try fileManager.moveItem(at: archiveURL, to: url)
    }

    // MARK: - Package parts

    /// All files of the package, keyed by their path inside the archive.
    static func package(for spreadsheet: Spreadsheet, timeZone: TimeZone) -> [String: String] {
        var files: [String: String] = [
            "[Content_Types].xml": contentTypes(sheetCount: spreadsheet.sheets.count),
            "_rels/.rels": rootRelationships,
            "xl/workbook.xml": workbook(spreadsheet.sheets),
            "xl/_rels/workbook.xml.rels": workbookRelationships(sheetCount: spreadsheet.sheets.count),
            "xl/styles.xml": styles,
        ]
        for (index, sheet) in spreadsheet.sheets.enumerated() {
            files["xl/worksheets/sheet\(index + 1).xml"] = worksheet(sheet, timeZone: timeZone)
        }
        return files
    }

    private static let header = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"# + "\n"
    private static let mainNamespace = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
    private static let relationshipNamespace = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"

    private static func contentTypes(sheetCount: Int) -> String {
        let sheets = (1...max(sheetCount, 1)).map {
            #"<Override PartName="/xl/worksheets/sheet\#($0).xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>"#
        }.joined()
        return header + #"<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">"#
            + #"<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>"#
            + #"<Default Extension="xml" ContentType="application/xml"/>"#
            + #"<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>"#
            + #"<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>"#
            + sheets + "</Types>"
    }

    private static let rootRelationships = header
        + #"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">"#
        + #"<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>"#
        + "</Relationships>"

    private static func workbook(_ sheets: [Spreadsheet.Sheet]) -> String {
        let sheetEntries = sheets.enumerated().map { index, sheet in
            #"<sheet name="\#(escape(sheet.name))" sheetId="\#(index + 1)" r:id="rId\#(index + 1)"/>"#
        }.joined()
        let filterNames = sheets.enumerated().compactMap { index, sheet -> String? in
            guard let range = filterRange(of: sheet) else { return nil }
            let reference = "'\(sheet.name.replacingOccurrences(of: "'", with: "''"))'!\(range.absolute)"
            return #"<definedName name="_xlnm._FilterDatabase" localSheetId="\#(index)" hidden="1">\#(escape(reference))</definedName>"#
        }.joined()
        return header + #"<workbook xmlns="\#(mainNamespace)" xmlns:r="\#(relationshipNamespace)">"#
            + "<sheets>\(sheetEntries)</sheets>"
            + (filterNames.isEmpty ? "" : "<definedNames>\(filterNames)</definedNames>")
            + "</workbook>"
    }

    private static func workbookRelationships(sheetCount: Int) -> String {
        let sheets = (0..<sheetCount).map {
            #"<Relationship Id="rId\#($0 + 1)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet\#($0 + 1).xml"/>"#
        }.joined()
        let styles = #"<Relationship Id="rId\#(sheetCount + 1)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>"#
        return header + #"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">"#
            + sheets + styles + "</Relationships>"
    }

    /// Cell style indices into `cellXfs` below.
    private enum Style: Int {
        case plain = 0, date, time, duration, dateTime, header
    }

    private static let styles = header + #"<styleSheet xmlns="\#(mainNamespace)">"#
        + #"<numFmts count="4">"#
        + #"<numFmt numFmtId="164" formatCode="dd.mm.yyyy"/>"#
        + #"<numFmt numFmtId="165" formatCode="hh:mm:ss"/>"#
        + #"<numFmt numFmtId="166" formatCode="[h]:mm:ss"/>"#
        + #"<numFmt numFmtId="167" formatCode="dd.mm.yyyy hh:mm:ss"/>"#
        + "</numFmts>"
        + #"<fonts count="2"><font><sz val="12"/><name val="Aptos"/></font><font><b/><sz val="12"/><name val="Aptos"/></font></fonts>"#
        + #"<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>"#
        + #"<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>"#
        + #"<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>"#
        + #"<cellXfs count="6">"#
        + #"<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>"#
        + #"<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>"#
        + #"<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>"#
        + #"<xf numFmtId="166" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>"#
        + #"<xf numFmtId="167" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>"#
        + #"<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>"#
        + "</cellXfs>"
        + #"<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>"#
        + "</styleSheet>"

    private static func worksheet(_ sheet: Spreadsheet.Sheet, timeZone: TimeZone) -> String {
        let columns = sheet.columns.enumerated().map { index, column in
            #"<col min="\#(index + 1)" max="\#(index + 1)" width="\#(column.width)" customWidth="1"/>"#
        }.joined()

        var rows = [row(number: 1, cells: sheet.columns.map { .text($0.title) }, style: .header, timeZone: timeZone)]
        for (index, cells) in sheet.rows.enumerated() {
            rows.append(row(number: index + 2, cells: cells, style: nil, timeZone: timeZone))
        }

        let pane = #"<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>"#
        let filter = filterRange(of: sheet).map { #"<autoFilter ref="\#($0.relative)"/>"# } ?? ""
        return header + #"<worksheet xmlns="\#(mainNamespace)">"#
            + pane
            + (columns.isEmpty ? "" : "<cols>\(columns)</cols>")
            + "<sheetData>\(rows.joined())</sheetData>"
            + filter
            + "</worksheet>"
    }

    private static func row(number: Int, cells: [Spreadsheet.Cell], style: Style?, timeZone: TimeZone) -> String {
        let content = cells.enumerated().compactMap { column, cell in
            self.cell(cell, reference: "\(columnName(column))\(number)", headerStyle: style, timeZone: timeZone)
        }.joined()
        return #"<row r="\#(number)">\#(content)</row>"#
    }

    private static func cell(_ cell: Spreadsheet.Cell, reference: String, headerStyle: Style?, timeZone: TimeZone) -> String? {
        func numeric(_ value: Double, _ style: Style) -> String {
            #"<c r="\#(reference)" s="\#(style.rawValue)"><v>\#(value)</v></c>"#
        }
        switch cell {
        case .empty:
            return nil
        case .text(let text):
            let style = headerStyle ?? .plain
            return #"<c r="\#(reference)" s="\#(style.rawValue)" t="inlineStr"><is><t xml:space="preserve">\#(escape(text))</t></is></c>"#
        case .number(let value):
            return numeric(value, .plain)
        case .date(let date):
            return numeric(serial(date, timeZone: timeZone).rounded(.down), .date)
        case .time(let date):
            let value = serial(date, timeZone: timeZone)
            return numeric(value - value.rounded(.down), .time)
        case .dateTime(let date):
            return numeric(serial(date, timeZone: timeZone), .dateTime)
        case .duration(let interval):
            return numeric(interval / 86_400, .duration)
        }
    }

    // MARK: - Helpers

    /// Excel serial date: days since 1899-12-30 in local time.
    static func serial(_ date: Date, timeZone: TimeZone) -> Double {
        let localSeconds = date.timeIntervalSince1970 + Double(timeZone.secondsFromGMT(for: date))
        return localSeconds / 86_400 + 25_569
    }

    /// Column letters: 0 → A, 25 → Z, 26 → AA.
    static func columnName(_ index: Int) -> String {
        var name = ""
        var number = index + 1
        while number > 0 {
            let remainder = (number - 1) % 26
            name = String(UnicodeScalar(65 + remainder)!) + name
            number = (number - 1) / 26
        }
        return name
    }

    private static func filterRange(of sheet: Spreadsheet.Sheet) -> (relative: String, absolute: String)? {
        guard !sheet.columns.isEmpty else { return nil }
        let lastColumn = columnName(sheet.columns.count - 1)
        let lastRow = sheet.rows.count + 1
        return ("A1:\(lastColumn)\(lastRow)", "$A$1:$\(lastColumn)$\(lastRow)")
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// Packs the directory's contents (not the directory itself) with the system's `ditto`.
    private static func zip(directory: URL, to archive: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-c", "-k", "--norsrc", "--noextattr", "--noqtn", directory.path, archive.path]
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw WriteError.zipFailed(status: process.terminationStatus)
        }
    }
}
