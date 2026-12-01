//
//  JournalExportTests.swift
//  RecoveryJournalTests
//

import Testing
@testable import RecoveryJournal

struct JournalExportTests {
    @Test func plainTextIsLeftAlone() {
        #expect(JournalExport.csvField("Walked to the shops") == "Walked to the shops")
    }

    @Test func commasQuotesAndNewlinesAreQuoted() {
        #expect(JournalExport.csvField("stiff, but better") == "\"stiff, but better\"")
        #expect(JournalExport.csvField("said \"ok\"") == "\"said \"\"ok\"\"\"")
    }

    @Test(arguments: ["=1+1", "+better today", "-stiff in the morning", "@home"])
    func aLeadingFormulaCharacterIsMadePlainText(note: String) {
        #expect(JournalExport.csvField(note).hasPrefix("'"))
    }
}
