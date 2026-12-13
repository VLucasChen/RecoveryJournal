# Privacy

Health information is sensitive, and in Australia it is protected as "sensitive information" under the Privacy Act 1988 and the Australian Privacy Principles. This project has not been assessed against them, and it is a portfolio project, not a service for real patients. What follows is how it is built and where it falls short.

**What it does**

| Data | Where it goes |
|---|---|
| Entries, ratings, summaries, shoulder angles | Stored on the phone only, in the app's own storage. No account, no name, no analytics, no tracking. |
| Camera video | Analysed frame by frame on the phone and never saved or sent. Only the measured angles are kept. |
| Speech | Turned into text on the phone (on-device recognition is required; dictation is off if the phone cannot do it). |
| The entries in the period chosen for a summary | Sent through the proxy to Google Gemini: notes exactly as written, ratings and shoulder angles as recorded, with no name or account. Only after the person agrees once, and only when they ask for a summary or have turned automatic summaries on. |
| The previous summary | If an earlier summary ended before the chosen period, its overview and point texts are sent with the entries, so the new summary can say what has changed. The new-summary screen says when this will happen. |

- **Data minimisation.** The request carries only the fields the summary needs, and the proxy copies only those expected fields, so anything extra is never forwarded to the model.
- **The proxy stores nothing.** It has no database. The caller's IP address is used only as the key for the rate limit (10 requests a minute), passed to Cloudflare's rate limiter; the Worker's code does not store or log it. Cloudflare, which hosts the Worker, processes requests under its own terms. Its code does not log journal text; it logs model names, timeouts, and the status code and short category of a model error (for example RESOURCE_EXHAUSTED), never the error text.
- **App lock (optional).** Settings can lock the app with Face ID, Touch ID or the phone passcode. It locks when the app goes to the background, and covers everything, including open sheets and the camera, so the journal is not visible in the app switcher. It is off by default and cannot be turned on if the phone has no passcode.
- **Control.** "Delete everything" in Settings removes every entry, summary and measurement from the phone and withdraws the permission to send data to Gemini. Summaries and spreadsheets can be shared as text or CSV, and the person chooses where they go.
- **Declared.** `PrivacyInfo.xcprivacy` declares the health and user-content data the app handles and that nothing is used for tracking.

**What it does not do**

- **Descriptions are sent exactly as written, with no redaction.** Names, places or other personal details a person types or dictates into a description are sent to Gemini as they are. The app does not try to find and remove them, and the consent prompt and the summary screen say so.
- **Data sent to Gemini is outside the app's control afterwards.** Deleting the app's data does not recall what Google already received. On the free tier Google may keep it to improve its products, so only made-up entries should be used with a free key. The processing location is not chosen by the app and may be outside Australia.
- **The lock is optional and only as strong as the phone's passcode.** It is off by default and it does not encrypt anything itself; the data is protected by the phone's own encryption. Anyone who knows the passcode can open the app. The lock's rules are covered by unit tests, and it was tried on a real iPhone with Face ID.
- **No encryption added on top of what iOS provides**, and no backup or sync, so losing the phone without a device backup loses the journal.
- **A shared summary or spreadsheet leaves the app.** After it is sent to a clinician or anyone else, it is subject to that person's handling.
- **Not assessed.** No privacy impact assessment, no security review by a third party, and no claim of compliance with any health privacy law or standard.
