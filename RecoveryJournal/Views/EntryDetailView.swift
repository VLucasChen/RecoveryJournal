//
//  EntryDetailView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct EntryDetailView: View {
    let entry: RecoveryEntry

    @State private var isShowingEditForm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                section("Description") {
                    descriptionCard
                }

                section("Ratings for this day") {
                    HStack(spacing: 12) {
                        ratingCard(
                            "Pain level",
                            value: entry.painLevel,
                            tone: .forPain(entry.painLevel),
                            meaning: "0 is no pain, 10 is the worst"
                        )
                        ratingCard(
                            "Mobility",
                            value: entry.mobility,
                            tone: .forMobility(entry.mobility),
                            meaning: "0 is unable to move, 10 is normal"
                        )
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(entry.date.formatted(.dateTime.day().month(.wide)))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    isShowingEditForm = true
                }
            }
        }
        .sheet(isPresented: $isShowingEditForm) {
            EntryFormView(existingEntry: entry)
        }
    }

    /// A captioned block, so every part of the screen says what it is.
    private func section<Content: View>(
        _ caption: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            content()
        }
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if entry.note.isEmpty {
                Text("No description was recorded for this day.")
                    .foregroundStyle(.secondary)
            } else {
                Text(entry.note)
            }

            if entry.wasTranscribed {
                Divider()

                HStack(spacing: 6) {
                    Image(systemName: "mic.fill")
                        .font(.caption)
                    Text("Transcribed from voice")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func ratingCard(
        _ label: String,
        value: Int,
        tone: RatingTone,
        meaning: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(value)")
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                    .foregroundStyle(tone.color)

                Text("/ 10")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(meaning)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let entry = RecoveryEntry(
        note: "Knee felt stiff walking up stairs this morning, but it loosened after the warm-up. Did the full set without stopping.",
        painLevel: 4,
        mobility: 7,
        wasTranscribed: true
    )
    container.mainContext.insert(entry)

    return NavigationStack {
        EntryDetailView(entry: entry)
    }
    .modelContainer(container)
}
