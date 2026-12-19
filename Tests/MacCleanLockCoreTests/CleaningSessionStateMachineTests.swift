import XCTest
@testable import MacCleanLockCore

final class CleaningSessionStateMachineTests: XCTestCase {
    func testTimerExpirationUnlocksSession() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .thirtySeconds, settings: .default, now: start)
        XCTAssertTrue(machine.phase.isLocked)

        let midAction = machine.tick(now: start.addingTimeInterval(15))
        guard case let .stateChanged(.locked(snapshot)) = midAction else {
            return XCTFail("Expected locked snapshot update, got \(midAction)")
        }
        XCTAssertEqual(snapshot.remainingSeconds ?? -1, 15, accuracy: 0.01)

        let endAction = machine.tick(now: start.addingTimeInterval(30))
        XCTAssertEqual(endAction, .unlocked(.timerExpired))
        XCTAssertEqual(machine.phase, .idle)
    }

    func testUnlimitedModeStaysLockedIndefinitely() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .unlimited, settings: .default, now: start)
        let action = machine.tick(now: start.addingTimeInterval(3_600))
        XCTAssertTrue(machine.phase.isLocked)
        if case let .stateChanged(.locked(snapshot)) = action {
            XCTAssertNil(snapshot.remainingSeconds)
        } else {
            XCTFail("Expected locked state change for HUD dim, got \(action)")
        }
    }

    func testHoldKeyUnlocksSession() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .oneMinute, settings: .default, now: start)
        machine.handleKeyEvent(.keyDown(.escape, [], isAutoRepeat: false), now: start.addingTimeInterval(1))
        _ = machine.tick(now: start.addingTimeInterval(2.5))

        guard case let .locked(midSnapshot) = machine.phase else {
            return XCTFail("Expected locked phase")
        }
        XCTAssertTrue(midSnapshot.isHoldingUnlockKey)
        XCTAssertEqual(midSnapshot.holdProgress, 0.5, accuracy: 0.01)

        let unlockAction = machine.tick(now: start.addingTimeInterval(4.0))
        XCTAssertEqual(unlockAction, .unlocked(.holdKey))
        XCTAssertEqual(machine.phase, .idle)
    }

    func testShortcutUnlocksSession() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .oneMinute, settings: .default, now: start)
        let action = machine.handleKeyEvent(
            .keyDown(.u, [.command, .shift], isAutoRepeat: false),
            now: start.addingTimeInterval(0.5)
        )
        XCTAssertEqual(action, .unlocked(.shortcut))
        XCTAssertEqual(machine.phase, .idle)
    }

    func testHUDAutoDimsAndBrightensOnHold() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .oneMinute, settings: .default, now: start)
        if case let .locked(initial) = machine.phase {
            XCTAssertFalse(initial.hudDimmed)
        } else {
            return XCTFail("Expected locked phase")
        }

        _ = machine.tick(now: start.addingTimeInterval(3.5))
        if case let .locked(dimmed) = machine.phase {
            XCTAssertTrue(dimmed.hudDimmed)
        } else {
            return XCTFail("Expected locked phase")
        }

        _ = machine.handleKeyEvent(
            .keyDown(.escape, [], isAutoRepeat: false),
            now: start.addingTimeInterval(3.6)
        )
        if case let .locked(brightened) = machine.phase {
            XCTAssertFalse(brightened.hudDimmed)
            XCTAssertTrue(brightened.isHoldingUnlockKey)
        } else {
            return XCTFail("Expected locked phase")
        }
    }

    func testModifierAddedCancelsHoldButModifierReleasedDoesNot() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .oneMinute, settings: .default, now: start)
        machine.handleKeyEvent(.keyDown(.escape, [], isAutoRepeat: false), now: start)
        machine.handleKeyEvent(.modifiersChanged([.shift]), now: start.addingTimeInterval(1))
        if case let .locked(afterPress) = machine.phase {
            XCTAssertFalse(afterPress.isHoldingUnlockKey)
        } else {
            return XCTFail("Expected locked phase")
        }

        // Releasing Shift before starting a clean hold should not prevent holding afterwards.
        machine.handleKeyEvent(.modifiersChanged([]), now: start.addingTimeInterval(1.2))
        machine.handleKeyEvent(.keyDown(.escape, [], isAutoRepeat: false), now: start.addingTimeInterval(1.5))
        let action = machine.tick(now: start.addingTimeInterval(4.5))
        XCTAssertEqual(action, .unlocked(.holdKey))
    }

    func testForceUnlockIsIdempotentAndHandlesSystemSleep() {
        var machine = CleaningSessionStateMachine()
        let start = Date(timeIntervalSince1970: 2_000)

        machine.startLock(duration: .twoMinutes, settings: .default, now: start)
        XCTAssertEqual(machine.forceUnlock(reason: .systemSleep), .unlocked(.systemSleep))
        XCTAssertEqual(machine.forceUnlock(reason: .manual), .none)
        XCTAssertEqual(machine.phase, .idle)
    }

    func testDurationFormattingRoundsUpSubSecondRemainders() {
        XCTAssertEqual(CleaningDuration.formatRemaining(0.2), "00:01")
        XCTAssertEqual(CleaningDuration.formatRemaining(60.0), "01:00")
        XCTAssertEqual(CleaningDuration.formatRemaining(61.1), "01:02")
        XCTAssertEqual(CleaningDuration.formatRemaining(0), "00:00")
        XCTAssertEqual(CleaningDuration.formatRemaining(-5), "00:00")
    }
}
