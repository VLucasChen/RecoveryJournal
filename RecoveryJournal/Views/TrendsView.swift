//
//  TrendsView.swift
//  RecoveryJournal
//

import Charts
import SwiftData
import SwiftUI

struct TrendsView: View {
    @Query(sort: \RecoveryEntry.date) private var entries: [RecoveryEntry]
    @Query(sort: \ROMMeasurement.date) private var measurements: [ROMMeasurement]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var range = TrendRange.week
    @State private var isMeasuring = false
    @State private var touchedDate: Date?
    @State private var selectedDay: Date?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Period", selection: $range) {
                        ForEach(TrendRange.allCases) { range in
                            Text(range.title).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)

                    chartCard

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: 12) {
                            averagePainCard
                            averageMobilityCard
                        }
                    } else {
                        HStack(spacing: 12) {
                            averagePainCard
                            averageMobilityCard
                        }
                    }

                    statCard("Days recorded", value: "\(entriesInRange.count)", icon: "calendar", color: .accentColor)

                    measurementCard
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Trends")
            .fullScreenCover(isPresented: $isMeasuring) {
                MeasureView()
            }
            .onChange(of: touchedDate) {
                if let touchedDate {
                    selectedDay = nearestRecordedDay(to: touchedDate)
                }
            }
            .onChange(of: range) {
                selectedDay = nil
            }
            .sensoryFeedback(.selection, trigger: selectedDay)
        }
    }

    private var measurementCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Shoulder movement", systemImage: "figure.arms.open")
                .font(.headline)

            if let latest = measurementDays.last {
                Text("Highest reading on \(dayText(latest.date)): \(Int(latest.peak.rounded()))° with your \(latest.side.title.lowercased()) shoulder.")
                    .font(.subheadline)

                if measurementDays.count >= 2 {
                    measurementChart
                    Text("Each point is the highest reading that day. The bar behind it shows the range across that day's repetitions.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    Text("Measure again on another day and the change will be charted here.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
            } else if measurements.isEmpty {
                Text("Measure how far you can raise your arm out to the side, using the front camera. Nothing is filmed or saved, only the angle.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            } else {
                Text("No measurements in the \(range.title.lowercased()). Choose All to see earlier ones.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            Button {
                isMeasuring = true
            } label: {
                Label("Measure now", systemImage: "camera.viewfinder")
            }
            .buttonStyle(.borderedProminent)
            .accessibilityHint("Opens the front camera to measure how far you can raise your arm.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private var measurementChart: some View {
        Chart {
            ForEach(measurementDays) { day in
                RuleMark(
                    x: .value("Day", day.date),
                    yStart: .value("Lowest repetition", day.lowest),
                    yEnd: .value("Highest repetition", day.peak)
                )
                .lineStyle(StrokeStyle(lineWidth: 10, lineCap: .round))
                .foregroundStyle(by: .value("Shoulder", day.side.title + " shoulder"))
                .opacity(0.25)
                .accessibilityHidden(true)

                LineMark(
                    x: .value("Day", day.date),
                    y: .value("Degrees", day.peak),
                    series: .value("Side", day.side.rawValue)
                )
                .foregroundStyle(by: .value("Shoulder", day.side.title + " shoulder"))
                .accessibilityHidden(true)

                PointMark(
                    x: .value("Day", day.date),
                    y: .value("Degrees", day.peak)
                )
                .foregroundStyle(by: .value("Shoulder", day.side.title + " shoulder"))
                .symbolSize(60)
                .accessibilityLabel(dayText(day.date))
                .accessibilityValue("\(day.side.title) shoulder, highest \(Int(day.peak.rounded())) degrees")
            }
        }
        .chartForegroundStyleScale(["Left shoulder": Theme.chartSecondary, "Right shoulder": Color.accentColor])
        .chartYScale(domain: 0...180)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 90, 180]) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let degrees = value.as(Int.self) {
                        Text("\(degrees)°")
                    }
                }
            }
        }
        .chartXScale(domain: firstChartDay...lastChartDay)
        .chartXAxis {
            AxisMarks(values: labels(for: uniqueDays(measurementDays.map { day in day.date }))) { value in
                AxisGridLine()
                AxisValueLabel(anchor: .top) {
                    if let date = value.as(Date.self) {
                        Text(axisLabel(date))
                    }
                }
            }
        }
        .frame(height: dynamicTypeSize.isAccessibilitySize ? 280 : 200)
    }

    private var measurementDays: [MeasurementDay] {
        var best: [MeasurementDay] = []

        for measurement in measurements {
            if let earliest = range.earliestDate, measurement.date < earliest {
                continue
            }
            let day = startOfDay(measurement.date)
            let reading = MeasurementDay(date: day, side: measurement.side, peak: measurement.peakAngle, lowest: measurement.lowestValidPeak)

            let index = best.firstIndex { other in
                other.date == day && other.side == measurement.side
            }
            if let index {
                if measurement.peakAngle > best[index].peak {
                    best[index] = reading
                }
            } else {
                best.append(reading)
            }
        }

        return best.sorted { first, second in first.date < second.date }
    }

    private var timelineDays: [Date] {
        uniqueDays(recordedDays + measurementDays.map { day in day.date })
    }

    private func uniqueDays(_ days: [Date]) -> [Date] {
        var result: [Date] = []
        for day in days.sorted() where result.contains(day) == false {
            result.append(day)
        }
        return result
    }

    private func dayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE d MMMM"
        return formatter.string(from: date)
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if entries.isEmpty {
                emptyMessage(
                    "Nothing recorded yet",
                    detail: "Once you have recorded a couple of days, your pain and mobility are charted here."
                )
            } else if entriesInRange.isEmpty {
                emptyMessage(
                    "Nothing in this period",
                    detail: "You have entries, but none in the \(range.title.lowercased()). Choose All to see them."
                )
            } else if entriesInRange.count < 2 {
                emptyMessage(
                    "Only one day so far",
                    detail: "A line needs two days to join up. Record another day and the trend appears here."
                )
            } else {
                Text(chartedSpan)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)

                chart
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Pain and mobility chart, \(chartedSpan)")
                    .accessibilityValue(spokenSelectedDay)
                    .accessibilityHint("Swipe up or down to move from day to day.")
                    .accessibilityAdjustableAction { direction in
                        moveSelectedDay(direction)
                    }

                if hasSkippedDays {
                    Text("A dashed line crosses days with no entry.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }

                selectedDayPanel
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private var chart: some View {
        Chart {
            ForEach(segments) { segment in
                LineMark(
                    x: .value("Day", segment.startDay),
                    y: .value("Score", segment.startScore),
                    series: .value("Segment", segment.id)
                )
                .foregroundStyle(by: .value("Measure", segment.measure))
                .lineStyle(StrokeStyle(lineWidth: lineWidth(for: segment), dash: segment.skipsDays ? [5, 4] : []))

                LineMark(
                    x: .value("Day", segment.endDay),
                    y: .value("Score", segment.endScore),
                    series: .value("Segment", segment.id)
                )
                .foregroundStyle(by: .value("Measure", segment.measure))
                .lineStyle(StrokeStyle(lineWidth: lineWidth(for: segment), dash: segment.skipsDays ? [5, 4] : []))
            }

            ForEach(entriesInRange) { entry in
                PointMark(
                    x: .value("Day", startOfDay(entry.date)),
                    y: .value("Score", entry.mobility)
                )
                .foregroundStyle(by: .value("Measure", "Mobility"))
                .symbolSize(120)

                PointMark(
                    x: .value("Day", startOfDay(entry.date)),
                    y: .value("Score", entry.painLevel)
                )
                .foregroundStyle(by: .value("Measure", "Pain"))
                .symbolSize(40)
            }

            if let selectedDay {
                RuleMark(x: .value("Selected day", selectedDay))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 2))
            }
        }
        .chartXSelection(value: $touchedDate)
        .chartForegroundStyleScale(["Pain": Color.accentColor, "Mobility": Theme.chartSecondary])
        .chartYScale(domain: 0...10)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 5, 10])
        }
        .chartXScale(domain: firstChartDay...lastChartDay)
        .chartXAxis {
            AxisMarks(values: labels(for: recordedDays)) { value in
                AxisGridLine()
                AxisValueLabel(anchor: .top) {
                    if let date = value.as(Date.self) {
                        Text(axisLabel(date))
                    }
                }
            }
        }
        .frame(height: dynamicTypeSize.isAccessibilitySize ? 320 : 220)
    }

    @ViewBuilder
    private var selectedDayPanel: some View {
        if let selectedDay, let entry = entry(on: selectedDay) {
            VStack(alignment: .leading, spacing: 8) {
                Text(entry.formattedDate)
                    .font(.headline)

                Text("Pain \(entry.painLevel) · Mobility \(entry.mobility)")
                    .font(.subheadline)
                    .foregroundStyle(Color.accentColor)

                ForEach(measurements(on: selectedDay)) { measurement in
                    Text("\(measurement.side.title) shoulder \(measurement.peakText)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }

                if entry.note.isEmpty == false {
                    Text(entry.note)
                        .font(.subheadline)
                        .lineLimit(3)
                }

                NavigationLink {
                    EntryDetailView(entry: entry)
                } label: {
                    Label("Open this day", systemImage: "arrow.right.circle")
                        .font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 16))
        } else {
            Label("Touch or drag along the chart to see a day.", systemImage: "hand.tap")
                .accessibilityHidden(true)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private var spokenSelectedDay: String {
        guard let selectedDay, let entry = entry(on: selectedDay) else {
            return "No day chosen"
        }
        return "\(dayText(selectedDay)), pain \(entry.painLevel), mobility \(entry.mobility)"
    }

    private func moveSelectedDay(_ direction: AccessibilityAdjustmentDirection) {
        let days = recordedDays
        guard let selectedDay, let index = days.firstIndex(of: selectedDay) else {
            self.selectedDay = direction == .increment ? days.first : days.last
            return
        }
        if direction == .increment && index + 1 < days.count {
            self.selectedDay = days[index + 1]
        } else if direction == .decrement && index > 0 {
            self.selectedDay = days[index - 1]
        }
    }

    private func nearestRecordedDay(to date: Date) -> Date? {
        recordedDays.min { first, second in
            abs(first.timeIntervalSince(date)) < abs(second.timeIntervalSince(date))
        }
    }

    private func entry(on day: Date) -> RecoveryEntry? {
        entriesInRange.first { entry in
            startOfDay(entry.date) == day
        }
    }

    private func measurements(on day: Date) -> [ROMMeasurement] {
        measurements.filter { measurement in
            startOfDay(measurement.date) == day
        }
    }

    private var averagePainCard: some View {
        statCard("Average pain", value: averageText(of: entriesInRange.map { entry in entry.painLevel }), icon: Theme.painIcon, color: .accentColor)
    }

    private var averageMobilityCard: some View {
        statCard("Average mobility", value: averageText(of: entriesInRange.map { entry in entry.mobility }), icon: Theme.mobilityIcon, color: Theme.chartSecondary)
    }

    private func emptyMessage(_ title: String, detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.xyaxis.line")
                .font(.largeTitle)
                .foregroundStyle(Color.accentColor)

            Text(title)
                .font(.headline)

            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func statCard(_ label: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label {
                Text(label)
                    .foregroundStyle(Theme.secondaryText)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(color)
            }
            .font(.subheadline)

            Text(value)
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .foregroundStyle(Color.accentColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private var entriesInRange: [RecoveryEntry] {
        guard let earliest = range.earliestDate else {
            return entries
        }
        return entries.filter { entry in
            entry.date >= earliest
        }
    }

    private var recordedDays: [Date] {
        entriesInRange.map { entry in
            startOfDay(entry.date)
        }
    }

    private var spansMoreThanAMonth: Bool {
        guard let first = timelineDays.first, let last = timelineDays.last else {
            return false
        }
        let days = Calendar.current.dateComponents([.day], from: first, to: last).day ?? 0
        return days > 31
    }

    private var segments: [ChartSegment] {
        var mobilityLines: [ChartSegment] = []
        var painLines: [ChartSegment] = []
        if entriesInRange.count < 2 {
            return []
        }

        for index in 1..<entriesInRange.count {
            let before = entriesInRange[index - 1]
            let after = entriesInRange[index]
            let startDay = startOfDay(before.date)
            let endDay = startOfDay(after.date)
            let daysApart = Calendar.current.dateComponents([.day], from: startDay, to: endDay).day ?? 1

            mobilityLines.append(ChartSegment(
                measure: "Mobility",
                startDay: startDay, startScore: before.mobility,
                endDay: endDay, endScore: after.mobility,
                skipsDays: daysApart > 1
            ))
            painLines.append(ChartSegment(
                measure: "Pain",
                startDay: startDay, startScore: before.painLevel,
                endDay: endDay, endScore: after.painLevel,
                skipsDays: daysApart > 1
            ))
        }
        return mobilityLines + painLines
    }

    private func lineWidth(for segment: ChartSegment) -> CGFloat {
        if segment.measure == "Mobility" {
            return 6
        }
        return 2
    }

    private var hasSkippedDays: Bool {
        segments.contains { segment in
            segment.skipsDays
        }
    }

    private func labels(for days: [Date]) -> [Date] {
        guard let first = days.first, let last = days.last else {
            return []
        }

        var maximumLabels = 7
        if spansMoreThanAMonth || dynamicTypeSize.isAccessibilitySize {
            maximumLabels = 4
        }
        let smallestGap = last.timeIntervalSince(first) / Double(maximumLabels - 1)

        var result = [first]
        for day in days {
            if let previous = result.last, day.timeIntervalSince(previous) >= smallestGap {
                result.append(day)
            }
        }

        if let previous = result.last, previous != last {
            if result.count > 1 && last.timeIntervalSince(previous) < smallestGap {
                result.removeLast()
            }
            result.append(last)
        }
        return result
    }

    private var edgeSpace: TimeInterval {
        guard let first = timelineDays.first, let last = timelineDays.last else {
            return 0
        }
        let halfADay: TimeInterval = 12 * 60 * 60
        return max(halfADay, last.timeIntervalSince(first) * 0.08)
    }

    private var firstChartDay: Date {
        let first = timelineDays.first ?? Date()
        return first.addingTimeInterval(-edgeSpace)
    }

    private var lastChartDay: Date {
        let last = timelineDays.last ?? Date()
        return last.addingTimeInterval(edgeSpace)
    }

    private var chartedSpan: String {
        guard let first = recordedDays.first, let last = recordedDays.last else {
            return ""
        }

        let formatter = DateFormatter()
        let thisYear = Calendar.current.component(.year, from: Date())
        if Calendar.current.component(.year, from: first) == thisYear {
            formatter.dateFormat = "d MMM"
        } else {
            formatter.dateFormat = "d MMM yyyy"
        }
        return "\(formatter.string(from: first)) to \(formatter.string(from: last))"
    }

    private func averageText(of scores: [Int]) -> String {
        if scores.isEmpty {
            return "-"
        }

        var total = 0
        for score in scores {
            total += score
        }
        return String(format: "%.1f", Double(total) / Double(scores.count))
    }

    private func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    private func axisLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        if spansMoreThanAMonth {
            formatter.dateFormat = "d MMM"
        } else {
            formatter.dateFormat = "d"
        }
        return formatter.string(from: date)
    }
}

struct MeasurementDay: Identifiable {
    let date: Date
    let side: ShoulderSide
    let peak: Double
    let lowest: Double

    var id: String { "\(date.timeIntervalSince1970)-\(side.rawValue)" }
}

struct ChartSegment: Identifiable {
    // Built from the segment's own values so it stays the same between redraws.
    // A random id would make the chart treat every redraw as all-new lines.
    var id: String { "\(measure)-\(startDay.timeIntervalSince1970)-\(endDay.timeIntervalSince1970)" }
    let measure: String
    let startDay: Date
    let startScore: Int
    let endDay: Date
    let endScore: Int
    let skipsDays: Bool
}

enum TrendRange: CaseIterable, Identifiable {
    case week
    case month
    case all

    var id: Self { self }

    var title: String {
        switch self {
        case .week: "Last 7 days"
        case .month: "Last 30 days"
        case .all: "All"
        }
    }

    var earliestDate: Date? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        switch self {
        case .week:
            return calendar.date(byAdding: .day, value: -6, to: today)
        case .month:
            return calendar.date(byAdding: .day, value: -29, to: today)
        case .all:
            return nil
        }
    }
}

#Preview("With data") {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let samples = [(-6, 6, 3), (-5, 5, 4), (-4, 4, 5), (-1, 4, 7), (0, 3, 7)]
    for (daysAgo, pain, mobility) in samples {
        let date = Calendar.current.date(byAdding: .day, value: daysAgo, to: Date()) ?? Date()
        container.mainContext.insert(RecoveryEntry(date: date, painLevel: pain, mobility: mobility))
    }

    return TrendsView()
        .modelContainer(container)
}

#Preview("Empty") {
    TrendsView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
