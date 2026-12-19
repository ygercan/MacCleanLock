import AppKit
import MacCleanLockCore
import SwiftUI

/// Grouped macOS settings window for unlock methods, session defaults, Launch at Login, and privacy info.
struct SettingsView: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator
    @ObservedObject var permissionService: AccessibilityPermissionService
    @ObservedObject var updateChecker: GitHubUpdateChecker
    @ObservedObject var launchAtLogin: LaunchAtLoginService

    private var holdToggleBinding: Binding<Bool> {
        Binding(
            get: { coordinator.settings.holdToUnlockEnabled },
            set: { newValue in
                if !newValue && !coordinator.settings.shortcutUnlockEnabled {
                    return
                }
                coordinator.settings.holdToUnlockEnabled = newValue
            }
        )
    }

    private var shortcutToggleBinding: Binding<Bool> {
        Binding(
            get: { coordinator.settings.shortcutUnlockEnabled },
            set: { newValue in
                if !newValue && !coordinator.settings.holdToUnlockEnabled {
                    return
                }
                coordinator.settings.shortcutUnlockEnabled = newValue
            }
        )
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.isEnabled },
            set: { launchAtLogin.setEnabled($0) }
        )
    }

    var body: some View {
        Form {
            Section("Unlock Methods") {
                Toggle("Hold-to-Unlock", isOn: holdToggleBinding)
                    .disabled(coordinator.settings.holdToUnlockEnabled && !coordinator.settings.shortcutUnlockEnabled)

                if coordinator.settings.holdToUnlockEnabled {
                    Picker("Hold Key", selection: $coordinator.settings.holdKey) {
                        ForEach(KeyCode.selectableHoldKeys, id: \.self) { key in
                            Text(key.displayName).tag(key)
                        }
                    }

                    Picker("Hold Duration", selection: $coordinator.settings.holdDuration) {
                        ForEach(AppSettings.availableHoldDurations, id: \.self) { duration in
                            Text("\(Int(duration)) seconds").tag(duration)
                        }
                    }

                    Text("Cloth safety: pressing any other key or modifier while holding resets the unlock ring immediately.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Toggle("Shortcut Unlock", isOn: shortcutToggleBinding)
                    .disabled(coordinator.settings.shortcutUnlockEnabled && !coordinator.settings.holdToUnlockEnabled)

                if coordinator.settings.shortcutUnlockEnabled {
                    LabeledContent("Unlock Shortcut") {
                        ShortcutRecorderView(
                            shortcut: $coordinator.settings.unlockShortcut,
                            onRecordingChange: { coordinator.setShortcutRecordingActive($0) }
                        )
                    }
                }

                if !(coordinator.settings.holdToUnlockEnabled && coordinator.settings.shortcutUnlockEnabled) {
                    Text("At least one manual unlock method must stay enabled.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section("Session & Global Shortcut") {
                Picker("Default Timer", selection: $coordinator.settings.defaultDuration) {
                    ForEach(CleaningDuration.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }

                Toggle("Global Start Shortcut", isOn: $coordinator.settings.globalLockShortcutEnabled)

                if coordinator.settings.globalLockShortcutEnabled {
                    LabeledContent("Start Cleaning") {
                        ShortcutRecorderView(
                            shortcut: $coordinator.settings.globalLockShortcut,
                            onRecordingChange: { coordinator.setShortcutRecordingActive($0) }
                        )
                    }
                }

                Toggle("Keep display awake while cleaning", isOn: $coordinator.settings.keepDisplayAwake)
                Toggle("Unlock automatically when Mac sleeps", isOn: $coordinator.settings.unlockOnSystemSleep)
            }

            Section("General & Privacy") {
                Toggle("Launch at Login", isOn: launchAtLoginBinding)

                if let error = launchAtLogin.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Toggle("Check for updates automatically (weekly)", isOn: $coordinator.settings.autoCheckUpdatesWeekly)

                LabeledContent("Accessibility Access") {
                    HStack(spacing: 8) {
                        Text(permissionService.isTrusted ? "Granted" : "Not Granted")
                            .foregroundStyle(permissionService.isTrusted ? Color.green : Color.orange)
                        Button("Open Settings") {
                            permissionService.openSystemSettings()
                        }
                        .controlSize(.small)
                    }
                }

                LabeledContent("Version \(updateChecker.currentVersionString)") {
                    updateStatusControl
                }

                Text("Privacy: No keystrokes are logged or stored. Zero telemetry. Network requests occur only when you click Check for Updates or enable optional weekly checks.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    Spacer()
                    Button("Reset to Defaults", role: .destructive) {
                        coordinator.resetSettingsToDefaults()
                    }
                    Spacer()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 590)
        .onAppear {
            permissionService.refresh()
            launchAtLogin.refresh()
        }
    }

    @ViewBuilder
    private var updateStatusControl: some View {
        switch updateChecker.state {
        case .idle:
            Button("Check for Updates…") {
                updateChecker.checkForUpdates()
            }
            .controlSize(.small)
        case .checking:
            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)
                Text("Checking…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case let .upToDate(current):
            HStack(spacing: 6) {
                Text("Up to date (v\(current))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.green)
                Button("Recheck") {
                    updateChecker.checkForUpdates()
                }
                .controlSize(.small)
            }
        case let .updateAvailable(latest, url):
            HStack(spacing: 6) {
                Text("v\(latest) available")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(MacSignatureStyle.accent)
                Button("Download") {
                    NSWorkspace.shared.open(url)
                }
                .adaptivePrimaryButtonStyle()
                .controlSize(.small)
            }
        case let .failed(message):
            HStack(spacing: 6) {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.orange)
                Button("Retry") {
                    updateChecker.checkForUpdates()
                }
                .controlSize(.small)
                Button("Releases") {
                    NSWorkspace.shared.open(GitHubUpdateChecker.releasesPageURL)
                }
                .controlSize(.small)
            }
        }
    }
}
