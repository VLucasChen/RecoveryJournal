# Architecture

RecoveryJournal is a single-target SwiftUI app with no third-party packages. Data lives on the phone in SwiftData. The only network call is the optional AI summary, which goes through a separate proxy.

## Data model

| Model | Holds |
|---|---|
| `RecoveryEntry` | One day: date, description, pain (0 to 10), mobility (0 to 10). One entry per day, enforced in the form. |
| `RecoverySummary` | A generated summary: period, overview, and points. Each point has text and sources; each source is an entry id, its date, and the exact quote the point is based on. It may also hold what changed since the previous summary, and that summary's period. |
| `ROMMeasurement` | One shoulder measurement: date, side, peak angle, lowest valid repetition, counts of valid and rejected repetitions, and the angle series. Only angles are stored, never video. |

The person's body part, date of surgery or injury and goal are small settings kept with `@AppStorage`, not models.

## Screens

`RootView` is a `TabView` with Journal, Summaries and Trends. Settings and About are separate screens. A set-up screen is shown on first launch. The views read their data with `@Query`; the longer-running work (summary generation, camera capture, dictation) sits in observable classes under `Models`.

## How a summary is made

1. The person picks a period (up to 62 days), or an automatic schedule (weekly or monthly, off by default) makes one when the app opens after a full period.
2. The app asks once for permission to send the entries in the chosen period to Google Gemini. "Delete everything" in Settings withdraws it.
3. `SummaryService` sends the days' descriptions, ratings and any shoulder angles to the proxy. If an earlier summary ended before the chosen period starts, the most recent one's overview and point texts go too, so the answer can say what has changed (`changesSinceLast`). A summary that overlaps the period is not used.
4. The proxy validates the request, adds the API key, and asks Gemini for JSON in a fixed schema. It checks the answer again: every source must name an entry that was sent, every quote must be copied exactly from that entry, and points without a genuine source are dropped.
5. The app saves the summary. Each point expands to show the days it came from, with the quoted words highlighted. What changed since the previous summary is shown on its own, with a note that it comes from that summary's text and has no days to check.

Why a proxy: anything shipped inside an app can be extracted from it, so the API key lives only on the proxy, which also rate-limits callers and falls back to a second model if the first is slow or overloaded. See the `recovery-journal-proxy` repository.

## How the camera measurement works

```
AVFoundation front camera
  -> Vision body pose on every frame
  -> confidence gating (low-confidence joints are ignored)
  -> angle between trunk and upper arm, measured in the image
  -> smoothing
  -> repetition counting
  -> saved as a measurement
```

- **Posture checks.** A repetition is rejected if, among the frames near its peak, the trunk leans more than 12 degrees in over a quarter of them, or if the upper arm's typical length is below 75% of its starting length, which means it has turned out of the side plane.
- **Guidance.** Spoken prompts guide the person from 2 to 3 metres away. Recording starts by itself after the arm is held still, and finishes after three valid repetitions.
- **Audio session.** Dictation sets the audio session to record only, so spoken prompts use their own playback session and dictation resets the session when it stops.
- **What has and has not been checked.** The geometry was checked with synthetic poses (angles from 0 to 170 degrees, and repetitions that lean or turn being rejected) and the whole flow was used on an iPhone. It was also compared informally with a protractor: three people each took three readings at 45, 90 and 135 degrees (27 readings), and every reading was within 5% of the protractor angle. That is a small sample from one setup. It has not been compared with a goniometer. It is meant as a rough guide to the trend between appointments, and the accurate measurement is the clinician's, taken at the appointment.

## Reminders

A local notification is scheduled when two days pass without an entry, at the hour the person usually records (kept between 9 am and 9 pm), and moves on whenever an entry is added. An `AppDelegate` is the notification centre's delegate from launch, so a reminder that arrives while the app is open still shows, and tapping one opens a new entry even when the tap launches the app.

## Privacy

- Entries, summaries and measurements never leave the phone, except the entries in the chosen period, and the previous summary's text, sent for a summary after the person has agreed.
- Optional app lock (`AppLock`, `LockView`): Face ID, Touch ID or the phone passcode through `LocalAuthentication`. The lock window sits above the app's own window so it also covers sheets and the camera, and the lock engages when the app enters the background, not when it is merely inactive (permission prompts and the Face ID sheet itself make it inactive). Turning the lock on first requires one successful check, so it cannot lock the owner out.
- No account, no name, no analytics.
- The camera video is analysed frame by frame and never saved.
- `PrivacyInfo.xcprivacy` declares the app's data use.

## Accessibility

- Light and Dark Mode, with colour sets that have their own variants and stronger variants for Increase Contrast. Secondary text is dark enough to reach 4.5:1 on every background.
- Dynamic Type up to the largest accessibility size: side-by-side layouts stack, the chart grows taller with fewer labels, and the rating numbers scale with the text.
- Landscape on iPhone.
- VoiceOver: the Trends chart can be stepped through day by day, and form problems are read aloud as they appear.
- Information is never carried by colour alone: the chart separates pain and mobility by line width and marker size as well as colour.
