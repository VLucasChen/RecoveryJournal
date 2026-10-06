//
//  SettingsView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [RecoveryEntry]

    @State private var isConfirmingDelete = false

    var body: some View {
        List {
            Section {
                LabeledContent("Entries recorded", value: "\(entries.count)")
            } header: {
                Text("Your data")
            } footer: {
                Text("Your entries are stored only on this phone. There is no account, and nothing is sent anywhere.")
            }

            Section {
                Button("Delete all entries", role: .destructive) {
                    isConfirmingDelete = true
                }
                .disabled(entries.isEmpty)
            } footer: {
                Text("This removes every entry from this phone. It cannot be undone.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog(
            "Delete all \(entries.count) entries?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete all", role: .destructive) {
                deleteAllEntries()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("They will be permanently removed from this phone.")
        }
    }

    private func deleteAllEntries() {
        for entry in entries {
            modelContext.delete(entry)
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    container.mainContext.insert(RecoveryEntry(note: "Sample", painLevel: 4, mobility: 7))

    return NavigationStack {
        SettingsView()
    }
    .modelContainer(container)
}
