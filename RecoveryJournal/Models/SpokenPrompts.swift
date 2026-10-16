//
//  SpokenPrompts.swift
//  RecoveryJournal
//

import AVFoundation

final class SpokenPrompts {
    private let synthesiser = AVSpeechSynthesizer()

    func say(_ text: String) {
        synthesiser.stopSpeaking(at: .word)
        synthesiser.speak(AVSpeechUtterance(string: text))
    }

    func stop() {
        synthesiser.stopSpeaking(at: .immediate)
    }
}
