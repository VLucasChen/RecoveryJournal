//
//  JournalExport.swift
//  RecoveryJournal
//

import CoreTransferable
import Foundation
import UniformTypeIdentifiers

enum JournalExport {
    static func text(for summary: RecoverySummary, entries: [RecoveryEntry], measurements: [ROMMeasurement]) -> String {
        var lines: [String] = []

        lines.append("Recovery summary: \(fullDate(summary.periodStart)) to \(fullDate(summary.periodEnd))")
        lines.append("Made on \(fullDate(summary.createdAt)).")
        lines.append("")

        lines.append("OVERVIEW")
        lines.append(summary.overview)
        lines.append("")

        if let changes = summary.changesSinceLast {
            lines.append("SINCE THE LAST SUMMARY")
            lines.append(changes)
            if let previousPeriodText = summary.previousPeriodText {
                lines.append("(Compared with the summary for \(previousPeriodText), not with the entries, so it has no sources.)")
            } else {
                lines.append("(Compared with the previous summary, not with the entries, so it has no sources.)")
            }
            lines.append("")
        }

        lines.append("KEY POINTS")
        var number = 1
        for point in summary.points {
            lines.append("\(number). \(point.text)")
            for source in point.sources {
                if source.quote.isEmpty {
                    lines.append("   From \(shortDate(source.entryDate)): the ratings that day")
                } else {
                    lines.append("   From \(shortDate(source.entryDate)): \"\(source.quote)\"")
                }
            }
            number += 1
        }
        lines.append("")

        let entriesInPeriod = RecoverySummary.entries(entries, from: summary.periodStart, to: summary.periodEnd)
        if entriesInPeriod.isEmpty == false {
            lines.append("DAILY RATINGS")
            lines.append("Pain: 0 is no pain, 10 is the worst imaginable. Mobility: 0 is unable to move the joint, 10 is moving normally.")
            for entry in entriesInPeriod.sorted(by: { first, second in first.date < second.date }) {
                lines.append("\(shortDate(entry.date)): pain \(entry.painLevel), mobility \(entry.mobility)")
            }
            lines.append("")
        }

        let measurementsInPeriod = measurements.filter { measurement in
            RecoverySummary.includes(measurement.date, from: summary.periodStart, to: summary.periodEnd)
        }
        if measurementsInPeriod.isEmpty == false {
            lines.append("SHOULDER ABDUCTION, MEASURED WITH THE PHONE CAMERA")
            lines.append("The highest of the valid repetitions, with the range across them. A progress indicator, not a goniometer reading.")
            for measurement in measurementsInPeriod.sorted(by: { first, second in first.date < second.date }) {
                lines.append("\(shortDate(measurement.date)): \(measurement.side.title.lowercased()) \(measurement.peakText) (\(measurement.repetitionsText))")
            }
            lines.append("")
        }

        lines.append("Written by AI from the patient's own journal entries in the Recovery Journal app. It is not a clinical assessment.")

        return lines.joined(separator: "\n")
    }

    static func csv(for entries: [RecoveryEntry], measurements: [ROMMeasurement]) -> String {
        var rows = ["Date,Pain (0 to 10),Mobility (0 to 10),Shoulder abduction (degrees),Description"]

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        for entry in entries.sorted(by: { first, second in first.date < second.date }) {
            var readings: [String] = []
            for measurement in measurements where Calendar.current.isDate(measurement.date, inSameDayAs: entry.date) {
                readings.append("\(measurement.side.title) \(Int(measurement.peakAngle.rounded()))")
            }

            let fields = [
                formatter.string(from: entry.date),
                "\(entry.painLevel)",
                "\(entry.mobility)",
                csvField(readings.joined(separator: "; ")),
                csvField(entry.note),
            ]
            rows.append(fields.joined(separator: ","))
        }

        return rows.joined(separator: "\n")
    }

    // A spreadsheet treats a cell that starts with = + - or @ as a formula, so
    // a note like "- stiff in the morning" would show an error. A leading
    // apostrophe makes it plain text.
    static func csvField(_ value: String) -> String {
        var text = value
        if let first = text.first, "=+-@\t\r".contains(first) {
            text = "'" + text
        }
        if text.contains(",") || text.contains("\"") || text.contains("\n") || text.contains("\r") {
            return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return text
    }

    private static func fullDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM yyyy"
        return formatter.string(from: date)
    }

    private static func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }
}

struct JournalSpreadsheet: Transferable {
    let csv: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { spreadsheet in
            Data(spreadsheet.csv.utf8)
        }
        .suggestedFileName("Recovery journal.csv")
    }
}
