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
    @State private var isChoosingPeriod = false
    @State private var isShowingNothingYet = false
    @State private var isShowingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.title)
                        Text("Summaries for your clinician")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("Pick the days, and AI writes a short summary with every point linked back to what you wrote.")
                            .font(.subheadline)

                        Button {
                            if entries.isEmpty {
                                isShowingNothingYet = true
                            } else {
                                isChoosingPeriod = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if isMaking {
                                    ProgressView()
                                    Text("Writing your summary...")
                                } else {
                                    Image(systemName: "plus")
                                    Text("New summary")
                                }
                            }
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color("BrandEnd"))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.borderless)
                        .disabled(isMaking)
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 8)
                    .listRowBackground(Theme.brandGradient)
                } footer: {
                    if entries.isEmpty {
                        Text("Record some entries first, then choose which days to summarise.")
                    } else {
                        Text("Choose which days to summarise. The summary is written by Google Gemini and saved on this phone.")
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
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Summaries")
            .sheet(isPresented: $isChoosingPeriod) {
                NewSummaryView { start, end in
                    Task {
                        await makeSummary(from: start, to: end)
                    }
                }
            }
            .alert("Not enough to summarise", isPresented: $isShowingNothingYet) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("There are no entries yet. Record how a few days went, then come back to summarise them.")
            }
            .alert("Couldn't make a summary", isPresented: $isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func summaryRow(_ summary: RecoverySummary) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 40, height: 40)
                .background(Color.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 6) {
                Text(summary.periodText)
                    .font(.headline)

                Text(summary.overview)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    private func makeSummary(from start: Date, to end: Date) async {
        let sentEntries = RecoverySummary.entries(entries, from: start, to: end)
        if sentEntries.isEmpty {
            return
        }

        isMaking = true
        do {
            let response = try await SummaryService().summarise(sentEntries, from: start, to: end)
            let summary = RecoverySummary(
                periodStart: Calendar.current.startOfDay(for: start),
                periodEnd: Calendar.current.startOfDay(for: end),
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
}

#Preview {
    SummariesView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self], inMemory: true)
}
