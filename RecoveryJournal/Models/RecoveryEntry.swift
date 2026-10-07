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
