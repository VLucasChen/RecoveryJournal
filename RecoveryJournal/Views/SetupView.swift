//
//  SetupView.swift
//  RecoveryJournal
//

import SwiftUI

struct SetupView: View {
    @AppStorage("hasSetUp") private var hasSetUp = false
    @AppStorage("bodyPart") private var bodyPart = BodyPart.knee
    @AppStorage("injuryDate") private var injuryTime = Date.now.timeIntervalSince1970
    @AppStorage("goal") private var goal = ""

    private var injuryDate: Binding<Date> {
        Binding {
            Date(timeIntervalSince1970: injuryTime)
        } set: { newDate in
            injuryTime = newDate.timeIntervalSince1970
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Takes about a minute")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentColor)

                Text("Set up your recovery journal")
                    .font(.largeTitle)
                    .fontWeight(.heavy)

                Text("So the journal talks about your recovery, not anyone's.")
                    .foregroundStyle(Theme.secondaryText)

                question("What are you recovering?")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(BodyPart.allCases) { part in
                        partChip(part)
                    }
                }

                question("When was your surgery or injury?")
                DatePicker(
                    "Date",
                    selection: injuryDate,
                    in: ...Date.now,
                    displayedComponents: .date
                )
                .environment(\.calendar, JournalWeek.calendar)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))

                question("One goal you are working towards")
                TextField("For example, walk to the shops", text: $goal, axis: .vertical)
                    .lineLimit(1...3)
                    .padding(16)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
                Text("Optional. You can change all of this later in Settings.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)

                Label("No name and no account. Everything stays on this phone.", systemImage: "lock")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 14)
            }
            .padding(.horizontal, 22)
            .padding(.top, 24)
        }
        .background(Theme.background)
        .safeAreaInset(edge: .bottom) {
            Button {
                hasSetUp = true
            } label: {
                Text("Start my journal")
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(Theme.background)
        }
    }

    private func question(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .padding(.top, 22)
            .padding(.bottom, 2)
    }

    private func partChip(_ part: BodyPart) -> some View {
        let isSelected = bodyPart == part

        return Button {
            bodyPart = part
        } label: {
            Text(part.title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(isSelected ? Theme.onAccent : Color.primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Color.accentColor : Theme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    SetupView()
}
