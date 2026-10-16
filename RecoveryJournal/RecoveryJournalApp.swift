//
//  RecoveryJournalApp.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

@main
struct RecoveryJournalApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self])
    }
}
