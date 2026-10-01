//
//  TrendsView.swift
//  RecoveryJournal
//

import SwiftUI

struct TrendsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Not enough data yet",
                systemImage: "chart.xyaxis.line",
                description: Text("Record a few entries to see how your recovery is tracking.")
            )
            .navigationTitle("Trends")
        }
    }
}

#Preview {
    TrendsView()
}
