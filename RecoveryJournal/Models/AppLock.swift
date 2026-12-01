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

    /// The app asks by itself once each time it locks. After that, a cancelled prompt waits
    /// for the Unlock button, because the app becoming active again when the prompt closes
    /// would otherwise ask straight away and the owner could never get out of the prompt.
    @ObservationIgnored private var promptPending: Bool

    /// Starts locked when the lock is on, so the journal is never shown before the check.
    init(enabled: Bool, authenticator: Authenticating = DeviceAuthenticator()) {
        isLocked = enabled
        promptPending = enabled
        self.authenticator = authenticator
    }

    /// Called when the app goes to the background. Going inactive alone, for example for
    /// a permission prompt or the Face ID sheet itself, does not lock.
    func lockAfterLeaving(enabled: Bool) {
        if enabled {
            isLocked = true
            promptPending = true
        }
    }

    func unlock(automatically: Bool = false) async {
        guard isLocked, isAuthenticating == false else { return }
        if automatically && promptPending == false { return }
        promptPending = false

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
