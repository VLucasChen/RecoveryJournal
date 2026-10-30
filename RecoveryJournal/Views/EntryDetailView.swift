//
//  EntryDetailView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct EntryDetailView: View {
    let entry: RecoveryEntry

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \ROMMeasurement.date) private var measurements: [ROMMeasurement]

    @State private var isShowingEditForm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityAddTraits(.isHeader)
                    descriptionCard
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Ratings for this day")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityAddTraits(.isHeader)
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

                if measurementsThatDay.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Shoulder movement measured this day")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(measurementsThatDay) { measurement in
                            measurementCard(measurement)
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

    private var measurementsThatDay: [ROMMeasurement] {
        measurements.filter { measurement in
            Calendar.current.isDate(measurement.date, inSameDayAs: entry.date)
        }
    }

    private func measurementCard(_ measurement: ROMMeasurement) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("\(measurement.side.title) shoulder", systemImage: "figure.arms.open")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)

            Text(measurement.peakText)
                .font(.largeTitle)
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentColor)

            Text(measurement.repetitionsText)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private var painCard: some View {
        ratingCard(
            "Pain level",
            value: entry.painLevel,
            icon: Theme.painIcon,
            meaning: "0 is no pain, 10 is the worst"
        )
    }

    private var mobilityCard: some View {
        ratingCard(
            "Mobility",
            value: entry.mobility,
            icon: Theme.mobilityIcon,
            meaning: "0 is unable to move, 10 is normal"
        )
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading) {
            if entry.note.isEmpty {
                Text("No description was recorded for this day.")
                    .foregroundStyle(Theme.secondaryText)
            } else {
                Text(entry.note)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private func ratingCard(
        _ label: String,
        value: Int,
        icon: String,
        meaning: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(label, systemImage: icon)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(value)")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(Color.accentColor)

                Text("/ 10")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            Text(meaning)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value) out of 10. \(meaning).")
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self,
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
