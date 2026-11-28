//
//  SummaryServiceTests.swift
//  RecoveryJournalTests
//

import Foundation
import Testing
@testable import RecoveryJournal

struct SummaryServiceTests {
    /// The repository ships with a placeholder address, so a fresh clone must say so
    /// instead of trying to send anything. Change this test once an address is set.
    @Test func aBuildWithoutAnAddressRefusesToSendAnything() async {
        #expect(SummaryService.isConfigured == false)

        let entry = RecoveryEntry(note: "Walked to the shops.", painLevel: 3, mobility: 7)
        do {
            _ = try await SummaryService().summarise([entry], measurements: [], from: .now, to: .now)
            Issue.record("A summary was requested without an address")
        } catch let error as SummaryError {
            #expect(error.errorDescription?.contains("no summary service address") == true)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
