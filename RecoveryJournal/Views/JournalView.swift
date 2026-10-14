//
//  JournalView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecoveryEntry.date, order: .reverse) private var entries: [RecoveryEntry]

    @State private var isShowingForm = false
    @State private var formEntry: RecoveryEntry?
    @State private var formDate = Date()

    @State private var isChoosingWhichDay = false

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView {
                        Label("Start your first entry", systemImage: "book.pages")
                    } description: {
                        Text("Record how your recovery feels today. It takes less than a minute.")
                    } actions: {
                        Button("New entry") {
                            startNewEntry()
                        }
                    }
                } else {
                    List {
                        ForEach(weeks) { week in
                            Section {
                                ForEach(week.entries) { entry in
                                    NavigationLink {
                                        EntryDetailView(entry: entry)
                                    } label: {
                                        entryRow(entry)
                                    }
                                }
                                .onDelete { offsets in
                                    deleteEntries(at: offsets, from: week.entries)
                                }
                            } header: {
                                ViewThatFits(in: .horizontal) {
                                    HStack {
                                        Text(week.title)
                                        Spacer()
                                        Text("\(week.recordedDays) of \(week.daysSoFar) days")
                                    }
                                    VStack(alignment: .leading) {
                                        Text(week.title)
                                        Text("\(week.recordedDays) of \(week.daysSoFar) days")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        startNewEntry()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .confirmationDialog(
                "You have already recorded today",
                isPresented: $isChoosingWhichDay,
                titleVisibility: .visible
            ) {
                Button("Edit today's entry") {
                    formEntry = todaysEntry
                    isShowingForm = true
                }
                Button("Fill in an earlier day") {
                    formEntry = nil
                    formDate = mostRecentMissedDay()
                    isShowingForm = true
                }
                Button("Cancel", role: .cancel) { }
            }
            .sheet(isPresented: $isShowingForm) {
                EntryFormView(existingEntry: formEntry, initialDate: formDate)
            }
        }
    }

    private var weeks: [JournalWeek] {
        var result: [JournalWeek] = []

        for entry in entries {
            let start = JournalWeek.startOfWeek(for: entry.date)

            if let last = result.last, last.start == start {
                result[result.count - 1].entries.append(entry)
            } else {
                result.append(JournalWeek(start: start, entries: [entry]))
            }
        }

        return result
    }

    private func startNewEntry() {
        if todaysEntry == nil {
            formEntry = nil
            formDate = Date()
            isShowingForm = true
        } else {
            isChoosingWhichDay = true
        }
    }

    private var todaysEntry: RecoveryEntry? {
        entries.first { entry in
            Calendar.current.isDateInToday(entry.date)
        }
    }

    private func mostRecentMissedDay() -> Date {
        let calendar = Calendar.current

        for daysBack in 1...365 {
            let day = calendar.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
            let isRecorded = entries.contains { entry in
                calendar.isDate(entry.date, inSameDayAs: day)
            }
            if isRecorded == false {
                return day
            }
        }

        return calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
    }

    private func entryRow(_ entry: RecoveryEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                Text(entry.formattedDate)
                Text(entry.formattedDate.replacingOccurrences(of: ", ", with: "\n"))
            }
            .font(.headline)

            if entry.note.isEmpty == false {
                Text(entry.note)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    ratingChip("Pain", value: entry.painLevel, tone: .forPain(entry.painLevel))
                    ratingChip("Mobility", value: entry.mobility, tone: .forMobility(entry.mobility))
                }
                VStack(alignment: .leading, spacing: 8) {
                    ratingChip("Pain", value: entry.painLevel, tone: .forPain(entry.painLevel))
                    ratingChip("Mobility", value: entry.mobility, tone: .forMobility(entry.mobility))
                }
            }
        }
    }

    private func ratingChip(_ label: String, value: Int, tone: RatingTone) -> some View {
        Text("\(label) \(value)")
            .font(.caption)
            .foregroundStyle(tone.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tone.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
    }

    private func deleteEntries(at offsets: IndexSet, from section: [RecoveryEntry]) {
        for index in offsets {
            modelContext.delete(section[index])
        }
    }
}

#Preview("With entries") {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let samples = [
        RecoveryEntry(date: .now, note: "Knee felt stiff walking up stairs this morning.", painLevel: 4, mobility: 7),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400), note: "Managed the full set of exercises.", painLevel: 3, mobility: 7),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400 * 10), note: "Rest day, some swelling by evening.", painLevel: 6, mobility: 4),
    ]
    samples.forEach { container.mainContext.insert($0) }

    return JournalView()
        .modelContainer(container)
}

#Preview("Empty") {
    JournalView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self], inMemory: true)
}
