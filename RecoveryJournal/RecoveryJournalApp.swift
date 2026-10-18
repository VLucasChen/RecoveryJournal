//
//  RecoveryJournalApp.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

@main
struct RecoveryJournalApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(delegate.router)
        }
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self])
    }
}
