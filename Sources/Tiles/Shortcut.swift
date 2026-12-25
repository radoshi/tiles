import AppKit
import Carbon.HIToolbox

// The action stays the same when its shortcut changes. Both the menu
// and the editor iterate over Tile.allCases in declaration order.
extension Tile {
    var title: String {
        switch self {
        case .left: "Left Half"
        case .right: "Right Half"
        case .top: "Top Half"
        case .bottom: "Bottom Half"
        case .fill: "Fill"
        }
    }
}

// The hardware code registers a physical key with macOS. The character
// tells AppKit what to print in the menu for the layout used to record it.
struct Shortcut: Codable, Equatable {
    let code: Int
    let character: String
    private let modifierBits: UInt

    static let defaults: [Tile: Shortcut] = [
        .left:   Shortcut(kVK_LeftArrow,  "\u{F702}"),
        .right:  Shortcut(kVK_RightArrow, "\u{F703}"),
        .top:    Shortcut(kVK_UpArrow,    "\u{F700}"),
        .bottom: Shortcut(kVK_DownArrow,  "\u{F701}"),
        .fill:   Shortcut(kVK_Return,     "\r")
    ]

    init(_ code: Int, _ character: String, modifiers: NSEvent.ModifierFlags = [.control, .option]) {
        // Both Enter keys are one shortcut, even when reassigned to a half.
        self.code = code == kVK_ANSI_KeypadEnter ? kVK_Return : code
        self.character = self.code == kVK_Return ? "\r" : character
        // Arrows also set the function and numeric-pad flags. Ignore those,
        // Caps Lock, and the distinction between left and right modifiers.
        modifierBits = modifiers.intersection([.control, .option, .shift, .command]).rawValue
    }

    init(event: NSEvent) {
        // AppKit returns control characters for some navigation keys when
        // stripping modifiers. Keep the original arrow or function symbol.
        // For printable keys, remove Shift and Option to get the base key.
        let original = event.charactersIgnoringModifiers ?? ""
        let plain = event.characters(byApplyingModifiers: []) ?? ""
        let special = original.unicodeScalars.first?.properties.generalCategory == .privateUse
        let key = special || plain.isEmpty ? original : plain
        self.init(Int(event.keyCode), key, modifiers: event.modifierFlags)
    }

    var modifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifierBits)
    }

    var isValid: Bool {
        // Never turn ordinary typing (including Shift + a letter) into a
        // global shortcut. The function keys can be used on their own.
        guard (0...127).contains(code), character.count == 1 else { return false }
        return !modifiers.isDisjoint(with: [.control, .option, .command]) || functionNumber != nil
    }

    private var functionNumber: Int? {
        guard let scalar = character.unicodeScalars.first else { return nil }
        let number = Int(scalar.value) - NSF1FunctionKey + 1
        return (1...20).contains(number) ? number : nil
    }

    var label: String {
        var prefix = ""
        if modifiers.contains(.control) { prefix += "⌃" }
        if modifiers.contains(.option) { prefix += "⌥" }
        if modifiers.contains(.shift) { prefix += "⇧" }
        if modifiers.contains(.command) { prefix += "⌘" }
        if let number = functionNumber { return prefix + "F\(number)" }
        let symbols = [
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Escape: "⎋",
            kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Home: "↖", kVK_End: "↘",
            kVK_PageUp: "⇞", kVK_PageDown: "⇟"
        ]
        return prefix + (symbols[code] ?? character.uppercased())
    }

    // Carbon predates AppKit's modifier flags and uses different bit values.
    var carbonModifiers: UInt32 {
        var bits = 0
        if modifiers.contains(.control) { bits |= controlKey }
        if modifiers.contains(.option) { bits |= optionKey }
        if modifiers.contains(.shift) { bits |= shiftKey }
        if modifiers.contains(.command) { bits |= cmdKey }
        return UInt32(bits)
    }

    // A Carbon event gives us a single 32-bit ID. Store the key code in
    // the upper half and modifiers in the lower half. The same letter can
    // now trigger different actions with different modifiers.
    var id: UInt32 { UInt32(code) << 16 | carbonModifiers }
}
