# MacCleanLock

A lightweight, native macOS menu bar utility that temporarily locks your **keyboard** (including brightness, volume, and media keys), **trackpad**, and **mouse** while displaying a pure-black full-screen Cleaning Mode overlay across every connected monitor — so you can wipe dust and smudges without triggering stray inputs.

## Features

- **Full Input Lock:** Blocks keystrokes, top-row media/brightness/volume keys (`NX_SYSDEFINED`), mouse/trackpad clicks, scrolling, cursor movement (`CGAssociateMouseAndMouseCursorPosition`), and multi-touch gestures.
- **Three Unlock Mechanisms (all configurable):**
  1. **Hold-to-Unlock** — Hold `Esc` for `3s` by default (customizable key and duration: `2s`, `3s`, or `5s`). Includes cloth-safety cancellation: if a cleaning cloth touches any other key or modifier while holding, the unlock ring resets immediately.
  2. **Auto-Unlock Timer** — Choose `30s`, `1m`, `2m`, `5m`, or `∞` (Unlimited / Manual unlock only).
  3. **Custom Unlock Shortcut** — Default `⇧⌘U` (customizable; requires at least 2 modifier keys).
- **Multi-Display Black Overlay:** Pure `#000000` screen saver-level overlay across all displays makes dust and fingerprints easy to spot. The minimal HUD dims after 3 seconds and brightens when holding the unlock key.
- **Global Start Shortcut:** Start Cleaning Mode from any app with `⌃⌥⌘L` (customizable or toggleable).
- **Safety Fail-Safes:** Automatically unlocks on system sleep/lid close (configurable), re-enables the event tap on timeout, and restores cursor association and visibility on exit or termination signals (`SIGINT`, `SIGTERM`).
- **Launch at Login:** Optional native `SMAppService` integration.
- **Privacy First:** Zero keystroke logging, zero storage, zero analytics, and zero background network connections. Updates are checked **only** when you click **Check for Updates…**.

## Requirements

- **macOS 13.0 (Ventura) or later**
- Universal Binary supporting **Apple Silicon (`arm64`)** and **Intel (`x86_64`)**
- **Accessibility permission** (required by macOS to intercept system-wide input events)

## Installation

1. Download the latest `MacCleanLock-v*.dmg` (or `.zip`) from [GitHub Releases](https://github.com/ygercan/MacCleanLock/releases/latest).
2. Drag `MacCleanLock.app` into `/Applications`.
3. **First launch (ad-hoc signed build):** Since releases are currently ad-hoc signed rather than Apple Developer ID notarized, right-click `MacCleanLock.app` in Finder and choose **Open** (or allow it under **System Settings → Privacy & Security**).
4. Grant **Accessibility** permission when prompted:
   - **System Settings → Privacy & Security → Accessibility → enable MacCleanLock**.

> **Note after updating:** Because builds are ad-hoc signed, macOS may keep an outdated Accessibility entry when you replace the app with a newer version. Toggle **MacCleanLock** off and back on (or remove it with `−` and re-add it) in **Accessibility** settings.

## Hardware Limitations

macOS and Apple Silicon Secure Enclave reserve the **Power button / Touch ID** sensor and certain kernel-level shortcuts. Wipe around the Power/Touch ID key gently without pressing down, or put your Mac to sleep first.

## Building from Source

```bash
git clone https://github.com/ygercan/MacCleanLock.git
cd MacCleanLock

# Run pure-Swift domain unit tests
swift test

# Build MacCleanLock.app (native architecture)
./scripts/build.sh

# Build Universal Binary + ZIP + DMG + SHA-256 checksums
UNIVERSAL=1 CREATE_ZIP=1 CREATE_DMG=1 ./scripts/build.sh
```

Release artifacts are written to `build/`.

## Architecture

MacCleanLock is structured into three layers via Swift Package Manager:

- **`MacCleanLockCore`** — Pure Swift domain layer (zero AppKit/CoreGraphics dependencies, unit tested in `MacCleanLockCoreTests`): `KeyCode`, `ModifierFlags`, `UnlockShortcut`, `CleaningDuration`, `AppSettings`, `HoldKeyTracker`, `ShortcutMatcher`, `CleaningSessionStateMachine`, `SemanticVersion`.
- **System Adapters (`Sources/MacCleanLock/System`)** — `CGEventInputBlocker`, `CursorController`, `AccessibilityPermissionService`, `DisplaySleepAssertion`, `GlobalShortcutMonitor`, `LaunchAtLoginService`, `SystemLifecycleObserver`, `GitHubUpdateChecker`.
- **Coordinator & UI (`Sources/MacCleanLock/Coordinator`, `UI`)** — `CleaningSessionCoordinator`, `CleaningOverlayManager`, `CleaningOverlayView`, `MenuBarView`, `SettingsView`, `ShortcutRecorderView`, `PermissionOnboardingView`, `AppWindowController`.

## License

MIT License — see [LICENSE](LICENSE).
