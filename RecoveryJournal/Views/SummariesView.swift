//
//  SummariesView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SummariesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecoverySummary.createdAt, order: .reverse) private var summaries: [RecoverySummary]
    @Query(sort: \RecoveryEntry.date) private var entries: [RecoveryEntry]

    @State private var isMaking = false
    @State private var isShowingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        Task {
                            await makeSummary()
                        }
                    } label: {
                        if isMaking {
                            HStack(spacing: 12) {
                                ProgressView()
                                Text("Writing your summary...")
                            }
                        } else {
                            Label("Summarise the last 7 days", systemImage: "sparkles")
                        }
                    }
                    .disabled(isMaking || entriesToSummarise.isEmpty)
                } footer: {
                    if entriesToSummarise.isEmpty {
                        Text("Record at least one day in the last 7 days to make a summary.")
                    } else {
                        Text("The descriptions and ratings from \(daysText(entriesToSummarise.count)) are sent to Google Gemini to write the summary. The summary is then saved on this phone.")
                    }
                }

                if summaries.isEmpty == false {
                    Section("Your summaries") {
                        ForEach(summaries) { summary in
                            NavigationLink {
                                SummaryDetailView(summary: summary)
                            } label: {
                                summaryRow(summary)
                            }
                        }
                        .onDelete(perform: deleteSummaries)
                    }
                }
            }
            .navigationTitle("Summaries")
            .alert("Couldn't make a summary", isPresented: $isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var entriesToSummarise: [RecoveryEntry] {
        guard let earliest = TrendRange.week.earliestDate else {
            return entries
        }
        return entries.filter { entry in
            entry.date >= earliest
        }
    }

    private func summaryRow(_ summary: RecoverySummary) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(summary.periodText)
                .font(.headline)

            Text(summary.overview)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func makeSummary() async {
        let sentEntries = entriesToSummarise
        let start = TrendRange.week.earliestDate ?? Date()
        let end = Date()

        isMaking = true
        do {
            let response = try await SummaryService().summarise(sentEntries, from: start, to: end)
            let summary = RecoverySummary(
                periodStart: start,
                periodEnd: end,
                overview: response.overview,
                points: makePoints(from: response, sentEntries: sentEntries)
            )
            modelContext.insert(summary)
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
        isMaking = false
    }

    private func makePoints(from response: SummaryResponse, sentEntries: [RecoveryEntry]) -> [SummaryPoint] {
        var points: [SummaryPoint] = []

        for point in response.points {
            var sources: [SummarySource] = []
            for source in point.sources {
                let matchingEntry = sentEntries.first { entry in
                    entry.id.uuidString == source.entryId
                }
                if let matchingEntry {
                    sources.append(SummarySource(entryID: matchingEntry.id, entryDate: matchingEntry.date, quote: source.quote))
                }
            }
            points.append(SummaryPoint(text: point.text, sources: sources))
        }
        return points
    }

    private func deleteSummaries(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(summaries[index])
        }
    }

    private func daysText(_ count: Int) -> String {
        if count == 1 {
            return "1 day"
        }
        return "\(count) days"
    }
}

#Preview {
    SummariesView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self], inMemory: true)
}
