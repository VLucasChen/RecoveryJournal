//
//  SummaryDetailView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SummaryDetailView: View {
    let summary: RecoverySummary

    @Query private var entries: [RecoveryEntry]
    @Query private var measurements: [ROMMeasurement]

    @State private var expandedPoints: Set<UUID> = []

    var body: some View {
        List {
            Section {
                Text(summary.overview)
            } header: {
                Label("Overview", systemImage: "sparkles")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            if let changes = summary.changesSinceLast {
                Section {
                    Text(changes)
                } header: {
                    Label("Since your last summary", systemImage: "arrow.left.arrow.right")
                        .foregroundStyle(Theme.secondaryText)
                } footer: {
                    Text(comparisonNote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .listRowBackground(Theme.surface)
            }

            ForEach(summary.points) { point in
                Section {
                    Button {
                        toggle(point)
                    } label: {
                        pointRow(point)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityValue(expandedPoints.contains(point.id) ? "Expanded" : "Collapsed")
                    .accessibilityHint(expandedPoints.contains(point.id) ? "Hides the days this point came from." : "Shows the days this point came from, with the words it is based on.")

                    if expandedPoints.contains(point.id) {
                        ForEach(point.sources) { source in
                            if let entry = entry(for: source) {
                                NavigationLink {
                                    EntryDetailView(entry: entry)
                                } label: {
                                    sourceRow(source, entry: entry)
                                }
                            } else {
                                deletedSourceRow(source)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }

            Section {
            } footer: {
                Text("Written by AI from your entries. Tap a point to see the days it came from, with the words it is based on highlighted, so you can check it against what you wrote. Talk to your clinician about anything important.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(summary.periodText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(
                    item: JournalExport.text(for: summary, entries: entries, measurements: measurements),
                    subject: Text("Recovery summary, \(summary.periodText)"),
                    preview: SharePreview("Recovery summary, \(summary.periodText)")
                ) {
                    Image(systemName: "square.and.arrow.up")
                        .accessibilityLabel("Share summary")
                }
            }
        }
    }

    // This comparison is written from the earlier summary's text, not from entries,
    // so unlike the points below it has nothing to tap and check.
    private var comparisonNote: String {
        let compared: String
        if let previousPeriodText = summary.previousPeriodText {
            compared = "Compared with your summary for \(previousPeriodText)"
        } else {
            compared = "Compared with your previous summary"
        }
        return "\(compared). It is based on that summary's text, not on your entries, so it has no days to tap and check."
    }

    private func entry(for source: SummarySource) -> RecoveryEntry? {
        entries.first { entry in
            entry.id == source.entryID
        }
    }

    private func toggle(_ point: SummaryPoint) {
        if expandedPoints.contains(point.id) {
            expandedPoints.remove(point.id)
        } else {
            expandedPoints.insert(point.id)
        }
    }

    private func pointRow(_ point: SummaryPoint) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(point.text)
                    .font(.headline)

                Text(sourceCountText(point.sources.count))
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }

            Spacer()

            Image(systemName: expandedPoints.contains(point.id) ? "chevron.up" : "chevron.down")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
    }

    private func sourceRow(_ source: SummarySource, entry: RecoveryEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(dayText(entry.date))
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)

            if source.quote.isEmpty {
                Text("From the ratings that day: pain \(entry.painLevel), mobility \(entry.mobility)")
                    .font(.subheadline)
            } else if entry.note.contains(source.quote) {
                Text(highlighted(source.quote, in: entry.note))
                    .font(.subheadline)
            } else {
                Text("\"\(source.quote)\"")
                    .font(.subheadline)
                    .italic()
                Text("This entry has been edited since the summary was written.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }

    private func deletedSourceRow(_ source: SummarySource) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(dayText(source.entryDate))
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)

            if source.quote.isEmpty == false {
                Text("\"\(source.quote)\"")
                    .font(.subheadline)
                    .italic()
            }

            Text("This entry has since been deleted.")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private func highlighted(_ quote: String, in note: String) -> AttributedString {
        var text = AttributedString(note)
        if let range = text.range(of: quote) {
            text[range].font = .subheadline.bold()
            text[range].foregroundColor = .accentColor
            text[range].backgroundColor = Color.accentColor.opacity(0.15)
        }
        return text
    }

    private func sourceCountText(_ count: Int) -> String {
        if count == 0 {
            return "Based on the period as a whole."
        }
        if count == 1 {
            return "From 1 day. Tap to see where."
        }
        return "From \(count) days. Tap to see where."
    }

    private func dayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM"
        return formatter.string(from: date)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let entry = RecoveryEntry(note: "Knee felt stiff walking up stairs this morning.", painLevel: 4, mobility: 7)
    container.mainContext.insert(entry)

    let summary = RecoverySummary(
        periodStart: .now.addingTimeInterval(-6 * 86_400),
        periodEnd: .now,
        overview: "Pain eased through the week while mobility improved.",
        points: [
            SummaryPoint(
                text: "Stairs were still stiff.",
                sources: [SummarySource(entryID: entry.id, entryDate: entry.date, quote: "stiff walking up stairs")]
            )
        ]
    )
    container.mainContext.insert(summary)

    return NavigationStack {
        SummaryDetailView(summary: summary)
    }
    .modelContainer(container)
}
