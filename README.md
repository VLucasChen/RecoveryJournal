<h1 align="center">RecoveryJournal</h1>

<p align="center"><b>Remember your recovery between appointments.</b><br>
A private iOS journal that turns daily pain and mobility notes into a summary a clinician can check.</p>

<p align="center">
  <a href="#demo">Demo</a> ·
  <a href="docs/ARCHITECTURE.md">Architecture</a> ·
  <a href="https://github.com/VLucasChen/recovery-journal-proxy">Proxy repo</a> ·
  <a href="#running-the-app">Run it</a> ·
  <a href="#contact">Contact</a>
</p>

<p align="center">
  <a href="https://github.com/VLucasChen/RecoveryJournal/actions/workflows/ios.yml"><img src="https://github.com/VLucasChen/RecoveryJournal/actions/workflows/ios.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Swift-FA7343?logo=swift&logoColor=white" alt="Swift">
  <img src="https://img.shields.io/badge/SwiftUI-0A84FF?logo=swift&logoColor=white" alt="SwiftUI">
  <img src="https://img.shields.io/badge/SwiftData-1F5F59" alt="SwiftData">
  <img src="https://img.shields.io/badge/Vision-000000?logo=apple&logoColor=white" alt="Vision">
  <img src="https://img.shields.io/badge/Cloudflare_Workers-F38020?logo=cloudflare&logoColor=white" alt="Cloudflare Workers">
  <img src="https://img.shields.io/badge/Gemini-4285F4?logo=googlegemini&logoColor=white" alt="Gemini">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
</p>

Between appointments, people forget how their recovery actually went, and a clinician has a few minutes to ask. RecoveryJournal is an iOS app where a patient spends a minute a day recording pain, mobility and a short note, typed or dictated. Before an appointment it turns any period into a summary where every point links back to the days and the exact words it came from. The patient can say what happened rather than what they recall, and the clinician can read the weeks quickly and check the source.

Built with SwiftUI and SwiftData. It also charts the trend and can measure how far you can raise your arm using the front camera. There is no clinician login: the summary is shared as text or a spreadsheet, and all entries stay on the phone.

> **Not a medical device.** The app records what the user reports and writes a summary of it. It does not diagnose, treat or give medical advice. The camera measurement is only a rough guide to how movement is trending between appointments. It has been checked with synthetic poses and on an iPhone, but not against a clinical measurement, so an accurate reading is for the clinician to take at the appointment.

<p align="center">
  <img src="docs/screenshots/journal.png" width="22%" alt="Journal: the week's average pain, a bar for each day, and recent entries">
  <img src="docs/screenshots/entry.png" width="22%" alt="New entry: description with dictation, then pain and mobility sliders">
  <img src="docs/screenshots/trends.png" width="22%" alt="Trends: pain and mobility over time">
  <img src="docs/screenshots/journal-dark.png" width="22%" alt="Journal in Dark Mode">
</p>

<a id="demo"></a>
<p align="center">
  <a href="docs/demo.mp4"><img src="docs/demo.gif" width="30%" alt="Demo: set-up, adding an entry, trends, Dark Mode and large text"></a><br>
  <sub>40-second walkthrough in the iOS Simulator. <a href="docs/demo.mp4">Watch the full-quality video</a>. Dictation, the camera and summaries are shown below, because they need a real iPhone or a deployed endpoint.</sub>
</p>

On a real iPhone:

<p align="center">
  <img src="docs/screenshots/dictation.png" width="22%" alt="Dictating a journal entry: the words appear as the user speaks">
  <img src="docs/screenshots/measure.png" width="22%" alt="Measuring shoulder raise with the front camera: skeleton overlay and a live angle in degrees">
  <img src="docs/screenshots/summary.png" width="22%" alt="A summary written by Gemini, each point linked to the days it came from">
</p>
<p align="center">
  <sub>Dictation, a camera measurement (face blurred here) and a summary. The summary was written from made-up entries, not real health data.</sub>
</p>

## Features

- **Journal.** One entry per day with a description, pain (0 to 10) and mobility (0 to 10). The home screen shows the week's average pain, how it compares with last week, and a bar for each day.
- **Made for one person's recovery.** A short set-up screen asks which body part, the date of the surgery or injury and one goal, so the app can say "Knee recovery, day 27" and ask "How well can you move your knee today?". No name or account.
- **Voice dictation.** Speech is turned into text on the phone.
- **Trends.** Swift Charts line chart of pain and mobility over 7 days, 30 days or everything. A dashed line crosses days with no entry.
- **AI summaries.** Pick any period of up to 62 days. Google Gemini writes a short summary, and every point links back to the days and the exact words it came from. Summaries can be made automatically every week or month (off by default), and shared as text or exported as a spreadsheet.
- **Reminders.** One local notification if two days pass without an entry, at the hour the person usually records. Tapping it opens a new entry.
- **Shoulder movement measurement.** Raise your arm out to the side in front of the front camera. The phone counts valid repetitions, rejects ones with trunk lean or a turned arm, and records the peak angle. Readings are charted over time as a rough guide to the trend over recent days. It is not an accurate angle: the clinician measures that at the appointment.
- **App lock.** Optional Face ID, Touch ID or passcode lock, with the journal hidden in the app switcher.
- **Accessibility.** Light and Dark Mode, Dynamic Type up to the largest accessibility size, landscape, and VoiceOver labels.

