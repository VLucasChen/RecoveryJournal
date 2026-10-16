//
//  ROMMeasurement.swift
//  RecoveryJournal
//

import Foundation
import SwiftData

@Model
final class ROMMeasurement {
    @Attribute(.unique) var id: UUID
    var date: Date
    var sideRaw: String
    var peakAngle: Double
    var lowestValidPeak: Double
    var validRepetitions: Int
    var rejectedRepetitions: Int
    var angleSeries: [Double]

    init(
        id: UUID = UUID(),
        date: Date = .now,
        side: ShoulderSide,
        peakAngle: Double,
        lowestValidPeak: Double,
        validRepetitions: Int,
        rejectedRepetitions: Int,
        angleSeries: [Double]
    ) {
        self.id = id
        self.date = date
        self.sideRaw = side.rawValue
        self.peakAngle = peakAngle
        self.lowestValidPeak = lowestValidPeak
        self.validRepetitions = validRepetitions
        self.rejectedRepetitions = rejectedRepetitions
        self.angleSeries = angleSeries
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        if Calendar.current.component(.year, from: date) == Calendar.current.component(.year, from: Date()) {
            formatter.dateFormat = "EEEE, d MMMM"
        } else {
            formatter.dateFormat = "EEEE, d MMMM yyyy"
        }
        return formatter.string(from: date)
    }

    var side: ShoulderSide {
        ShoulderSide(rawValue: sideRaw) ?? .right
    }

    var spread: Double {
        peakAngle - lowestValidPeak
    }

    var peakText: String {
        "\(Int(peakAngle.rounded()))°"
    }

    var repetitionsText: String {
        let count = validRepetitions == 1 ? "1 repetition" : "\(validRepetitions) repetitions"
        guard validRepetitions > 1 else { return count }
        return "\(count), \(Int(lowestValidPeak.rounded()))° to \(Int(peakAngle.rounded()))°"
    }
}
