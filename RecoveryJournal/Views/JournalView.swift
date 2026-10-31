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

    @AppStorage("bodyPart") private var bodyPart = BodyPart.knee
    @AppStorage("injuryDate") private var injuryTime = Date.now.timeIntervalSince1970
    @AppStorage("goal") private var goal = ""

    @State private var isShowingForm = false
    @State private var formEntry: RecoveryEntry?
    @State private var formDate = Date()

    @State private var isChoosingWhichDay = false

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 12) {
                            recoveryHeader
                            if goal.isEmpty == false {
                                goalRow
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                        ContentUnavailableView {
                            Label("Start your first entry", systemImage: "book.pages")
                        } description: {
                            Text("Record how your recovery feels today. It takes less than a minute.")
                                .foregroundStyle(Theme.secondaryText)
                        } actions: {
                            Button("New entry") {
                                startNewEntry()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } else {
                    List {
                        Section {
                            recoveryHeader
                                .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)

                            weekCard
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)

                            if goal.isEmpty == false {
                                goalRow
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            }

                            if todaysEntry == nil {
                                recordTodayButton
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            }
                        }

                        ForEach(weeks) { week in
                            Section {
                                weekHeader(week)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)

                                ForEach(week.entries) { entry in
                                    NavigationLink {
                                        EntryDetailView(entry: entry)
                                    } label: {
                                        entryRow(entry)
                                    }
                                    .accessibilityHint("Opens this day's entry.")
                                    .listRowBackground(Color.clear)
                                }
                                .onDelete { offsets in
                                    deleteEntries(at: offsets, from: week.entries)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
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
                            .accessibilityLabel("Settings")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        startNewEntry()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New entry")
                    .accessibilityHint(todaysEntry == nil ? "Records how today went." : "Today is recorded. Choose to edit it or fill in an earlier day.")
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

    private var recoveryHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(greeting)
                .font(.title2)
                .fontWeight(.bold)
            Text("\(bodyPart.recoveryTitle) · Day \(RecoveryProfile.dayNumber(since: injuryTime))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var goalRow: some View {
        Label(goal, systemImage: "flag")
            .font(.subheadline)
            .foregroundStyle(Theme.secondaryText)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 {
            return "Good morning"
        } else if hour < 18 {
            return "Good afternoon"
        } else {
            return "Good evening"
        }
    }

    private var lastWeek: JournalWeek {
        let start = JournalWeek.calendar.date(byAdding: .day, value: -7, to: thisWeek.start) ?? thisWeek.start
        let lastWeeksEntries = entries.filter { entry in
            JournalWeek.startOfWeek(for: entry.date) == start
        }
        return JournalWeek(start: start, entries: lastWeeksEntries)
    }

    private var painChangeText: String? {
        guard let now = thisWeek.averagePain, let before = lastWeek.averagePain else {
            return nil
        }
        let change = now - before
        if abs(change) < 0.05 {
            return "same as last week"
        }
        let direction = change < 0 ? "down" : "up"
        return "\(direction) \(String(format: "%.1f", abs(change))) on last week"
    }

    private func entryOn(dayOffset: Int) -> RecoveryEntry? {
        let day = JournalWeek.calendar.date(byAdding: .day, value: dayOffset, to: thisWeek.start) ?? thisWeek.start
        return entries.first { entry in
            Calendar.current.isDate(entry.date, inSameDayAs: day)
        }
    }

    private let dayLetters = ["M", "T", "W", "T", "F", "S", "S"]

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Average pain this week")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.secondaryText)

            if let average = thisWeek.averagePain {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        averageNumber(average)
                        averageCaption
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        averageNumber(average)
                        averageCaption
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenAverage(average))
            } else {
                Text("No entries yet this week")
                    .font(.title3)
                    .fontWeight(.semibold)
            }

            weekBars
                .padding(.top, 10)

            if todaysEntry != nil {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .accessibilityHidden(true)
                    Text("Today is recorded")
                }
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.soft, in: RoundedRectangle(cornerRadius: 26))
    }

    private func averageNumber(_ average: Double) -> some View {
        Text(String(format: "%.1f", average))
            .font(.system(.largeTitle, design: .rounded, weight: .heavy))
            .foregroundStyle(Color.accentColor)
    }

    private func spokenAverage(_ average: Double) -> String {
        let number = String(format: "%.1f", average) + " out of 10"
        if let painChangeText {
            return number + ", " + painChangeText
        }
        return number
    }

    private var averageCaption: some View {
        Text("/ 10" + (painChangeText.map { text in " · " + text } ?? ""))
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(Theme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var weekBars: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(0..<7) { dayOffset in
                VStack(spacing: 6) {
                    dayBar(dayOffset)
                    Text(dayLetters[dayOffset])
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(weekBarsDescription)
    }

    private func dayBar(_ dayOffset: Int) -> some View {
        let day = JournalWeek.calendar.date(byAdding: .day, value: dayOffset, to: thisWeek.start) ?? thisWeek.start
        let entry = entryOn(dayOffset: dayOffset)

        return ZStack(alignment: .bottom) {
            if let entry {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.35))
                    .frame(height: max(8, 64 * CGFloat(entry.painLevel) / 10))
            } else if Calendar.current.isDateInToday(day) {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.accentColor.opacity(0.6), style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.surface)
            }
        }
        .frame(height: 64, alignment: .bottom)
    }

    private var weekBarsDescription: String {
        var parts: [String] = []
        let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        for dayOffset in 0..<7 {
            if let entry = entryOn(dayOffset: dayOffset) {
                parts.append("\(names[dayOffset]) pain \(entry.painLevel)")
            }
        }
        if parts.isEmpty {
            return "No entries yet this week"
        }
        return "Pain this week: " + parts.joined(separator: ", ")
    }

    private var recordTodayButton: some View {
        Button {
            startNewEntry()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .accessibilityHidden(true)
                Text("Record today")
            }
            .font(.headline)
            .foregroundStyle(Theme.onAccent)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.borderless)
        .accessibilityHint("Opens a new entry for today.")
    }

    @ScaledMetric(relativeTo: .headline) private var painCircleSize: CGFloat = 44

    private func weekHeader(_ week: JournalWeek) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(week.title)
                Spacer()
                Text(week.progressText)
            }
            VStack(alignment: .leading) {
                Text(week.title)
                Text(week.progressText)
            }
        }
        .font(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(Theme.secondaryText)
        .padding(.top, 16)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func entryRow(_ entry: RecoveryEntry) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(entry.painLevel)")
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .frame(width: min(painCircleSize, 80), height: min(painCircleSize, 80))
                .background(Theme.soft, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                ViewThatFits(in: .horizontal) {
                    Text(entry.formattedDate)
                    Text(entry.formattedDate.replacingOccurrences(of: ", ", with: "\n"))
                }
                .font(.headline)

                if entry.note.isEmpty == false {
                    Text(entry.note)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                }

                Text("Pain \(entry.painLevel) · Mobility \(entry.mobility)")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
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
