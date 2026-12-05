import Foundation
import Testing
@testable import SoraBarStartup

@MainActor
private final class FakeLoginItemService: LoginItemService {
    enum Failure: Error { case denied }
    var status = LoginItemStatus.notRegistered
    var nextRegistrationStatus = LoginItemStatus.enabled
    var failRegistration = false
    var failRemoval = false
    var registrations = 0
    var removals = 0
    var settingsOpened = false

    func register() throws {
        registrations += 1
        if failRegistration { throw Failure.denied }
        status = nextRegistrationStatus
    }

    func unregister() async throws {
        removals += 1
        if failRemoval { throw Failure.denied }
        status = .notRegistered
    }

    func openSettings() { settingsOpened = true }
}

@Suite("Login item registration and recovery")
@MainActor
struct LoginItemManagerTests {
    private func withManager(
        _ operation: (LoginItemManager, FakeLoginItemService, UserDefaults) async -> Void
    ) async throws {
        let name = "SoraBarTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let service = FakeLoginItemService()
        let manager = LoginItemManager(service: service, defaults: defaults)
        await operation(manager, service, defaults)
    }

    @Test("First launch registers once, subsequent launches do not re-register")
    func enableOnce() async throws {
        try await withManager { manager, service, defaults in
            await manager.performSetup()
            await manager.performSetup()
            #expect(service.registrations == 1)
            #expect(manager.isEnabled)
            #expect(defaults.bool(forKey: LoginItemManager.configuredKey))
        }
    }

    @Test("Turning it off stays off after the next launch")
    func optOut() async throws {
        try await withManager { manager, service, _ in
            await manager.performSetup()
            await manager.setEnabled(false)
            await manager.performSetup()
            #expect(!manager.isEnabled)
            #expect(service.registrations == 1)
            #expect(service.removals == 1)
        }
    }

    @Test("System Settings opt-out is respected on the next launch")
    func systemOptOut() async throws {
        try await withManager { manager, service, _ in
            await manager.performSetup()
            service.status = .notRegistered
            await manager.performSetup()
            #expect(!manager.isEnabled)
            #expect(service.registrations == 1)
        }
    }

    @Test("Approval pending is visible and provides the Settings action")
    func approval() async throws {
        try await withManager { manager, service, _ in
            service.nextRegistrationStatus = .requiresApproval
            await manager.performSetup()
            #expect(manager.isEnabled)
            #expect(manager.requiresApproval)
            manager.openSettings()
            #expect(service.settingsOpened)
            service.status = .enabled
            manager.refresh()
            #expect(!manager.requiresApproval)
        }
    }

    @Test("Registration failure does not show success or prevent a later retry")
    func failureAndRetry() async throws {
        try await withManager { manager, service, defaults in
            service.failRegistration = true
            await manager.performSetup()
            #expect(!manager.isEnabled)
            #expect(manager.errorMessage != nil)
            #expect(!defaults.bool(forKey: LoginItemManager.configuredKey))
            service.failRegistration = false
            await manager.setEnabled(true)
            #expect(manager.isEnabled)
            #expect(manager.errorMessage == nil)
        }
    }

    @Test("Removal failure keeps the switch at the real enabled state")
    func removalFailure() async throws {
        try await withManager { manager, service, _ in
            await manager.performSetup()
            service.failRemoval = true
            await manager.setEnabled(false)
            #expect(manager.isEnabled)
            #expect(manager.errorMessage != nil)
            #expect(!manager.isUpdating)
        }
    }

    @Test("An existing login item is detected rather than registered twice")
    func existingRegistration() async throws {
        try await withManager { manager, service, _ in
            service.status = .enabled
            await manager.performSetup()
            #expect(manager.isEnabled)
            #expect(service.registrations == 0)
        }
    }
}
