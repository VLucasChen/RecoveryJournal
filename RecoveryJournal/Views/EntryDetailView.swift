//
//  EntryDetailView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct EntryDetailView: View {
    let entry: RecoveryEntry

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var isShowingEditForm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    descriptionCard
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Ratings for this day")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: 12) {
                            painCard
                            mobilityCard
                        }
                    } else {
                        HStack(alignment: .top, spacing: 12) {
                            painCard
                            mobilityCard
                        }
                    }
                }
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(entry.formattedDate)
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

    private var painCard: some View {
        ratingCard(
            "Pain level",
            value: entry.painLevel,
            icon: Theme.painIcon,
            tone: .forPain(entry.painLevel),
            meaning: "0 is no pain, 10 is the worst"
        )
    }

    private var mobilityCard: some View {
        ratingCard(
            "Mobility",
            value: entry.mobility,
            icon: Theme.mobilityIcon,
            tone: .forMobility(entry.mobility),
            meaning: "0 is unable to move, 10 is normal"
        )
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading) {
            if entry.note.isEmpty {
                Text("No description was recorded for this day.")
                    .foregroundStyle(.secondary)
            } else {
                Text(entry.note)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func ratingCard(
        _ label: String,
        value: Int,
        icon: String,
        tone: RatingTone,
        meaning: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(label, systemImage: icon)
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
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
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
        mobility: 7
    )
    container.mainContext.insert(entry)

    return NavigationStack {
        EntryDetailView(entry: entry)
    }
    .modelContainer(container)
}
