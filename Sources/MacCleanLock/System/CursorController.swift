import CoreGraphics
import Darwin
import Foundation

/// Disconnects physical trackpad/mouse movement from the hardware cursor and hides the cursor
/// with strictly balanced hide/show calls and emergency restoration support.
final class CursorController {
    private static var globalLockFlag: sig_atomic_t = 0
    private(set) var isLocked: Bool = false

    deinit {
        unlockCursor()
    }

    func lockCursor() {
        guard !isLocked else { return }
        CGAssociateMouseAndMouseCursorPosition(boolean_t(0))
        CGDisplayHideCursor(CGMainDisplayID())
        isLocked = true
        Self.globalLockFlag = 1
    }

    func unlockCursor() {
        guard isLocked else { return }
        CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
        CGDisplayShowCursor(CGMainDisplayID())
        isLocked = false
        Self.globalLockFlag = 0
    }

    /// Safe fail-safe invoked from `applicationWillTerminate`, `atexit`, or signal sources.
    static func emergencyRestore() {
        CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
        if globalLockFlag != 0 {
            CGDisplayShowCursor(CGMainDisplayID())
            globalLockFlag = 0
        }
    }
}
