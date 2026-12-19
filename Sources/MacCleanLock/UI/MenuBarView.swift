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
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.secondary.opacity(0.12)))
        }
    }

    private var statusColor: Color {
        if coordinator.isLocked { return .cyan }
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
                    .foregroundColor(.orange)
                Text("Accessibility Required")
                    .font(.subheadline.weight(.semibold))
            }
            Text("Grant Accessibility access so MacCleanLock can temporarily block keyboard and trackpad input.")
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button("Grant Accessibility Access") {
                coordinator.onRequestPermissionOnboarding?()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .controlSize(.small)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.orange.opacity(0.12))
        )
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Auto-Unlock Timer")
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)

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
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(coordinator.isLocked)
    }

    private var unlockSummarySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Unlock Methods")
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)

            let lines = coordinator.activeUnlockSummaryLines()
            Text(lines.isEmpty ? "Timer expiration only" : lines.joined(separator: "  ·  "))
                .font(.caption)
                .foregroundColor(.primary.opacity(0.85))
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
                    .foregroundColor(.secondary)
            case let .upToDate(current):
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text("Up to date (v\(current))")
                    .font(.caption)
            case let .updateAvailable(latest, url):
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundColor(.cyan)
                Text("v\(latest) available")
                    .font(.caption.weight(.medium))
                Spacer()
                Button("Download") {
                    NSWorkspace.shared.open(url)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            case let .failed(message):
                Image(systemName: "wifi.exclamationmark")
                    .foregroundColor(.orange)
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Releases") {
                    NSWorkspace.shared.open(GitHubUpdateChecker.releasesPageURL)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.secondary.opacity(0.10))
        )
    }

    private var footerActions: some View {
        VStack(spacing: 6) {
            HStack {
                Button("Settings…") {
                    coordinator.onRequestSettingsWindow?()
                }
                .buttonStyle(.plain)
                .font(.subheadline)

                Spacer()

                Button("Check for Updates…") {
                    updateChecker.checkForUpdates()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundColor(.secondary)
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
                .foregroundColor(.secondary)
            }
        }
    }
}
