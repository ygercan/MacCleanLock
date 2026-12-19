import XCTest
@testable import MacCleanLockCore

final class HoldKeyTrackerTests: XCTestCase {
    func testNormalThreeSecondHoldUnlocks() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: false, now: start)
        XCTAssertTrue(tracker.isHolding)

        let halfway = tracker.tick(now: start.addingTimeInterval(1.5))
        guard case let .inProgress(progress) = halfway else {
            return XCTFail("Expected inProgress, got \(halfway)")
        }
        XCTAssertEqual(progress, 0.5, accuracy: 0.001)

        let complete = tracker.tick(now: start.addingTimeInterval(3.0))
        XCTAssertEqual(complete, .unlocked)
        XCTAssertFalse(tracker.isHolding)
        XCTAssertEqual(tracker.progress, 0)
    }

    func testAutoRepeatPreservesStartTime() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: false, now: start)
        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: true, now: start.addingTimeInterval(1.0))
        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: true, now: start.addingTimeInterval(2.0))

        XCTAssertEqual(tracker.startedAt, start)
        XCTAssertEqual(tracker.tick(now: start.addingTimeInterval(3.0)), .unlocked)
    }

    func testStrayAutoRepeatWhenIdleIsIgnored() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: true, now: start)
        XCTAssertFalse(tracker.isHolding)
        XCTAssertEqual(tracker.tick(now: start.addingTimeInterval(4.0)), .idle)
    }

    func testEarlyReleaseResetsProgress() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: false, now: start)
        _ = tracker.tick(now: start.addingTimeInterval(2.0))
        tracker.handleKeyUp(keyCode: .escape)

        XCTAssertFalse(tracker.isHolding)
        XCTAssertEqual(tracker.progress, 0)
        XCTAssertEqual(tracker.tick(now: start.addingTimeInterval(5.0)), .idle)
    }

    func testClothSafetyCancelsOnOtherKeyPress() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: false, now: start)
        _ = tracker.tick(now: start.addingTimeInterval(2.0))
        tracker.handleKeyDown(keyCode: .q, isAutoRepeat: false, now: start.addingTimeInterval(2.1))

        XCTAssertFalse(tracker.isHolding)
        XCTAssertEqual(tracker.progress, 0)
        XCTAssertEqual(tracker.tick(now: start.addingTimeInterval(4.0)), .idle)
    }

    func testClothSafetyCancelsOnModifierPress() {
        var tracker = HoldKeyTracker(targetKeyCode: .escape, requiredDuration: 3.0)
        let start = Date(timeIntervalSince1970: 1_000)

        tracker.handleKeyDown(keyCode: .escape, isAutoRepeat: false, now: start)
        _ = tracker.tick(now: start.addingTimeInterval(1.8))
        tracker.handleModifierPressed()

        XCTAssertFalse(tracker.isHolding)
        XCTAssertEqual(tracker.progress, 0)
        XCTAssertEqual(tracker.tick(now: start.addingTimeInterval(4.0)), .idle)
    }
}
