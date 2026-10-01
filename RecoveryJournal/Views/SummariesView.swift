//
//  SummariesView.swift
//  RecoveryJournal
//

import SwiftUI

struct SummariesView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No summaries yet",
                systemImage: "doc.text",
                description: Text("Summaries of your entries will appear here.")
            )
            .navigationTitle("Summaries")
        }
    }
}

#Preview {
    SummariesView()
}
