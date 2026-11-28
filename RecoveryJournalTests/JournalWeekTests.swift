//
//  JournalWeekTests.swift
//  RecoveryJournalTests
//

import Foundation
import Testing
@testable import RecoveryJournal

struct JournalWeekTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test func weeksStartOnMonday() {
        // 28 November 2026 is a Saturday, so its week starts on Monday 23 November.
        let start = JournalWeek.startOfWeek(for: date(2026, 11, 28))
        #expect(start == Calendar.current.startOfDay(for: date(2026, 11, 23)))
    }

    @Test func sundayBelongsToTheWeekThatStartedOnMonday() {
        let start = JournalWeek.startOfWeek(for: date(2026, 11, 29))
        #expect(start == Calendar.current.startOfDay(for: date(2026, 11, 23)))
    }

    @Test func averagePainIsTheMeanOfTheEntries() throws {
        let entries = [
            RecoveryEntry(date: date(2026, 11, 23), painLevel: 4, mobility: 6),
            RecoveryEntry(date: date(2026, 11, 24), painLevel: 3, mobility: 7),
            RecoveryEntry(date: date(2026, 11, 25), painLevel: 5, mobility: 7),
        ]
        let week = JournalWeek(start: JournalWeek.startOfWeek(for: date(2026, 11, 23)), entries: entries)
        let average = try #require(week.averagePain)
        #expect(abs(average - 4.0) < 0.001)
    }

    @Test func aWeekWithoutEntriesHasNoAverage() {
        let week = JournalWeek(start: JournalWeek.startOfWeek(for: date(2026, 11, 23)), entries: [])
        #expect(week.averagePain == nil)
        #expect(week.recordedDays == 0)
    }

    @Test func aWeekIsIdentifiedByItsStartDate() {
        let start = JournalWeek.startOfWeek(for: date(2026, 11, 23))
        #expect(JournalWeek(start: start, entries: []).id == JournalWeek(start: start, entries: []).id)
    }

    @Test func twoEntriesOnTheSameDayCountAsOneRecordedDay() {
        let entries = [
            RecoveryEntry(date: date(2026, 11, 23), painLevel: 4, mobility: 6),
            RecoveryEntry(date: date(2026, 11, 23), painLevel: 5, mobility: 6),
        ]
        let week = JournalWeek(start: JournalWeek.startOfWeek(for: date(2026, 11, 23)), entries: entries)
        #expect(week.recordedDays == 1)
    }
}
