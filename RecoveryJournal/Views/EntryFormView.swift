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

    @AppStorage("bodyPart") private var bodyPart = BodyPart.knee

    @State private var note = ""
    @State private var painLevel = 5.0
    @State private var mobility = 5.0
    @State private var date = Date()

    @State private var hasLoadedValues = false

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
                    .accessibilityHint(transcriber.isRecording ? "Stops listening. The words so far stay in the description." : "Types what you say into the description.")
                } header: {
                    questionHeader("Anything to remember?")
                } footer: {
                    if let errorMessage = transcriber.errorMessage {
                        Label(errorMessage, systemImage: Theme.warningIcon)
                            .foregroundStyle(Theme.warning)
                    } else if transcriber.isRecording {
                        Text("Listening. Your words appear above as you speak.")
                            .foregroundStyle(Theme.secondaryText)
                    } else {
                        Text("\(feelingQuestion) Anything you would want to remember at your next appointment.")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .listRowBackground(Theme.surface)

                Section {
                    ratingControl("Pain", value: $painLevel, words: RatingWords.pain(Int(painLevel)), low: "0 none", high: "10 worst")
                } header: {
                    questionHeader("How \(isToday ? "is" : "was") the pain \(dayWord)?")
                }
                .listRowBackground(Theme.surface)

                Section {
                    ratingControl("Mobility", value: $mobility, words: RatingWords.mobility(Int(mobility)), low: "0 can't move", high: "10 normal")
                } header: {
                    questionHeader("How well \(isToday ? "can" : "could") you \(bodyPart.moveQuestion) \(dayWord)?")
                }
                .listRowBackground(Theme.surface)

                Section {
                    DatePicker(
                        "Date",
                        selection: $date,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                    .environment(\.calendar, JournalWeek.calendar)
                } footer: {
                    if let clashingEntry {
                        Label("\(clashingEntry.formattedDate) already has an entry. Each day keeps one, so choose another day, or open that day from the journal to change it.", systemImage: Theme.warningIcon)
                            .foregroundStyle(Theme.warning)
                    } else {
                        Text("You can record today or an earlier day, but not a future one.")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .listRowBackground(Theme.surface)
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
            .onChange(of: clashingEntry?.id) {
                if let clashingEntry {
                    AccessibilityNotification.Announcement("\(clashingEntry.formattedDate) already has an entry. Choose another day.").post()
                }
            }
            .onChange(of: transcriber.errorMessage) {
                if let errorMessage = transcriber.errorMessage {
                    AccessibilityNotification.Announcement(errorMessage).post()
                }
            }
        }
    }

    private func questionHeader(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(Color.primary)
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }

    private func ratingControl(_ name: String, value: Binding<Double>, words: (word: String, detail: String), low: String, high: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(Int(value.wrappedValue))")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(Color.accentColor)
                Text(words.word)
                    .font(.headline)
            }
            .accessibilityHidden(true)

            Text(words.detail)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)

            Slider(value: value, in: 0...10, step: 1) {
                Text(name)
            }
            .accessibilityValue("\(Int(value.wrappedValue)) out of 10, \(words.word). \(words.detail)")

            HStack {
                Text(low)
                Spacer()
                Text(high)
            }
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }

    private var dayWord: String {
        if isToday {
            return "today"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return "on \(formatter.string(from: date))"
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
