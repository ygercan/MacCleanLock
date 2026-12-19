import AppKit
import Darwin
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = CleaningSessionCoordinator()
    let windowController = AppWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        atexit {
            CursorController.emergencyRestore()
        }

        coordinator.onRequestSettingsWindow = { [weak self] in
            guard let self else { return }
            self.windowController.showSettings(coordinator: self.coordinator)
        }
        coordinator.onRequestPermissionOnboarding = { [weak self] in
            guard let self else { return }
            self.windowController.showOnboarding(coordinator: self.coordinator)
        }

        if !coordinator.permissionService.refresh() {
            windowController.showOnboarding(coordinator: coordinator)
        }
        coordinator.runAutomaticUpdateCheckIfNeeded()
    }

    func applicationWillTerminate(_ notification: Notification) {
        coordinator.emergencyCleanup()
    }
}

private struct MenuBarIconLabel: View {
    @ObservedObject var coordinator: CleaningSessionCoordinator

    var body: some View {
        Image(systemName: coordinator.isLocked ? "lock.fill" : "sparkles")
            .accessibilityLabel("MacCleanLock")
    }
}

@main
struct MacCleanLockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                coordinator: appDelegate.coordinator,
                permissionService: appDelegate.coordinator.permissionService,
                updateChecker: appDelegate.coordinator.updateChecker
            )
        } label: {
            MenuBarIconLabel(coordinator: appDelegate.coordinator)
        }
        .menuBarExtraStyle(.window)
    }
}
