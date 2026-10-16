//
//  SummaryService.swift
//  RecoveryJournal
//

import Foundation

struct SummaryService {
    private static let endpoint = "https://recovery-journal-proxy.example.workers.dev/summarise"
    private static let maximumNoteLength = 4000

    func summarise(_ entries: [RecoveryEntry], measurements: [ROMMeasurement], from start: Date, to end: Date) async throws -> SummaryResponse {
        guard let url = URL(string: Self.endpoint) else {
            throw SummaryError.failed
        }

        var sentEntries: [SummaryRequest.Entry] = []
        for entry in entries {
            var sentMeasurements: [SummaryRequest.Measurement] = []
            for measurement in measurements where Calendar.current.isDate(measurement.date, inSameDayAs: entry.date) {
                sentMeasurements.append(SummaryRequest.Measurement(side: measurement.side.rawValue, peakAngle: measurement.peakAngle))
            }

            sentEntries.append(SummaryRequest.Entry(
                id: entry.id.uuidString,
                date: dayText(entry.date),
                note: String(entry.note.prefix(Self.maximumNoteLength)),
                painLevel: entry.painLevel,
                mobility: entry.mobility,
                measurements: Array(sentMeasurements.prefix(10))
            ))
        }
        let body = SummaryRequest(periodStart: dayText(start), periodEnd: dayText(end), entries: sentEntries)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            if error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
                throw SummaryError.offline
            } else if error.code == .timedOut {
                throw SummaryError.busy
            }
            throw SummaryError.failed
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SummaryError.failed
        }

        if httpResponse.statusCode == 429 || httpResponse.statusCode == 503 || httpResponse.statusCode == 504 {
            throw SummaryError.busy
        }
        guard httpResponse.statusCode == 200 else {
            throw SummaryError.failed
        }

        do {
            return try JSONDecoder().decode(SummaryResponse.self, from: data)
        } catch {
            throw SummaryError.failed
        }
    }

    private func dayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct SummaryRequest: Encodable {
    let periodStart: String
    let periodEnd: String
    let entries: [Entry]

    struct Entry: Encodable {
        let id: String
        let date: String
        let note: String
        let painLevel: Int
        let mobility: Int
        let measurements: [Measurement]
    }

    struct Measurement: Encodable {
        let side: String
        let peakAngle: Double
    }
}

struct SummaryResponse: Decodable {
    let overview: String
    let points: [Point]

    struct Point: Decodable {
        let text: String
        let sources: [Source]
    }

    struct Source: Decodable {
        let entryId: String
        let quote: String
    }
}

enum SummaryError: LocalizedError {
    case offline
    case busy
    case failed

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You're offline. Making a summary needs an internet connection, and nothing was sent."
        case .busy:
            return "The summary service is busy right now. Try again in a minute."
        case .failed:
            return "The summary couldn't be made. Your entries are safe. Try again in a moment."
        }
    }
}
