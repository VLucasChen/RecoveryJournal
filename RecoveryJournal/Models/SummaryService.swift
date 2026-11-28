//
//  SummaryService.swift
//  RecoveryJournal
//

import Foundation

struct SummaryService {
    // Put the address of your own deployed Worker here (see the proxy's README).
    private static let deployedEndpoint = "https://recovery-journal-proxy.example.workers.dev/summarise"

    // A Debug build can point at a proxy running on this computer by setting the
    // SUMMARY_ENDPOINT environment variable in the scheme, for example
    // http://127.0.0.1:8787/summarise
    private static var endpoint: String {
        #if DEBUG
        return ProcessInfo.processInfo.environment["SUMMARY_ENDPOINT"] ?? deployedEndpoint
        #else
        return deployedEndpoint
        #endif
    }
    private static let maximumNoteLength = 4000

    // False until an address has been put in `deployedEndpoint` (or set for a Debug build).
    static var isConfigured: Bool {
        endpoint.contains("example.workers.dev") == false
    }

    func summarise(_ entries: [RecoveryEntry], measurements: [ROMMeasurement], from start: Date, to end: Date) async throws -> SummaryResponse {
        guard Self.isConfigured else {
            throw SummaryError.notConfigured
        }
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
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You're offline. Making a summary needs an internet connection, and nothing was sent."
        case .busy:
            return "The summary service is busy right now. Try again in a minute."
        case .notConfigured:
            return "This build has no summary service address. The README explains how to run the proxy on your computer or deploy your own."
        case .failed:
            return "The summary couldn't be made. Your entries are safe. Try again in a moment."
        }
    }
}
