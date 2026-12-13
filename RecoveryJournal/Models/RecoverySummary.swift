//
//  RecoverySummary.swift
//  RecoveryJournal
//

import Foundation
import SwiftData

@Model
final class RecoverySummary {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var periodStart: Date
    var periodEnd: Date
    var overview: String
    var points: [SummaryPoint]
    var wasAutomatic: Bool = false
    // What changed since an earlier summary, and that summary's period. All three
    // are nil when there was no earlier summary to compare with.
    var changesSinceLast: String?
    var previousPeriodStart: Date?
    var previousPeriodEnd: Date?

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        periodStart: Date,
        periodEnd: Date,
        overview: String,
        points: [SummaryPoint],
        wasAutomatic: Bool = false,
        changesSinceLast: String? = nil,
        previousPeriodStart: Date? = nil,
        previousPeriodEnd: Date? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.overview = overview
        self.points = points
        self.wasAutomatic = wasAutomatic
        self.changesSinceLast = changesSinceLast
        self.previousPeriodStart = previousPeriodStart
        self.previousPeriodEnd = previousPeriodEnd
    }

    /// The summary a new one starting on `start` is compared with: the one whose
    /// period ended most recently before that day. A summary that overlaps the new
    /// period is not used, because it describes some of the same days.
    static func previous(before start: Date, in summaries: [RecoverySummary]) -> RecoverySummary? {
        let firstDay = Calendar.current.startOfDay(for: start)
        let earlier = summaries.filter { summary in
            summary.periodEnd < firstDay
        }
        return earlier.max { first, second in
            (first.periodEnd, first.createdAt) < (second.periodEnd, second.createdAt)
        }
    }

    static func includes(_ date: Date, from start: Date, to end: Date) -> Bool {
        let calendar = Calendar.current
        let firstDay = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: end)
        let dayAfterLast = calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay

        return date >= firstDay && date < dayAfterLast
    }

    static func entries(_ entries: [RecoveryEntry], from start: Date, to end: Date) -> [RecoveryEntry] {
        entries.filter { entry in
            includes(entry.date, from: start, to: end)
        }
    }

    var periodText: String {
        Self.periodText(from: periodStart, to: periodEnd)
    }

    /// The earlier summary's period, if this one was compared with one.
    var previousPeriodText: String? {
        guard let previousPeriodStart, let previousPeriodEnd else {
            return nil
        }
        return Self.periodText(from: previousPeriodStart, to: previousPeriodEnd)
    }

    static func periodText(from start: Date, to end: Date) -> String {
        let formatter = DateFormatter()
        let thisYear = Calendar.current.component(.year, from: Date())

        if Calendar.current.component(.year, from: start) == thisYear {
            formatter.dateFormat = "d MMM"
        } else {
            formatter.dateFormat = "d MMM yyyy"
        }
        return "\(formatter.string(from: start)) to \(formatter.string(from: end))"
    }
}

struct SummaryPoint: Codable, Identifiable {
    var id = UUID()
    var text: String
    var sources: [SummarySource]
}

struct SummarySource: Codable, Identifiable {
    var id = UUID()
    var entryID: UUID
    var entryDate: Date
    var quote: String
}
