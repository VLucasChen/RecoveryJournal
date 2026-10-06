//
//  JournalWeek.swift
//  RecoveryJournal
//

import Foundation

/// One Monday to Sunday week of the journal, shown as one section of the list.
struct JournalWeek: Identifiable {
    let id = UUID()
    let start: Date
    var entries: [RecoveryEntry]

    /// The phone's calendar, but with the week always starting on Monday.
    /// Rehabilitation programmes run Monday to Sunday, and some regions would
    /// otherwise start the week on Sunday.
    static var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    /// The Monday that begins the week containing `date`.
    static func startOfWeek(for date: Date) -> Date {
        let interval = calendar.dateInterval(of: .weekOfYear, for: date)
        return interval?.start ?? calendar.startOfDay(for: date)
    }

    /// "This week", "Last week", or the dates the week covers.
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

        // The year goes on the end date when it is not this year, so a week
        // from last September is not mistaken for this one.
        let endYear = JournalWeek.calendar.component(.year, from: end)
        let thisYear = JournalWeek.calendar.component(.year, from: Date())
        if endYear != thisYear {
            formatter.dateFormat = "d MMM yyyy"
        }
        return "\(startText) to \(formatter.string(from: end))"
    }

    /// How many different days in this week have an entry.
    var recordedDays: Int {
        var days = Set<Date>()
        for entry in entries {
            days.insert(JournalWeek.calendar.startOfDay(for: entry.date))
        }
        return days.count
    }

    /// Seven for a finished week. For this week, only the days so far, so on
    /// a Wednesday it reads "out of 3" rather than suggesting days were missed.
    var daysSoFar: Int {
        let days = JournalWeek.calendar.dateComponents([.day], from: start, to: Date()).day ?? 0
        return min(days + 1, 7)
    }
}
