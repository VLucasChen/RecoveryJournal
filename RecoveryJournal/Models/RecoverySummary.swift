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

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        periodStart: Date,
        periodEnd: Date,
        overview: String,
        points: [SummaryPoint],
        wasAutomatic: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.overview = overview
        self.points = points
        self.wasAutomatic = wasAutomatic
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
        let formatter = DateFormatter()
        let thisYear = Calendar.current.component(.year, from: Date())

        if Calendar.current.component(.year, from: periodStart) == thisYear {
            formatter.dateFormat = "d MMM"
        } else {
            formatter.dateFormat = "d MMM yyyy"
        }
        return "\(formatter.string(from: periodStart)) to \(formatter.string(from: periodEnd))"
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
