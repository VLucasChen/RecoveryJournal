//
//  MeasureView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct MeasureView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ROMMeasurement.date, order: .reverse) private var measurements: [ROMMeasurement]

    @AppStorage("measureSide") private var side = ShoulderSide.right
    @AppStorage("hasSeenMeasureInstructions") private var hasSeenInstructions = false

    @State private var controller = PoseCaptureController()
    @State private var session: MeasurementSession?
    @State private var prompts = SpokenPrompts()
    @State private var isOnCamera = false
    @State private var isShowingFullInstructions = false
    var body: some View {
        NavigationStack {
            Group {
                if let session, session.phase == .finished, let summary = session.summary {
                    MeasurementResultView(
                        side: side,
                        summary: summary,
                        previous: measurements.first { $0.side == side },
                        onSave: { save(summary, series: session.angleSeries) },
                        onRetake: retake,
                        onDiscard: close
                    )
                } else if isOnCamera {
                    cameraScreen
                } else {
                    instructions
                }
            }
            .toolbar {
                if session?.phase != .finished {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel", action: close)
                    }
                }
                if session?.phase == .recording {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Finish") {
                            session?.finish()
                        }
                    }
                }
            }
        }
        .onChange(of: session?.phase) { _, phase in
            if phase == .finished {
                controller.stop()
            }
        }
    }

    private var instructions: some View {
        List {
            Section {
                Picker("Shoulder", selection: $side) {
                    ForEach(ShoulderSide.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Which shoulder are you measuring?")
                    .foregroundStyle(Theme.secondaryText)
            }

            if hasSeenInstructions && isShowingFullInstructions == false {
                Section {
                    Text("Stand 2 to 3 metres from the phone, facing it, then raise your \(side.title.lowercased()) arm out to the side three times.")
                    Button("Show the full instructions") {
                        isShowingFullInstructions = true
                    }
                }
            } else {
                setUpSection
                movementSection
            }

            Section {
                Label("Stop if you feel sharp pain. Move only as far as is comfortable. This is not a test to push through.", systemImage: "hand.raised.fill")
                    .foregroundStyle(Theme.warning)
            } footer: {
                Text("The reading is a progress indicator from your phone camera, not a clinical measurement. The video is analysed on this phone as it is filmed and is never saved or sent anywhere.")
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Measure your shoulder")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button {
                hasSeenInstructions = true
                isOnCamera = true
            } label: {
                Text("Start the camera")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityHint("Turns on the front camera. Stand back so your upper body is in view.")
            .padding()
            .background(.bar)
        }
    }

    private var setUpSection: some View {
        Section {
            numbered(1, "Prop your phone upright at about chest height, against something steady.")
            numbered(2, "Stand 2 to 3 metres away, facing the screen, so your head, both arms and hips are in view.")
            numbered(3, "Use good light with nothing bright behind you, and wear a fitted top if you can.")
            numbered(4, "Turn the volume up. The app tells you each step out loud, since the screen is hard to read from there.")
        } header: {
            Text("Set up")
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private var movementSection: some View {
        Section {
            numbered(1, "Rest your \(side.title.lowercased()) arm by your side, palm facing forward, and hold still. Recording starts by itself.")
            numbered(2, "Raise the arm out to the side, keeping it in line with your body, as if sliding it up a wall.")
            numbered(3, "Go as high as is comfortable without leaning or shrugging.")
            numbered(4, "Lower it slowly back to your side.")
            numbered(5, "Do this three times. The app counts each one and finishes by itself.")
        } header: {
            Text("The movement")
                .foregroundStyle(Theme.secondaryText)
        }
    }

    private func numbered(_ number: Int, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Text("\(number)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.accentColor, in: Circle())
        }
    }

    @ViewBuilder
    private var cameraScreen: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch controller.status {
            case .running, .starting:
                CameraPreview(controller: controller)
                    .ignoresSafeArea()
                SkeletonOverlay(
                    pose: controller.pose,
                    side: side,
                    highlightColour: session?.postureWarning == nil ? .green : .orange,
                    showsUpright: session?.postureWarning == .leaning
                )
                .ignoresSafeArea()
                if let session {
                    cameraOverlay(session)
                }
            case .notDetermined:
                ProgressView()
                    .tint(.white)
            case .denied, .restricted, .unavailable, .failed:
                cameraProblem
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .task {
            startSession()
            await controller.start()
        }
        .onDisappear {
            controller.stop()
            prompts.stop()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, session?.phase != .finished {
                Task { await controller.start() }
            } else if phase == .background {
                controller.stop()
            }
        }
    }

    private func startSession() {
        let session = MeasurementSession(side: side)
        session.onAnnouncement = { [prompts] text in
            prompts.say(text)
        }
        self.session = session
        controller.onPose = { pose, time in
            session.process(pose, at: time)
        }
    }

    private func cameraOverlay(_ session: MeasurementSession) -> some View {
        VStack(spacing: 16) {
            if session.phase == .recording {
                repetitionDots(session)
                    .padding(.top, 8)
            }

            Spacer()

            if let message = session.guidance.message {
                banner(message, systemImage: "figure.stand")
            } else if session.phase == .positioning {
                holdBanner(session)
            } else {
                if let warning = session.postureWarning {
                    postureBanner(warning)
                }
                if let angle = session.liveAngle {
                    liveAngle(angle)
                }
            }
        }
        .padding(.bottom, 40)
        .padding(.horizontal)
    }

    private func liveAngle(_ angle: Double) -> some View {
        VStack(spacing: 0) {
            Text("\(Int(angle.rounded()))°")
                .font(.system(size: 96, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text("\(side.title) shoulder")
                .font(.title3.weight(.semibold))
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.6), radius: 8)
        .accessibilityElement(children: .combine)
    }

    private func repetitionDots(_ session: MeasurementSession) -> some View {
        HStack(spacing: 12) {
            ForEach(0..<MeasurementSession.targetRepetitions, id: \.self) { index in
                Image(systemName: index < session.validRepetitionCount ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 34))
                    .foregroundStyle(index < session.validRepetitionCount ? .green : .white)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(.black.opacity(0.5), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(session.validRepetitionCount) of \(MeasurementSession.targetRepetitions) repetitions counted")
    }

    private func holdBanner(_ session: MeasurementSession) -> some View {
        VStack(spacing: 12) {
            Text("Rest your \(side.title.lowercased()) arm by your side and hold still")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            ProgressView(value: session.holdProgress)
                .tint(.green)
        }
        .foregroundStyle(.white)
        .padding()
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
    }

    private func postureBanner(_ warning: RepetitionIssue) -> some View {
        VStack(spacing: 6) {
            Label(warning.cue, systemImage: "exclamationmark.triangle.fill")
                .font(.title2.weight(.bold))
            Text("Otherwise this repetition won't count, because the reading would not compare with your others.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.warningBanner, in: RoundedRectangle(cornerRadius: 16))
    }

    private func banner(_ text: String, systemImage: String) -> some View {
        Label(text, systemImage: systemImage)
            .font(.title2.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
    }

    private var cameraProblem: some View {
        ContentUnavailableView {
            Label(controller.status.title, systemImage: "video.slash")
        } description: {
            VStack(spacing: 8) {
                Text(controller.status.explanation)
                if let instruction = controller.status.settingsInstruction {
                    Text(instruction)
                        .font(.footnote)
                }
            }
                .foregroundStyle(Theme.secondaryText)
        } actions: {
            if controller.status == .denied,
               let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                Button("Turn on in iOS Settings") {
                    openURL(settingsURL)
                }
                .buttonStyle(.borderedProminent)
            }
            if controller.status == .failed {
                Button("Try again") {
                    Task { await controller.start() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .foregroundStyle(.white)
    }

    private func save(_ summary: MeasurementSummary, series: [Double]) {
        guard let reading = summary.reading else { return }

        let measurement = ROMMeasurement(
            side: side,
            peakAngle: reading,
            lowestValidPeak: summary.lowestValidPeak ?? reading,
            validRepetitions: summary.validPeaks.count,
            rejectedRepetitions: summary.rejectedCount,
            angleSeries: series
        )
        modelContext.insert(measurement)

        close()
    }

    private func retake() {
        session = nil
        isOnCamera = true
    }

    private func close() {
        controller.stop()
        prompts.stop()
        dismiss()
    }
}

#Preview {
    MeasureView()
        .modelContainer(for: [RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self], inMemory: true)
}
