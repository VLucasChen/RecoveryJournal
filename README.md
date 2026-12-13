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

Between appointments, people forget how their recovery actually went, and a clinician has a few minutes to ask. A patient records pain, mobility and a short note each day; before an appointment the app turns any period into a summary where every point links back to the days and exact words it came from.

## Highlights

- **Grounded LLM summaries.** Gemini returns JSON in a fixed schema, and every point must cite an entry, with a quote from the notes where it rests on them. The proxy removes any source that names an entry that was not sent, drops a point left without a source, and empties any quote that is not copied exactly.
- **Evaluated, not just wired up.** 11 synthetic journals (3 to 62 entries, prompt injection, a non-English note) against the deployed proxy: 11/11 answers in the expected shape, 11/11 with every point grounded (the proxy's own check is part of that), and the injected instruction not obeyed. [Results and caveats](https://github.com/VLucasChen/recovery-journal-proxy#evaluating-the-summaries).
- **On-device pose pipeline.** Vision body pose, confidence gating, joint angle, smoothing and repetition counting, rejecting repetitions where the trunk leans over 12 degrees near the peak or the arm turns out of the side plane.
- **Private by default.** Entries stay on the phone unless you ask for a summary, and then only the entries in the chosen period go to Gemini (notes exactly as written, ratings and angles as recorded, no redaction), with the text of the previous summary if there is one, after a one-time consent. Video is never stored, and the API key lives only on a rate-limited Cloudflare Worker with model fallback.
- **Built properly.** About 6,000 lines of Swift with no third-party packages, unit tests and CI on both repos, Dynamic Type, VoiceOver and an optional Face ID lock.

> **Not a medical device.** The app records what the user reports and summarises it. It does not diagnose, treat or give medical advice. The camera measurement is a rough guide to the trend between appointments, not a clinical reading; the accurate measurement is the clinician's, taken at the appointment.

<a id="demo"></a>
<p align="center">
  <a href="docs/demo.mp4"><img src="docs/demo.gif" width="30%" alt="Demo: set-up, adding an entry, trends, Dark Mode and large text"></a><br>
  <sub>42-second walkthrough in the iOS Simulator. <a href="docs/demo.mp4">Watch the full-quality video</a>.</sub>
</p>

<p align="center">
  <img src="docs/screenshots/journal.png" width="22%" alt="Journal: the week's average pain, a bar for each day, and recent entries">
  <img src="docs/screenshots/entry.png" width="22%" alt="New entry: description with dictation, then pain and mobility sliders">
  <img src="docs/screenshots/trends.png" width="22%" alt="Trends: pain and mobility over time">
  <img src="docs/screenshots/journal-dark.png" width="22%" alt="Journal in Dark Mode">
</p>

On a real iPhone:

<p align="center">
  <img src="docs/screenshots/dictation.png" width="22%" alt="Dictating a journal entry: the words appear as the user speaks">
  <img src="docs/screenshots/measure.png" width="22%" alt="Measuring shoulder raise with the front camera: skeleton overlay and a live angle in degrees">
  <img src="docs/screenshots/summary.png" width="22%" alt="A summary written by Gemini, each point linked to the days it came from">
  <img src="docs/screenshots/summary-sources.png" width="22%" alt="A summary point opened to show its source: the entry from that day, with the quoted words highlighted">
</p>
<p align="center">
  <sub>Dictation, a camera measurement (face blurred here), a summary, and one of its points opened to show the entry it came from, with the quoted words highlighted. The summaries were written from made-up entries, not real health data.</sub>
</p>

## Features

- **Journal.** One entry per day with a description, pain (0 to 10) and mobility (0 to 10). The home screen shows the week's average pain, how it compares with last week, and a bar for each day.
- **Made for one person's recovery.** A short set-up asks which body part, the date of the surgery or injury and one goal, so the app can say "Knee recovery, day 27". No name or account.
- **Voice dictation.** Speech is turned into text on the phone.
- **Trends.** Swift Charts line chart of pain and mobility over 7 days, 30 days or everything.
- **AI summaries.** Any period of up to 62 days, made on request or automatically every week or month (off by default). When there is an earlier summary, the new one also says what has changed since it, marked as based on that summary rather than on entries. Summaries can be shared as text, and all entries exported as a spreadsheet.
- **Reminders.** One local notification if two days pass without an entry, at the hour the person usually records.
- **Shoulder movement measurement.** Raise your arm out to the side in front of the front camera; the phone counts valid repetitions and records the peak angle, charted over time as a rough guide to the trend.
- **App lock and control.** Optional Face ID, Touch ID or passcode lock, and one button that deletes everything and withdraws consent.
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
    UI -- "chosen days,<br/>previous summary" --> Proxy
    subgraph Cloud["Cloudflare Worker"]
        direction TB
        Proxy["Validate, rate limit,<br/>add API key"]
        Check["Check sources<br/>and quotes"]
    end
    Proxy -- "prompt + JSON schema" --> Gemini["Google Gemini"]
    Gemini -- "JSON summary" --> Check
    Check -- "summary" --> UI
```

Key decisions:

- **The API key lives on a proxy, not in the app.** Anything shipped in an app can be extracted, so a Cloudflare Worker holds the Gemini key, limits each caller to 10 requests a minute, and falls back to a second model when the first is slow or overloaded.
- **A summary point is kept only if it can show its source.** A shorter summary is better than an unsupported one. The overview and the comparison with the previous summary carry no sources, and the comparison says so on screen.
- **Camera repetitions are rejected, not trusted.** A raw angle can look good while the person leans or turns, so a repetition is discarded if, near its peak, the trunk leans more than 12 degrees in over a quarter of the frames, or the upper arm's typical length falls below 75% of its starting length. The thresholds were set by hand and checked with synthetic poses (0 to 170 degrees), on an iPhone, and informally against a protractor (see the limitations below), not against a goniometer.
- **Only measurements are stored, never video.** Frames are analysed one at a time and thrown away.

More detail is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Data flows, controls and known gaps are in [docs/PRIVACY.md](docs/PRIVACY.md).

## Running the app

1. Open `RecoveryJournal.xcodeproj` in Xcode 26.5 or later (tested with 26.6). The app targets iOS 26.5. There are no third-party packages.
2. Choose an iPhone simulator and press Run. The simulator needs no signing.
3. To run on an iPhone, choose your own team under Signing & Capabilities.
4. To run the tests, press Cmd+U, or run `xcodebuild test -project RecoveryJournal.xcodeproj -scheme RecoveryJournal -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`.

| Feature | Simulator | iPhone |
|---|---|---|
| Journal, entry form, Trends, Settings, export | Yes | Yes |
| Reminders (local notifications) | Yes | Yes |
| AI summaries | With the local proxy, see below | With a deployed proxy |
| Voice dictation | No, on-device speech recognition fails in the simulator | Yes |
| Shoulder measurement (front camera) | No, the simulator has no camera | Yes |

<details>
<summary><b>Trying the summaries</b></summary>

The address of the author's deployed proxy is not published. To try summaries without a key or a Cloudflare account, run the proxy on your computer with its built-in stand-in model, which builds a summary from the entries it is given:

```bash
cd recovery-journal-proxy
npm run dev:local
```

Then in Xcode choose Product, Scheme, Edit Scheme, Run, Arguments, and add the environment variable `SUMMARY_ENDPOINT` with the value `http://127.0.0.1:8787/summarise`. This works in Debug builds only. To use a real Gemini model on a device, deploy the proxy to your own Cloudflare account (its README has the steps) and put its address in `deployedEndpoint` in `RecoveryJournal/Models/SummaryService.swift`.

Use made-up entries when trying it with a free API key, because Google's terms for the free tier allow the content to be used to improve its products.

</details>

## Project layout

- `RecoveryJournal/Models`: SwiftData models, the summary service, speech, reminders, and the camera measurement pipeline (`PoseCapturePipeline`, `PoseGeometry`, `RepetitionCounter`).
- `RecoveryJournal/Views`: SwiftUI screens.
- `RecoveryJournalTests`: 52 unit tests for the pose geometry, repetition counting, week grouping, the recovery profile, export, summaries and the app lock.
- `docs`: architecture, privacy, screenshots and the demo.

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

- The camera measurement is a rough, single-camera 2D guide to the trend. In an informal check, three people each took three readings at 45, 90 and 135 degrees (27 readings) against a protractor, with the phone held in one position. Every reading was within 5% of the protractor angle, which is 2.3 degrees at 45, 4.5 at 90 and 6.8 at 135. That is a small sample from one setup and not a clinical validation. It has not been compared with a goniometer.
- The summary evaluation is small (11 cases, one run each) and measures structure and grounding, not whether a summary is useful to a clinician.
- The comparison with the previous summary has no sources to check and has only been tried by hand against the real model.
- The app is English only, and there are no automated UI tests yet.

## Contact

**Lucas Huang** · [github.com/VLucasChen](https://github.com/VLucasChen) · [linkedin.com/in/lucasvchen](https://www.linkedin.com/in/lucasvchen). Questions and suggestions are welcome as [issues](https://github.com/VLucasChen/RecoveryJournal/issues).

MIT licence, see [LICENSE](LICENSE).
