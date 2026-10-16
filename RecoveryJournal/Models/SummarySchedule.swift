//
//  SummarySchedule.swift
//  RecoveryJournal
//

import Foundation

enum SummarySchedule: String, CaseIterable, Identifiable {
    case off
    case weekly
    case monthly

    var id: Self { self }

    var title: String {
        switch self {
        case .off: "Only when I ask"
        case .weekly: "Every week"
        case .monthly: "Every month"
        }
    }

    var adjective: String {
        switch self {
        case .off: "requested"
        case .weekly: "weekly"
        case .monthly: "monthly"
        }
    }

    var dayCount: Int? {
        switch self {
        case .off: nil
        case .weekly: 7
        case .monthly: 30
        }
    }

    static func nextStart(entries: [RecoveryEntry], summaries: [RecoverySummary]) -> Date? {
        let calendar = Calendar.current

        if let lastEnd = summaries.map({ summary in summary.periodEnd }).max() {
            return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: lastEnd))
        }
        if let firstEntry = entries.map({ entry in entry.date }).min() {
            return calendar.startOfDay(for: firstEntry)
        }
        return nil
    }

    func nextDueDate(entries: [RecoveryEntry], summaries: [RecoverySummary]) -> Date? {
        guard let dayCount, let start = Self.nextStart(entries: entries, summaries: summaries) else {
            return nil
        }
        return Calendar.current.date(byAdding: .day, value: dayCount, to: start)
    }

    func duePeriod(
        entries: [RecoveryEntry],
        summaries: [RecoverySummary],
        today: Date = Date()
    ) -> (start: Date, end: Date)? {
        let calendar = Calendar.current
        guard let dayCount,
              let start = Self.nextStart(entries: entries, summaries: summaries),
              let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today)) else {
            return nil
        }

        let daysSinceStart = (calendar.dateComponents([.day], from: start, to: yesterday).day ?? 0) + 1
        if daysSinceStart < dayCount {
            return nil
        }

        var periodStart = start
        if daysSinceStart > SummaryMaker.maximumDays {
            periodStart = calendar.date(byAdding: .day, value: -(SummaryMaker.maximumDays - 1), to: yesterday) ?? start
        }

        let entryCount = RecoverySummary.entries(entries, from: periodStart, to: yesterday).count
        if entryCount < SummaryMaker.minimumEntriesForAutomatic {
            return nil
        }
        return (periodStart, yesterday)
    }
}
