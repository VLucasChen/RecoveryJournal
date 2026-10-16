//
//  RootView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query private var entries: [RecoveryEntry]
    @Query private var summaries: [RecoverySummary]

    @AppStorage("summarySchedule") private var schedule = SummarySchedule.off
    @AppStorage("remindersEnabled") private var remindersEnabled = false

    @State private var maker = SummaryMaker()

    var body: some View {
        TabView {
            JournalView()
                .tabItem { Label("Journal", systemImage: "book.pages") }

            SummariesView(maker: maker)
                .tabItem { Label("Summaries", systemImage: "doc.text") }

            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.xyaxis.line") }
        }
        .fontDesign(.rounded)
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active {
                Task {
                    await maker.makeIfDue(schedule: schedule, entries: entries, summaries: summaries, in: modelContext)
                    await ReminderScheduler.reschedule(entries: entries, enabled: remindersEnabled)
                }
            }
        }
        .onChange(of: entries.map { entry in entry.date }) {
            Task {
                await ReminderScheduler.reschedule(entries: entries, enabled: remindersEnabled)
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
