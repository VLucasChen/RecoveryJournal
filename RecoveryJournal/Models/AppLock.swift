//
//  AppLock.swift
//  RecoveryJournal
//

import LocalAuthentication
import Observation

/// Asks the phone to confirm that its owner is present. Kept behind a protocol so the
/// lock's rules can be tested without a real Face ID prompt.
protocol Authenticating {
    func canAuthenticate() -> Bool
    func authenticate(reason: String) async -> Bool
}

/// Face ID or Touch ID, with the phone's passcode as the fallback. If the phone has no
/// passcode there is nothing to check against, so the lock cannot be used.
struct DeviceAuthenticator: Authenticating {
    func canAuthenticate() -> Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func authenticate(reason: String) async -> Bool {
        do {
            return try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }
}

@MainActor
@Observable
final class AppLock {
    static let storageKey = "appLockEnabled"

    enum EnableResult {
        case enabled
        case unavailable
        case failed
    }

    private(set) var isLocked: Bool
    private(set) var isAuthenticating = false
    private(set) var message: String?

    @ObservationIgnored private let authenticator: Authenticating

    /// Starts locked when the lock is on, so the journal is never shown before the check.
    init(enabled: Bool, authenticator: Authenticating = DeviceAuthenticator()) {
        isLocked = enabled
        self.authenticator = authenticator
    }

    /// Called when the app goes to the background. Going inactive alone, for example for
    /// a permission prompt or the Face ID sheet itself, does not lock.
    func lockAfterLeaving(enabled: Bool) {
        if enabled {
            isLocked = true
        }
    }

    func unlock() async {
        guard isLocked, isAuthenticating == false else { return }

        isAuthenticating = true
        message = nil
        defer { isAuthenticating = false }

        if await authenticator.authenticate(reason: "Unlock your recovery journal") {
            isLocked = false
        } else {
            message = "The journal stays locked until the phone confirms it's you."
        }
    }

    /// Turning the lock on is itself checked, so it cannot be switched on in a way that
    /// then locks the owner out.
    static func confirmEnabling(using authenticator: Authenticating = DeviceAuthenticator()) async -> EnableResult {
        guard authenticator.canAuthenticate() else { return .unavailable }
        let confirmed = await authenticator.authenticate(reason: "Confirm it's you to turn on the lock")
        return confirmed ? .enabled : .failed
    }
}
