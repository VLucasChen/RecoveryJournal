//
//  SettingsView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [RecoveryEntry]
    @Query private var summaries: [RecoverySummary]

    @State private var isConfirmingDelete = false

    var body: some View {
        List {
            Section {
                LabeledContent("Entries recorded", value: "\(entries.count)")
                LabeledContent("Summaries saved", value: "\(summaries.count)")
            } header: {
                Text("Your data")
            } footer: {
                Text("Your entries and summaries are stored only on this phone, and there is no account. Nothing leaves the phone unless you share or export it yourself, or make a summary, which sends the last 7 days' descriptions and ratings to Google Gemini to write it.")
            }

            Section {
                ShareLink(
                    item: JournalSpreadsheet(csv: JournalExport.csv(for: entries)),
                    preview: SharePreview("Recovery journal.csv")
                ) {
                    Label("Export all entries", systemImage: "square.and.arrow.up")
                }
                .disabled(entries.isEmpty)
            } footer: {
                Text("Saves every entry as a spreadsheet you can open in Numbers or Excel, or send to your clinician.")
            }

            Section {
                Button("Delete all entries and summaries", role: .destructive) {
                    isConfirmingDelete = true
                }
                .disabled(entries.isEmpty && summaries.isEmpty)
            } footer: {
                Text("This removes every entry and summary from this phone. It cannot be undone.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog(
            "Delete everything?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete all", role: .destructive) {
                deleteAllEntries()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("\(entries.count) entries and \(summaries.count) summaries will be permanently removed from this phone.")
        }
    }

    private func deleteAllEntries() {
        for entry in entries {
            modelContext.delete(entry)
        }
        for summary in summaries {
            modelContext.delete(summary)
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    container.mainContext.insert(RecoveryEntry(note: "Sample", painLevel: 4, mobility: 7))

    return NavigationStack {
        SettingsView()
    }
    .modelContainer(container)
}
