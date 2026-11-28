//
//  SpeechTranscriber.swift
//  RecoveryJournal
//

import AVFoundation
import Observation
import Speech

@MainActor
@Observable
final class SpeechTranscriber {
    private(set) var transcript = ""
    private(set) var isRecording = false
    private(set) var errorMessage: String?

    @ObservationIgnored private let recogniser = SFSpeechRecognizer()
    @ObservationIgnored private let audioEngine = AVAudioEngine()
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?

    func start() async {
        errorMessage = nil

        guard await hasPermission() else {
            errorMessage = "Voice input needs the microphone and speech recognition. You can turn them on in Settings, under Apps, then RecoveryJournal."
            return
        }

        guard let recogniser, recogniser.supportsOnDeviceRecognition else {
            errorMessage = "This phone cannot turn speech into text by itself, so voice input is off. You can type your entry instead."
            return
        }

        do {
            try startRecording(with: recogniser)
        } catch {
            stop()
            errorMessage = "Voice input could not start. You can type your entry instead."
        }
    }

    func stop() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isRecording = false

        let session = AVAudioSession.sharedInstance()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        try? session.setCategory(.soloAmbient)
    }

    private func hasPermission() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        guard speechStatus == .authorized else {
            return false
        }

        return await AVAudioApplication.requestRecordPermission()
    }

    private func startRecording(with recogniser: SFSpeechRecognizer) throws {
        transcript = ""

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        self.request = request

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRecording = true

        task = recogniser.recognitionTask(with: request) { result, error in
            guard self.isRecording else { return }

            if let result {
                self.transcript = result.bestTranscription.formattedString
            }
            if error != nil {
                self.stop()
                if self.transcript.isEmpty {
                    self.errorMessage = "Voice input stopped before any words were heard. You can try again or type your entry."
                }
            } else if result?.isFinal == true {
                self.stop()
            }
        }
    }
}

enum DictationStatus {
    case notAskedYet
    case on
    case microphoneOff
    case speechRecognitionOff
    case unavailable

    static func current() -> DictationStatus {
        let speech = SFSpeechRecognizer.authorizationStatus()
        let microphone = AVAudioApplication.shared.recordPermission

        if speech == .denied || speech == .restricted {
            return .speechRecognitionOff
        }
        if microphone == .denied {
            return .microphoneOff
        }
        if speech == .notDetermined || microphone == .undetermined {
            return .notAskedYet
        }
        if SFSpeechRecognizer()?.supportsOnDeviceRecognition != true {
            return .unavailable
        }
        return .on
    }

    var title: String {
        switch self {
        case .notAskedYet: "Not set up yet"
        case .on: "On"
        case .microphoneOff: "Microphone off"
        case .speechRecognitionOff: "Speech recognition off"
        case .unavailable: "Unavailable"
        }
    }

    var explanation: String {
        switch self {
        case .notAskedYet:
            "You'll be asked for the microphone and speech recognition the first time you tap Dictate in an entry."
        case .on:
            "Speech is turned into text on this phone and is not recorded. To switch dictation off, open iOS Settings, then Apps, then RecoveryJournal, and turn off Microphone or Speech Recognition."
        case .microphoneOff:
            "Microphone access is off, so entries are typed. To dictate, open iOS Settings, then Apps, then RecoveryJournal, and turn Microphone on."
        case .speechRecognitionOff:
            "Speech recognition is off, so entries are typed. To dictate, open iOS Settings, then Apps, then RecoveryJournal, and turn Speech Recognition on."
        case .unavailable:
            "This phone cannot turn speech into text by itself, so dictation stays off and entries are typed."
        }
    }

    var canChangeInSettings: Bool {
        self == .on || self == .microphoneOff || self == .speechRecognitionOff
    }
}
