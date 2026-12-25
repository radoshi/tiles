import AppKit
import Carbon.HIToolbox
import Testing
@testable import Tiles

@Test func defaultShortcuts() {
    let defaults = Shortcut.defaults
    #expect(defaults.count == Tile.allCases.count)
    #expect(defaults[.left]?.label == "⌃⌥←")
    #expect(defaults[.right]?.label == "⌃⌥→")
    #expect(defaults[.top]?.label == "⌃⌥↑")
    #expect(defaults[.bottom]?.label == "⌃⌥↓")
    #expect(defaults[.fill]?.label == "⌃⌥↩")
    #expect(Shortcut(kVK_ANSI_KeypadEnter, "\u{3}") == defaults[.fill])
}

@Test func keyIdentityIncludesOnlyRelevantModifiers() {
    let key = Shortcut(kVK_ANSI_K, "k", modifiers: [.command, .shift])
    let same = Shortcut(kVK_ANSI_K, "K", modifiers: [.capsLock, .command, .shift, .numericPad])
    let different = Shortcut(kVK_ANSI_K, "k", modifiers: [.option, .shift])
    #expect(key.id == same.id)
    #expect(key.id != different.id)
    #expect(key.label == "⇧⌘K")
    #expect(key.carbonModifiers == UInt32(shiftKey | cmdKey))
    #expect(!Shortcut(kVK_ANSI_K, "k", modifiers: []).isValid)
    #expect(!Shortcut(kVK_ANSI_K, "K", modifiers: .shift).isValid)
}

@Test @MainActor
func recordSpecialKeys() throws {
    // Build events locally. These never go to the user's active window.
    func recorded(_ code: Int, _ character: String, _ flags: NSEvent.ModifierFlags) throws -> Shortcut {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
            windowNumber: 0, context: nil, characters: character,
            charactersIgnoringModifiers: character, isARepeat: false, keyCode: UInt16(code)
        )
        return Shortcut(event: try #require(event))
    }

    let left = try recorded(kVK_LeftArrow, "\u{F702}", [.control, .option, .function, .numericPad])
    #expect(left == Shortcut.defaults[.left])
    let function = try recorded(kVK_F18, "\u{F715}", .function)
    #expect(function.isValid)
    #expect(function.label == "F18")
}

@Test @MainActor
func clearedBindingsPersistAndInvalidEditsLeaveSettingsIntact() throws {
    // An isolated defaults domain keeps tests away from real assignments.
    let suite = "TilesTests.\(UUID().uuidString)"
    let store = try #require(UserDefaults(suiteName: suite))
    defer { store.removePersistentDomain(forName: suite) }
    let shortcuts = Shortcuts(store: store)
    try shortcuts.set(nil, for: .right)
    let before = shortcuts.bindings
    #expect(before[.right] == nil)

    #expect(throws: Shortcuts.Problem.duplicate(.fill)) {
        try shortcuts.set(Shortcut(kVK_ANSI_KeypadEnter, "\u{3}"), for: .right)
    }
    #expect(throws: Shortcuts.Problem.invalid) {
        try shortcuts.set(Shortcut(kVK_ANSI_A, "a", modifiers: []), for: .right)
    }
    #expect(shortcuts.bindings == before)
    #expect(Shortcuts(store: store).bindings == before)
}
