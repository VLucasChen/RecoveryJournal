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

    let maker: SummaryMaker

    @State private var isChoosingPeriod = false
    @State private var isShowingNothingYet = false
    @State private var isShowingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("For your clinician")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.secondaryText)
                        Text("A short summary of how you have been")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.accentColor)
                        Text("Pick the days, and AI writes a short summary with every point linked back to what you wrote.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)

                        Button {
                            if SummaryService.isConfigured == false {
                                errorMessage = SummaryError.notConfigured.errorDescription ?? ""
                                isShowingError = true
                            } else if entries.isEmpty {
                                isShowingNothingYet = true
                            } else {
                                isChoosingPeriod = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if maker.isMaking {
                                    ProgressView()
                                        .tint(Theme.onAccent)
                                    Text("Writing your summary...")
                                } else {
                                    Image(systemName: "plus")
                                        .accessibilityHidden(true)
                                    Text("New summary")
                                }
                            }
                            .font(.headline)
                            .foregroundStyle(Theme.onAccent)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.borderless)
                        .disabled(maker.isMaking)
                        .padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Theme.soft, in: RoundedRectangle(cornerRadius: 26))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } footer: {
                    Group {
                        if let problem = maker.automaticProblem {
                            Label(problem, systemImage: Theme.warningIcon)
                                .foregroundStyle(Theme.warning)
                        } else if entries.isEmpty {
                            Text("Record some entries first, then choose which days to summarise.")
                                .foregroundStyle(Theme.secondaryText)
                        } else {
                            Text("Choose which days to summarise. The summary is written by Google Gemini and saved on this phone.")
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                }
                .listRowSeparator(.hidden)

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
            .listStyle(.plain)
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
                .accessibilityHidden(true)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 40, height: 40)
                .background(Theme.soft, in: Circle())

            VStack(alignment: .leading, spacing: 6) {
                Text(summary.periodText)
                    .font(.headline)

                if summary.wasAutomatic {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                            .accessibilityHidden(true)
                        Text("Made automatically")
                    }
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
                }

                Text(summary.overview)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(2)
            }
        }
    }

    private func makeSummary(from start: Date, to end: Date) async {
        do {
            try await maker.make(from: start, to: end, entries: entries, automatically: false, in: modelContext)
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }

    private func deleteSummaries(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(summaries[index])
        }
    }
}

#Preview {
    SummariesView(maker: SummaryMaker())
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
