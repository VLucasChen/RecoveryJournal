//
//  RepetitionCounterTests.swift
//  RecoveryJournalTests
//

import Foundation
import Testing
@testable import RecoveryJournal

struct RepetitionCounterTests {
    /// Feeds one raise and lower of the arm, sampled at 10 frames a second.
    private func perform(
        peak: Double,
        tilt: Double = 0,
        armRatio: Double = 0.30,
        seconds: Double = 3,
        startingAt start: Double = 0,
        counter: inout RepetitionCounter
    ) {
        let frames = Int(seconds * 10)
        for index in 0...frames {
            let progress = Double(index) / Double(frames)
            // Rises to the peak halfway through, then comes back down to 10 degrees.
            let height = progress < 0.5 ? progress * 2 : (1 - progress) * 2
            let angle = 10 + (peak - 10) * height
            _ = counter.add(FrameReading(
                time: start + Double(index) / 10,
                angle: angle,
                trunkTilt: tilt,
                upperArmRatio: armRatio
            ))
        }
    }

    @Test func aCleanRepetitionIsCountedWithItsPeak() throws {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: 110, counter: &counter)

        #expect(counter.repetitions.count == 1)
        let repetition = try #require(counter.repetitions.first)
        #expect(repetition.isValid)
        #expect(abs(repetition.peak - 110) < 1)
    }

    @Test func threeRepetitionsAreCounted() {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: 100, startingAt: 0, counter: &counter)
        perform(peak: 120, startingAt: 4, counter: &counter)
        perform(peak: 110, startingAt: 8, counter: &counter)

        #expect(counter.validRepetitions.count == 3)
    }

    @Test func leaningNearTheTopRejectsTheRepetition() throws {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: 110, tilt: 20, counter: &counter)

        let repetition = try #require(counter.repetitions.first)
        #expect(repetition.isValid == false)
        #expect(repetition.issues.contains(.leaning))
        #expect(counter.validRepetitions.isEmpty)
    }

    @Test func aTurnedArmRejectsTheRepetition() throws {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: 110, armRatio: 0.30 * PoseGeometry.foreshorteningLimit - 0.02, counter: &counter)

        let repetition = try #require(counter.repetitions.first)
        #expect(repetition.issues.contains(.armOutOfPlane))
    }

    @Test func aSmallMovementIsNotARepetition() {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: RepetitionCounter.minimumPeak - 5, counter: &counter)

        #expect(counter.repetitions.isEmpty)
    }

    @Test func aTooQuickMovementIsNotARepetition() {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        perform(peak: 110, seconds: 0.5, counter: &counter)

        #expect(counter.repetitions.isEmpty)
    }

    @Test func losingTheCameraForMostOfARepetitionRejectsIt() throws {
        var counter = RepetitionCounter(baselineRatio: 0.30)
        _ = counter.add(FrameReading(time: 0, angle: 40, trunkTilt: 0, upperArmRatio: 0.3))
        for index in 1..<12 {
            _ = counter.add(FrameReading(time: Double(index) / 10, angle: nil, trunkTilt: nil, upperArmRatio: nil))
        }
        _ = counter.add(FrameReading(time: 1.2, angle: 80, trunkTilt: 0, upperArmRatio: 0.3))
        _ = counter.add(FrameReading(time: 2.0, angle: 10, trunkTilt: 0, upperArmRatio: 0.3))

        let repetition = try #require(counter.repetitions.first)
        #expect(repetition.issues.contains(.lostTracking))
    }
}
