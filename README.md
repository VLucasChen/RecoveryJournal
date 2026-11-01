# RecoveryJournal

A daily journal for people recovering from surgery or injury. Each day the patient records a short description, a pain level and a mobility rating. The app shows how the week is going and charts the trend. It can also write a summary for the clinician, and measure shoulder abduction with the front camera.


## Running the app

1. Download or clone this repository. The default branch, `main`, is the final version.
2. Open `RecoveryJournal.xcodeproj` in Xcode 26.5 or later. The app targets iOS 26.5.
3. Choose an iPhone simulator and press Run. The simulator needs no signing.
4. To run on an iPhone, choose your own team under Signing & Capabilities for the RecoveryJournal target.

No API keys or extra files are needed. There are no third-party packages.

On first launch a short set-up screen asks which body part is recovering, the date of the surgery or injury, and an optional goal. These can be changed later in Settings.

## What works where

| Feature | Simulator | iPhone |
|---|---|---|
| Journal, entry form, Trends, Settings, export | Yes | Yes |
| AI summaries (needs internet) | Yes | Yes |
| Reminders (local notifications) | Yes | Yes |
| Voice dictation | No, on-device speech recognition fails in the simulator | Yes |
| Shoulder measurement (front camera) | No, the simulator has no camera | Yes |

## AI summaries

Summaries are written by Google Gemini through my own Cloudflare Worker proxy, which keeps the API key out of the app (`RecoveryJournal/Models/SummaryService.swift`). The proxy code is in the separate repository `VLucasChen/recovery-journal-proxy`.

Before anything is sent, the app asks once for permission. A summary of a month of entries can take up to about a minute.

## Privacy

Everything is stored on the phone with SwiftData. There is no account, and no name is asked for. The camera video is never saved and never leaves the phone; only the measured angles are kept. Settings explains exactly what a summary sends, and Delete everything removes all data and withdraws the permission.

## Project layout

- `RecoveryJournal/Models`: data models (SwiftData), the summary service, speech, reminders and the camera measurement pipeline.
- `RecoveryJournal/Views`: SwiftUI screens.
- `RecoveryJournal/PrivacyInfo.xcprivacy`: the privacy manifest.
