import Foundation

/// Platform-independent representation of macOS virtual key codes (ANSI / HIToolbox).
public struct KeyCode: RawRepresentable, Codable, Hashable, Sendable {
    public let rawValue: UInt16

    public init(rawValue: UInt16) {
        self.rawValue = rawValue
    }

    // Special keys
    public static let escape = KeyCode(rawValue: 53)
    public static let space = KeyCode(rawValue: 49)
    public static let returnKey = KeyCode(rawValue: 36)
    public static let delete = KeyCode(rawValue: 51)
    public static let tab = KeyCode(rawValue: 48)
    public static let forwardDelete = KeyCode(rawValue: 117)

    // Letters (ANSI layout)
    public static let a = KeyCode(rawValue: 0)
    public static let s = KeyCode(rawValue: 1)
    public static let d = KeyCode(rawValue: 2)
    public static let f = KeyCode(rawValue: 3)
    public static let h = KeyCode(rawValue: 4)
    public static let g = KeyCode(rawValue: 5)
    public static let z = KeyCode(rawValue: 6)
    public static let x = KeyCode(rawValue: 7)
    public static let c = KeyCode(rawValue: 8)
    public static let v = KeyCode(rawValue: 9)
    public static let b = KeyCode(rawValue: 11)
    public static let q = KeyCode(rawValue: 12)
    public static let w = KeyCode(rawValue: 13)
    public static let e = KeyCode(rawValue: 14)
    public static let r = KeyCode(rawValue: 15)
    public static let y = KeyCode(rawValue: 16)
    public static let t = KeyCode(rawValue: 17)
    public static let o = KeyCode(rawValue: 31)
    public static let u = KeyCode(rawValue: 32)
    public static let i = KeyCode(rawValue: 34)
    public static let p = KeyCode(rawValue: 35)
    public static let l = KeyCode(rawValue: 37)
    public static let j = KeyCode(rawValue: 38)
    public static let k = KeyCode(rawValue: 40)
    public static let n = KeyCode(rawValue: 45)
    public static let m = KeyCode(rawValue: 46)

    // Digits
    public static let zero = KeyCode(rawValue: 29)
    public static let one = KeyCode(rawValue: 18)
    public static let two = KeyCode(rawValue: 19)
    public static let three = KeyCode(rawValue: 20)
    public static let four = KeyCode(rawValue: 21)
    public static let five = KeyCode(rawValue: 23)
    public static let six = KeyCode(rawValue: 22)
    public static let seven = KeyCode(rawValue: 26)
    public static let eight = KeyCode(rawValue: 28)
    public static let nine = KeyCode(rawValue: 25)

    // Punctuation
    public static let equal = KeyCode(rawValue: 24)
    public static let minus = KeyCode(rawValue: 27)
    public static let rightBracket = KeyCode(rawValue: 30)
    public static let leftBracket = KeyCode(rawValue: 33)
    public static let quote = KeyCode(rawValue: 39)
    public static let semicolon = KeyCode(rawValue: 41)
    public static let backslash = KeyCode(rawValue: 42)
    public static let comma = KeyCode(rawValue: 43)
    public static let slash = KeyCode(rawValue: 44)
    public static let period = KeyCode(rawValue: 47)
    public static let grave = KeyCode(rawValue: 50)

    // Function keys
    public static let f1 = KeyCode(rawValue: 122)
    public static let f2 = KeyCode(rawValue: 120)
    public static let f3 = KeyCode(rawValue: 99)
    public static let f4 = KeyCode(rawValue: 118)
    public static let f5 = KeyCode(rawValue: 96)
    public static let f6 = KeyCode(rawValue: 97)
    public static let f7 = KeyCode(rawValue: 98)
    public static let f8 = KeyCode(rawValue: 100)
    public static let f9 = KeyCode(rawValue: 101)
    public static let f10 = KeyCode(rawValue: 109)
    public static let f11 = KeyCode(rawValue: 103)
    public static let f12 = KeyCode(rawValue: 111)

    // Arrows
    public static let leftArrow = KeyCode(rawValue: 123)
    public static let rightArrow = KeyCode(rawValue: 124)
    public static let downArrow = KeyCode(rawValue: 125)
    public static let upArrow = KeyCode(rawValue: 126)

    /// Keys exposed as choices for Hold-to-Unlock.
    public static let selectableHoldKeys: [KeyCode] = [
        .escape,
        .space,
        .returnKey,
        .delete
    ]

    /// Raw macOS modifier key codes (left/right Command, Shift, Option, Control, Caps Lock, Fn).
    public static let modifierKeyCodes: Set<UInt16> = [
        54, // Right Command
        55, // Left Command
        56, // Left Shift
        57, // Caps Lock
        58, // Left Option
        59, // Left Control
        60, // Right Shift
        61, // Right Option
        62, // Right Control
        63  // Function (Fn)
    ]

    /// Whether this key code represents a standalone modifier key.
    public var isModifier: Bool {
        Self.modifierKeyCodes.contains(rawValue)
    }

    /// Human-readable English key label used in UI hints and shortcut badges.
    public var displayName: String {
        switch rawValue {
        case 53: return "Esc"
        case 49: return "Space"
        case 36: return "Return"
        case 51: return "Delete"
        case 117: return "Fwd Del"
        case 48: return "Tab"

        case 0: return "A"
        case 1: return "S"
        case 2: return "D"
        case 3: return "F"
        case 4: return "H"
        case 5: return "G"
        case 6: return "Z"
        case 7: return "X"
        case 8: return "C"
        case 9: return "V"
        case 11: return "B"
        case 12: return "Q"
        case 13: return "W"
        case 14: return "E"
        case 15: return "R"
        case 16: return "Y"
        case 17: return "T"
        case 31: return "O"
        case 32: return "U"
        case 34: return "I"
        case 35: return "P"
        case 37: return "L"
        case 38: return "J"
        case 40: return "K"
        case 45: return "N"
        case 46: return "M"

        case 29: return "0"
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 23: return "5"
        case 22: return "6"
        case 26: return "7"
        case 28: return "8"
        case 25: return "9"

        case 24: return "="
        case 27: return "-"
        case 30: return "]"
        case 33: return "["
        case 39: return "'"
        case 41: return ";"
        case 42: return "\\"
        case 43: return ","
        case 44: return "/"
        case 47: return "."
        case 50: return "`"

        case 122: return "F1"
        case 120: return "F2"
        case 99: return "F3"
        case 118: return "F4"
        case 96: return "F5"
        case 97: return "F6"
        case 98: return "F7"
        case 100: return "F8"
        case 101: return "F9"
        case 109: return "F10"
        case 103: return "F11"
        case 111: return "F12"

        case 123: return "←"
        case 124: return "→"
        case 125: return "↓"
        case 126: return "↑"

        default: return "Key \(rawValue)"
        }
    }
}
