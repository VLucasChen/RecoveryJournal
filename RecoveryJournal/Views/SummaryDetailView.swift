//
//  SummaryDetailView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SummaryDetailView: View {
    let summary: RecoverySummary

    @Query private var entries: [RecoveryEntry]

    var body: some View {
        List {
            Section("Overview") {
                Text(summary.overview)
            }

            ForEach(summary.points) { point in
                Section {
                    Text(point.text)
                        .font(.headline)

                    ForEach(point.sources) { source in
                        if let entry = entry(for: source) {
                            NavigationLink {
                                EntryDetailView(entry: entry)
                            } label: {
                                sourceLabel(source)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                sourceLabel(source)
                                Text("This entry has since been deleted.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            Section {
            } footer: {
                Text("Written by AI from your entries. Each point lists the days it came from, so you can check it against what you wrote. Talk to your clinician about anything important.")
            }
        }
        .navigationTitle(summary.periodText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(
                    item: JournalExport.text(for: summary, entries: entries),
                    subject: Text("Recovery summary, \(summary.periodText)"),
                    preview: SharePreview("Recovery summary, \(summary.periodText)")
                ) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }

    private func entry(for source: SummarySource) -> RecoveryEntry? {
        entries.first { entry in
            entry.id == source.entryID
        }
    }

    private func sourceLabel(_ source: SummarySource) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(dayText(source.entryDate))
                .font(.caption)
                .foregroundStyle(.secondary)

            if source.quote.isEmpty {
                Text("From the ratings that day")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("\"\(source.quote)\"")
                    .font(.subheadline)
                    .italic()
            }
        }
    }

    private func dayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM"
        return formatter.string(from: date)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self,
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
