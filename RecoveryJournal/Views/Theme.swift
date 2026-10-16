//
//  Theme.swift
//  RecoveryJournal
//

import SwiftUI

enum Theme {
    static let background = Color("AppBackground")

    static let brandGradient = LinearGradient(
        colors: [Color("BrandStart"), Color("BrandEnd")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let painIcon = "bolt.fill"
    static let mobilityIcon = "figure.walk"
}
