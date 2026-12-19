import AppKit
import SwiftUI

/// Manages full-screen pure-black overlay windows spanning every connected display.
@MainActor
final class CleaningOverlayManager {
    private var windows: [NSWindow] = []

    func showOverlays(coordinator: CleaningSessionCoordinator) {
        hideOverlays()

        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        let primaryScreen = NSScreen.main ?? screens[0]
        let overlayLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)

        for screen in screens {
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.level = overlayLevel
            window.collectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .stationary,
                .ignoresCycle
            ]
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.ignoresMouseEvents = true
            window.isReleasedWhenClosed = false
            window.animationBehavior = .none

            if screen == primaryScreen {
                window.contentView = NSHostingView(rootView: CleaningOverlayView(coordinator: coordinator))
            } else {
                window.contentView = NSHostingView(rootView: Color.black.ignoresSafeArea())
            }

            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            windows.append(window)
        }
    }

    func rebuildOverlays(coordinator: CleaningSessionCoordinator) {
        showOverlays(coordinator: coordinator)
    }

    func hideOverlays() {
        for window in windows {
            window.orderOut(nil)
            window.contentView = nil
        }
        windows.removeAll()
    }
}
