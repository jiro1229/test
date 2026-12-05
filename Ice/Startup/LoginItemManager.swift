//
//  LoginItemManager.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

import Combine
import Foundation
import ServiceManagement

enum LoginItemStatus {
    case enabled
    case requiresApproval
    case notRegistered
    case notFound
}

@MainActor
protocol LoginItemService: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() async throws
    func openSettings()
}

@MainActor
final class SystemLoginItemService: LoginItemService {
    var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notRegistered: .notRegistered
        case .notFound: .notFound
        @unknown default: .notRegistered
        }
    }

    func register() throws {
        try SMAppService.mainApp.register()
    }

    func unregister() async throws {
        try await SMAppService.mainApp.unregister()
    }

    func openSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}

@MainActor
final class LoginItemManager: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var requiresApproval = false
    @Published private(set) var isUpdating = false
    @Published private(set) var errorMessage: String?

    static let configuredKey = "SoraBarLaunchAtLoginConfiguredV1"

    private let service: any LoginItemService
    private let defaults: UserDefaults

    init(service: (any LoginItemService)? = nil, defaults: UserDefaults = .standard) {
        self.service = service ?? SystemLoginItemService()
        self.defaults = defaults
        refresh()
    }

    /// Enable once for this update, as requested. Never override a subsequent
    /// opt-out in Sora Bar or System Settings on the next launch.
    func performSetup() async {
        refresh()
        guard !defaults.bool(forKey: Self.configuredKey) else {
            return
        }
        if isEnabled {
            defaults.set(true, forKey: Self.configuredKey)
        } else {
            await setEnabled(true)
        }
    }

    func refresh() {
        let status = service.status
        isEnabled = status == .enabled || status == .requiresApproval
        requiresApproval = status == .requiresApproval
    }

    func setEnabled(_ enabled: Bool) async {
        guard !isUpdating else {
            return
        }
        isUpdating = true
        errorMessage = nil
        defer {
            refresh()
            isUpdating = false
        }
        do {
            if enabled {
                try service.register()
            } else {
                try await service.unregister()
            }
            defaults.set(true, forKey: Self.configuredKey)
        } catch {
            // Display the real service state after a failure; do not leave a
            // checked switch which suggests registration succeeded.
            errorMessage = error.localizedDescription
        }
    }

    func openSettings() {
        service.openSettings()
    }
}
