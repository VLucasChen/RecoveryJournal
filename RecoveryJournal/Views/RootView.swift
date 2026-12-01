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
    @AppStorage(AppLock.storageKey) private var lockEnabled = false

    @Environment(ReminderRouter.self) private var router

    @State private var maker = SummaryMaker()
    @State private var selectedTab = 0
    @State private var lock = AppLock(enabled: UserDefaults.standard.bool(forKey: AppLock.storageKey))
    @State private var lockOverlay = LockOverlay()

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
        .overlay {
            // Covers the first frame before the lock window is up.
            if lockEnabled && lock.isLocked {
                Theme.background.ignoresSafeArea()
            }
        }
        .onChange(of: scenePhase, initial: true) {
            updateLock()
            if scenePhase == .active {
                Task {
                    if agreedToGemini {
                        await maker.makeIfDue(schedule: schedule, entries: entries, summaries: summaries, in: modelContext)
                    }
                    await ReminderScheduler.reschedule(entries: entries, enabled: remindersEnabled)
                }
            }
        }
        .onChange(of: lock.isLocked) {
            updateLock()
        }
        .onChange(of: lockEnabled) {
            updateLock()
        }
        .onChange(of: entries.map { entry in entry.date }) {
            Task {
                await ReminderScheduler.reschedule(entries: entries, enabled: remindersEnabled)
            }
        }
    }
}

extension RootView {
    /// Keeps the lock window in step with the app. It is shown whenever the app is not in
    /// front, so the app switcher never shows the journal, and stays up until the phone
    /// confirms the owner.
    private func updateLock() {
        guard lockEnabled else {
            lockOverlay.hide()
            return
        }

        if scenePhase == .background {
            lock.lockAfterLeaving(enabled: true)
        }

        if scenePhase != .active || lock.isLocked {
            lockOverlay.show(lock: lock)
        } else {
            lockOverlay.hide()
        }

        if scenePhase == .active && lock.isLocked {
            Task { await lock.unlock(automatically: true) }
        }
    }
}

#Preview {
    RootView()
        .environment(ReminderRouter())
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
