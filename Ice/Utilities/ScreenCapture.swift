// Modified for Sora Bar on 2026-12-05: live permission checks and setup recovery.
//
//  ScreenCapture.swift
//  Ice
//

import CoreGraphics
import ScreenCaptureKit
import os.lock

/// A namespace for screen capture operations.
enum ScreenCapture {
    private static let authorization = OSAllocatedUnfairLock(initialState: ScreenCaptureAuthorizationState())

    // MARK: Permissions

    /// Returns a Boolean value that indicates whether the app has screen
    /// capture permissions.
    static func checkPermissions() -> Bool {
        let preflight = CGPreflightScreenCaptureAccess()
        return authorization.withLock { $0.isGranted(preflight: preflight) }
    }

    /// Returns a Boolean value that indicates whether the app has screen
    /// capture permissions.
    ///
    /// Keep the old call signature, but never retain a negative startup result
    /// after the user grants access in System Settings.
    static func cachedCheckPermissions(reset _: Bool = false) -> Bool {
        checkPermissions()
    }

    /// Requests screen capture permissions.
    static func requestPermissions() {
        authorization.withLock { $0.hasRequested = true }
        if #unavailable(macOS 15.0) {
            CGRequestScreenCaptureAccess()
        }
        verifyPermissions()
    }

    static func verifyPermissionsIfRequested() {
        if authorization.withLock({ $0.hasRequested }) {
            verifyPermissions()
        }
    }

    /// Run after a user request/recheck, not on the one-second polling timer.
    /// This can ask macOS to confirm access, so coalesce overlapping requests.
    static func verifyPermissions() {
        let shouldCheck = authorization.withLock { state in
            state.hasRequested = true
            guard !state.isChecking else {
                return false
            }
            state.isChecking = true
            return true
        }
        guard shouldCheck else {
            return
        }
        SCShareableContent.getWithCompletionHandler { content, error in
            authorization.withLock {
                $0.verifiedByCaptureKit = error == nil && content != nil
                $0.isChecking = false
            }
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: ScreenCaptureAuthorizationState.didChangeNotification, object: nil)
            }
        }
    }

    // MARK: Capture Window(s)

    /// Captures a composite image of an array of windows.
    ///
    /// The windows are composited from front to back, according to the order
    /// of the `windowIDs` parameter.
    ///
    /// - Parameters:
    ///   - windowIDs: The identifiers of the windows to capture.
    ///   - screenBounds: The bounds to capture, specified in screen coordinates.
    ///     Pass `nil` to capture the minimum rectangle that encloses the windows.
    ///   - option: Options that specify which parts of the windows are captured.
    static func captureWindows(with windowIDs: [CGWindowID], screenBounds: CGRect? = nil, option: CGWindowImageOption = []) -> CGImage? {
        guard let array = Bridging.createCGWindowArray(with: windowIDs) else {
            return nil
        }
        let bounds = screenBounds ?? .null
        // ScreenCaptureKit doesn't support capturing images of offscreen menu bar
        // items, so we unfortunately have to use the deprecated CGWindowList API.
        return CGImage(windowListFromArrayScreenBounds: bounds, windowArray: array, imageOption: option)
    }

    /// Captures an image of a window.
    ///
    /// - Parameters:
    ///   - windowID: The identifier of the window to capture.
    ///   - screenBounds: The bounds to capture, specified in screen coordinates.
    ///     Pass `nil` to capture the minimum rectangle that encloses the window.
    ///   - option: Options that specify which parts of the window are captured.
    static func captureWindow(with windowID: CGWindowID, screenBounds: CGRect? = nil, option: CGWindowImageOption = []) -> CGImage? {
        captureWindows(with: [windowID], screenBounds: screenBounds, option: option)
    }
}
