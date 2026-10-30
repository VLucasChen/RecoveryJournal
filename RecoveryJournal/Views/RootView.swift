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
    @AppStorage("hasSetUp") private var hasSetUp = false
    @AppStorage(GeminiConsent.storageKey) private var agreedToGemini = false

    @Environment(ReminderRouter.self) private var router

    @State private var maker = SummaryMaker()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            JournalView()
                .tabItem { Label("Journal", systemImage: "book.pages") }
                .tag(0)

            SummariesView(maker: maker)
                .tabItem { Label("Summaries", systemImage: "doc.text") }
                .tag(1)

            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.xyaxis.line") }
                .tag(2)
        }
        .onChange(of: router.wantsNewEntry, initial: true) {
            if router.wantsNewEntry {
                selectedTab = 0
            }
        }
        .fontDesign(.rounded)
        .fullScreenCover(isPresented: .constant(hasSetUp == false)) {
            SetupView()
                .fontDesign(.rounded)
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active {
                Task {
                    if agreedToGemini {
                        await maker.makeIfDue(schedule: schedule, entries: entries, summaries: summaries, in: modelContext)
                    }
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
        .environment(ReminderRouter())
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
