import AppKit
import Carbon.HIToolbox

// Own all global registrations on the main thread. Each registration
// returns a handle we can give back to macOS when its shortcut changes.
@MainActor
final class Shortcuts {
    private static let signature: UInt32 = 0x54494C45  // "TILE" in ASCII
    private let store: UserDefaults
    private let storageKey = "keyboardShortcuts"
    // Bindings are the user's choices. Active contains only the shortcuts
    // macOS actually granted to this running copy of Tiles.
    private(set) var bindings: [Tile: Shortcut]
    private var active: [UInt32: [EventHotKeyRef]] = [:]
    private(set) var isListening = false

    init(store: UserDefaults = .standard) {
        self.store = store
        // Codable lets Swift save the entire set in one preferences entry.
        // A missing action in a saved set means the user cleared it.
        if let data = store.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([Tile: Shortcut].self, from: data),
           saved.values.allSatisfy(\.isValid),
           Set(saved.values.map(\.id)).count == saved.count {
            bindings = saved
        } else {
            bindings = Shortcut.defaults
        }
    }

    func start() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(), Self.handleKey, 1, &type, nil, nil)
        guard result == noErr else { return }
        isListening = true
        resume()
    }

    // During an update the old and new processes briefly overlap. Release
    // only the registrations, leaving the user's assignments untouched.
    func suspend() {
        releaseUnused(keeping: [])
    }

    func resume() {
        guard isListening else { return }
        // One unavailable key at launch shouldn't disable the rest.
        for shortcut in bindings.values { _ = register(shortcut) }
    }

    var conflicts: [Tile] {
        guard isListening else { return [] }
        return Tile.allCases.filter { tile in
            guard let shortcut = bindings[tile] else { return false }
            return active[shortcut.id] == nil
        }
    }

    func owner(of id: UInt32) -> Tile? {
        bindings.first { $0.value.id == id }?.key
    }

    enum Problem: Error, Equatable {
        case invalid, duplicate(Tile), unavailable(Tile)
    }

    // Passing nil removes a binding. The menu action stays available.
    func set(_ shortcut: Shortcut?, for tile: Tile) throws {
        if let shortcut {
            guard shortcut.isValid else { throw Problem.invalid }
            if let other = owner(of: shortcut.id), other != tile {
                throw Problem.duplicate(other)
            }
        }
        var updated = bindings
        updated[tile] = shortcut
        try commit(updated, changing: [tile])
    }

    func restoreDefaults() throws {
        try commit(Shortcut.defaults, changing: Tile.allCases)
    }

    private func commit(_ updated: [Tile: Shortcut], changing tiles: [Tile]) throws {
        let data = try JSONEncoder().encode(updated)
        // Keep exactly the old registrations if a reset fails partway.
        // A saved shortcut may have been unavailable at launch.
        let before = Set(active.keys)
        for tile in tiles {
            if let shortcut = updated[tile], !register(shortcut) {
                releaseUnused(keeping: before)
                throw Problem.unavailable(tile)
            }
        }
        releaseUnused(keeping: Set(updated.values.map(\.id)))
        bindings = updated
        store.set(data, forKey: storageKey)
    }

    private func releaseUnused(keeping keep: Set<UInt32>) {
        for id in Set(active.keys).subtracting(keep) {
            for ref in active.removeValue(forKey: id) ?? [] { UnregisterEventHotKey(ref) }
        }
    }

    private func register(_ shortcut: Shortcut) -> Bool {
        guard isListening else { return false }
        if active[shortcut.id] != nil { return true }
        let id = EventHotKeyID(signature: Self.signature, id: shortcut.id)
        let keys = shortcut.code == kVK_Return ? [kVK_Return, kVK_ANSI_KeypadEnter] : [shortcut.code]
        var refs: [EventHotKeyRef] = []
        for key in keys {
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                UInt32(key), shortcut.carbonModifiers, id, GetApplicationEventTarget(),
                OptionBits(kEventHotKeyExclusive), &ref
            )
            guard status == noErr, let ref else {
                for previous in refs { UnregisterEventHotKey(previous) }
                return false
            }
            refs.append(ref)
        }
        active[shortcut.id] = refs
        return true
    }

    // One app delegate owns the registrations for the life of the app.
    // Carbon delivers the matching keys on AppKit's main event loop.
    private static let handleKey: EventHandlerUPP = { _, event, _ in
        var id = EventHotKeyID()
        let result = GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            nil, MemoryLayout<EventHotKeyID>.size, nil, &id
        )
        guard result == noErr, id.signature == signature else { return OSStatus(eventNotHandledErr) }
        let key = id.id
        MainActor.assumeIsolated { appDelegate.hotKeyPressed(key) }
        return noErr
    }
}
