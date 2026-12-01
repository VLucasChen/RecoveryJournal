//
//  LockView.swift
//  RecoveryJournal
//

import SwiftUI
import UIKit

/// Covers everything, including sheets and the camera, while the app is locked or out of
/// sight, so the journal cannot be read from the app switcher or over a shoulder.
struct LockView: View {
    let lock: AppLock

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)

                Text("Recovery Journal is locked")
                    .font(.title3.weight(.semibold))

                if lock.isLocked {
                    Button {
                        Task { await lock.unlock() }
                    } label: {
                        Text("Unlock")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(lock.isAuthenticating)
                    .accessibilityHint("Asks for Face ID or your passcode.")

                    if let message = lock.message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .padding()
        }
        .fontDesign(.rounded)
        .accessibilityAddTraits(.isModal)
    }
}

/// Shows `LockView` in a window above the app's own, because a sheet or full-screen cover
/// is presented above anything drawn inside the app's view tree.
@MainActor
final class LockOverlay {
    private var window: UIWindow?

    func show(lock: AppLock) {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            return
        }

        let overlay = UIWindow(windowScene: scene)
        overlay.windowLevel = .alert + 1
        overlay.rootViewController = UIHostingController(rootView: LockView(lock: lock))
        overlay.makeKeyAndVisible()
        window = overlay
    }

    func hide() {
        guard let window else { return }
        let scene = window.windowScene
        window.isHidden = true
        self.window = nil
        scene?.windows.first { $0.isHidden == false }?.makeKey()
    }
}
