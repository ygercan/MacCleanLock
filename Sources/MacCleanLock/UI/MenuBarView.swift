import AppKit
import MacCleanLockCore
import SwiftUI

/// Native Control Center-style menu bar popover for MacCleanLock.
struct MenuBarView: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator
    @ObservedObject var permissionService: AccessibilityPermissionService
    @ObservedObject var updateChecker: GitHubUpdateChecker

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerSection

            if !permissionService.isTrusted {
                permissionWarningCard
            }

            durationSection
            startButton
            unlockSummarySection

            if updateChecker.state != .idle {
                updateBanner
            }

            Divider()
            footerActions
        }
        .padding(14)
        .frame(width: 288)
        .onAppear {
            permissionService.refresh()
        }
    }

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("MacCleanLock")
                    .font(.headline)
                Text("v\(updateChecker.currentVersionString)")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.secondary.opacity(0.12)))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Status: \(statusLabel)")
        }
    }

    private var statusColor: Color {
        if coordinator.isLocked { return MacSignatureStyle.accent }
        return permissionService.isTrusted ? .green : .orange
    }

    private var statusLabel: String {
        if coordinator.isLocked { return "Locked" }
        return permissionService.isTrusted ? "Ready" : "Permission Needed"
    }

    private var permissionWarningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("Accessibility Required")
                    .font(.subheadline.weight(.semibold))
            }
            Text("Grant Accessibility access so MacCleanLock can temporarily block keyboard and trackpad input.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button("Grant Accessibility Access") {
                coordinator.onRequestPermissionOnboarding?()
            }
            .adaptivePrimaryButtonStyle()
            .tint(.orange)
            .controlSize(.small)
        }
        .padding(10)
        .adaptiveCardSurface(tint: .orange, fillOpacity: 0.12, strokeOpacity: 0.22)
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Auto-Unlock Timer")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Picker("Duration", selection: $coordinator.selectedDuration) {
                ForEach(CleaningDuration.allCases) { option in
                    Text(option.shortLabel).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var startButton: some View {
        Button {
            coordinator.startCleaning()
        } label: {
            HStack {
                Image(systemName: "lock.fill")
                Text("Start Cleaning Mode")
                    .fontWeight(.semibold)
                Spacer()
                if coordinator.settings.globalLockShortcutEnabled && coordinator.settings.globalLockShortcut.isValid {
                    Text(coordinator.settings.globalLockShortcut.displayString)
                        .font(.caption2.monospaced())
                        .opacity(0.85)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .adaptivePrimaryButtonStyle()
        .controlSize(.large)
        .disabled(coordinator.isLocked)
    }

    private var unlockSummarySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Unlock Methods")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            let lines = coordinator.activeUnlockSummaryLines()
            Text(lines.isEmpty ? "Timer expiration only" : lines.joined(separator: "  ·  "))
                .font(.caption)
                .foregroundStyle(Color.primary.opacity(0.85))
        }
    }

    @ViewBuilder
    private var updateBanner: some View {
        HStack(spacing: 8) {
            switch updateChecker.state {
            case .idle:
                EmptyView()
            case .checking:
                ProgressView()
                    .controlSize(.small)
                Text("Checking GitHub Releases…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case let .upToDate(current):
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Up to date (v\(current))")
                    .font(.caption)
                    .monospacedDigit()
            case let .updateAvailable(latest, url):
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(MacSignatureStyle.accent)
                Text("v\(latest) available")
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                Spacer()
                Button("Download") {
                    NSWorkspace.shared.open(url)
                }
                .adaptiveSecondaryButtonStyle()
                .controlSize(.mini)
            case let .failed(message):
                Image(systemName: "wifi.exclamationmark")
                    .foregroundStyle(.orange)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Releases") {
                    NSWorkspace.shared.open(GitHubUpdateChecker.releasesPageURL)
                }
                .adaptiveSecondaryButtonStyle()
                .controlSize(.mini)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .adaptiveCardSurface(tint: .secondary, fillOpacity: 0.10, strokeOpacity: 0.16)
    }

    private var footerActions: some View {
        VStack(spacing: 6) {
            HStack {
                Button("Settings…") {
                    coordinator.onRequestSettingsWindow?()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .keyboardShortcut(",", modifiers: .command)

                Spacer()

                Button("Check for Updates…") {
                    updateChecker.checkForUpdates()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .disabled(updateChecker.state == .checking)
            }

            HStack {
                Spacer()
                Button("Quit MacCleanLock") {
                    coordinator.emergencyCleanup()
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
                .keyboardShortcut("q", modifiers: .command)
            }
        }
    }
}
