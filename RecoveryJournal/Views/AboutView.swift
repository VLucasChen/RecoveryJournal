//
//  AboutView.swift
//  RecoveryJournal
//

import SwiftUI

struct AboutView: View {
    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "Version \(version)"
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "book.pages")
                        .font(.largeTitle)
                        .foregroundStyle(Color.accentColor)
                        .padding(18)
                        .background(Theme.soft, in: Circle())
                        .accessibilityHidden(true)

                    Text("Recovery Journal")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(versionText)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section("About this app") {
                Text("A private diary for the weeks after surgery or an injury. Record how the pain and movement of your joint feel each day, by typing or by voice, and see how they change. The app can write a short summary for your clinician, and can measure how far you can raise your arm using the front camera.")
            }
            .listRowBackground(Theme.surface)

            Section("Created by") {
                LabeledContent("Name", value: "Lucas Huang")
            }
            .listRowBackground(Theme.surface)

            Section {
                acknowledgement(
                    "Apple frameworks",
                    "SwiftUI, SwiftData, Swift Charts, Speech, AVFoundation, Vision and UserNotifications. SF Symbols and the system fonts are also Apple's."
                )
                acknowledgement(
                    "Google Gemini",
                    "Writes the summaries. The app reaches it through a small proxy I wrote on Cloudflare Workers, so the API key is never inside the app."
                )
                acknowledgement(
                    "The weekly lab tasks are the basis for the way the views, data and navigation are written."
                )
                acknowledgement(
                    "Third-party libraries",
                    "None. No Swift packages are used."
                )
            } header: {
                Text("Acknowledgements")
                    .foregroundStyle(Theme.secondaryText)
            } footer: {
                Text("Entries, summaries and measurements stay on this phone. There is no account. Only the descriptions, ratings and shoulder angles of the days you choose are sent to Gemini, and only when you ask for a summary or have turned automatic summaries on.")
                    .foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func acknowledgement(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
