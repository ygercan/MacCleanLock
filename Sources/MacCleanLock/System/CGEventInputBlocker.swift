import CoreGraphics
import Foundation
import MacCleanLockCore

enum InputBlockerError: LocalizedError {
    case tapCreationFailed

    var errorDescription: String? {
        switch self {
        case .tapCreationFailed:
            return "Unable to create the system input filter. Verify Accessibility permission is enabled for MacCleanLock."
        }
    }
}

/// Intercepts and discards all keyboard, media/system key, mouse, trackpad, scroll, and gesture events
/// via a session-level `CGEventTap` while forwarding sanitized key events to the unlock state machine.
final class CGEventInputBlocker {
    typealias KeyEventHandler = (KeyInputEvent) -> Void

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var keyEventHandler: KeyEventHandler?
    private(set) var isActive: Bool = false

    /// Complete mask of pointer, keyboard, media/brightness (`NX_SYSDEFINED`), and trackpad gesture events.
    static let blockedEventMask: CGEventMask = {
        let standardEvents: [CGEventType] = [
            .leftMouseDown,
            .leftMouseUp,
            .rightMouseDown,
            .rightMouseUp,
            .mouseMoved,
            .leftMouseDragged,
            .rightMouseDragged,
            .keyDown,
            .keyUp,
            .flagsChanged,
            .scrollWheel,
            .tabletPointer,
            .tabletProximity,
            .otherMouseDown,
            .otherMouseUp,
            .otherMouseDragged
        ]

        var mask: CGEventMask = 0
        for type in standardEvents {
            mask |= (CGEventMask(1) << type.rawValue)
        }

        // NX_SYSDEFINED (14): brightness, volume, media, keyboard backlight, and special function keys.
        mask |= (CGEventMask(1) << 14)

        // Trackpad gesture, magnify, swipe, rotate, smart magnify, quick look, and pressure/Force Touch events.
        let gestureBits: [UInt32] = [18, 19, 20, 29, 30, 31, 32, 33, 34]
        for bit in gestureBits {
            mask |= (CGEventMask(1) << bit)
        }

        return mask
    }()

    deinit {
        stop()
    }

    func start(onKeyEvent: @escaping KeyEventHandler) throws {
        guard !isActive else { return }

        keyEventHandler = onKeyEvent
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: Self.blockedEventMask,
            callback: Self.eventTapCallback,
            userInfo: userInfo
        ) else {
            keyEventHandler = nil
            throw InputBlockerError.tapCreationFailed
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        eventTap = tap
        runLoopSource = source
        isActive = true
    }

    /// Idempotent teardown. Must NOT be invoked synchronously from inside the event tap callback.
    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CFMachPortInvalidate(tap)
        }
        runLoopSource = nil
        eventTap = nil
        keyEventHandler = nil
        isActive = false
    }

    private func handleEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap, isActive {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .keyDown:
            let rawKeyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            let isAutoRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            let modifiers = Self.modifierFlags(from: event.flags)
            keyEventHandler?(.keyDown(KeyCode(rawValue: rawKeyCode), modifiers, isAutoRepeat: isAutoRepeat))

        case .keyUp:
            let rawKeyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            keyEventHandler?(.keyUp(KeyCode(rawValue: rawKeyCode)))

        case .flagsChanged:
            let modifiers = Self.modifierFlags(from: event.flags)
            keyEventHandler?(.modifiersChanged(modifiers))

        default:
            break
        }

        // Discard every intercepted event while locked so nothing—including the unlock keystroke—leaks through.
        return nil
    }

    private static let eventTapCallback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let blocker = Unmanaged<CGEventInputBlocker>.fromOpaque(userInfo).takeUnretainedValue()
        return blocker.handleEvent(type: type, event: event)
    }

    static func modifierFlags(from flags: CGEventFlags) -> ModifierFlags {
        var result: ModifierFlags = []
        if flags.contains(.maskCommand) { result.insert(.command) }
        if flags.contains(.maskShift) { result.insert(.shift) }
        if flags.contains(.maskAlternate) { result.insert(.option) }
        if flags.contains(.maskControl) { result.insert(.control) }
        return result
    }
}
