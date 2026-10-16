//
//  SettingsView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entries: [RecoveryEntry]
    @Query private var summaries: [RecoverySummary]

    @State private var isConfirmingDelete = false
    @State private var dictationStatus = DictationStatus.current()

    var body: some View {
        List {
            Section {
                LabeledContent {
                    Text("\(entries.count)")
                } label: {
                    Label("Entries recorded", systemImage: "book.pages")
                }
                LabeledContent {
                    Text("\(summaries.count)")
                } label: {
                    Label("Summaries saved", systemImage: "doc.text")
                }
            } header: {
                Text("Your data")
            } footer: {
                Text("Your entries and summaries are stored only on this phone, and there is no account. Nothing leaves the phone unless you share or export it yourself, or make a summary, which sends the chosen days' descriptions and ratings to Google Gemini to write it.")
            }

            Section {
                LabeledContent {
                    Text(dictationStatus.title)
                } label: {
                    Label("Dictation", systemImage: "mic")
                }

                if dictationStatus.canChangeInSettings, let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open iOS Settings", destination: settingsURL)
                }
            } header: {
                Text("Voice input")
            } footer: {
                Text(dictationStatus.explanation)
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
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Settings")
        .onAppear {
            dictationStatus = DictationStatus.current()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                dictationStatus = DictationStatus.current()
            }
        }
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
