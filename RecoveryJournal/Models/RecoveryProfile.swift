//
//  RecoveryProfile.swift
//  RecoveryJournal
//

import Foundation

enum BodyPart: String, CaseIterable, Identifiable {
    case knee
    case shoulder
    case hip
    case back
    case ankle
    case other

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }

    var recoveryTitle: String {
        self == .other ? "Recovery" : "\(title) recovery"
    }

    var moveQuestion: String {
        self == .other ? "move" : "move your \(rawValue)"
    }
}

enum RecoveryProfile {
    static func dayNumber(since time: Double) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date(timeIntervalSince1970: time))
        let today = calendar.startOfDay(for: Date())
        let days = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        return max(days, 0) + 1
    }
}
