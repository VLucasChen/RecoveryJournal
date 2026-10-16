//
//  MeasurementSession.swift
//  RecoveryJournal
//

import Foundation
import Observation

@Observable
final class MeasurementSession {
    enum Phase: Equatable {
        case positioning
        case recording
        case finished
    }

    enum Guidance: Equatable {
        case notInView
        case partlyInView
        case tracking

        var message: String? {
            switch self {
            case .notInView:
                "Step into view, facing the phone."
            case .partlyInView:
                "Step back until your head, both arms and hips are in view."
            case .tracking:
                nil
            }
        }
    }

    static let targetRepetitions = 3
    static let maximumAttempts = 5
    static let maximumDuration: TimeInterval = 60
    static let holdDuration: TimeInterval = 1.5
    static let restingAngle = 30.0
    let side: ShoulderSide

    private(set) var phase: Phase = .positioning
    private(set) var guidance: Guidance = .notInView
    private(set) var liveAngle: Double?

    private(set) var holdProgress = 0.0
    private(set) var validRepetitionCount = 0
    private(set) var attemptCount = 0

    private(set) var summary: MeasurementSummary?
    private(set) var postureWarning: RepetitionIssue?

    private(set) var angleSeries: [Double] = []
    @ObservationIgnored var onAnnouncement: ((String) -> Void)?

    @ObservationIgnored private var smoother = AngleSmoother()
    @ObservationIgnored private var counter = RepetitionCounter()
    @ObservationIgnored private var holdStart: TimeInterval?
    @ObservationIgnored private var recordingStart: TimeInterval?
    @ObservationIgnored private var lastSeriesTime: TimeInterval?
    @ObservationIgnored private var hasGreeted = false
    @ObservationIgnored private var baselineSamples: [Double] = []
    @ObservationIgnored private var baselineRatio: Double?

    @ObservationIgnored private var warningStreak: (issue: RepetitionIssue?, frames: Int) = (nil, 0)
    @ObservationIgnored private var lastSpokenWarning: RepetitionIssue?
    static let warningFrames = 4

    init(side: ShoulderSide) {
        self.side = side
    }

    func process(_ pose: BodyPose?, at time: TimeInterval) {
        guard phase != .finished else { return }

        let angle = pose.flatMap { PoseGeometry.abductionAngle($0, side: side) }

        guard let angle else {
            lostSight(pose == nil ? .notInView : .partlyInView, at: time)
            return
        }

        guidance = .tracking
        let smoothed = smoother.add(angle)
        liveAngle = smoothed

        let tilt = pose.flatMap { PoseGeometry.trunkTilt($0) }
        let ratio = pose.flatMap { PoseGeometry.upperArmRatio($0, side: side) }

        switch phase {
        case .positioning:
            position(with: smoothed, ratio: ratio, at: time)
        case .recording:
            updatePostureWarning(angle: smoothed, tilt: tilt, ratio: ratio)
            record(FrameReading(time: time, angle: smoothed, trunkTilt: tilt, upperArmRatio: ratio))
        case .finished:
            break
        }
    }

    private func lostSight(_ reason: Guidance, at time: TimeInterval) {
        guidance = reason
        liveAngle = nil
        smoother.reset()

        switch phase {
        case .positioning:
            holdStart = nil
            holdProgress = 0
            baselineSamples.removeAll()
        case .recording:
            record(FrameReading(time: time, angle: nil, trunkTilt: nil, upperArmRatio: nil))
        case .finished:
            break
        }
    }

    private func position(with angle: Double, ratio: Double?, at time: TimeInterval) {
        if hasGreeted == false {
            hasGreeted = true
            announce("I can see you. Rest your \(side.title.lowercased()) arm by your side and hold still.")
        }

        guard angle < Self.restingAngle else {
            holdStart = nil
            holdProgress = 0
            baselineSamples.removeAll()
            return
        }

        if let ratio {
            baselineSamples.append(ratio)
        }

        let start = holdStart ?? time
        holdStart = start
        holdProgress = min((time - start) / Self.holdDuration, 1)

        if holdProgress >= 1 {
            beginRecording(at: time)
        }
    }

    private func beginRecording(at time: TimeInterval) {
        phase = .recording
        recordingStart = time

        let sorted = baselineSamples.sorted()
        baselineRatio = sorted.isEmpty ? nil : sorted[sorted.count / 2]
        counter = RepetitionCounter(baselineRatio: baselineRatio)
        announce("Recording. Raise your \(side.title.lowercased()) arm out to the side, as high as is comfortable, then lower it. Do this three times.")
    }

    private func record(_ reading: FrameReading) {
        if let angle = reading.angle {
            appendToSeries(angle, at: reading.time)
        }

        if let repetition = counter.add(reading) {
            attemptCount = counter.repetitions.count
            validRepetitionCount = counter.validRepetitions.count
            announce(repetition)
        }

        let elapsed = reading.time - (recordingStart ?? reading.time)
        let isMidMovement = counter.isMidRepetition
        if validRepetitionCount >= Self.targetRepetitions
            || attemptCount >= Self.maximumAttempts
            || (elapsed >= Self.maximumDuration && isMidMovement == false) {
            finish()
        }
    }

    private func updatePostureWarning(angle: Double, tilt: Double?, ratio: Double?) {
        guard counter.isMidRepetition || angle > RepetitionCounter.startAngle else {
            warningStreak = (nil, 0)
            postureWarning = nil
            lastSpokenWarning = nil
            return
        }

        var seen: RepetitionIssue?
        if let tilt, tilt > PoseGeometry.maximumTrunkTilt {
            seen = .leaning
        } else if let ratio, let baselineRatio,
                  angle > RepetitionCounter.minimumPeak,
                  ratio < baselineRatio * PoseGeometry.foreshorteningLimit {
            seen = .armOutOfPlane
        }

        if seen == warningStreak.issue {
            warningStreak.frames += 1
        } else {
            warningStreak = (seen, 1)
        }

        guard warningStreak.frames >= Self.warningFrames else { return }
        postureWarning = seen

        if let seen, seen != lastSpokenWarning {
            lastSpokenWarning = seen
            announce(seen.cue + ".")
        }
    }

    private func appendToSeries(_ angle: Double, at time: TimeInterval) {
        if let lastSeriesTime, time - lastSeriesTime < 0.1 { return }
        lastSeriesTime = time
        angleSeries.append(angle)
    }

    private func announce(_ repetition: Repetition) {
        if repetition.isValid {
            let remaining = Self.targetRepetitions - validRepetitionCount
            if remaining > 0 {
                announce("\(validRepetitionCount) done. \(remaining == 1 ? "One more." : "\(remaining) more.")")
            }
        } else if let issue = repetition.issues.first {
            announce("That one didn't count. \(issue.explanation)")
        }
    }

    func finish() {
        guard phase != .finished else { return }
        phase = .finished
        liveAngle = nil
        postureWarning = nil

        let result = MeasurementSummary(repetitions: counter.repetitions)
        summary = result

        if let reading = result.reading {
            announce("All done. You reached \(Int(reading.rounded())) degrees.")
        } else {
            announce("Finished, but no repetition could be measured.")
        }
    }

    private func announce(_ text: String) {
        onAnnouncement?(text)
    }
}
