//
//  JournalWeek.swift
//  RecoveryJournal
//

import Foundation

struct JournalWeek: Identifiable {
    var id: Date { start }
    let start: Date
    var entries: [RecoveryEntry]

    static var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    static func startOfWeek(for date: Date) -> Date {
        let interval = calendar.dateInterval(of: .weekOfYear, for: date)
        return interval?.start ?? calendar.startOfDay(for: date)
    }

    var title: String {
        let thisWeek = JournalWeek.startOfWeek(for: Date())
        let days = JournalWeek.calendar.dateComponents([.day], from: start, to: thisWeek).day ?? 0

        if days == 0 {
            return "This week"
        } else if days == 7 {
            return "Last week"
        }

        let end = JournalWeek.calendar.date(byAdding: .day, value: 6, to: start) ?? start
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        let startText = formatter.string(from: start)

        let endYear = JournalWeek.calendar.component(.year, from: end)
        let thisYear = JournalWeek.calendar.component(.year, from: Date())
        if endYear != thisYear {
            formatter.dateFormat = "d MMM yyyy"
        }
        return "\(startText) to \(formatter.string(from: end))"
    }

    var recordedDays: Int {
        var days = Set<Date>()
        for entry in entries {
            days.insert(JournalWeek.calendar.startOfDay(for: entry.date))
        }
        return days.count
    }

    var progressText: String {
        let unit = daysSoFar == 1 ? "day" : "days"
        return "\(recordedDays) of \(daysSoFar) \(unit)"
    }

    var averagePain: Double? {
        if entries.isEmpty {
            return nil
        }
        var total = 0
        for entry in entries {
            total += entry.painLevel
        }
        return Double(total) / Double(entries.count)
    }

    var daysSoFar: Int {
        let days = JournalWeek.calendar.dateComponents([.day], from: start, to: Date()).day ?? 0
        return min(days + 1, 7)
    }
}
