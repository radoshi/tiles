import AppKit
import Carbon.HIToolbox

// The menu and the global keyboard shortcuts share this one table.
// Carbon uses hardware key codes. AppKit uses characters to draw the
// shortcuts on the right side of the menu.
struct Shortcut {
    let tile: Tile
    let title: String
    let code: Int
    let character: Int

    static let all = [
        Shortcut(tile: .left,   title: "Left Half",   code: kVK_LeftArrow,  character: NSLeftArrowFunctionKey),
        Shortcut(tile: .right,  title: "Right Half",  code: kVK_RightArrow, character: NSRightArrowFunctionKey),
        Shortcut(tile: .top,    title: "Top Half",    code: kVK_UpArrow,    character: NSUpArrowFunctionKey),
        Shortcut(tile: .bottom, title: "Bottom Half", code: kVK_DownArrow,  character: NSDownArrowFunctionKey),
        Shortcut(tile: .fill,   title: "Fill",        code: kVK_Return,     character: NSCarriageReturnCharacter)
    ]

    // Carbon is an older macOS API. RegisterEventHotKey lets us subscribe
    // to specific combinations without observing the rest of your typing.
    private static let signature: UInt32 = 0x54494C45  // "TILE" in ASCII

    @MainActor
    static func register() -> [String] {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        guard InstallEventHandler(target, handleKey, 1, &eventType, nil, nil) == noErr else {
            return ["All shortcuts"]
        }

        var failures: [String] = []
        for shortcut in all {
            // The ID comes back to us in handleKey. Both Enter keys do Fill.
            let id = EventHotKeyID(signature: signature, id: UInt32(shortcut.code))
            let keys = shortcut.tile == .fill ? [shortcut.code, kVK_ANSI_KeypadEnter] : [shortcut.code]
            for key in keys {
                var ref: EventHotKeyRef?
                let status = RegisterEventHotKey(
                    UInt32(key), UInt32(controlKey | optionKey), id, target,
                    OptionBits(kEventHotKeyExclusive), &ref
                )
                if status != noErr {
                    failures.append(key == kVK_ANSI_KeypadEnter ? "Keypad Enter" : shortcut.title)
                }
                // macOS releases the registration automatically when Tiles quits.
            }
        }
        return failures
    }

    // Carbon calls this function on the app's main event loop. The Swift
    // compiler can't see that guarantee through the C callback, so we make
    // it explicit before touching AppKit.
    private static let handleKey: EventHandlerUPP = { _, event, _ in
        var id = EventHotKeyID()
        let result = GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            nil, MemoryLayout<EventHotKeyID>.size, nil, &id
        )
        guard result == noErr, id.signature == signature else { return OSStatus(eventNotHandledErr) }
        let code = Int(id.id)
        MainActor.assumeIsolated { appDelegate.apply(code) }
        return noErr
    }
}
