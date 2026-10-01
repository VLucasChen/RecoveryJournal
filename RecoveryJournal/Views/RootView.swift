//
//  RootView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Journal", systemImage: "book.pages") {
                JournalView()
            }

            Tab("Summaries", systemImage: "doc.text") {
                SummariesView()
            }

            Tab("Trends", systemImage: "chart.xyaxis.line") {
                TrendsView()
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: RecoveryEntry.self, inMemory: true)
}
