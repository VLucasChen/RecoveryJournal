//
//  EntryFormView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

/// Used for both creating a new entry and editing an existing one.
/// Passing an existing entry switches the form into edit mode.
struct EntryFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let existingEntry: RecoveryEntry?

    @State private var note = ""
    @State private var painLevel = 5.0
    @State private var mobility = 5.0
    @State private var date = Date.now

    init(existingEntry: RecoveryEntry? = nil) {
        self.existingEntry = existingEntry
    }

    private var isEditing: Bool { existingEntry != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("How did today feel?") {
                    TextField("Describe your day...", text: $note, axis: .vertical)
                        .lineLimit(4...8)
                }

                Section("Pain level") {
                    HStack {
                        Slider(value: $painLevel, in: 0...10, step: 1)
                        Text("\(Int(painLevel))")
                            .font(.headline)
                            .frame(width: 28, alignment: .trailing)
                    }
                }

                Section("Mobility") {
                    HStack {
                        Slider(value: $mobility, in: 0...10, step: 1)
                        Text("\(Int(mobility))")
                            .font(.headline)
                            .frame(width: 28, alignment: .trailing)
                    }
                }

                Section {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
            }
            .navigationTitle(isEditing ? "Edit entry" : "New entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveEntry()
                    }
                }
            }
            .onAppear(perform: loadExistingValues)
        }
    }

    private func loadExistingValues() {
        guard let existingEntry else { return }
        note = existingEntry.note
        painLevel = Double(existingEntry.painLevel)
        mobility = Double(existingEntry.mobility)
        date = existingEntry.date
    }

    private func saveEntry() {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existingEntry {
            existingEntry.note = trimmedNote
            existingEntry.painLevel = Int(painLevel)
            existingEntry.mobility = Int(mobility)
            existingEntry.date = date
        } else {
            let entry = RecoveryEntry(
                date: date,
                note: trimmedNote,
                painLevel: Int(painLevel),
                mobility: Int(mobility)
            )
            modelContext.insert(entry)
        }

        dismiss()
    }
}

#Preview("New") {
    EntryFormView()
        .modelContainer(for: RecoveryEntry.self, inMemory: true)
}

#Preview("Edit") {
    let container = try! ModelContainer(
        for: RecoveryEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let entry = RecoveryEntry(note: "Knee felt stiff on the stairs.", painLevel: 4, mobility: 7)
    container.mainContext.insert(entry)

    return EntryFormView(existingEntry: entry)
        .modelContainer(container)
}
