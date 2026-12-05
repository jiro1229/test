//
//  PermissionTypes.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

import ApplicationServices
import Cocoa

// MARK: - AccessibilityPermission

final class AccessibilityPermission: Permission {
    init() {
        super.init(
            title: "Accessibility",
            details: [
                "Get real-time information about the menu bar.",
                "Arrange menu bar items.",
            ],
            isRequired: true,
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"),
            check: {
                AXIsProcessTrusted()
            },
            request: {
                _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            }
        )
    }
}

// MARK: - ScreenRecordingPermission

final class ScreenRecordingPermission: Permission {
    init() {
        super.init(
            title: "Screen Recording",
            details: [
                "Change the menu bar's appearance.",
                "Display images of individual menu bar items.",
            ],
            isRequired: false,
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"),
            check: {
                ScreenCapture.checkPermissions()
            },
            request: {
                ScreenCapture.requestPermissions()
            }
        )
    }
}

// Keep native OS clients separate from the injectable permission model.
extension AppPermissions {
    convenience init() {
        self.init(
            accessibility: AccessibilityPermission(),
            screenRecording: ScreenRecordingPermission(),
            onActivation: { ScreenCapture.verifyPermissionsIfRequested() }
        )
    }
}
