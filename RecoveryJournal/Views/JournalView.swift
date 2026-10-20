//
//  JournalView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecoveryEntry.date, order: .reverse) private var entries: [RecoveryEntry]
    @Environment(ReminderRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        Section {
                            weekProgressCard
                        }
                        .listRowBackground(Theme.brandGradient)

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
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Theme.background)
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
            .onChange(of: router.wantsNewEntry, initial: true) {
                if router.wantsNewEntry {
                    router.wantsNewEntry = false
                    startNewEntry()
                }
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

    private var thisWeek: JournalWeek {
        let start = JournalWeek.startOfWeek(for: Date())
        let thisWeeksEntries = entries.filter { entry in
            JournalWeek.startOfWeek(for: entry.date) == start
        }
        return JournalWeek(start: start, entries: thisWeeksEntries)
    }

    @ScaledMetric(relativeTo: .headline) private var ringSize: CGFloat = 68

    private var weekProgress: Double {
        Double(thisWeek.recordedDays) / Double(max(thisWeek.daysSoFar, 1))
    }

    private var weekProgressCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    progressRing
                    progressText
                }
                .accessibilityElement(children: .combine)
            } else {
                HStack(spacing: 16) {
                    progressRing
                    progressText
                }
                .accessibilityElement(children: .combine)
            }

            if todaysEntry == nil {
                Button {
                    startNewEntry()
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "square.and.pencil")
                        Text("Record today")
                    }
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.onGradientButtonText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.borderless)
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 8)
    }

    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 8)
            Circle()
                .trim(from: 0, to: weekProgress)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(thisWeek.recordedDays)/\(thisWeek.daysSoFar)")
                .font(.headline)
                .minimumScaleFactor(0.5)
                .padding(8)
        }
        .frame(width: min(ringSize, 120), height: min(ringSize, 120))
    }

    private var progressText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("This week")
                .font(.title3)
                .fontWeight(.semibold)
            Text("\(thisWeek.recordedDays) of \(thisWeek.daysSoFar) days recorded")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            if todaysEntry != nil {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Today is recorded")
                }
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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
                    ratingChip("Pain", value: entry.painLevel, icon: Theme.painIcon, tone: .forPain(entry.painLevel))
                    ratingChip("Mobility", value: entry.mobility, icon: Theme.mobilityIcon, tone: .forMobility(entry.mobility))
                }
                VStack(alignment: .leading, spacing: 8) {
                    ratingChip("Pain", value: entry.painLevel, icon: Theme.painIcon, tone: .forPain(entry.painLevel))
                    ratingChip("Mobility", value: entry.mobility, icon: Theme.mobilityIcon, tone: .forMobility(entry.mobility))
                }
            }
        }
    }

    private func ratingChip(_ label: String, value: Int, icon: String, tone: RatingTone) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text("\(label) \(value)")
        }
            .font(.caption)
            .fontWeight(.medium)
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
        for: RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let samples = [
        RecoveryEntry(date: .now, note: "Knee felt stiff walking up stairs this morning.", painLevel: 4, mobility: 7),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400), note: "Managed the full set of exercises.", painLevel: 3, mobility: 7),
        RecoveryEntry(date: .now.addingTimeInterval(-86_400 * 10), note: "Rest day, some swelling by evening.", painLevel: 6, mobility: 4),
    ]
    samples.forEach { container.mainContext.insert($0) }

    return JournalView()
        .environment(ReminderRouter())
        .modelContainer(container)
}

#Preview("Empty") {
    JournalView()
        .environment(ReminderRouter())
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
