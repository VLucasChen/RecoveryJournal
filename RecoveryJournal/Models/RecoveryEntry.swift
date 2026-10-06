//
//  RecoveryEntry.swift
//  RecoveryJournal
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class RecoveryEntry {
    @Attribute(.unique) var id: UUID
    /// The day this entry is about. Can be an earlier day, because a patient
    /// may fill in a day they missed.
    var date: Date
    var note: String
    var painLevel: Int
    var mobility: Int
    /// When the entry was actually written.
    var createdAt: Date

    init(
        id: UUID = UUID(),
        date: Date = .now,
        note: String = "",
        painLevel: Int = 5,
        mobility: Int = 5,
        createdAt: Date = .now
    ) {
        self.id = id
        self.date = date
        self.note = note
        self.painLevel = painLevel
        self.mobility = mobility
        self.createdAt = createdAt
    }

    /// For example "Sunday, 4 October". The year is added only when it is not
    /// this year, so last October cannot be mistaken for this one.
    var formattedDate: String {
        let formatter = DateFormatter()

        let entryYear = Calendar.current.component(.year, from: date)
        let thisYear = Calendar.current.component(.year, from: Date())

        if entryYear == thisYear {
            formatter.dateFormat = "EEEE, d MMMM"
        } else {
            formatter.dateFormat = "EEEE, d MMMM yyyy"
        }
        return formatter.string(from: date)
    }
}

/// How well a rating reads, used to colour the ratings.
///
/// Pain and mobility run in opposite directions: a low pain score is good,
/// a high mobility score is good. Pain is turned around first (10 - pain) so
/// one set of thresholds works for both.
enum RatingTone {
    case good
    case fair
    case poor

    static func forPain(_ value: Int) -> RatingTone { from(score: 10 - value) }
    static func forMobility(_ value: Int) -> RatingTone { from(score: value) }

    private static func from(score: Int) -> RatingTone {
        if score >= 7 {
            return .good
        } else if score >= 4 {
            return .fair
        } else {
            return .poor
        }
    }

    var color: Color {
        switch self {
        case .good: .green
        case .fair: .orange
        case .poor: .red
        }
    }
}
