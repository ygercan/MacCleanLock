import MacCleanLockCore
import SwiftUI

/// Pure-black full-screen Cleaning Mode overlay with a minimal auto-dimming HUD
/// showing remaining timer, hold-to-unlock progress ring, and active unlock instructions.
struct CleaningOverlayView: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator

    private var snapshot: LockedSnapshot? {
        coordinator.lockedSnapshot
    }

    private var holdProgress: Double {
        snapshot?.holdProgress ?? 0
    }

    private var isHolding: Bool {
        snapshot?.isHoldingUnlockKey ?? false
    }

    private var hudOpacity: Double {
        guard let snapshot else { return 0 }
        return snapshot.hudDimmed ? 0.16 : 0.92
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 5)
                        .frame(width: 92, height: 92)

                    Circle()
                        .trim(from: 0, to: CGFloat(max(0, min(1, holdProgress))))
                        .stroke(
                            MacSignatureStyle.accent,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 92, height: 92)

                    Image(systemName: isHolding ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(isHolding ? MacSignatureStyle.accent : Color.white)
                }

                VStack(spacing: 8) {
                    Text("Cleaning Mode")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)

                    if let remaining = snapshot?.remainingSeconds {
                        Text(CleaningDuration.formatRemaining(remaining))
                            .font(.system(size: 40, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.92))
                    } else {
                        Text("Manual Unlock")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(.white.opacity(0.72))
                    }
                }

                HStack(spacing: 12) {
                    ForEach(coordinator.activeUnlockSummaryLines(), id: \.self) { hint in
                        Text(hint)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.88))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.10))
                                    .overlay(
                                        Capsule()
                                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                                    )
                            )
                    }
                }

                Spacer()

                Text("Touch ID and the Power button cannot be locked by macOS.")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.45))
                    .padding(.bottom, 36)
            }
            .opacity(hudOpacity)
            .animation(.easeInOut(duration: 0.35), value: snapshot?.hudDimmed ?? false)
        }
    }
}
