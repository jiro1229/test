//
//  ScreenCaptureAuthorizationState.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

import Foundation

struct ScreenCaptureAuthorizationState {
    static let didChangeNotification = Notification.Name("SoraBarScreenCaptureAuthorizationChanged")

    var verifiedByCaptureKit = false
    var hasRequested = false
    var isChecking = false

    /// Window titles are not permission evidence: MenuBarAgent no longer
    /// provides per-item titles on newer macOS releases.
    func isGranted(preflight: Bool) -> Bool {
        preflight || verifiedByCaptureKit
    }
}
