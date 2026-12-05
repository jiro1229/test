// Modified for Sora Bar on 2026-12-05: live permission checks and setup recovery.
// Modified for Sora Bar on 2026-10-31. Original Ice attribution retained.
//
//  PermissionsView.swift
//  Ice
//

import SwiftUI

struct PermissionsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var manager: AppPermissions

    private var continueButtonText: LocalizedStringKey {
        if case .hasRequired = manager.permissionsState {
            "Continue in Limited Mode"
        } else {
            "Continue"
        }
    }

    private var continueButtonForegroundStyle: some ShapeStyle {
        switch manager.permissionsState {
        case .missing:
            AnyShapeStyle(.secondary)
        case .hasAll:
            AnyShapeStyle(.primary)
        case .hasRequired:
            AnyShapeStyle(.yellow)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerView
                .padding(.vertical)

            ScrollView {
                permissionsStack
                recoveryInstructions
            }
            .frame(height: 460)

            footerView
                .padding(.vertical)
        }
        .padding(.horizontal)
        .frame(width: 550)
        .fixedSize()
        .onAppear {
            manager.startAllChecks()
        }
    }

    @ViewBuilder
    private var headerView: some View {
        Label {
            Text("Permissions")
                .font(.system(size: 40, weight: .medium))
        } icon: {
            if let nsImage = NSImage(named: NSImage.applicationIconName) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 85, height: 85)
            }
        }
    }

    @ViewBuilder
    private var explanationBox: some View {
        IceSection {
            VStack {
                Text("Sora Bar needs your permission to manage the menu bar.")
                    .fontWeight(.medium)
                Text("Absolutely no personal information is collected or stored.")
                    .bold()
                    .foregroundStyle(Color(red: 0.5, green: 0.75, blue: 1))
            }
            .padding()
        }
        .font(.title3)
    }

    @ViewBuilder
    private var permissionsStack: some View {
        VStack {
            explanationBox
            ForEach(manager.allPermissions) { permission in
                permissionBox(permission)
            }
        }
    }

    @ViewBuilder
    private var footerView: some View {
        HStack {
            quitButton
            Button("Check Permissions Again") {
                ScreenCapture.verifyPermissions()
                manager.refreshAll()
            }
            continueButton
        }
        .controlSize(.large)
    }

    @ViewBuilder
    private var quitButton: some View {
        Button {
            NSApp.terminate(nil)
        } label: {
            Text("Quit")
                .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var continueButton: some View {
        Button {
            manager.refreshAll()
            guard manager.permissionsState != .missing else {
                return
            }
            appState.dismissWindow(.permissions)
            appState.performSetup(hasPermissions: true)

            Task {
                appState.activate(withPolicy: .regular)
                appState.openWindow(.settings)
            }
        } label: {
            Text(continueButtonText)
                .frame(maxWidth: .infinity)
                .foregroundStyle(continueButtonForegroundStyle)
        }
        .disabled(manager.permissionsState == .missing)
    }

    @ViewBuilder
    private func permissionBox(_ permission: Permission) -> some View {
        IceSection {
            VStack(spacing: 12) {
                Text(LocalizedStringKey(permission.title))
                    .font(.title.weight(.medium))
                    .underline()

                VStack(spacing: 2) {
                    Text("Sora Bar needs this to:")
                        .font(.title3)
                        .bold()

                    VStack(alignment: .leading) {
                        ForEach(permission.details, id: \.self) { detail in
                            HStack {
                                Text("•").bold()
                                Text(LocalizedStringKey(detail)).fontWeight(.medium)
                            }
                        }
                    }
                }

                PermissionRequestButton(permission: permission)

                if !permission.isRequired {
                    CalloutBox("Sora Bar can work in a limited mode without this permission.") {
                        Image(systemName: "checkmark.shield")
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity)
        }
    }

    private var recoveryInstructions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("If access is enabled but not detected, quit Sora Bar and reopen it from Applications.")
            Text("After an update, macOS may retain permission for an older copy. Remove the old Sora Bar entry in System Settings and add this copy again.")
            Text(Bundle.main.bundlePath)
                .textSelection(.enabled)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding()
    }
}

private struct PermissionRequestButton: View {
    @ObservedObject var permission: Permission

    var body: some View {
        Button {
            permission.performRequest()
        } label: {
            if permission.hasPermission {
                Text("Permission Granted")
                    .foregroundStyle(.green)
            } else {
                Text("Grant Permission")
            }
        }
        .disabled(permission.hasPermission)
    }
}
