import AppKit
import SwiftUI

/// Manages singleton Settings and Permission Onboarding windows compatible with macOS 13+.
@MainActor
final class AppWindowController {
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?

    func showSettings(coordinator: CleaningSessionCoordinator) {
        if let window = settingsWindow {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }

        let rootView = SettingsView(
            coordinator: coordinator,
            permissionService: coordinator.permissionService,
            updateChecker: coordinator.updateChecker,
            launchAtLogin: coordinator.launchAtLogin
        )
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 560),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MacCleanLock Settings"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: rootView)
        window.center()

        settingsWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func showOnboarding(coordinator: CleaningSessionCoordinator) {
        if let window = onboardingWindow {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }

        let rootView = PermissionOnboardingView(
            coordinator: coordinator,
            permissionService: coordinator.permissionService
        ) { [weak self] in
            self?.onboardingWindow?.close()
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 470),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Accessibility Permission"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: rootView)
        window.center()

        onboardingWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
