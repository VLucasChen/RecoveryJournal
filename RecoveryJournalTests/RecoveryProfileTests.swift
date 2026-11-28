//
//  RecoveryProfileTests.swift
//  RecoveryJournalTests
//

import Foundation
import Testing
@testable import RecoveryJournal

struct RecoveryProfileTests {
    @Test func theDayOfTheSurgeryIsDayOne() {
        #expect(RecoveryProfile.dayNumber(since: Date().timeIntervalSince1970) == 1)
    }

    @Test func eachCalendarDayAddsOne() {
        let threeDaysAgo = Calendar.current.date(byAdding: .day, value: -3, to: Date())!
        #expect(RecoveryProfile.dayNumber(since: threeDaysAgo.timeIntervalSince1970) == 4)
    }

    @Test func aDateInTheFutureNeverGoesBelowDayOne() {
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        #expect(RecoveryProfile.dayNumber(since: tomorrow.timeIntervalSince1970) == 1)
    }

    @Test func moveQuestionNamesTheBodyPart() {
        #expect(BodyPart.knee.moveQuestion == "move your knee")
        #expect(BodyPart.other.moveQuestion == "move")
    }
}