## How it works

```mermaid
flowchart TD
    subgraph Phone["iPhone app (SwiftUI, SwiftData)"]
        direction TB
        UI["Journal, Trends,<br/>Summaries, Settings"]
        Store[("SwiftData")]
        Cam["Front camera"] --> Pose["Vision body pose"]
        Pose --> Angle["Joint angle"]
        Angle --> Rep["Smoothing and<br/>repetition counting"]
        Rep --> Store
        UI <--> Store
    end
    UI -- "chosen days" --> Proxy
    subgraph Cloud["Cloudflare Worker"]
        direction TB
        Proxy["Validate, rate limit,<br/>add API key"]
        Check["Check sources<br/>and quotes"]
    end
    Proxy -- "prompt + JSON schema" --> Gemini["Google Gemini"]
    Gemini -- "JSON summary" --> Check
    Check -- "summary" --> UI
```

A summary is made in five steps:

1. **Choose.** The person picks a period of up to 62 days, or an automatic weekly or monthly schedule (off by default) picks it.
2. **Consent.** The app asks once before sending the chosen days to Gemini.
3. **Request.** The app sends the days' notes, ratings and any shoulder angles to the proxy.
4. **Check.** The proxy asks Gemini for JSON in a fixed schema, then drops any point whose source day or exact quote does not match what was sent.
5. **Show.** The app saves the summary. Each point expands to the days and quoted words it came from.

- **Data stays on the phone.** Entries, summaries and measurements are stored with SwiftData. There is no account. The camera video is analysed frame by frame and never saved; only the measured angles are kept.
- **The API key is never in the app.** Summaries go through a small Cloudflare Worker that holds the Gemini key, limits how often one caller can use it, and tries a second model if the first is slow or overloaded. The proxy is in its own repository, `recovery-journal-proxy`.
- **Summaries are grounded.** The model is asked for a fixed JSON shape in which each point must cite the days and quote the words it is based on, and the response is checked before it is shown.
- **The camera pipeline.** AVFoundation front camera, then Vision body pose on every frame, then confidence gating, then the angle between trunk and upper arm, then smoothing, then repetition counting. A repetition is rejected if, near its peak, the trunk leans more than 12 degrees in over a quarter of the frames, or the upper arm's typical length falls below 75% of its starting length, which means it has turned out of the side plane.

## Running the app

1. Open `RecoveryJournal.xcodeproj` in Xcode 26.5 or later. The app targets iOS 26.5. There are no third-party packages.
2. Choose an iPhone simulator and press Run. The simulator needs no signing.
3. To run on an iPhone, choose your own team under Signing & Capabilities.
4. To run the tests, press Cmd+U, or run `xcodebuild test -project RecoveryJournal.xcodeproj -scheme RecoveryJournal -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`.

| Feature | Simulator | iPhone |
|---|---|---|
| Journal, entry form, Trends, Settings, export | Yes | Yes |
| Reminders (local notifications) | Yes | Yes |
| AI summaries | With the proxy, see below | With a deployed proxy |
| Voice dictation | No, on-device speech recognition fails in the simulator | Yes |
| Shoulder measurement (front camera) | No, the simulator has no camera | Yes |

### Trying the summaries

The address of the author's deployed proxy is not published. To try summaries without a key or a Cloudflare account, run the proxy on your computer with its built-in stand-in model, which builds a summary from the entries it is given:

```bash
cd recovery-journal-proxy
npm run dev:local
```

Then in Xcode choose Product, Scheme, Edit Scheme, Run, Arguments, and add the environment variable `SUMMARY_ENDPOINT` with the value `http://127.0.0.1:8787/summarise`. This works in Debug builds only. To use a real Gemini model on a device, deploy the proxy to your own Cloudflare account (its README has the steps) and put its address in `deployedEndpoint` in `RecoveryJournal/Models/SummaryService.swift`.

Summaries send the chosen days' descriptions, ratings and any shoulder angles to Google Gemini. The app asks once for permission before doing so, and Settings has a button that deletes everything and withdraws the permission. Use made-up entries when trying it with a free API key, because Google's terms for the free tier allow the content to be used to improve its products.

## Project layout

- `RecoveryJournal/Models`: SwiftData models, the summary service, speech, reminders, and the camera measurement pipeline (`PoseCapturePipeline`, `PoseGeometry`, `RepetitionCounter`).
- `RecoveryJournal/Views`: SwiftUI screens.
- `RecoveryJournalTests`: unit tests for the pose geometry, repetition counting, week grouping and the recovery-day count.
- `RecoveryJournal/PrivacyInfo.xcprivacy`: the privacy manifest.
- `docs/screenshots`: images used in this README, made with made-up entries.
- `docs/ARCHITECTURE.md`: data model, summary flow, camera pipeline and design decisions.

## Engineering decisions

