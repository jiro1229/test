//
//  LoginItemSettingsView.swift
//  Ice
//
// Modified for Sora Bar on 2026-12-05.

import AppKit
import SwiftUI

struct LoginItemSettingsView: View {
    @ObservedObject var manager: LoginItemManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Launch Sora Bar at login", isOn: Binding(
                get: { manager.isEnabled },
                set: { enabled in
                    Task { await manager.setEnabled(enabled) }
                }
            ))
            .disabled(manager.isUpdating)

            Text("Install Sora Bar in Applications before enabling automatic launch.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if manager.requiresApproval {
                Text("Approve Sora Bar in System Settings to finish enabling automatic launch.")
                    .font(.callout)
                Button("Open Login Items Settings") {
                    manager.openSettings()
                }
            }

            if let errorMessage = manager.errorMessage {
                Text("Automatic launch could not be changed. Please check System Settings.")
                    .foregroundStyle(.red)
                Text(errorMessage)
                    .font(.caption)
                    .textSelection(.enabled)
                Button("Open Login Items Settings") {
                    manager.openSettings()
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            manager.refresh()
        }
    }
}
