//
//  AppLockTests.swift
//  RecoveryJournalTests
//

import Testing
@testable import RecoveryJournal

private struct FakeAuthenticator: Authenticating {
    var available = true
    var succeeds = true

    func canAuthenticate() -> Bool { available }
    func authenticate(reason: String) async -> Bool { succeeds }
}

private final class CountingAuthenticator: Authenticating {
    var attempts = 0
    func canAuthenticate() -> Bool { true }
    func authenticate(reason: String) async -> Bool {
        attempts += 1
        return false
    }
}

@MainActor
struct AppLockTests {
    @Test func startsLockedWhenTheLockIsOn() {
        #expect(AppLock(enabled: true, authenticator: FakeAuthenticator()).isLocked)
    }

    @Test func startsOpenWhenTheLockIsOff() {
        #expect(AppLock(enabled: false, authenticator: FakeAuthenticator()).isLocked == false)
    }

    @Test func aSuccessfulCheckUnlocks() async {
        let lock = AppLock(enabled: true, authenticator: FakeAuthenticator(succeeds: true))
        await lock.unlock()
        #expect(lock.isLocked == false)
        #expect(lock.message == nil)
    }

    @Test func aFailedCheckStaysLockedAndSaysSo() async {
        let lock = AppLock(enabled: true, authenticator: FakeAuthenticator(succeeds: false))
        await lock.unlock()
        #expect(lock.isLocked)
        #expect(lock.message != nil)
    }

    @Test func leavingTheAppLocksOnlyWhenTheLockIsOn() async {
        let off = AppLock(enabled: false, authenticator: FakeAuthenticator())
        off.lockAfterLeaving(enabled: false)
        #expect(off.isLocked == false)

        let on = AppLock(enabled: false, authenticator: FakeAuthenticator())
        on.lockAfterLeaving(enabled: true)
        #expect(on.isLocked)

        await on.unlock()
        #expect(on.isLocked == false)
    }

    @Test func theLockCannotBeTurnedOnWithoutAPasscode() async {
        let result = await AppLock.confirmEnabling(using: FakeAuthenticator(available: false))
        #expect(result == .unavailable)
    }

    @Test func theLockIsTurnedOnOnlyAfterTheOwnerIsConfirmed() async {
        #expect(await AppLock.confirmEnabling(using: FakeAuthenticator(succeeds: true)) == .enabled)
        #expect(await AppLock.confirmEnabling(using: FakeAuthenticator(succeeds: false)) == .failed)
    }

    @Test func aCancelledPromptIsNotAskedAgainAutomatically() async {
        let authenticator = CountingAuthenticator()
        let lock = AppLock(enabled: true, authenticator: authenticator)

        await lock.unlock(automatically: true)
        await lock.unlock(automatically: true)
        #expect(authenticator.attempts == 1)

        // The Unlock button always asks.
        await lock.unlock()
        #expect(authenticator.attempts == 2)

        // Leaving the app again earns one more automatic prompt.
        lock.lockAfterLeaving(enabled: true)
        await lock.unlock(automatically: true)
        #expect(authenticator.attempts == 3)
    }
}
