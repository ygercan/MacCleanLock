import SwiftUI

/// Step-by-step onboarding view guiding the user to grant Accessibility permission
/// and optionally enable Launch at Login (off by default).
struct PermissionOnboardingView: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator
    @ObservedObject var permissionService: AccessibilityPermissionService
    @ObservedObject var launchAtLogin: LaunchAtLoginService
    let onClose: () -> Void

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.isEnabled },
            set: { launchAtLogin.setEnabled($0) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: permissionService.isTrusted ? "checkmark.shield.fill" : "hand.raised.shield.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(permissionService.isTrusted ? Color.green : MacSignatureStyle.accent)

                VStack(alignment: .leading, spacing: 3) {
                    Text(permissionService.isTrusted ? "Ready to Clean" : "Accessibility Permission Required")
                        .font(.title3.weight(.semibold))
                    Text("macOS requires Accessibility access to pause keyboard and trackpad input during Cleaning Mode.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                stepRow(
                    number: "1",
                    title: "Open Accessibility Settings",
                    detail: "Use the button below to jump straight to Privacy & Security → Accessibility."
                )
                stepRow(
                    number: "2",
                    title: "Enable MacCleanLock",
                    detail: "Toggle the switch next to MacCleanLock to allow temporary input blocking."
                )
                stepRow(
                    number: "3",
                    title: "Return to MacCleanLock",
                    detail: "This window detects permission automatically — no restart required in most cases."
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: coordinator.showsStalePermissionHint ? "exclamationmark.triangle.fill" : "info.circle")
                        .foregroundStyle(coordinator.showsStalePermissionHint ? Color.orange : Color.secondary)
                    Text("Just updated MacCleanLock?")
                        .font(.caption.weight(.semibold))
                }
                Text("Because builds are ad-hoc signed, macOS may keep an outdated Accessibility entry after an update. Toggle MacCleanLock off and back on (or remove it with − and re-add it) in Accessibility settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .adaptiveCardSurface(
                tint: coordinator.showsStalePermissionHint ? .orange : .secondary,
                fillOpacity: 0.10,
                strokeOpacity: 0.18
            )

            VStack(alignment: .leading, spacing: 4) {
                Toggle("Launch MacCleanLock at Login (optional)", isOn: launchAtLoginBinding)
                    .font(.subheadline)
                if let error = launchAtLogin.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Off by default. You can change this anytime in Settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .adaptiveCardSurface(tint: .secondary, fillOpacity: 0.08, strokeOpacity: 0.14)

            Spacer()

            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(permissionService.isTrusted ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(permissionService.isTrusted ? "Permission Granted" : "Waiting for Permission…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if permissionService.isTrusted {
                    Button("Done") {
                        onClose()
                    }
                    .adaptivePrimaryButtonStyle()
                } else {
                    Button("Request Prompt") {
                        permissionService.requestPermissionPrompt()
                    }
                    .adaptiveSecondaryButtonStyle()
                    Button("Open Accessibility Settings") {
                        permissionService.openSystemSettings()
                    }
                    .adaptivePrimaryButtonStyle()
                }
            }
        }
        .padding(22)
        .frame(width: 460, height: 530)
        .onAppear {
            permissionService.startPolling()
            launchAtLogin.refresh()
        }
        .onDisappear {
            permissionService.stopPolling()
        }
    }

    private func stepRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Circle().fill(MacSignatureStyle.accent.opacity(0.85)))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
