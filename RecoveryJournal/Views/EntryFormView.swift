//
//  EntryFormView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct EntryFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var allEntries: [RecoveryEntry]

    let existingEntry: RecoveryEntry?
    let initialDate: Date

    @State private var note = ""
    @State private var painLevel = 5.0
    @State private var mobility = 5.0
    @State private var date = Date()

    @State private var hasLoadedValues = false

    @ScaledMetric(relativeTo: .headline) private var ratingWidth: CGFloat = 28

    @State private var transcriber = SpeechTranscriber()
    @State private var noteBeforeDictation = ""

    init(existingEntry: RecoveryEntry? = nil, initialDate: Date = Date()) {
        self.existingEntry = existingEntry
        self.initialDate = initialDate
    }

    private var isEditing: Bool { existingEntry != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Describe your day...", text: $note, axis: .vertical)
                        .lineLimit(4...8)

                    Button {
                        toggleDictation()
                    } label: {
                        if transcriber.isRecording {
                            Label("Stop dictating", systemImage: "stop.circle.fill")
                        } else {
                            Label("Dictate", systemImage: "mic")
                        }
                    }
                } header: {
                    Text("Description")
                } footer: {
                    if let errorMessage = transcriber.errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.orange)
                    } else if transcriber.isRecording {
                        Text("Listening. Your words appear above as you speak.")
                    } else {
                        Text("\(feelingQuestion) Anything you would want to remember at your next appointment.")
                    }
                }

                Section {
                    HStack {
                        Slider(value: $painLevel, in: 0...10, step: 1)
                        Text("\(Int(painLevel))")
                            .font(.headline)
                            .frame(width: ratingWidth, alignment: .trailing)
                    }
                } header: {
                    Text("Pain level")
                } footer: {
                    Text("0 is no pain, 10 is the worst pain you can imagine.")
                }

                Section {
                    HStack {
                        Slider(value: $mobility, in: 0...10, step: 1)
                        Text("\(Int(mobility))")
                            .font(.headline)
                            .frame(width: ratingWidth, alignment: .trailing)
                    }
                } header: {
                    Text("Mobility")
                } footer: {
                    Text("0 is unable to move the joint, 10 is moving normally.")
                }

                Section {
                    DatePicker(
                        "Date",
                        selection: $date,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } footer: {
                    if let clashingEntry {
                        Text("\(clashingEntry.formattedDate) already has an entry. Each day keeps one, so choose another day, or open that day from the journal to change it.")
                            .foregroundStyle(.orange)
                    } else {
                        Text("You can record today or an earlier day, but not a future one.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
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
                    .disabled(clashingEntry != nil)
                }
            }
            .onAppear(perform: loadExistingValues)
            .onDisappear {
                transcriber.stop()
            }
            .onChange(of: transcriber.transcript) {
                addDictatedText()
            }
        }
    }

    private var feelingQuestion: String {
        if Calendar.current.isDateInToday(date) {
            return "How did today feel?"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return "How did \(formatter.string(from: date)) feel?"
    }

    private var clashingEntry: RecoveryEntry? {
        allEntries.first { other in
            other.id != existingEntry?.id && Calendar.current.isDate(other.date, inSameDayAs: date)
        }
    }

    private func loadExistingValues() {
        guard hasLoadedValues == false else { return }
        hasLoadedValues = true

        guard let existingEntry else {
            date = initialDate
            return
        }
        note = existingEntry.note
        painLevel = Double(existingEntry.painLevel)
        mobility = Double(existingEntry.mobility)
        date = existingEntry.date
    }

    private func toggleDictation() {
        if transcriber.isRecording {
            transcriber.stop()
        } else {
            noteBeforeDictation = note
            Task {
                await transcriber.start()
            }
        }
    }

    private func addDictatedText() {
        if transcriber.transcript.isEmpty {
            return
        }

        if noteBeforeDictation.isEmpty {
            note = transcriber.transcript
        } else {
            note = noteBeforeDictation + " " + transcriber.transcript
        }
    }

    private func saveEntry() {
        transcriber.stop()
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
