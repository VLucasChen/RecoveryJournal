//
//  SkeletonOverlay.swift
//  RecoveryJournal
//

import SwiftUI

struct SkeletonOverlay: View {
    let pose: BodyPose?
    let side: ShoulderSide
    var highlightColour: Color = .green

    var showsUpright = false

    private static let bones: [(BodyJoint, BodyJoint)] = [
        (.neck, .root),
        (.neck, .leftShoulder), (.neck, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.root, .leftHip), (.root, .rightHip),
        (.neck, .nose),
    ]

    var body: some View {
        Canvas { context, size in
            guard let pose else { return }

            func onScreen(_ joint: BodyJoint) -> CGPoint? {
                guard let point = pose.point(joint) else { return nil }
                return PreviewMapping.viewPoint(
                    for: point,
                    imageSize: pose.imageSize,
                    viewSize: size,
                    mirrored: true
                )
            }

            let measured: Set<BodyJoint> = [.neck, .root, side.shoulder, side.elbow]

            if showsUpright, let root = onScreen(.root), let neck = onScreen(.neck) {
                let height = max(root.y - neck.y, 0) * 1.3
                var upright = Path()
                upright.move(to: root)
                upright.addLine(to: CGPoint(x: root.x, y: root.y - height))
                context.stroke(
                    upright,
                    with: .color(.orange),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [10, 8])
                )
            }

            for (start, end) in Self.bones {
                guard let from = onScreen(start), let to = onScreen(end) else { continue }

                var path = Path()
                path.move(to: from)
                path.addLine(to: to)

                let isMeasured = (start == .neck && end == .root)
                    || (start == side.shoulder && end == side.elbow)
                context.stroke(
                    path,
                    with: .color(isMeasured ? highlightColour : .white.opacity(0.7)),
                    style: StrokeStyle(lineWidth: isMeasured ? 6 : 3, lineCap: .round)
                )
            }

            for joint in BodyJoint.allCases {
                guard let point = onScreen(joint) else { continue }
                let isMeasured = measured.contains(joint)
                let radius: CGFloat = isMeasured ? 9 : 5
                let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
                context.fill(dot, with: .color(isMeasured ? highlightColour : .white))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
