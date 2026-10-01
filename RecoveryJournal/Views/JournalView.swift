//
//  JournalView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecoveryEntry.date, order: .reverse) private var entries: [RecoveryEntry]

    @State private var isShowingEntryForm = false

    private var thisWeekEntries: [RecoveryEntry] {
        entries.filter { isThisWeek($0.date) }
    }

    private var earlierEntries: [RecoveryEntry] {
        entries.filter { isThisWeek($0.date) == false }
    }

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
                            isShowingEntryForm = true
                        }
                    }
                } else {
                    List {
                        if thisWeekEntries.isEmpty == false {
                            Section("This week") {
                                ForEach(thisWeekEntries) { entry in
                                    NavigationLink {
                                        EntryDetailView(entry: entry)
                                    } label: {
                                        entryRow(entry)
                                    }
                                }
                                .onDelete { offsets in
                                    deleteEntries(at: offsets, from: thisWeekEntries)
                                }
                            }
                        }

                        if earlierEntries.isEmpty == false {
                            Section("Earlier") {
                                ForEach(earlierEntries) { entry in
                                    NavigationLink {
                                        EntryDetailView(entry: entry)
                                    } label: {
                                        entryRow(entry)
                                    }
                                }
                                .onDelete { offsets in
                                    deleteEntries(at: offsets, from: earlierEntries)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingEntryForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isShowingEntryForm) {
                EntryFormView()
            }
        }
    }

    private func entryRow(_ entry: RecoveryEntry) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.date.formatted(.dateTime.day().month(.wide)))
                    .font(.headline)

                if entry.note.isEmpty == false {
                    Text(entry.note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    ratingChip("Pain", value: entry.painLevel, tone: .forPain(entry.painLevel))
                    ratingChip("Mobility", value: entry.mobility, tone: .forMobility(entry.mobility))
                }
            }

            Spacer()

            if entry.wasTranscribed {
                Image(systemName: "mic.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func ratingChip(_ label: String, value: Int, tone: RatingTone) -> some View {
        Text("\(label) \(value)")
            .font(.caption)
            .foregroundStyle(tone.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tone.color.opacity(0.15), in: Capsule())
    }

    private func deleteEntries(at offsets: IndexSet, from section: [RecoveryEntry]) {
        for index in offsets {
            modelContext.delete(section[index])
        }
    }

    /// An entry counts as "this week" when it falls in the same week of the year as today.
    private func isThisWeek(_ date: Date) -> Bool {
        Calendar.current.isDate(date, equalTo: .now, toGranularity: .weekOfYear)
    }
}

#Preview("With entries") {
    let container = try! ModelContainer(
        for: RecoveryEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let samples = [
        RecoveryEntry(date: .now, note: "Knee felt stiff walking up stairs this morning.", painLevel: 4, mobility: 7, wasTranscribed: true),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400), note: "Managed the full set of exercises.", painLevel: 3, mobility: 7),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400 * 10), note: "Rest day, some swelling by evening.", painLevel: 6, mobility: 4),
    ]
    samples.forEach { container.mainContext.insert($0) }

    return JournalView()
        .modelContainer(container)
}

#Preview("Empty") {
    JournalView()
        .modelContainer(for: RecoveryEntry.self, inMemory: true)
}
