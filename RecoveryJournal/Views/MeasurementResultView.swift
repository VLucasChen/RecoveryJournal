//
//  MeasurementResultView.swift
//  RecoveryJournal
//

import SwiftUI

struct MeasurementResultView: View {
    let side: ShoulderSide
    let summary: MeasurementSummary
    let previous: ROMMeasurement?

    let onSave: () -> Void
    let onRetake: () -> Void
    let onDiscard: () -> Void

    var body: some View {
        if let reading = summary.reading {
            result(reading)
        } else {
            nothingMeasured
        }
    }

    private func result(_ reading: Double) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Int(reading.rounded()))°")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.accentColor)
                    Text("\(side.title) shoulder, raised out to the side")
                        .font(.headline)
                        .foregroundStyle(Theme.secondaryText)
                }
                .accessibilityElement(children: .combine)

                card("Since last time") {
                    Text(changeText(reading))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(changeColour(reading))
                }

                card("Repetitions") {
                    Text(repetitionsText)
                }

                if summary.issues.isEmpty == false {
                    card("Not counted") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(summary.issues, id: \.self) { issue in
                                Label(issue.explanation, systemImage: "exclamationmark.circle")
                            }
                        }
                        .foregroundStyle(Theme.warning)
                    }
                }

                Text("A progress indicator from your phone camera, not a clinical measurement. Compare it with your own earlier readings rather than with a clinic's.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle("Your reading")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button(action: onSave) {
                    Text("Save to today")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)

                HStack {
                    Button("Measure again", action: onRetake)
                    Spacer()
                    Button("Discard", role: .destructive, action: onDiscard)
                }
            }
            .padding()
            .background(.bar)
        }
    }

    private var repetitionsText: String {
        let peaks = summary.validPeaks
        let counted = peaks.count == 1 ? "1 repetition counted" : "\(peaks.count) repetitions counted"
        guard let lowest = summary.lowestValidPeak, let highest = summary.reading, peaks.count > 1 else {
            return counted + "."
        }
        return "\(counted), reaching \(Int(lowest.rounded()))° to \(Int(highest.rounded()))°. The highest is kept as your reading."
    }

    private func changeText(_ reading: Double) -> String {
        guard let previous else {
            return "This is the first reading for your \(side.title.lowercased()) shoulder."
        }
        let change = Int((reading - previous.peakAngle).rounded())
        let when = previous.formattedDate
        switch change {
        case 0:
            return "The same as on \(when), \(previous.peakText)."
        case 1...:
            return "\(change)° higher than on \(when), when it was \(previous.peakText)."
        default:
            return "\(-change)° lower than on \(when), when it was \(previous.peakText)."
        }
    }

    private func changeColour(_ reading: Double) -> Color {
        guard let previous, reading - previous.peakAngle >= 1 else { return .primary }
        return Color.accentColor
    }

    private var nothingMeasured: some View {
        ContentUnavailableView {
            Label("No repetition could be measured", systemImage: "figure.arms.open")
        } description: {
            VStack(spacing: 8) {
                if summary.issues.isEmpty {
                    Text("The arm needs to rise at least 45 degrees out to the side, slowly, for a repetition to count.")
                } else {
                    ForEach(summary.issues, id: \.self) { issue in
                        Text(issue.explanation)
                    }
                }
                Text("Nothing has been saved.")
                    .font(.footnote)
            }
                .foregroundStyle(Theme.secondaryText)
        } actions: {
            Button("Try again", action: onRetake)
                .buttonStyle(.borderedProminent)
            Button("Close", action: onDiscard)
        }
    }

    private func card<Content: View>(_ caption: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
