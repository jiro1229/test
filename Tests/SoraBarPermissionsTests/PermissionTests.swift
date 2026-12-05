import Foundation
import Testing
@testable import SoraBarPermissions

@Suite("Permissions after System Settings changes")
@MainActor
struct PermissionTests {
    private final class Status {
        var accessibility = false
        var recording = false
        var requests = 0
    }

    private func permissions(_ status: Status) -> AppPermissions {
        AppPermissions(
            accessibility: Permission(
                title: "Accessibility", details: [], isRequired: true, settingsURL: nil,
                check: { status.accessibility }, request: { status.requests += 1 }
            ),
            screenRecording: Permission(
                title: "Screen Recording", details: [], isRequired: false, settingsURL: nil,
                check: { status.recording }, request: { status.requests += 1 }
            )
        )
    }

    @Test("Granting access after launch updates both the row and Continue state")
    func grantAfterLaunch() {
        let status = Status()
        let manager = permissions(status)
        defer { manager.stopAllChecks() }
        #expect(manager.permissionsState == .missing)
        status.accessibility = true
        status.recording = true
        manager.refreshAll()
        #expect(manager.accessibility.hasPermission)
        #expect(manager.screenRecording.hasPermission)
        #expect(manager.permissionsState == .hasAll)
    }

    @Test("Screen Recording remains optional and does not prevent limited setup")
    func limitedMode() {
        let status = Status()
        status.accessibility = true
        let manager = permissions(status)
        defer { manager.stopAllChecks() }
        #expect(manager.permissionsState == .hasRequired)
    }

    @Test("Screen Recording alone does not bypass mandatory Accessibility")
    func requiredPermission() {
        let status = Status()
        status.recording = true
        let manager = permissions(status)
        defer { manager.stopAllChecks() }
        #expect(manager.permissionsState == .missing)
    }

    @Test("A later grant is picked up even after initial setup stopped polling")
    func grantAfterLimitedSetup() {
        let status = Status()
        status.accessibility = true
        let manager = permissions(status)
        manager.stopAllChecks()
        status.recording = true
        manager.refreshAll()
        #expect(manager.permissionsState == .hasAll)
    }

    @Test("Revocation is reflected rather than retaining a prior grant")
    func revoke() {
        let status = Status()
        status.accessibility = true
        status.recording = true
        let manager = permissions(status)
        defer { manager.stopAllChecks() }
        status.accessibility = false
        manager.refreshAll()
        #expect(!manager.accessibility.hasPermission)
        #expect(manager.permissionsState == .missing)
    }

    @Test("A synchronous grant during request is visible without a waiter")
    func requestRefresh() {
        var granted = false
        let permission = Permission(
            title: "Test", details: [], isRequired: true, settingsURL: nil,
            check: { granted }, request: { granted = true }
        )
        defer { permission.stopCheck() }
        permission.performRequest()
        #expect(permission.hasPermission)
    }

    @Test("Restarting polling after stopping reads the current state immediately")
    func restartChecking() {
        let status = Status()
        let manager = permissions(status)
        manager.stopAllChecks()
        status.accessibility = true
        manager.startAllChecks()
        defer { manager.stopAllChecks() }
        #expect(manager.permissionsState == .hasRequired)
    }
}

@Suite("Screen capture authorization evidence")
struct CaptureEvidenceTests {
    @Test("An OS grant succeeds without inspecting any window title")
    func preflightGrant() {
        let state = ScreenCaptureAuthorizationState()
        #expect(state.isGranted(preflight: true))
    }

    @Test("CaptureKit can confirm a grant while legacy preflight remains stale")
    func captureKitGrant() {
        var state = ScreenCaptureAuthorizationState()
        state.verifiedByCaptureKit = true
        #expect(state.isGranted(preflight: false))
    }

    @Test("No evidence does not claim a permission grant")
    func denied() {
        let state = ScreenCaptureAuthorizationState()
        #expect(!state.isGranted(preflight: false))
    }

    @Test("A failed recheck clears previous CaptureKit confirmation")
    func recheckDenied() {
        var state = ScreenCaptureAuthorizationState()
        state.verifiedByCaptureKit = true
        state.verifiedByCaptureKit = false
        #expect(!state.isGranted(preflight: false))
    }
}
