//
//  PoseCapturePipeline.swift
//  RecoveryJournal
//

import AVFoundation
import Vision

nonisolated final class PoseCapturePipeline: NSObject, @unchecked Sendable {
    let session = AVCaptureSession()
    var onFrame: (@Sendable (BodyPose?, TimeInterval) -> Void)?

    private let queue = DispatchQueue(label: "RecoveryJournal.capture")
    private let videoOutput = AVCaptureVideoDataOutput()
    private var isConfigured = false

    private let poseRequest = VNDetectHumanBodyPoseRequest()
    static var frontCamera: AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
    }

    func start(completion: @escaping @MainActor (Bool) -> Void) {
        queue.async {
            let started = self.configureIfNeeded()
            if started {
                self.session.startRunning()
            }
            let running = started && self.session.isRunning
            Task { @MainActor in completion(running) }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func setRotationAngle(_ angle: CGFloat) {
        queue.async {
            guard let connection = self.videoOutput.connection(with: .video),
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }

    private func configureIfNeeded() -> Bool {
        if isConfigured { return true }

        guard let camera = Self.frontCamera,
              let input = try? AVCaptureDeviceInput(device: camera) else { return false }

        session.beginConfiguration()
        defer { session.commitConfiguration() }

        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }

        guard session.canAddInput(input), session.canAddOutput(videoOutput) else { return false }
        session.addInput(input)

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: queue)
        session.addOutput(videoOutput)

        if let connection = videoOutput.connection(with: .video) {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }

        isConfigured = true
        return true
    }
}

nonisolated extension PoseCapturePipeline: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let imageSize = CGSize(
            width: CVPixelBufferGetWidth(pixelBuffer),
            height: CVPixelBufferGetHeight(pixelBuffer)
        )
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
        do {
            try handler.perform([poseRequest])
        } catch {
            onFrame?(nil, time)
            return
        }

        let observation = poseRequest.results?.max { $0.confidence < $1.confidence }
        let pose = observation.flatMap { Self.pose(from: $0, imageSize: imageSize) }
        onFrame?(pose, time)
    }

    private static let jointNames: [BodyJoint: VNHumanBodyPoseObservation.JointName] = [
        .nose: .nose,
        .neck: .neck,
        .root: .root,
        .leftShoulder: .leftShoulder,
        .leftElbow: .leftElbow,
        .leftWrist: .leftWrist,
        .leftHip: .leftHip,
        .rightShoulder: .rightShoulder,
        .rightElbow: .rightElbow,
        .rightWrist: .rightWrist,
        .rightHip: .rightHip,
    ]

    private static func pose(from observation: VNHumanBodyPoseObservation, imageSize: CGSize) -> BodyPose? {
        guard let recognised = try? observation.recognizedPoints(.all) else { return nil }

        var points: [BodyJoint: (point: CGPoint, confidence: Float)] = [:]
        for (joint, name) in jointNames {
            if let point = recognised[name] {
                points[joint] = (point.location, point.confidence)
            }
        }
        return BodyPose(normalisedPoints: points, imageSize: imageSize)
    }
}
