//
//  SummaryMaker.swift
//  RecoveryJournal
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SummaryMaker {
    static let maximumDays = 62
    static let minimumEntriesForAutomatic = 3

    private(set) var isMaking = false
    private(set) var automaticProblem: String?

    func make(
        from start: Date,
        to end: Date,
        entries: [RecoveryEntry],
        automatically: Bool,
        in context: ModelContext
    ) async throws {
        let sentEntries = RecoverySummary.entries(entries, from: start, to: end)
        if sentEntries.isEmpty || isMaking {
            return
        }

        isMaking = true
        defer {
            isMaking = false
        }

        let measurements = (try? context.fetch(FetchDescriptor<ROMMeasurement>())) ?? []
        let summaries = (try? context.fetch(FetchDescriptor<RecoverySummary>())) ?? []
        let previous = RecoverySummary.previous(before: start, in: summaries)

        let response = try await SummaryService().summarise(
            sentEntries,
            measurements: measurements,
            from: start,
            to: end,
            previous: previous
        )

        // Kept only when there was an earlier summary and the answer says something about it.
        var changes: String?
        if previous != nil, let text = response.changesSinceLast?.trimmingCharacters(in: .whitespacesAndNewlines), text.isEmpty == false {
            changes = text
        }

        let summary = RecoverySummary(
            periodStart: Calendar.current.startOfDay(for: start),
            periodEnd: Calendar.current.startOfDay(for: end),
            overview: response.overview,
            points: makePoints(from: response, sentEntries: sentEntries),
            wasAutomatic: automatically,
            changesSinceLast: changes,
            previousPeriodStart: changes == nil ? nil : previous?.periodStart,
            previousPeriodEnd: changes == nil ? nil : previous?.periodEnd
        )
        context.insert(summary)
    }

    func makeIfDue(
        schedule: SummarySchedule,
        entries: [RecoveryEntry],
        summaries: [RecoverySummary],
        in context: ModelContext
    ) async {
        guard let period = schedule.duePeriod(entries: entries, summaries: summaries) else {
            return
        }

        do {
            try await make(from: period.start, to: period.end, entries: entries, automatically: true, in: context)
            automaticProblem = nil
        } catch {
            automaticProblem = "Your \(schedule.adjective) summary couldn't be made. \(error.localizedDescription) It will try again the next time you open the app."
        }
    }

    private func makePoints(from response: SummaryResponse, sentEntries: [RecoveryEntry]) -> [SummaryPoint] {
        var points: [SummaryPoint] = []

        for point in response.points {
            var sources: [SummarySource] = []
            for source in point.sources {
                let matchingEntry = sentEntries.first { entry in
                    entry.id.uuidString == source.entryId
                }
                if let matchingEntry {
                    sources.append(SummarySource(entryID: matchingEntry.id, entryDate: matchingEntry.date, quote: source.quote))
                }
            }
            // A point with no matching entry cannot be traced back, so it is not kept.
            if sources.isEmpty == false {
                points.append(SummaryPoint(text: point.text, sources: sources))
            }
        }
        return points
    }
}
