//
//  PoseGeometryTests.swift
//  RecoveryJournalTests
//

import CoreGraphics
import Testing
@testable import RecoveryJournal

struct PoseGeometryTests {
    /// A person standing upright, facing the camera, with the right arm raised
    /// `degrees` away from the side of the body. Pixel coordinates, y points down.
    private func pose(armAngle degrees: Double, trunkLean: Double = 0, armLength: Double = 150) -> BodyPose {
        let neck = CGPoint(x: 360, y: 300)
        let lean = trunkLean * .pi / 180
        let root = CGPoint(x: neck.x - 500 * sin(lean), y: neck.y + 500 * cos(lean))
        let shoulder = CGPoint(x: 300, y: 320)

        // 0 degrees is hanging along the body, 90 degrees is straight out sideways.
        let radians = degrees * .pi / 180
        let elbow = CGPoint(
            x: shoulder.x - armLength * sin(radians),
            y: shoulder.y + armLength * cos(radians)
        )
        return BodyPose(
            pixelPoints: [.neck: neck, .root: root, .rightShoulder: shoulder, .rightElbow: elbow]
        )
    }

    @Test(arguments: [0.0, 45, 90, 120, 170])
    func abductionAngleMatchesTheRaisedArm(degrees: Double) throws {
        let angle = try #require(PoseGeometry.abductionAngle(pose(armAngle: degrees), side: .right))
        #expect(abs(angle - degrees) < 0.5)
    }

    @Test func uprightTrunkHasNoTilt() throws {
        let tilt = try #require(PoseGeometry.trunkTilt(pose(armAngle: 90)))
        #expect(tilt < 0.5)
    }

    @Test func leaningTrunkIsMeasured() throws {
        let tilt = try #require(PoseGeometry.trunkTilt(pose(armAngle: 90, trunkLean: 20)))
        #expect(abs(tilt - 20) < 0.5)
        #expect(tilt > PoseGeometry.maximumTrunkTilt)
    }

    @Test func foreshortenedUpperArmGivesASmallerRatio() throws {
        let straight = try #require(PoseGeometry.upperArmRatio(pose(armAngle: 90), side: .right))
        let turned = try #require(PoseGeometry.upperArmRatio(pose(armAngle: 90, armLength: 90), side: .right))
        #expect(turned < straight * PoseGeometry.foreshorteningLimit)
    }

    @Test func lowConfidenceJointsAreIgnored() {
        var pose = pose(armAngle: 90)
        pose.confidences[.rightElbow] = 0.1
        #expect(PoseGeometry.abductionAngle(pose, side: .right) == nil)
        #expect(PoseGeometry.hasRequiredJoints(pose, side: .right) == false)
    }

    @Test func missingJointsGiveNoAngle() {
        let pose = BodyPose(pixelPoints: [.neck: CGPoint(x: 0, y: 0)])
        #expect(PoseGeometry.abductionAngle(pose, side: .left) == nil)
    }

    @Test func zeroLengthVectorsGiveNoAngle() {
        #expect(PoseGeometry.angleBetween(CGVector(dx: 0, dy: 0), CGVector(dx: 1, dy: 0)) == nil)
    }
}
