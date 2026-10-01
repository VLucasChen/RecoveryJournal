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
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    statCard("Pain", value: entry.painLevel, tone: .forPain(entry.painLevel))
                    statCard("Mobility", value: entry.mobility, tone: .forMobility(entry.mobility))
                }

                if entry.note.isEmpty == false {
                    noteCard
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

    private func statCard(_ label: String, value: Int, tone: RatingTone) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("\(value)")
                .font(.largeTitle)
                .fontWeight(.semibold)
                .foregroundStyle(tone.color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(entry.note)
                .frame(maxWidth: .infinity, alignment: .leading)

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
