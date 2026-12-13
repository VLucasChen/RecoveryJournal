//
//  NewSummaryView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct NewSummaryView: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \RecoveryEntry.date) private var entries: [RecoveryEntry]
    @Query(sort: \RecoverySummary.periodEnd, order: .reverse) private var summaries: [RecoverySummary]

    @State private var startDate = Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date()
    @State private var endDate = Date()
    @State private var isShowingNotEnough = false
    @State private var isAskingConsent = false
    @AppStorage(GeminiConsent.storageKey) private var agreedToGemini = false

    let onSummarise: (Date, Date) -> Void

    private let maximumDays = SummaryMaker.maximumDays

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("From", selection: $startDate, in: ...endDate, displayedComponents: .date)
                        .environment(\.calendar, JournalWeek.calendar)
                    DatePicker("To", selection: $endDate, in: startDate...Date.now, displayedComponents: .date)
                        .environment(\.calendar, JournalWeek.calendar)
                } header: {
                    Text("Period")
                        .foregroundStyle(Theme.secondaryText)
                } footer: {
                    if let periodProblem {
                        Label(periodProblem, systemImage: Theme.warningIcon)
                            .foregroundStyle(Theme.warning)
                    } else {
                        Text(sendingText)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .listRowBackground(Theme.surface)

                Section("Quick choices") {
                    Button("Last 7 days") {
                        chooseDays(7)
                    }
                    Button("Last 30 days") {
                        chooseDays(30)
                    }
                    if let dayAfterLastSummary {
                        Button("Since the last summary") {
                            startDate = dayAfterLastSummary
                            endDate = Date()
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("New summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Summarise") {
                        if canSummarise == false {
                            isShowingNotEnough = true
                        } else if agreedToGemini {
                            onSummarise(startDate, endDate)
                            dismiss()
                        } else {
                            isAskingConsent = true
                        }
                    }
                }
            }
            .alert(GeminiConsent.title, isPresented: $isAskingConsent) {
                Button("Send") {
                    agreedToGemini = true
                    onSummarise(startDate, endDate)
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text(GeminiConsent.message)
            }
            .onChange(of: periodProblem) {
                if let periodProblem {
                    AccessibilityNotification.Announcement(periodProblem).post()
                }
            }
            .alert("Not enough to summarise", isPresented: $isShowingNotEnough) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(notEnoughMessage)
            }
        }
    }

    private var periodProblem: String? {
        if dayCount > maximumDays {
            return "Choose a period of up to \(maximumDays) days."
        } else if entriesInPeriod.isEmpty {
            return "There are no entries between these dates. Choose a period that includes some recorded days."
        }
        return nil
    }

    private var notEnoughMessage: String {
        if dayCount > maximumDays {
            return "A summary can cover up to \(maximumDays) days. Choose a shorter period."
        }
        return "There are no entries between these dates. Choose a period that includes some recorded days."
    }

    private var sendingText: String {
        var text = "\(daysText(entriesInPeriod.count)) in this period. Their descriptions (exactly as written), ratings and any shoulder angles are sent to Google Gemini to write the summary."
        if let previous = RecoverySummary.previous(before: startDate, in: summaries) {
            text += " Your summary for \(previous.periodText) is sent too, so this one can say what has changed."
        }
        return text
    }

    private var entriesInPeriod: [RecoveryEntry] {
        RecoverySummary.entries(entries, from: startDate, to: endDate)
    }

    private var dayCount: Int {
        let calendar = Calendar.current
        let firstDay = calendar.startOfDay(for: startDate)
        let lastDay = calendar.startOfDay(for: endDate)
        let days = calendar.dateComponents([.day], from: firstDay, to: lastDay).day ?? 0
        return days + 1
    }

    private var canSummarise: Bool {
        dayCount <= maximumDays && entriesInPeriod.isEmpty == false
    }

    private var dayAfterLastSummary: Date? {
        guard let lastSummary = summaries.first else {
            return nil
        }

        let calendar = Calendar.current
        let lastDay = calendar.startOfDay(for: lastSummary.periodEnd)
        guard let dayAfter = calendar.date(byAdding: .day, value: 1, to: lastDay) else {
            return nil
        }

        if dayAfter > Date() {
            return nil
        }
        return dayAfter
    }

    private func chooseDays(_ count: Int) {
        endDate = Date()
        startDate = Calendar.current.date(byAdding: .day, value: -(count - 1), to: endDate) ?? endDate
    }

    private func daysText(_ count: Int) -> String {
        if count == 1 {
            return "1 recorded day"
        }
        return "\(count) recorded days"
    }
}

#Preview {
    NewSummaryView { _, _ in }
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
