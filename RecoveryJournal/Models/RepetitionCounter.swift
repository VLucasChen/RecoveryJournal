//
//  RepetitionCounter.swift
//  RecoveryJournal
//

import Foundation

struct FrameReading {
    let time: TimeInterval
    let angle: Double?
    let trunkTilt: Double?
    let upperArmRatio: Double?
}

enum RepetitionIssue: Hashable, CaseIterable {
    case leaning
    case armOutOfPlane
    case lostTracking
    var cue: String {
        switch self {
        case .leaning: "Keep your body upright"
        case .armOutOfPlane: "Keep your arm out to the side"
        case .lostTracking: "Stay in view"
        }
    }

    var explanation: String {
        switch self {
        case .leaning:
            "You leaned to the side near the top. Keep your body upright and lift only as high as the shoulder allows."
        case .armOutOfPlane:
            "Your arm moved forward rather than out to the side. Keep it in line with your body, as if sliding it up a wall."
        case .lostTracking:
            "The camera lost sight of you. Make sure your head, both arms and hips stay in view."
        }
    }
}

struct Repetition {
    let peak: Double
    let start: TimeInterval
    let end: TimeInterval
    let issues: Set<RepetitionIssue>
    var isValid: Bool { issues.isEmpty }
}

struct RepetitionCounter {
    static let startAngle = 35.0
    static let endAngle = 25.0
    static let minimumPeak = 45.0

    static let minimumDuration = 0.8
    static let topBand = 15.0

    static let leaningShare = 0.25
    static let lostShare = 0.3

    var baselineRatio: Double?
    private(set) var repetitions: [Repetition] = []

    private var isRaising = false
    private var startTime: TimeInterval = 0
    private var frames: [FrameReading] = []

    init(baselineRatio: Double? = nil) {
        self.baselineRatio = baselineRatio
    }

    var isMidRepetition: Bool { isRaising }
    var validRepetitions: [Repetition] {
        repetitions.filter(\.isValid)
    }

    mutating func add(_ reading: FrameReading) -> Repetition? {
        if isRaising {
            frames.append(reading)
            if let angle = reading.angle, angle < Self.endAngle {
                return finishRepetition(at: reading.time)
            }
            return nil
        }

        if let angle = reading.angle, angle > Self.startAngle {
            isRaising = true
            startTime = reading.time
            frames = [reading]
        }
        return nil
    }

    private mutating func finishRepetition(at time: TimeInterval) -> Repetition? {
        isRaising = false
        defer { frames.removeAll() }

        let angles = frames.compactMap(\.angle)
        guard let peak = angles.max(),
              peak >= Self.minimumPeak,
              time - startTime >= Self.minimumDuration else {
            return nil
        }

        let repetition = Repetition(
            peak: peak,
            start: startTime,
            end: time,
            issues: issues(peak: peak)
        )
        repetitions.append(repetition)
        return repetition
    }

    private func issues(peak: Double) -> Set<RepetitionIssue> {
        var found: Set<RepetitionIssue> = []

        let unseen = frames.filter { $0.angle == nil }.count
        if Double(unseen) / Double(frames.count) > Self.lostShare {
            found.insert(.lostTracking)
        }

        let top = frames.filter { ($0.angle ?? -1) >= peak - Self.topBand }

        let tilts = top.compactMap(\.trunkTilt)
        if tilts.isEmpty == false {
            let leaning = tilts.filter { $0 > PoseGeometry.maximumTrunkTilt }.count
            if Double(leaning) / Double(tilts.count) > Self.leaningShare {
                found.insert(.leaning)
            }
        }

        if let baselineRatio {
            let ratios = top.compactMap(\.upperArmRatio).sorted()
            if ratios.isEmpty == false {
                let median = ratios[ratios.count / 2]
                if median < baselineRatio * PoseGeometry.foreshorteningLimit {
                    found.insert(.armOutOfPlane)
                }
            }
        }

        return found
    }
}

struct MeasurementSummary {
    let repetitions: [Repetition]
    var validPeaks: [Double] {
        repetitions.filter(\.isValid).map(\.peak)
    }

    var reading: Double? {
        validPeaks.max()
    }

    var lowestValidPeak: Double? {
        validPeaks.min()
    }

    var issues: [RepetitionIssue] {
        let found = Set(repetitions.flatMap(\.issues))
        return RepetitionIssue.allCases.filter { found.contains($0) }
    }

    var rejectedCount: Int {
        repetitions.filter { $0.isValid == false }.count
    }
}
