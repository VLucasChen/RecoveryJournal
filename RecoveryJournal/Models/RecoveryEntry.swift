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
    var date: Date
    var note: String
    var painLevel: Int
    var mobility: Int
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

    /// The entry's day written out, for example "8 October 2026".
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
}

/// How well a rating reads, used to tint the chips on the journal list.
///
/// Pain and mobility run in opposite directions: a low pain score is good,
/// a high mobility score is good. Both are converted to a single "higher is
/// better" scale first so one set of thresholds covers both.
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
