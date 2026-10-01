//
//  JournalView.swift
//  RecoveryJournal
//

import SwiftData
import SwiftUI

struct JournalView: View {
    var body: some View {
        NavigationStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
                .navigationTitle("Journal")
        }
    }
}

#Preview {
    JournalView()
        .modelContainer(for: RecoveryEntry.self, inMemory: true)
}
