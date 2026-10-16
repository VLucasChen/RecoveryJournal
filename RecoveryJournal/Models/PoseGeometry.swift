//
//  PoseGeometry.swift
//  RecoveryJournal
//

import CoreGraphics
import Foundation

nonisolated enum BodyJoint: CaseIterable, Sendable {
    case nose
    case neck
    case root
    case leftShoulder
    case leftElbow
    case leftWrist
    case leftHip
    case rightShoulder
    case rightElbow
    case rightWrist
    case rightHip
}

nonisolated enum ShoulderSide: String, CaseIterable, Identifiable, Sendable {
    case left
    case right
    var id: Self { self }

    var title: String {
        switch self {
        case .left: "Left"
        case .right: "Right"
        }
    }

    var shoulder: BodyJoint { self == .left ? .leftShoulder : .rightShoulder }
    var elbow: BodyJoint { self == .left ? .leftElbow : .rightElbow }
    var wrist: BodyJoint { self == .left ? .leftWrist : .rightWrist }
}

nonisolated struct BodyPose: Sendable {
    var points: [BodyJoint: CGPoint]
    var confidences: [BodyJoint: Float]
    var imageSize: CGSize

    init(normalisedPoints: [BodyJoint: (point: CGPoint, confidence: Float)], imageSize: CGSize) {
        var points: [BodyJoint: CGPoint] = [:]
        var confidences: [BodyJoint: Float] = [:]
        for (joint, value) in normalisedPoints {
            points[joint] = CGPoint(
                x: value.point.x * imageSize.width,
                y: (1 - value.point.y) * imageSize.height
            )
            confidences[joint] = value.confidence
        }
        self.points = points
        self.confidences = confidences
        self.imageSize = imageSize
    }

    init(pixelPoints: [BodyJoint: CGPoint], confidence: Float = 1, imageSize: CGSize = CGSize(width: 720, height: 1280)) {
        points = pixelPoints
        confidences = pixelPoints.mapValues { _ in confidence }
        self.imageSize = imageSize
    }

    func point(_ joint: BodyJoint, minimumConfidence: Float = PoseGeometry.minimumConfidence) -> CGPoint? {
        guard let confidence = confidences[joint], confidence >= minimumConfidence else { return nil }
        return points[joint]
    }
}

nonisolated enum PoseGeometry {
    static let minimumConfidence: Float = 0.3
    static let maximumTrunkTilt = 12.0

    static let foreshorteningLimit = 0.75

    static func requiredJoints(for side: ShoulderSide) -> [BodyJoint] {
        [.neck, .root, side.shoulder, side.elbow]
    }

    static func hasRequiredJoints(_ pose: BodyPose, side: ShoulderSide) -> Bool {
        requiredJoints(for: side).allSatisfy { pose.point($0) != nil }
    }

    static func abductionAngle(_ pose: BodyPose, side: ShoulderSide) -> Double? {
        guard let neck = pose.point(.neck),
              let root = pose.point(.root),
              let shoulder = pose.point(side.shoulder),
              let elbow = pose.point(side.elbow) else { return nil }

        let trunk = CGVector(dx: root.x - neck.x, dy: root.y - neck.y)
        let upperArm = CGVector(dx: elbow.x - shoulder.x, dy: elbow.y - shoulder.y)
        return angleBetween(trunk, upperArm)
    }

    static func trunkTilt(_ pose: BodyPose) -> Double? {
        guard let neck = pose.point(.neck), let root = pose.point(.root) else { return nil }
        let trunk = CGVector(dx: neck.x - root.x, dy: neck.y - root.y)
        let upright = CGVector(dx: 0, dy: -1)
        return angleBetween(trunk, upright)
    }

    static func upperArmRatio(_ pose: BodyPose, side: ShoulderSide) -> Double? {
        guard let neck = pose.point(.neck),
              let root = pose.point(.root),
              let shoulder = pose.point(side.shoulder),
              let elbow = pose.point(side.elbow) else { return nil }

        let trunkLength = distance(neck, root)
        guard trunkLength > 1 else { return nil }
        return distance(shoulder, elbow) / trunkLength
    }

    static func angleBetween(_ first: CGVector, _ second: CGVector) -> Double? {
        let firstLength = (first.dx * first.dx + first.dy * first.dy).squareRoot()
        let secondLength = (second.dx * second.dx + second.dy * second.dy).squareRoot()
        guard firstLength > 0, secondLength > 0 else { return nil }

        let cosine = (first.dx * second.dx + first.dy * second.dy) / (firstLength * secondLength)
        let clamped = min(max(cosine, -1), 1)
        return acos(clamped) * 180 / .pi
    }

    static func distance(_ first: CGPoint, _ second: CGPoint) -> Double {
        let dx = first.x - second.x
        let dy = first.y - second.y
        return (dx * dx + dy * dy).squareRoot()
    }
}

enum PreviewMapping {
    static func viewPoint(
        for imagePoint: CGPoint,
        imageSize: CGSize,
        viewSize: CGSize,
        mirrored: Bool
    ) -> CGPoint {
        let scale = max(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let shownWidth = imageSize.width * scale
        let shownHeight = imageSize.height * scale
        let offsetX = (viewSize.width - shownWidth) / 2
        let offsetY = (viewSize.height - shownHeight) / 2

        var x = imagePoint.x * scale + offsetX
        if mirrored {
            x = viewSize.width - x
        }
        return CGPoint(x: x, y: imagePoint.y * scale + offsetY)
    }
}

struct AngleSmoother {
    let windowSize: Int
    private var recent: [Double] = []

    init(windowSize: Int = 5) {
        self.windowSize = windowSize
    }

    mutating func add(_ value: Double) -> Double {
        recent.append(value)
        if recent.count > windowSize {
            recent.removeFirst(recent.count - windowSize)
        }
        return recent.reduce(0, +) / Double(recent.count)
    }

    mutating func reset() {
        recent.removeAll()
    }
}
