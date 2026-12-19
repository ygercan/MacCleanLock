import SwiftUI

/// Step-by-step onboarding view guiding the user to grant Accessibility permission.
struct PermissionOnboardingView: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator
    @ObservedObject var permissionService: AccessibilityPermissionService
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: permissionService.isTrusted ? "checkmark.shield.fill" : "hand.raised.shield.fill")
                    .font(.system(size: 36))
                    .foregroundColor(permissionService.isTrusted ? .green : .cyan)

                VStack(alignment: .leading, spacing: 3) {
                    Text(permissionService.isTrusted ? "Ready to Clean" : "Accessibility Permission Required")
                        .font(.title3.weight(.semibold))
                    Text("macOS requires Accessibility access to pause keyboard and trackpad input during Cleaning Mode.")
                        .font(.caption)
                        .foregroundColor(.secondary)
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
                        .foregroundColor(coordinator.showsStalePermissionHint ? .orange : .secondary)
                    Text("Just updated MacCleanLock?")
                        .font(.caption.weight(.semibold))
                }
                Text("Because builds are ad-hoc signed, macOS may keep an outdated Accessibility entry after an update. Toggle MacCleanLock off and back on (or remove it with − and re-add it) in Accessibility settings.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill((coordinator.showsStalePermissionHint ? Color.orange : Color.secondary).opacity(0.10))
            )

            Spacer()

            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(permissionService.isTrusted ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(permissionService.isTrusted ? "Permission Granted" : "Waiting for Permission…")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if permissionService.isTrusted {
                    Button("Done") {
                        onClose()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Request Prompt") {
                        permissionService.requestPermissionPrompt()
                    }
                    Button("Open Accessibility Settings") {
                        permissionService.openSystemSettings()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(22)
        .frame(width: 460, height: 470)
        .onAppear {
            permissionService.startPolling()
        }
        .onDisappear {
            permissionService.stopPolling()
        }
    }

    private func stepRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.cyan.opacity(0.85)))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
