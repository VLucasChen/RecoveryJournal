//
//  SettingsView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entries: [RecoveryEntry]
    @Query private var summaries: [RecoverySummary]
    @Query private var measurements: [ROMMeasurement]

    @AppStorage("summarySchedule") private var schedule = SummarySchedule.off
    @AppStorage("remindersEnabled") private var remindersEnabled = false
    @AppStorage("bodyPart") private var bodyPart = BodyPart.knee
    @AppStorage("injuryDate") private var injuryTime = Date.now.timeIntervalSince1970
    @AppStorage("goal") private var goal = ""
    @AppStorage(GeminiConsent.storageKey) private var agreedToGemini = false

    @State private var isConfirmingDelete = false
    @State private var isAskingConsent = false
    @State private var dictationStatus = DictationStatus.current()
    @State private var notificationsBlocked = false
    @AppStorage(AppLock.storageKey) private var lockEnabled = false
    @State private var lockProblem: String?

    var body: some View {
        List {
            Section {
                Picker(selection: $bodyPart) {
                    ForEach(BodyPart.allCases) { part in
                        Text(part.title).tag(part)
                    }
                } label: {
                    Label("Recovering", systemImage: "figure.walk")
                }

                DatePicker(
                    selection: Binding {
                        Date(timeIntervalSince1970: injuryTime)
                    } set: { newDate in
                        injuryTime = newDate.timeIntervalSince1970
                    },
                    in: ...Date.now,
                    displayedComponents: .date
                ) {
                    Label("Surgery or injury", systemImage: "calendar")
                }
                .environment(\.calendar, JournalWeek.calendar)

                Label {
                    TextField("Your goal", text: $goal, axis: .vertical)
                } icon: {
                    Image(systemName: "flag")
                }
            } header: {
                Text("My recovery")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text("The journal uses these to say which day of your recovery it is and to word its questions. They stay on this phone.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                LabeledContent {
                    Text("\(entries.count)")
                        .foregroundStyle(Theme.secondaryText)
                } label: {
                    Label("Entries recorded", systemImage: "book.pages")
                }
                LabeledContent {
                    Text("\(summaries.count)")
                        .foregroundStyle(Theme.secondaryText)
                } label: {
                    Label("Summaries saved", systemImage: "doc.text")
                }
                LabeledContent {
                    Text("\(measurements.count)")
                        .foregroundStyle(Theme.secondaryText)
                } label: {
                    Label("Shoulder measurements", systemImage: "figure.arms.open")
                }
            } header: {
                Text("Your data")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text("Your entries, summaries and measurements are stored only on this phone, and there is no account. Shoulder measurements keep only the angles, never the video. Nothing leaves the phone unless you share or export it yourself, or a summary is made, which sends that period's descriptions, ratings and shoulder angles to Google Gemini to write it.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                Picker(selection: $schedule) {
                    ForEach(SummarySchedule.allCases) { option in
                        Text(option.title).tag(option)
                    }
                } label: {
                    Label("Make a summary", systemImage: "sparkles")
                }
            } header: {
                Text("Summaries")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text(scheduleExplanation)
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                Toggle(isOn: lockBinding) {
                    Label("Lock with Face ID or passcode", systemImage: "lock")
                }
                .tint(Color.accentColor)
                .accessibilityHint("Asks for Face ID or your phone passcode each time you open the app.")
            } header: {
                Text("Privacy")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                if let lockProblem {
                    Label(lockProblem, systemImage: Theme.warningIcon)
                        .foregroundStyle(Theme.warning)
                } else {
                    Text("Asks for Face ID, Touch ID or your phone passcode each time you open the app, and hides the journal in the app switcher. It needs a passcode set on the phone.")
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .listRowBackground(Theme.surface)

            Section {
                Toggle(isOn: $remindersEnabled) {
                    Label("Remind me if I miss two days", systemImage: "bell")
                }
                .tint(Color.accentColor)
                .accessibilityHint("Sends one notification when two days pass without an entry.")

                if notificationsBlocked, let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open iOS Settings", destination: settingsURL)
                }
            } header: {
                Text("Reminders")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text(reminderExplanation)
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                LabeledContent {
                    Text(dictationStatus.title)
                        .foregroundStyle(Theme.secondaryText)
                } label: {
                    Label("Dictation", systemImage: "mic")
                }

                if dictationStatus.canChangeInSettings, let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open iOS Settings", destination: settingsURL)
                }
            } header: {
                Text("Voice input")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text(dictationStatus.explanation)
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                ShareLink(
                    item: JournalSpreadsheet(csv: JournalExport.csv(for: entries, measurements: measurements)),
                    preview: SharePreview("Recovery journal.csv")
                ) {
                    Label("Export all entries", systemImage: "square.and.arrow.up")
                }
                .disabled(entries.isEmpty)
            } footer: {
                Text("Saves every entry as a spreadsheet you can open in Numbers or Excel, or send to your clinician.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                Button("Delete everything", role: .destructive) {
                    isConfirmingDelete = true
                }
                .accessibilityHint("Asks you to confirm before anything is deleted.")
                .disabled(entries.isEmpty && summaries.isEmpty && measurements.isEmpty)
            } footer: {
                Text("This removes every entry, summary and measurement from this phone. It cannot be undone.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)

            Section {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("About Recovery Journal", systemImage: "info.circle")
                }
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Settings")
        .onAppear {
            dictationStatus = DictationStatus.current()
        }
        .onChange(of: remindersEnabled) {
            Task {
                await reminderSwitched()
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                dictationStatus = DictationStatus.current()
            }
        }
        .onChange(of: schedule) {
            if schedule != .off && agreedToGemini == false {
                isAskingConsent = true
            }
        }
        .alert(GeminiConsent.title, isPresented: $isAskingConsent) {
            Button("Allow") {
                agreedToGemini = true
            }
            Button("Cancel", role: .cancel) {
                schedule = .off
            }
        } message: {
            Text(GeminiConsent.message)
        }
        .confirmationDialog(
            "Delete everything?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete all", role: .destructive) {
                deleteAllEntries()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("\(countText(entries.count, "entry", "entries")), \(countText(summaries.count, "summary", "summaries")) and \(countText(measurements.count, "measurement", "measurements")) will be permanently removed from this phone.")
        }
    }

    private var lockBinding: Binding<Bool> {
        Binding {
            lockEnabled
        } set: { newValue in
            if newValue {
                Task { await turnLockOn() }
            } else {
                lockEnabled = false
                lockProblem = nil
            }
        }
    }

    private func turnLockOn() async {
        switch await AppLock.confirmEnabling() {
        case .enabled:
            lockEnabled = true
            lockProblem = nil
        case .unavailable:
            lockProblem = "The lock needs a passcode set on this phone. Set one in iOS Settings, then try again."
        case .failed:
            lockProblem = "The lock was not turned on because the phone could not confirm it's you."
        }
    }

    private func countText(_ count: Int, _ singular: String, _ plural: String) -> String {
        count == 1 ? "1 \(singular)" : "\(count) \(plural)"
    }

    private var scheduleExplanation: String {
        if schedule == .off {
            return "Summaries are only made when you ask for one in the Summaries tab."
        }

        var text = "When you open the app after a full \(schedule == .weekly ? "week" : "month") since the last summary, one is made for you. It needs at least \(SummaryMaker.minimumEntriesForAutomatic) entries in that time."
        if let due = schedule.nextDueDate(entries: entries, summaries: summaries) {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE d MMMM"
            text += " The next one is due from \(formatter.string(from: due))."
        }
        return text
    }

    private var reminderExplanation: String {
        if notificationsBlocked {
            return "Notifications are turned off for this app. To get reminders, open iOS Settings, then Apps, then RecoveryJournal, then Notifications, and allow them."
        }
        if remindersEnabled == false {
            return "Get one gentle reminder when two days pass without an entry. Nothing else is ever sent."
        }

        var text = "You'll get one reminder when two days pass without an entry, at about \(ReminderScheduler.usualHour(from: entries)):00, the time you usually record."
        if let date = ReminderScheduler.reminderDate(for: entries) {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE d MMMM 'at' HH:mm"
            text += " If nothing is recorded before then, it will arrive on \(formatter.string(from: date))."
        }
        return text
    }

    private func reminderSwitched() async {
        if remindersEnabled {
            let allowed = await ReminderScheduler.requestPermission()
            notificationsBlocked = allowed == false
            if allowed == false {
                remindersEnabled = false
            }
        }
        await ReminderScheduler.reschedule(entries: entries, enabled: remindersEnabled)
    }

    private func deleteAllEntries() {
        for entry in entries {
            modelContext.delete(entry)
        }
        for summary in summaries {
            modelContext.delete(summary)
        }
        for measurement in measurements {
            modelContext.delete(measurement)
        }
        agreedToGemini = false
        schedule = .off
    }
}

#Preview {
    let container = try! ModelContainer(
        for: RecoveryEntry.self, RecoverySummary.self, ROMMeasurement.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    container.mainContext.insert(RecoveryEntry(note: "Sample", painLevel: 4, mobility: 7))

    return NavigationStack {
        SettingsView()
    }
    .modelContainer(container)
}
