//
//  RootView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            JournalView()
                .tabItem { Label("Journal", systemImage: "book.pages") }

            SummariesView()
                .tabItem { Label("Summaries", systemImage: "doc.text") }

            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.xyaxis.line") }
        }
        .fontDesign(.rounded)
    }
}

#Preview {
    RootView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self], inMemory: true)
}