- **The API key lives on a proxy, not in the app.** Anything shipped in an app can be extracted, so a small Cloudflare Worker holds the Gemini key, rate-limits each caller to 10 requests a minute, and falls back to a second model when the first is slow. The cost is one more service to run; the proxy has its own tests and API document.
- **A summary point is kept only if it can show its source.** The model must return JSON in which each point cites an entry and quotes it. The proxy drops any point whose source was not in the request or whose quote is not copied exactly from that entry. A shorter summary is better than an unsupported one.
- **Camera repetitions are rejected, not trusted.** A raw angle can look good while the person leans or turns. A repetition is discarded if, near its peak, the trunk is leaning more than 12 degrees for over a quarter of the frames, or the upper arm's typical length falls below 75% of its starting length. The thresholds were set by hand and checked with synthetic poses (0 to 170 degrees) and on an iPhone, not against a goniometer.
- **Only measurements are stored, never video.** Frames are analysed one at a time and thrown away, which keeps the privacy story short and the storage small.
- **Data stays on the phone and consent comes first.** There is no account. The chosen days are sent to Gemini only after the person agrees once, and "Delete everything" withdraws that permission.

More detail on each, and the data model, is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Privacy

Health information is sensitive, and in Australia it is protected as "sensitive information" under the Privacy Act 1988 and the Australian Privacy Principles. This project has not been assessed against them, and it is a portfolio project, not a service for real patients. What follows is how it is built and where it falls short.

**What it does**

| Data | Where it goes |
|---|---|
| Entries, ratings, summaries, shoulder angles | Stored on the phone only, in the app's own storage. No account, no name, no analytics, no tracking. |
| Camera video | Analysed frame by frame on the phone and never saved or sent. Only the measured angles are kept. |
| Speech | Turned into text on the phone (on-device recognition is required; dictation is off if the phone cannot do it). |
| The days chosen for a summary | Sent through the proxy to Google Gemini: notes, ratings and shoulder angles, with no name or account. Only after the person agrees once, and only when they ask for a summary or have turned automatic summaries on. |

- **Data minimisation.** The request carries only the fields the summary needs, and the proxy copies only those expected fields, so anything extra is never forwarded to the model.
- **The proxy stores nothing.** It has no database. Its code does not log journal text; it logs model names, timeouts and the model service's error responses.
- **App lock (optional).** Settings can lock the app with Face ID, Touch ID or the phone passcode. It locks when the app goes to the background, and covers everything, including open sheets and the camera, so the journal is not visible in the app switcher. It is off by default and cannot be turned on if the phone has no passcode.
- **Control.** "Delete everything" in Settings removes every entry, summary and measurement from the phone and withdraws the permission to send data to Gemini. Summaries and spreadsheets can be shared as text or CSV, and the person chooses where they go.
- **Declared.** `PrivacyInfo.xcprivacy` declares the health and user-content data the app handles and that nothing is used for tracking.

**What it does not do**

- **Data sent to Gemini is outside the app's control afterwards.** Deleting the app's data does not recall what Google already received. On the free tier Google may keep it to improve its products, so only made-up entries should be used with a free key. The processing location is not chosen by the app and may be outside Australia.
- **The lock is optional and only as strong as the phone's passcode.** It is off by default and it does not encrypt anything itself; the data is protected by the phone's own encryption. Anyone who knows the passcode can open the app. The lock's rules are covered by unit tests, and turning it on, locking, a failed or cancelled Face ID prompt, retrying, and the lock covering an open sheet were checked in the simulator with simulated Face ID. It has not been tried with a real face on a real phone.
- **No encryption added on top of what iOS provides**, and no backup or sync, so losing the phone without a device backup loses the journal.
- **A shared summary or spreadsheet leaves the app.** After it is sent to a clinician or anyone else, it is subject to that person's handling.
- **Not assessed.** No privacy impact assessment, no security review by a third party, and no claim of compliance with any health privacy law or standard.

## Tech stack

| Area | Choice |
|---|---|
| App | Swift, SwiftUI, no third-party packages |
| Storage | SwiftData, `@AppStorage` for the profile |
| Charts | Swift Charts |
| Camera | AVFoundation capture, Vision body pose |
| Speech, reminders and lock | Speech framework (on-device), UserNotifications, LocalAuthentication |
| Summaries | Cloudflare Worker proxy, Google Gemini with a JSON schema |
| Tests and CI | Swift Testing, GitHub Actions on macOS |

## Status and limitations

- The camera measurement is a rough, single-camera 2D guide to the trend over recent days. Its accuracy has not been compared with a goniometer and the posture thresholds were set by hand, so it should not be read as a precise angle. The accurate measurement is the clinician's, taken at the appointment.
- The app is English only.
- Unit tests cover the camera geometry, repetition counting and date logic. There are no automated UI tests yet.

## Contact

**Lucas Huang** · [github.com/VLucasChen](https://github.com/VLucasChen) · [linkedin.com/in/lucasvchen](https://www.linkedin.com/in/lucasvchen). Questions and suggestions are welcome as [issues](https://github.com/VLucasChen/RecoveryJournal/issues).

MIT licence, see [LICENSE](LICENSE).
