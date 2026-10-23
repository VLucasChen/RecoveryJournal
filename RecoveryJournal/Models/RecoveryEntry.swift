//
//  RecoveryEntry.swift
//  RecoveryJournal
//

import Foundation
import SwiftData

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

enum RatingWords {
    static func pain(_ value: Int) -> (word: String, detail: String) {
        switch value {
        case 0...1: return ("None", "Little or no pain")
        case 2...3: return ("Mild", "There, but easy to ignore")
        case 4...5: return ("Moderate", "You notice it, but can carry on")
        case 6...7: return ("Strong", "Hard to ignore, it slows you down")
        default: return ("Severe", "It is difficult to do anything")
        }
    }

    static func mobility(_ value: Int) -> (word: String, detail: String) {
        switch value {
        case 0...1: return ("Very limited", "Hardly able to move it")
        case 2...4: return ("Limited", "Moves, but stiff and restricted")
        case 5...7: return ("Moving well", "A little stiff at the ends")
        default: return ("Nearly normal", "Moves almost as it did before")
        }
    }
}
