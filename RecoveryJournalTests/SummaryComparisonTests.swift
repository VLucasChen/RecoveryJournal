//
//  SummaryComparisonTests.swift
//  RecoveryJournalTests
//

import Foundation
import Testing
@testable import RecoveryJournal

struct SummaryComparisonTests {
    private func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: Calendar.current.startOfDay(for: .now)) ?? .now
    }

    private func summary(from start: Int, to end: Int, overview: String = "Overview.", points: [String] = []) -> RecoverySummary {
        RecoverySummary(
            periodStart: day(start),
            periodEnd: day(end),
            overview: overview,
            points: points.map { text in
                SummaryPoint(text: text, sources: [])
            }
        )
    }

    private func json(_ request: SummaryRequest) throws -> [String: Any] {
        let data = try JSONEncoder().encode(request)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func theComparisonIsWithTheSummaryThatEndedLastBeforeTheNewPeriod() {
        let older = summary(from: -40, to: -21)
        let latest = summary(from: -20, to: -6)
        let overlapping = summary(from: -10, to: -1)

        let previous = RecoverySummary.previous(before: day(-5), in: [older, overlapping, latest])

        #expect(previous === latest)
    }

    @Test func thereIsNothingToCompareWithWhenEverySummaryOverlapsOrComesLater() {
        let overlapping = summary(from: -10, to: -5)
        let later = summary(from: -3, to: 0)

        #expect(RecoverySummary.previous(before: day(-5), in: [overlapping, later]) == nil)
        #expect(RecoverySummary.previous(before: day(-5), in: []) == nil)
    }

    @Test func theRequestCarriesThePreviousSummarysText() throws {
        let previous = summary(from: -20, to: -6, overview: "Pain was around 8.", points: ["Pain averaged 8.", "Mobility averaged 3."])
        let entry = RecoveryEntry(note: "Walked to the shops.", painLevel: 3, mobility: 7)

        let request = SummaryService.request(for: [entry], measurements: [], from: day(-5), to: day(0), previous: previous)
        let sent = try #require(try json(request)["previousSummary"] as? [String: Any])

        #expect(sent["overview"] as? String == "Pain was around 8.")
        #expect(sent["points"] as? [String] == ["Pain averaged 8.", "Mobility averaged 3."])
        #expect((sent["periodStart"] as? String)?.count == "yyyy-MM-dd".count)
    }

    @Test func theRequestLeavesThePreviousSummaryOutWhenThereIsNone() throws {
        let entry = RecoveryEntry(note: "Walked to the shops.", painLevel: 3, mobility: 7)

        let request = SummaryService.request(for: [entry], measurements: [], from: day(-5), to: day(0), previous: nil)

        #expect(try json(request).keys.contains("previousSummary") == false)
    }

    @Test func onlyTheFirstEightPreviousPointsAreSent() throws {
        let previous = summary(from: -20, to: -6, points: (1...10).map { number in "Point \(number)." })
        let entry = RecoveryEntry(note: "", painLevel: 3, mobility: 7)

        let request = SummaryService.request(for: [entry], measurements: [], from: day(-5), to: day(0), previous: previous)

        #expect(request.previousSummary?.points.count == SummaryService.maximumPreviousPoints)
    }

    /// The proxy refuses an overview over 1,200 characters as JavaScript counts them
    /// (UTF-16 code units). Shortening must not split an emoji in two.
    @Test func aLongOverviewIsShortenedToWhatTheProxyAccepts() {
        let overview = String(repeating: "a", count: 1199) + "👍👍"

        let shortened = SummaryService.shortened(overview, toUTF16Length: SummaryService.maximumPreviousOverviewLength)

        #expect(shortened.utf16.count <= SummaryService.maximumPreviousOverviewLength)
        #expect(shortened == String(repeating: "a", count: 1199))
    }

    @Test(arguments: [
        (#"{"overview":"o","points":[],"changesSinceLast":"Pain is lower than last time."}"#, "Pain is lower than last time." as String?),
        (#"{"overview":"o","points":[],"changesSinceLast":null}"#, nil),
        (#"{"overview":"o","points":[]}"#, nil),
    ])
    func theAnswerIsReadWithOrWithoutAComparison(body: String, expected: String?) throws {
        let response = try JSONDecoder().decode(SummaryResponse.self, from: Data(body.utf8))

        #expect(response.changesSinceLast == expected)
    }

    @Test func aSharedSummarySaysWhatTheComparisonIsBasedOn() {
        let made = summary(from: -5, to: 0)
        made.changesSinceLast = "Pain is lower than last time."
        made.previousPeriodStart = day(-20)
        made.previousPeriodEnd = day(-6)

        let text = JournalExport.text(for: made, entries: [], measurements: [])

        #expect(text.contains("SINCE THE LAST SUMMARY\nPain is lower than last time."))
        #expect(text.contains("not with the entries, so it has no sources"))
    }
}
