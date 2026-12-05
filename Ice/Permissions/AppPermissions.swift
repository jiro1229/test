// Modified for Sora Bar on 2026-12-05: live permission checks and setup recovery.
//
//  AppPermissions.swift
//  Ice
//

import AppKit
import Combine
import Foundation
import OSLog

/// A type that manages the permissions of the app.
@MainActor
final class AppPermissions: ObservableObject {
    /// Keys to access individual permissions.
    enum PermissionKey {
        case accessibility
        case screenRecording
    }

    /// The state of the app's granted permissions.
    enum PermissionsState {
        case missing
        case hasAll
        case hasRequired
    }

    /// The manager's logger.
    let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "local.sorabar.app", category: "Permissions")

    /// The permission for Accessibility features.
    let accessibility: Permission

    /// The permission for Screen Recording features.
    let screenRecording: Permission

    /// The state of the app's granted permissions.
    @Published private(set) var permissionsState: PermissionsState = .missing

    /// Storage for internal observers.
    private var cancellables = Set<AnyCancellable>()
    private let onActivation: () -> Void

    /// The permissions required for full app functionality.
    var allPermissions: [Permission] {
        [accessibility, screenRecording]
    }

    /// The permissions required for basic app functionality.
    var requiredPermissions: [Permission] {
        allPermissions.filter { $0.isRequired }
    }

    /// Creates a new permissions manager.
    init(accessibility: Permission, screenRecording: Permission, onActivation: @escaping () -> Void = {}) {
        self.accessibility = accessibility
        self.screenRecording = screenRecording
        self.onActivation = onActivation
        updatePermissionsState()
        Publishers.MergeMany(allPermissions.map { $0.$hasPermission })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updatePermissionsState()
            }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: ScreenCaptureAuthorizationState.didChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refreshAll() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.onActivation()
                self?.refreshAll()
            }
            .store(in: &cancellables)
    }

    func refreshAll() {
        for permission in allPermissions {
            permission.refresh()
        }
        updatePermissionsState()
    }

    func startAllChecks() {
        for permission in allPermissions {
            permission.startCheck()
        }
        refreshAll()
    }

    /// Updates the current permissions state.
    private func updatePermissionsState() {
        if allPermissions.allSatisfy({ $0.hasPermission }) {
            permissionsState = .hasAll
        } else if requiredPermissions.allSatisfy({ $0.hasPermission }) {
            permissionsState = .hasRequired
        } else {
            permissionsState = .missing
        }
    }

    /// Stops running all permissions checks.
    func stopAllChecks() {
        logger.info("Stopping all permissions checks")
        for permission in allPermissions {
            permission.stopCheck()
        }
    }
}
