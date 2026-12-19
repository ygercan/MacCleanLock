import AppKit
import MacCleanLockCore
import SwiftUI

/// Inline keyboard shortcut recorder requiring at least two modifier keys plus a non-modifier key.
/// Pressing `Esc` cancels recording; pauses the global start shortcut while active.
struct ShortcutRecorderView: View {
    @Binding var shortcut: UnlockShortcut
    let onRecordingChange: (Bool) -> Void

    @State private var isRecording = false
    @State private var validationError: String?
    @State private var monitor: Any?

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 8) {
                Button {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                } label: {
                    Text(isRecording ? "Press shortcut… (Esc to cancel)" : shortcut.displayString)
                        .font(.system(.body, design: isRecording ? .default : .monospaced))
                        .frame(minWidth: isRecording ? 185 : 88)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                }
                .adaptiveSecondaryButtonStyle()
                .tint(isRecording ? MacSignatureStyle.accent : nil)
            }

            if let validationError {
                Text(validationError)
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func startRecording() {
        guard !isRecording else { return }
        validationError = nil
        isRecording = true
        onRecordingChange(true)

        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let keyCode = KeyCode(rawValue: event.keyCode)
            let modifiers = GlobalShortcutMonitor.modifierFlags(from: event.modifierFlags)

            if keyCode == .escape && modifiers.isEmpty {
                stopRecording()
                return nil
            }

            if keyCode.isModifier {
                return nil
            }

            let candidate = UnlockShortcut(keyCode: keyCode, modifiers: modifiers)
            if candidate.isValid {
                shortcut = candidate
                validationError = nil
                stopRecording()
            } else {
                validationError = "Use at least 2 modifier keys (⌃, ⌥, ⇧, or ⌘)."
            }
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if isRecording {
            isRecording = false
            onRecordingChange(false)
        }
    }
}
