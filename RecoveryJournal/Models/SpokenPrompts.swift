//
//  SpokenPrompts.swift
//  RecoveryJournal
//

import AVFoundation

final class SpokenPrompts {
    private let synthesiser = AVSpeechSynthesizer()

    func say(_ text: String) {
        let session = AVAudioSession.sharedInstance()
        if session.category != .playback {
            try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        }
        try? session.setActive(true)

        synthesiser.stopSpeaking(at: .word)
        synthesiser.speak(AVSpeechUtterance(string: text))
    }

    func stop() {
        synthesiser.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
