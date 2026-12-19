import Foundation
import IOKit.pwr_mgt

/// Prevents the display from dimming or sleeping while a cleaning session is active.
final class DisplaySleepAssertion {
    private var assertionID: IOPMAssertionID = 0
    private(set) var isActive: Bool = false

    deinit {
        release()
    }

    func acquire() {
        guard !isActive else { return }
        var newID: IOPMAssertionID = 0
        let status = IOPMAssertionCreateWithName(
            kIOPMAssertionTypeNoDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "MacCleanLock cleaning session active" as CFString,
            &newID
        )
        if status == kIOReturnSuccess {
            assertionID = newID
            isActive = true
        }
    }

    func release() {
        guard isActive else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        isActive = false
    }
}
