//
//  GeminiConsent.swift
//  RecoveryJournal
//

import Foundation

enum GeminiConsent {
    static let storageKey = "agreedToGemini"

    static let title = "Send these days to Google Gemini?"

    static let message = "To write a summary, the descriptions, ratings and shoulder angles of the days you choose are sent to Google Gemini through a small server made for this app. If you have an earlier summary, its text is sent too, so the new one can say what has changed. Descriptions are sent exactly as you wrote them: the app does not remove names, places or other personal details, so leave out anything you would not want Google to receive. No name or account is sent. Google's terms apply to what it receives, and on the free tier Google may keep it to improve its services. You are asked once. Delete everything in Settings also takes this back."
}
