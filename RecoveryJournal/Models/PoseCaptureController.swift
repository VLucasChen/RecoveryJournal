//
//  PoseCaptureController.swift
//  RecoveryJournal
//

import AVFoundation
import Observation

@Observable
final class PoseCaptureController {
    enum CameraStatus: Equatable {
        case notDetermined
        case denied
        case restricted
        case unavailable
        case failed
        case starting
        case running

        var title: String {
            switch self {
            case .denied: "Camera access is off"
            case .restricted: "The camera can't be used"
            case .unavailable: "No front camera"
            case .failed: "The camera didn't start"
            case .notDetermined, .starting, .running: ""
            }
        }

        var explanation: String {
            switch self {
            case .denied:
                "Measuring your shoulder needs the front camera. Your journal works as usual without it."
            case .restricted:
                "Camera use is restricted on this phone, for example by Screen Time, so the measurement can't run."
            case .unavailable:
                "This device has no front camera, so the measurement can't run here. It works on an iPhone."
            case .failed:
                "Another app may be using the camera. Close it and try again."
            case .notDetermined, .starting, .running:
                ""
            }
        }

        var settingsInstruction: String? {
            self == .denied ? "In Settings, open Apps, then RecoveryJournal, and switch Camera on." : nil
        }
    }

    private(set) var status: CameraStatus = .notDetermined
    private(set) var pose: BodyPose?

    private(set) var framesPerSecond = 0.0
    @ObservationIgnored var onPose: ((BodyPose?, TimeInterval) -> Void)?

    @ObservationIgnored let pipeline = PoseCapturePipeline()
    @ObservationIgnored private var lastFrameTime: TimeInterval?
    @ObservationIgnored private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var rotationObservations: [NSKeyValueObservation] = []

    init() {
        pipeline.onFrame = { [weak self] pose, time in
            Task { @MainActor [weak self] in
                self?.receive(pose, at: time)
            }
        }
    }

    private func receive(_ pose: BodyPose?, at time: TimeInterval) {
        guard status == .running else { return }

        self.pose = pose
        if let lastFrameTime, time > lastFrameTime {
            framesPerSecond = framesPerSecond * 0.9 + (1 / (time - lastFrameTime)) * 0.1
        }
        lastFrameTime = time
        onPose?(pose, time)
    }

    func start() async {
        guard PoseCapturePipeline.frontCamera != nil else {
            status = .unavailable
            return
        }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else {
                status = .denied
                return
            }
        case .restricted:
            status = .restricted
            return
        default:
            status = .denied
            return
        }

        status = .starting
        pipeline.start { [weak self] started in
            self?.status = started ? .running : .failed
        }
    }

    func stop() {
        pipeline.stop()
        pose = nil
        lastFrameTime = nil
        rotationObservations.removeAll()
        if status == .running || status == .starting {
            status = .notDetermined
        }
    }

    func attach(_ previewLayer: AVCaptureVideoPreviewLayer) {
        guard let camera = PoseCapturePipeline.frontCamera else { return }

        let coordinator = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: previewLayer)
        rotationCoordinator = coordinator

        let applyPreview = { [weak previewLayer] (angle: CGFloat) in
            guard let connection = previewLayer?.connection,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }

        applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
        pipeline.setRotationAngle(coordinator.videoRotationAngleForHorizonLevelCapture)

        rotationObservations = [
            coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: .new) { coordinator, _ in
                let angle = coordinator.videoRotationAngleForHorizonLevelPreview
                Task { @MainActor in applyPreview(angle) }
            },
            coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: .new) { [pipeline] coordinator, _ in
                pipeline.setRotationAngle(coordinator.videoRotationAngleForHorizonLevelCapture)
            },
        ]
    }

    deinit {
        pipeline.stop()
    }
}
